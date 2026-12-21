import Accelerate
import AVFoundation
import Flutter
import UIKit

/// Spocita pro cely soubor hlasitost L/R a spektrum (25 snimku za sekundu)
/// a ulozi to do souboru. Bezi na pozadi, prehravani to neomezuje.
public class AudioAnalyzerPlugin: NSObject, FlutterPlugin {
  private let queue = DispatchQueue(label: "nightwave.analyzer", qos: .utility)
  private let convertQueue = DispatchQueue(label: "nightwave.converter", qos: .utility)

  private var channel: FlutterMethodChannel?

  public static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(name: "nightwave/analyzer", binaryMessenger: registrar.messenger())
    let plugin = AudioAnalyzerPlugin()
    plugin.channel = channel
    registrar.addMethodCallDelegate(plugin, channel: channel)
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
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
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

enum Analyzer {
  static let bands = 16
  static let n = 1024
  static let sampleRate = 22050

  static func run(src: String, out: String, fps: Int) -> Bool {
    let asset = AVURLAsset(url: URL(fileURLWithPath: src))
    guard let track = asset.tracks(withMediaType: .audio).first,
          let reader = try? AVAssetReader(asset: asset)
    else { return false }

    let settings: [String: Any] = [
      AVFormatIDKey: kAudioFormatLinearPCM,
      AVSampleRateKey: sampleRate,
      AVNumberOfChannelsKey: 2,
      AVLinearPCMBitDepthKey: 32,
      AVLinearPCMIsFloatKey: true,
      AVLinearPCMIsBigEndianKey: false,
      AVLinearPCMIsNonInterleaved: false,
    ]
    let output = AVAssetReaderTrackOutput(track: track, outputSettings: settings)
    output.alwaysCopiesSampleData = false
    guard reader.canAdd(output) else { return false }
    reader.add(output)
    guard reader.startReading() else { return false }

    let log2n = vDSP_Length(10)
    guard let fft = vDSP_create_fftsetup(log2n, FFTRadix(kFFTRadix2)) else { return false }
    defer { vDSP_destroy_fftsetup(fft) }

    var window = [Float](repeating: 0, count: n)
    vDSP_hann_window(&window, vDSP_Length(n), Int32(vDSP_HANN_DENORM))

    let edges = bandEdges()
    let hop = sampleRate / max(1, fps)

    var left = [Float]()
    var right = [Float]()
    left.reserveCapacity(1 << 17)
    right.reserveCapacity(1 << 17)
    var start = 0

    var mono = [Float](repeating: 0, count: n)
    var real = [Float](repeating: 0, count: n / 2)
    var imag = [Float](repeating: 0, count: n / 2)
    var mags = [Float](repeating: 0, count: n / 2)

    var data = Data([0x4E, 0x57, 0x56, 0x31, UInt8(fps), UInt8(bands), 0, 0])
    var frame = [UInt8](repeating: 0, count: 2 + bands)

    while reader.status == .reading {
      let more: Bool = autoreleasepool {
        guard let buffer = output.copyNextSampleBuffer() else { return false }
        guard let block = CMSampleBufferGetDataBuffer(buffer) else { return true }
        let length = CMBlockBufferGetDataLength(block)
        let count = length / MemoryLayout<Float>.size
        if count < 2 { return true }
        var samples = [Float](repeating: 0, count: count)
        let status = samples.withUnsafeMutableBytes { raw -> OSStatus in
          CMBlockBufferCopyDataBytes(block, atOffset: 0, dataLength: count * MemoryLayout<Float>.size,
                                     destination: raw.baseAddress!)
        }
        if status != kCMBlockBufferNoErr { return true }
        var i = 0
        while i + 1 < count {
          left.append(samples[i])
          right.append(samples[i + 1])
          i += 2
        }
        return true
      }
      if !more { break }

      // Kolik celych snimku uz se da spocitat.
      while left.count - start >= n {
        // Hlasitost L a R pres jeden krok.
        var rmsL: Float = 0
        var rmsR: Float = 0
        left.withUnsafeBufferPointer { p in
          vDSP_rmsqv(p.baseAddress! + start, 1, &rmsL, vDSP_Length(hop))
        }
        right.withUnsafeBufferPointer { p in
          vDSP_rmsqv(p.baseAddress! + start, 1, &rmsR, vDSP_Length(hop))
        }
        frame[0] = levelByte(rmsL)
        frame[1] = levelByte(rmsR)

        // Spektrum ze smichaneho signalu s Hannovym oknem.
        for k in 0..<n {
          mono[k] = (left[start + k] + right[start + k]) * 0.5 * window[k]
        }
        real.withUnsafeMutableBufferPointer { rp in
          imag.withUnsafeMutableBufferPointer { ip in
            var split = DSPSplitComplex(realp: rp.baseAddress!, imagp: ip.baseAddress!)
            mono.withUnsafeBufferPointer { mp in
              mp.baseAddress!.withMemoryRebound(to: DSPComplex.self, capacity: n / 2) { cp in
                vDSP_ctoz(cp, 2, &split, 1, vDSP_Length(n / 2))
              }
            }
            vDSP_fft_zrip(fft, &split, 1, log2n, FFTDirection(FFT_FORWARD))
            split.imagp[0] = 0 // Nyquist ulozeny v imag[0] nechceme
            vDSP_zvmags(&split, 1, &mags, 1, vDSP_Length(n / 2))
          }
        }
        for b in 0..<bands {
          var peak: Float = 0
          for k in edges[b]..<edges[b + 1] where mags[k] > peak { peak = mags[k] }
          let amp = sqrt(peak) / Float(n / 2)
          frame[2 + b] = bandByte(amp, band: b)
        }
        data.append(contentsOf: frame)
        start += hop
      }
      // Zahodit uz zpracovane vzorky, at pamet neroste.
      if start > (1 << 16) {
        left.removeFirst(start)
        right.removeFirst(start)
        start = 0
      }
    }

    if reader.status == .failed { return false }
    do {
      let url = URL(fileURLWithPath: out)
      let tmp = URL(fileURLWithPath: out + ".tmp")
      try data.write(to: tmp, options: .atomic)
      if FileManager.default.fileExists(atPath: out) { try FileManager.default.removeItem(at: url) }
      try FileManager.default.moveItem(at: tmp, to: url)
      return true
    } catch {
      return false
    }
  }

