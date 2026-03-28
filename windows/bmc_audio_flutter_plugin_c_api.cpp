#include "include/bmc_audio_flutter/bmc_audio_flutter_plugin_c_api.h"

#include <flutter/plugin_registrar_windows.h>

#include "bmc_audio_flutter_plugin.h"

void BmcAudioFlutterPluginCApiRegisterWithRegistrar(
    FlutterDesktopPluginRegistrarRef registrar) {
  bmc_audio_flutter::BmcAudioFlutterPlugin::RegisterWithRegistrar(
      flutter::PluginRegistrarManager::GetInstance()
          ->GetRegistrar<flutter::PluginRegistrarWindows>(registrar));
}
