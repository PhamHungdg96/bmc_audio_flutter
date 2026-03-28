import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import 'bmc_audio_flutter_method_channel.dart';

abstract class BmcAudioFlutterPlatform extends PlatformInterface {
  /// Constructs a BmcAudioFlutterPlatform.
  BmcAudioFlutterPlatform() : super(token: _token);

  static final Object _token = Object();

  static BmcAudioFlutterPlatform _instance = MethodChannelBmcAudioFlutter();

  /// The default instance of [BmcAudioFlutterPlatform] to use.
  ///
  /// Defaults to [MethodChannelBmcAudioFlutter].
  static BmcAudioFlutterPlatform get instance => _instance;

  /// Platform-specific implementations should set this with their own
  /// platform-specific class that extends [BmcAudioFlutterPlatform] when
  /// they register themselves.
  static set instance(BmcAudioFlutterPlatform instance) {
    PlatformInterface.verifyToken(instance, _token);
    _instance = instance;
  }

  Future<String?> getPlatformVersion() {
    throw UnimplementedError('platformVersion() has not been implemented.');
  }
}
