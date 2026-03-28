import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'bmc_audio_flutter_platform_interface.dart';

/// An implementation of [BmcAudioFlutterPlatform] that uses method channels.
class MethodChannelBmcAudioFlutter extends BmcAudioFlutterPlatform {
  /// The method channel used to interact with the native platform.
  @visibleForTesting
  final methodChannel = const MethodChannel('bmc_audio_flutter');

  @override
  Future<String?> getPlatformVersion() async {
    final version = await methodChannel.invokeMethod<String>('getPlatformVersion');
    return version;
  }
}
