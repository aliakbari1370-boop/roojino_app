package com.roojino.app

import android.content.Context
import android.content.Intent
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "roojino/bg").setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "start" -> {
                        val sp = getSharedPreferences("roojino_bg", Context.MODE_PRIVATE)
                        sp.edit().putString("token", call.argument<String>("token") ?: "")
                            .putString("base", call.argument<String>("base") ?: "https://roojino.com").apply()
                        val i = Intent(this, AlertService::class.java)
                        if (Build.VERSION.SDK_INT >= 26) startForegroundService(i) else startService(i)
                        result.success(true)
                    }
                    "stop" -> {
                        getSharedPreferences("roojino_bg", Context.MODE_PRIVATE).edit().remove("token").apply()
                        stopService(Intent(this, AlertService::class.java))
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            } catch (e: Throwable) {
                result.success(false)
            }
        }
    }
}