  /// Hranice pasem (indexy FFT) rozlozene logaritmicky 40 Hz az 11 kHz.
  static func bandEdges() -> [Int] {
    let binHz = Double(sampleRate) / Double(n)
    var edges = [Int]()
    for b in 0...bands {
      let f = 40.0 * pow(11000.0 / 40.0, Double(b) / Double(bands))
      edges.append(Int((f / binHz).rounded()))
    }
    edges[0] = max(1, edges[0])
    for b in 1...bands where edges[b] <= edges[b - 1] { edges[b] = edges[b - 1] + 1 }
    edges[bands] = min(edges[bands], n / 2)
    return edges
  }

  /// RMS na bajt: -48 dB az 0 dB.
  static func levelByte(_ rms: Float) -> UInt8 {
    let db = 20 * log10(max(rms, 1e-7))
    return UInt8(max(0, min(255, (db + 48) / 48 * 255)))
  }

  /// Amplituda pasma na bajt: -66 dB az -6 dB, vyssi pasma mirne zvednuta
  /// (hudba ma ve vyskach prirozene mene energie).
  static func bandByte(_ amp: Float, band: Int) -> UInt8 {
    let db = 20 * log10(max(amp, 1e-7)) + Float(band) * 1.6
    return UInt8(max(0, min(255, (db + 66) / 60 * 255)))
  }
}


/// Prevod libovolneho zvuku (MP3, FLAC, ALAC, WAV...) do AAC v M4A.
/// Vraci "ok", "skip" (soubor uz je stejne usporny) nebo "fail".
enum Converter {
  static func run(src: String, out: String, bitrate: Int, he: Bool) -> String {
    let asset = AVURLAsset(url: URL(fileURLWithPath: src))
    guard let track = asset.tracks(withMediaType: .audio).first else { return "fail" }

    var srcRate: Double = 44100
    var srcChannels = 2
    if let first = track.formatDescriptions.first {
      let fd = first as! CMFormatDescription
      let sub = CMFormatDescriptionGetMediaSubType(fd)
      if let asbd = CMAudioFormatDescriptionGetStreamBasicDescription(fd)?.pointee {
        if asbd.mSampleRate > 0 { srcRate = asbd.mSampleRate }
        if asbd.mChannelsPerFrame > 0 { srcChannels = Int(asbd.mChannelsPerFrame) }
      }
      let isAAC = sub == kAudioFormatMPEG4AAC || sub == kAudioFormatMPEG4AAC_HE || sub == kAudioFormatMPEG4AAC_HE_V2
      if isAAC && track.estimatedDataRate > 0 && Double(track.estimatedDataRate) <= Double(bitrate) * 1.15 {
        return "skip"
      }
    }
    let channels = min(2, max(1, srcChannels))
    let rate: Double = srcRate >= 44100 ? 44100 : max(22050, srcRate)
    // Mono staci polovicni datovy tok.
    let outBitrate = channels == 1 ? max(48_000, bitrate / 2) : bitrate

    // Kdyz by vysledek nebyl znatelne mensi, nema cenu prevadet (rychle preskocit).
    let seconds = CMTimeGetSeconds(asset.duration)
    if seconds.isFinite && seconds > 0,
       let attrs = try? FileManager.default.attributesOfItem(atPath: src),
       let size = attrs[.size] as? NSNumber {
      let estimate = seconds * Double(outBitrate) / 8.0
      if estimate > size.doubleValue * 0.88 { return "skip" }
    }

    guard let reader = try? AVAssetReader(asset: asset) else { return "fail" }
    let readSettings: [String: Any] = [
      AVFormatIDKey: kAudioFormatLinearPCM,
      AVSampleRateKey: rate,
      AVNumberOfChannelsKey: channels,
      AVLinearPCMBitDepthKey: 16,
      AVLinearPCMIsFloatKey: false,
      AVLinearPCMIsBigEndianKey: false,
      AVLinearPCMIsNonInterleaved: false,
    ]
    let output = AVAssetReaderTrackOutput(track: track, outputSettings: readSettings)
    output.alwaysCopiesSampleData = false
    guard reader.canAdd(output) else { return "fail" }
    reader.add(output)

    let outURL = URL(fileURLWithPath: out)
    try? FileManager.default.removeItem(at: outURL)
    guard let writer = try? AVAssetWriter(outputURL: outURL, fileType: .m4a) else { return "fail" }

    var layout = AudioChannelLayout()
    layout.mChannelLayoutTag = channels == 2 ? kAudioChannelLayoutTag_Stereo : kAudioChannelLayoutTag_Mono
    let layoutData = Data(bytes: &layout, count: MemoryLayout<AudioChannelLayout>.size)
    let writeSettings: [String: Any] = [
      AVFormatIDKey: he ? kAudioFormatMPEG4AAC_HE : kAudioFormatMPEG4AAC,
      AVSampleRateKey: rate,
      AVNumberOfChannelsKey: channels,
      AVEncoderBitRateKey: outBitrate,
      AVChannelLayoutKey: layoutData,
    ]
    let input = AVAssetWriterInput(mediaType: .audio, outputSettings: writeSettings)
    input.expectsMediaDataInRealTime = false
    guard writer.canAdd(input) else { return "fail" }
    writer.add(input)
    writer.metadata = metadata(from: asset)

    guard reader.startReading(), writer.startWriting() else {
      reader.cancelReading()
      return "fail"
    }
    writer.startSession(atSourceTime: .zero)

    var failed = false
    while true {
      var stop = false
      autoreleasepool {
        while !input.isReadyForMoreMediaData {
          if writer.status != .writing { stop = true; failed = true; return }
          usleep(2000)
        }
        if let buffer = output.copyNextSampleBuffer() {
          if !input.append(buffer) {
            stop = true
            failed = true
          }
        } else {
          if reader.status == .failed { failed = true }
          stop = true
        }
      }
      if stop { break }
    }
    if failed {
      reader.cancelReading()
      writer.cancelWriting()
      try? FileManager.default.removeItem(at: outURL)
      return "fail"
    }
    input.markAsFinished()
    let done = DispatchSemaphore(value: 0)
    writer.finishWriting { done.signal() }
    done.wait()
    if writer.status != .completed {
      try? FileManager.default.removeItem(at: outURL)
      return "fail"
    }
    return "ok"
  }

