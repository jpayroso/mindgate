package com.mindgate.mindgate

import android.content.Intent
import android.net.Uri
import android.os.Bundle
import com.mindgate.mindgate.blocker.AppBlockerForegroundService
import com.mindgate.mindgate.blocker.BlockerPlugin
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    private var blockerPlugin: BlockerPlugin? = null
    private var pendingDeepLink: Uri? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        blockerPlugin = BlockerPlugin(
            context = applicationContext,
            messenger = flutterEngine.dartExecutor.binaryMessenger,
        )

        // Handle any launch-intent deep link that was waiting for the engine.
        handleIncomingIntent(intent)
        pendingDeepLink?.let { uri ->
            routeToFlutter(flutterEngine, uri)
            pendingDeepLink = null
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Capture any intent that arrived on cold start.
        handleIncomingIntent(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        handleIncomingIntent(intent)
        val engine = flutterEngine ?: return
        pendingDeepLink?.let { uri ->
            routeToFlutter(engine, uri)
            pendingDeepLink = null
        }
    }

    override fun onDestroy() {
        blockerPlugin?.dispose()
        blockerPlugin = null
        super.onDestroy()
    }

    private fun handleIncomingIntent(intent: Intent?) {
        if (intent == null) return
        val pkg = intent.getStringExtra(AppBlockerForegroundService.EXTRA_PACKAGE)
        if (!pkg.isNullOrEmpty()) {
            pendingDeepLink = Uri.parse(
                "mindgate:///challenge?pkg=${Uri.encode(pkg)}"
            )
            // Clear so re-entry doesn't loop forever.
            intent.removeExtra(AppBlockerForegroundService.EXTRA_PACKAGE)
        }
    }

    private fun routeToFlutter(engine: FlutterEngine, uri: Uri) {
        val pkg = uri.getQueryParameter("pkg") ?: return
        val channel = MethodChannel(
            engine.dartExecutor.binaryMessenger,
            DEEP_LINK_CHANNEL,
        )
        channel.invokeMethod("openChallenge", mapOf("package" to pkg))
    }

    companion object {
        private const val DEEP_LINK_CHANNEL = "com.mindgate/deep_link"
    }
}
