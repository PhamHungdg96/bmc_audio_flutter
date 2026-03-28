#ifndef FLUTTER_PLUGIN_BMC_AUDIO_FLUTTER_PLUGIN_H_
#define FLUTTER_PLUGIN_BMC_AUDIO_FLUTTER_PLUGIN_H_

#include <flutter/method_channel.h>
#include <flutter/plugin_registrar_windows.h>

#include <memory>

namespace bmc_audio_flutter {

class BmcAudioFlutterPlugin : public flutter::Plugin {
 public:
  static void RegisterWithRegistrar(flutter::PluginRegistrarWindows *registrar);

  BmcAudioFlutterPlugin();

  virtual ~BmcAudioFlutterPlugin();

  // Disallow copy and assign.
  BmcAudioFlutterPlugin(const BmcAudioFlutterPlugin&) = delete;
  BmcAudioFlutterPlugin& operator=(const BmcAudioFlutterPlugin&) = delete;

  // Called when a method is called on this plugin's channel from Dart.
  void HandleMethodCall(
      const flutter::MethodCall<flutter::EncodableValue> &method_call,
      std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result);
};

}  // namespace bmc_audio_flutter

#endif  // FLUTTER_PLUGIN_BMC_AUDIO_FLUTTER_PLUGIN_H_
