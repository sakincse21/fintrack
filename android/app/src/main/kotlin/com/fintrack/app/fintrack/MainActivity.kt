package com.fintrack.app.fintrack

import android.content.Intent
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.fintrack.app/widget"
    private var pendingQuickAddType: String? = null
    private var isFlutterReady = false
    private var methodChannel: MethodChannel? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        extractQuickAddType(intent)?.let { type ->
            pendingQuickAddType = type
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        extractQuickAddType(intent)?.let { type ->
            if (isFlutterReady && methodChannel != null) {
                methodChannel?.invokeMethod("onQuickAdd", type)
            } else {
                pendingQuickAddType = type
            }
        }
    }

    private fun extractQuickAddType(intent: Intent?): String? {
        return intent?.getStringExtra("quick_add_type")
            ?: intent?.data?.getQueryParameter("type")
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        methodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).apply {
            setMethodCallHandler { call, result ->
                when (call.method) {
                    "getInitialQuickAddType" -> {
                        isFlutterReady = true
                        val type = pendingQuickAddType
                        pendingQuickAddType = null
                        result.success(type)
                    }
                    else -> result.notImplemented()
                }
            }
        }
    }
}
