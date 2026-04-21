import Cocoa
import FlutterMacOS

@_silgen_name("startMixer")
private func bmc_startMixer(_ sampleRate: Int32) -> Int32
@_silgen_name("createStream")
private func bmc_createStream() -> Int32
@_silgen_name("pushPcmS16Mono")
private func bmc_pushPcmS16Mono(_ streamId: Int32, _ data: UnsafePointer<UInt8>?, _ lengthBytes: Int32) -> Int32
@_silgen_name("endStream")
private func bmc_endStream(_ streamId: Int32)
@_silgen_name("destroyStream")
private func bmc_destroyStream(_ streamId: Int32)
@_silgen_name("stopMixer")
private func bmc_stopMixer()
@_silgen_name("getPlaybackDeviceCount")
private func bmc_getPlaybackDeviceCount() -> Int32
@_silgen_name("getPlaybackDeviceName")
private func bmc_getPlaybackDeviceName(_ index: Int32, _ out: UnsafeMutablePointer<CChar>?, _ outCap: Int32) -> Int32
@_silgen_name("switchPlaybackDevice")
private func bmc_switchPlaybackDevice(_ newIndex: Int32) -> Int32
@_silgen_name("isMixerIdle")
private func bmc_isMixerIdle() -> Int32
@_silgen_name("waitMixerIdle")
private func bmc_waitMixerIdle()

private func forceLinkBmcAudioSymbols() {
  _ = unsafeBitCast(bmc_startMixer as @convention(c) (Int32) -> Int32, to: UnsafeRawPointer.self)
  _ = unsafeBitCast(bmc_createStream as @convention(c) () -> Int32, to: UnsafeRawPointer.self)
  _ = unsafeBitCast(bmc_pushPcmS16Mono as @convention(c) (Int32, UnsafePointer<UInt8>?, Int32) -> Int32, to: UnsafeRawPointer.self)
  _ = unsafeBitCast(bmc_endStream as @convention(c) (Int32) -> Void, to: UnsafeRawPointer.self)
  _ = unsafeBitCast(bmc_destroyStream as @convention(c) (Int32) -> Void, to: UnsafeRawPointer.self)
  _ = unsafeBitCast(bmc_stopMixer as @convention(c) () -> Void, to: UnsafeRawPointer.self)
  _ = unsafeBitCast(bmc_getPlaybackDeviceCount as @convention(c) () -> Int32, to: UnsafeRawPointer.self)
  _ = unsafeBitCast(bmc_getPlaybackDeviceName as @convention(c) (Int32, UnsafeMutablePointer<CChar>?, Int32) -> Int32, to: UnsafeRawPointer.self)
  _ = unsafeBitCast(bmc_switchPlaybackDevice as @convention(c) (Int32) -> Int32, to: UnsafeRawPointer.self)
  _ = unsafeBitCast(bmc_isMixerIdle as @convention(c) () -> Int32, to: UnsafeRawPointer.self)
  _ = unsafeBitCast(bmc_waitMixerIdle as @convention(c) () -> Void, to: UnsafeRawPointer.self)
}

public class BmcAudioFlutterPlugin: NSObject, FlutterPlugin {
  public static func register(with registrar: FlutterPluginRegistrar) {
    // Keep static-lib symbols alive for runtime FFI lookups.
    forceLinkBmcAudioSymbols()
    let channel = FlutterMethodChannel(name: "bmc_audio_flutter", binaryMessenger: registrar.messenger)
    let instance = BmcAudioFlutterPlugin()
    registrar.addMethodCallDelegate(instance, channel: channel)
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "getPlatformVersion":
      result("macOS " + ProcessInfo.processInfo.operatingSystemVersionString)
    default:
      result(FlutterMethodNotImplemented)
    }
  }
}