  /// Nazev, interpret, album a obrazek z puvodniho souboru do M4A.
  static func metadata(from asset: AVAsset) -> [AVMetadataItem] {
    var items: [AVMetadataItem] = []
    func add(_ id: AVMetadataIdentifier, _ value: (NSCopying & NSObjectProtocol)?, dataType: String? = nil) {
      guard let value = value else { return }
      let m = AVMutableMetadataItem()
      m.identifier = id
      m.value = value
      if let dataType = dataType { m.dataType = dataType }
      items.append(m)
    }
    for item in asset.commonMetadata {
      guard let key = item.commonKey else { continue }
      switch key {
      case .commonKeyTitle:
        add(.iTunesMetadataSongName, item.stringValue as NSString?)
      case .commonKeyArtist:
        add(.iTunesMetadataArtist, item.stringValue as NSString?)
      case .commonKeyAlbumName:
        add(.iTunesMetadataAlbum, item.stringValue as NSString?)
      case .commonKeyArtwork:
        if let data = item.dataValue, !data.isEmpty {
          let png = data.starts(with: [0x89, 0x50, 0x4E, 0x47])
          add(.iTunesMetadataCoverArt, data as NSData,
              dataType: png ? (kCMMetadataBaseDataType_PNG as String) : (kCMMetadataBaseDataType_JPEG as String))
        }
      default:
        break
      }
    }
    return items
  }
}
