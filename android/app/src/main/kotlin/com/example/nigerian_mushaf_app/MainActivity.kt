package com.example.nigerian_mushaf_app

import android.app.ActivityManager
import android.content.Context
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Total RAM, used to choose between the 2048 and 4096 page atlas.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "nigerian_mushaf/device")
            .setMethodCallHandler { call, result ->
                if (call.method == "memory") {
                    val am = getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager
                    val info = ActivityManager.MemoryInfo().also { am.getMemoryInfo(it) }
                    result.success(mapOf("totalBytes" to info.totalMem, "lowRam" to am.isLowRamDevice))
                } else {
                    result.notImplemented()
                }
            }
    }
}
