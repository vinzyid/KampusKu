package com.kelompok4.kampusku

import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Receives text shared from other apps (ACTION_SEND, text/plain), declared by
 * the intent filter in AndroidManifest.xml, and hands it to Flutter.
 */
class MainActivity : FlutterActivity() {
    private var sharedText: String? = null
    private var channel: MethodChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).apply {
            setMethodCallHandler { call, result ->
                if (call.method == "takeSharedText") {
                    result.success(sharedText)
                    sharedText = null
                } else {
                    result.notImplemented()
                }
            }
        }
        readSharedText(intent)
    }

    // The activity is singleTop, so a second share arrives here while the app is open.
    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        if (readSharedText(intent)) channel?.invokeMethod("sharedTextAvailable", null)
    }

    private fun readSharedText(intent: Intent?): Boolean {
        if (intent?.action != Intent.ACTION_SEND || intent.type != "text/plain") return false
        sharedText = intent.getStringExtra(Intent.EXTRA_TEXT)?.trim()?.takeIf { it.isNotEmpty() }
        intent.action = null // read once, not again after rotation
        return sharedText != null
    }

    companion object {
        private const val CHANNEL = "kampusku/intent"
    }
}
