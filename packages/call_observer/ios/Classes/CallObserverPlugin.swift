import CallKit
import Flutter
import UIKit

/// Posila do Dartu zmeny hovoru: "incoming", "outgoing", "connected", "ended".
public class CallObserverPlugin: NSObject, FlutterPlugin, FlutterStreamHandler, CXCallObserverDelegate {
  private static var shared: CallObserverPlugin?
  private let observer = CXCallObserver()
  private var sink: FlutterEventSink?

  public static func register(with registrar: FlutterPluginRegistrar) {
    let instance = CallObserverPlugin()
    shared = instance
    let channel = FlutterEventChannel(name: "nightwave/calls", binaryMessenger: registrar.messenger())
    channel.setStreamHandler(instance)
    instance.observer.setDelegate(instance, queue: DispatchQueue.main)
  }

  public func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
    sink = events
    return nil
  }

  public func onCancel(withArguments arguments: Any?) -> FlutterError? {
    sink = nil
    return nil
  }

  public func callObserver(_ callObserver: CXCallObserver, callChanged call: CXCall) {
    let state: String
    if call.hasEnded {
      state = "ended"
    } else if call.hasConnected {
      state = "connected"
    } else if call.isOutgoing {
      state = "outgoing"
    } else {
      state = "incoming"
    }
    sink?(state)
  }
}
