
import 'dart:ffi';
import 'dart:io' show Platform;
import 'dart:typed_data';
import 'package:ffi/ffi.dart';
import 'package:flutter/services.dart';

class BmcAudioFlutter {
  static const MethodChannel _channel = MethodChannel('bmc_audio_flutter');

  static Future<void> useEarpiece() async {
    if (!_supportsAudioRouteSwitching) return;
    try {
      await _channel.invokeMethod('useEarpiece');
    } on MissingPluginException {
      // Plugin method may be unavailable on current platform.
    }
  }

  static Future<void> useSpeaker() async {
    if (!_supportsAudioRouteSwitching) return;
    try {
      await _channel.invokeMethod('useSpeaker');
    } on MissingPluginException {
      // Plugin method may be unavailable on current platform.
    }
  }

  static bool get _supportsAudioRouteSwitching =>
      Platform.isAndroid || Platform.isIOS;
}


// ─── Native typedefs (C signatures) ──────────────────────────────────────────

typedef _StartMixerNative = Int32 Function(Int32 sampleRate);
typedef _CreateStreamNative = Int32 Function();
typedef _PushPcmS16MonoNative = Int32 Function(Int32 streamId, Pointer<Uint8> data, Int32 lengthBytes);
typedef _EndStreamNative = Void Function(Int32 streamId);
typedef _DestroyStreamNative = Void Function(Int32 id);
typedef _StopMixerNative = Void Function();
typedef _GetPlaybackDeviceCountNative = Int32 Function();
typedef _GetPlaybackDeviceNameNative = Int32 Function(
    Int32 index, Pointer<Char> out, Int32 outCap);
typedef _SwitchPlaybackDeviceNative = Int32 Function(Int32 newIndex);
typedef _IsMixerIdleNative = Int32 Function();
typedef _WaitMixerIdleNative = Void Function();

// ─── Dart typedefs (Dart call signatures) ────────────────────────────────────

typedef _StartMixer = int Function(int sampleRate);
typedef _CreateStream = int Function();
typedef _PushPcmS16Mono = int Function(
    int streamId, Pointer<Uint8> data, int lengthBytes);
typedef _EndStream = void Function(int streamId);
typedef _DestroyStream = void Function(int id);
typedef _StopMixer = void Function();
typedef _GetPlaybackDeviceCount = int Function();
typedef _GetPlaybackDeviceName = int Function(
    int index, Pointer<Char> out, int outCap);
typedef _SwitchPlaybackDevice = int Function(int newIndex);
typedef _IsMixerIdle = int Function();
typedef _WaitMixerIdle = void Function();

// ─── BmcAudio – FFI wrapper ───────────────────────────────────────────────────

class BmcAudio {
  static BmcAudio? _instance;
  factory BmcAudio() => _instance ??= BmcAudio._();

  late final DynamicLibrary _lib;

  late final _StartMixer _startMixer;
  late final _CreateStream _createStream;
  late final _PushPcmS16Mono _pushPcmS16Mono;
  late final _EndStream _endStream;
  late final _DestroyStream _destroyStream;
  late final _StopMixer _stopMixer;
  late final _GetPlaybackDeviceCount _getPlaybackDeviceCount;
  late final _GetPlaybackDeviceName _getPlaybackDeviceName;
  late final _SwitchPlaybackDevice _switchPlaybackDevice;
  late final _IsMixerIdle _isMixerIdle;
  late final _WaitMixerIdle _waitMixerIdle;

