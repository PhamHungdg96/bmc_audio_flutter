package com.example.bmc_audio_flutter

import io.flutter.embedding.engine.plugins.FlutterPlugin
import android.media.AudioManager
import android.media.AudioDeviceInfo
import android.content.Context
import android.os.Build
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.MethodCallHandler
import io.flutter.plugin.common.MethodChannel.Result

/** BmcAudioFlutterPlugin */
class BmcAudioFlutterPlugin: FlutterPlugin, MethodCallHandler {
  /// The MethodChannel that will the communication between Flutter and native Android
  ///
  /// This local reference serves to register the plugin with the Flutter Engine and unregister it
  /// when the Flutter Engine is detached from the Activity
  private lateinit var channel : MethodChannel
  private lateinit var applicationContext: Context

  override fun onAttachedToEngine(flutterPluginBinding: FlutterPlugin.FlutterPluginBinding) {
    applicationContext = flutterPluginBinding.applicationContext
    channel = MethodChannel(flutterPluginBinding.binaryMessenger, "bmc_audio_flutter")
    channel.setMethodCallHandler(this)
  }

  override fun onMethodCall(call: MethodCall, result: Result) {
    if (call.method == "useEarpiece") {
      setAudioRoute(useSpeaker = false)
      result.success(null)
    } else if (call.method == "useSpeaker") {
      setAudioRoute(useSpeaker = true)
      result.success(null)
    } else {
      result.notImplemented()
    }
  }

  private fun setAudioRoute(useSpeaker: Boolean) {
    val audioManager =
      applicationContext.getSystemService(Context.AUDIO_SERVICE) as AudioManager
    audioManager.mode = AudioManager.MODE_IN_COMMUNICATION
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
        // API 31+ (Android 12+): dùng setCommunicationDevice
        val targetType = if (useSpeaker)
            AudioDeviceInfo.TYPE_BUILTIN_SPEAKER
        else
            AudioDeviceInfo.TYPE_BUILTIN_EARPIECE

        val device = audioManager
            .availableCommunicationDevices
            .firstOrNull { it.type == targetType }

        if (device != null) {
            audioManager.setCommunicationDevice(device)
        }
    } else {
        // API < 31: dùng isSpeakerphoneOn (vẫn hoạt động, chỉ deprecated)
        @Suppress("DEPRECATION")
        audioManager.isSpeakerphoneOn = useSpeaker
    }
  }

  override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
    channel.setMethodCallHandler(null)
  }
}
