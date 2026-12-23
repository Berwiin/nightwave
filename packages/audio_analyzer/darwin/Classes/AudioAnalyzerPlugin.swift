import AVFoundation
#if os(iOS)
import Flutter
import UIKit
#else
import AppKit
import FlutterMacOS
#endif

/// Spocita pro cely soubor hlasitost L/R a spektrum (25 snimku za sekundu)
/// a ulozi to do souboru. Bezi na pozadi, prehravani to neomezuje.
public class AudioAnalyzerPlugin: NSObject, FlutterPlugin {
  private let queue = DispatchQueue(label: "nightwave.analyzer", qos: .utility)
  private let convertQueue = DispatchQueue(label: "nightwave.converter", qos: .utility)

  private var channel: FlutterMethodChannel?

  public static func register(with registrar: FlutterPluginRegistrar) {
    #if os(iOS)
    let messenger = registrar.messenger()
    #else
    let messenger = registrar.messenger
    #endif
    let channel = FlutterMethodChannel(name: "nightwave/analyzer", binaryMessenger: messenger)
    let plugin = AudioAnalyzerPlugin()
    plugin.channel = channel
    registrar.addMethodCallDelegate(plugin, channel: channel)
    #if os(iOS)
    // Tlacitka v zive aktivite (NightwaveControlIntent v aplikaci) posilaji
    // prikaz pres NotificationCenter, odsud jde do Dartu.
    _ = NotificationCenter.default.addObserver(
      forName: Notification.Name("NightwaveLiveCommand"),
      object: nil,
      queue: .main
    ) { [weak plugin] note in
      let done = note.userInfo?["done"] as? () -> Void
      guard let cmd = note.userInfo?["cmd"] as? String, let channel = plugin?.channel else {
        done?()
        return
      }
      // Zvuk zapnout jeste behem akce ze zive aktivity: jen tehdy iOS dovoli
      // aplikaci na pozadi znovu zacit hrat.
      try? AVAudioSession.sharedInstance().setActive(true)
      // Akce v iOS ceka, az Dart prikaz dokonci (az radio opravdu hraje).
      channel.invokeMethod("liveCommand", arguments: cmd) { _ in
        done?()
      }
    }
    #endif
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    #if os(iOS)
    if call.method.hasPrefix("live") {
      let args = (call.arguments as? [String: Any]) ?? [:]
      guard #available(iOS 16.2, *) else {
        result(false)
        return
      }
      switch call.method {
      case "liveStart":
        result(LiveShrink.start(kind: (args["kind"] as? String) ?? "", args: args))
      case "liveUpdate":
        LiveShrink.update(args)
        result(true)
      case "liveEnd":
        LiveShrink.end(((args["show"] as? Bool) ?? false) ? args : nil)
        result(true)
      case "livePlayerUpdate":
        result(LivePlayer.update(args))
      case "livePlayerEnd":
        LivePlayer.end()
        result(true)
      default:
        result(FlutterMethodNotImplemented)
      }
      return
    }
    if call.method == "getIcon" {
      result(UIApplication.shared.alternateIconName)
      return
    }
    if call.method == "setIcon" {
      let name = (call.arguments as? [String: Any])?["name"] as? String
      guard UIApplication.shared.supportsAlternateIcons else {
        result(false)
        return
      }
      UIApplication.shared.setAlternateIconName(name) { error in
        DispatchQueue.main.async { result(error == nil) }
      }
      return
    }
    #else
    if call.method == "fullScreen" {
      let on = ((call.arguments as? [String: Any])?["on"] as? Bool) ?? false
      if let w = NSApplication.shared.windows.first(where: { $0.contentViewController is FlutterViewController }),
        w.styleMask.contains(.fullScreen) != on
      {
        w.toggleFullScreen(nil)
      }
      result(nil)
      return
    }
    if call.method == "setIcon" {
      // Mac: ikona v Docku, dokud aplikace bezi (Dart ji po startu nastavi znovu).
      let bytes = ((call.arguments as? [String: Any])?["png"] as? FlutterStandardTypedData)?.data
      NSApplication.shared.applicationIconImage = bytes.flatMap { DockIcon.render($0) }
      result(true)
      return
    }
    if call.method == "getIcon" {
      result(nil)
      return
    }
    #endif
    if call.method == "durations" {
      let paths = ((call.arguments as? [String: Any])?["paths"] as? [String]) ?? []
      queue.async {
        let list: [Double] = paths.map { p in
          let asset = AVURLAsset(url: URL(fileURLWithPath: p),
                                 options: [AVURLAssetPreferPreciseDurationAndTimingKey: true])
          let d = CMTimeGetSeconds(asset.duration)
          return d.isFinite && d > 0 ? d : 0
        }
        DispatchQueue.main.async { result(list) }
      }
      return
    }
    if call.method == "convert" {
      guard let args = call.arguments as? [String: Any],
            let src = args["path"] as? String,
            let out = args["out"] as? String
      else {
        result(FlutterMethodNotImplemented)
        return
      }
      let bitrate = (args["bitrate"] as? Int) ?? 192_000
      let he = (args["he"] as? Bool) ?? false
      convertQueue.async {
        let r = Converter.run(src: src, out: out, bitrate: bitrate, he: he)
        DispatchQueue.main.async { result(r) }
      }
      return
    }
    guard call.method == "analyze",
          let args = call.arguments as? [String: Any],
          let src = args["path"] as? String,
          let out = args["out"] as? String
    else {
      result(FlutterMethodNotImplemented)
      return
    }
    let fps = (args["fps"] as? Int) ?? 25
    queue.async {
      let ok = Analyzer.run(src: src, out: out, fps: fps)
      DispatchQueue.main.async { result(ok) }
    }
  }
}

#if os(macOS)
/// Ikona pro Dock: zaoblene rohy a okraj, aby sedela k ostatnim.
enum DockIcon {
  static func render(_ png: Data) -> NSImage? {
    guard let src = NSImage(data: png) else { return nil }
    let size = NSSize(width: 512, height: 512)
    let img = NSImage(size: size)
    img.lockFocus()
    let rect = NSRect(x: 50, y: 50, width: 412, height: 412)
    NSGraphicsContext.current?.imageInterpolation = .high
    NSBezierPath(roundedRect: rect, xRadius: 92, yRadius: 92).addClip()
    src.draw(in: rect, from: .zero, operation: .sourceOver, fraction: 1)
    img.unlockFocus()
    return img
  }
}
#endif