  BmcAudio._() {
    _lib = _loadLibrary();

    _startMixer =
        _lib.lookupFunction<_StartMixerNative, _StartMixer>('startMixer');
    _createStream =
        _lib.lookupFunction<_CreateStreamNative, _CreateStream>('createStream');
    _pushPcmS16Mono = _lib
        .lookupFunction<_PushPcmS16MonoNative, _PushPcmS16Mono>('pushPcmS16Mono');
    _endStream =
        _lib.lookupFunction<_EndStreamNative, _EndStream>('endStream');
    _destroyStream =
        _lib.lookupFunction<_DestroyStreamNative, _DestroyStream>('destroyStream');
    _stopMixer =
        _lib.lookupFunction<_StopMixerNative, _StopMixer>('stopMixer');
    _getPlaybackDeviceCount =
        _lib.lookupFunction<_GetPlaybackDeviceCountNative, _GetPlaybackDeviceCount>(
            'getPlaybackDeviceCount');
    _getPlaybackDeviceName =
        _lib.lookupFunction<_GetPlaybackDeviceNameNative, _GetPlaybackDeviceName>(
            'getPlaybackDeviceName');
    _switchPlaybackDevice =
        _lib.lookupFunction<_SwitchPlaybackDeviceNative, _SwitchPlaybackDevice>(
            'switchPlaybackDevice');
    _isMixerIdle = _lib.lookupFunction<_IsMixerIdleNative, _IsMixerIdle>(
      'isMixerIdle');
    _waitMixerIdle = _lib.lookupFunction<_WaitMixerIdleNative, _WaitMixerIdle>(
      'waitMixerIdle');
  }

  static DynamicLibrary _loadLibrary() {
    if (Platform.isWindows) return DynamicLibrary.open('bmc_audio.dll');
    if (Platform.isAndroid || Platform.isLinux) {
      return DynamicLibrary.open('libbmc_audio.so');
    }
    if (Platform.isMacOS || Platform.isIOS) {
      return DynamicLibrary.process();
    }
    throw UnsupportedError('Unsupported platform: ${Platform.operatingSystem}');
  }

  // ─── Public API ─────────────────────────────────────────────────────────────

  /// Khởi động mixer với [sampleRate] cho trước. Trả về 0 nếu thành công.
  int startMixer(int sampleRate) => _startMixer(sampleRate);

  /// Tạo stream mới. Trả về streamId (>= 0) hoặc giá trị âm nếu lỗi.
  int createStream() => _createStream();

  /// Đẩy dữ liệu PCM S16 mono vào [streamId]. Trả về số byte đã xử lý.
  int pushPcmS16Mono(int streamId, Uint8List data) {
    final ptr = calloc<Uint8>(data.length);
    try {
      ptr.asTypedList(data.length).setAll(0, data);
      return _pushPcmS16Mono(streamId, ptr, data.length);
    } finally {
      calloc.free(ptr);
    }
  }

  /// Báo hiệu kết thúc stream – không còn dữ liệu mới sẽ được đẩy vào.
  void endStream(int streamId) => _endStream(streamId);

  /// Huỷ stream và giải phóng tài nguyên liên quan.
  void destroyStream(int id) => _destroyStream(id);

  /// Dừng mixer và giải phóng toàn bộ tài nguyên.
  void stopMixer() => _stopMixer();

  /// Trả về số lượng thiết bị phát âm thanh hiện có.
  int getPlaybackDeviceCount() => _getPlaybackDeviceCount();

  /// Trả về tên thiết bị phát tại vị trí [index].
  String getPlaybackDeviceName(int index, {int bufCap = 256}) {
    final buf = calloc<Char>(bufCap);
    try {
      _getPlaybackDeviceName(index, buf, bufCap);
      return buf.cast<Utf8>().toDartString();
    } finally {
      calloc.free(buf);
    }
  }
  /// Chuyển sang thiết bị phát với [newIndex]. Trả về 0 nếu thành công.
  int switchPlaybackDevice(int newIndex) => _switchPlaybackDevice(newIndex);
  int isMixerIdle() => _isMixerIdle();
  void waitMixerIdle() => _waitMixerIdle();

  /// Chờ mixer rảnh mà không block UI thread – chạy waitMixerIdle trên Isolate riêng.
  Future<void> waitMixerIdleAsync() async{
    while (isMixerIdle() == 0) {
        await Future.delayed(const Duration(milliseconds: 20));
      }
  }
}