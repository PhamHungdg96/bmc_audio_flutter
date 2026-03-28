//
//  Generated file. Do not edit.
//

// clang-format off

#include "generated_plugin_registrant.h"

#include <bmc_audio_flutter/bmc_audio_flutter_plugin.h>

void fl_register_plugins(FlPluginRegistry* registry) {
  g_autoptr(FlPluginRegistrar) bmc_audio_flutter_registrar =
      fl_plugin_registry_get_registrar_for_plugin(registry, "BmcAudioFlutterPlugin");
  bmc_audio_flutter_plugin_register_with_registrar(bmc_audio_flutter_registrar);
}
