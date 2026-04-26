package com.mindgate.mindgate.blocker

import android.app.ActivityManager
import android.app.AppOpsManager
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Process
import android.provider.Settings
import android.text.TextUtils
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Registers the MethodChannel + EventChannel that the Dart [BlockerChannel]
 * talks to. Wired up by [MainActivity.configureFlutterEngine].
 */
class BlockerPlugin(
    private val context: Context,
    messenger: BinaryMessenger,
) : MethodChannel.MethodCallHandler, EventChannel.StreamHandler {

    private val method = MethodChannel(messenger, METHOD_CHANNEL)
    private val events = EventChannel(messenger, EVENT_CHANNEL)

    init {
        method.setMethodCallHandler(this)
        events.setStreamHandler(this)
        BlockedSet.init(context)
    }

    fun dispose() {
        method.setMethodCallHandler(null)
        events.setStreamHandler(null)
        BlockerEventBridge.detach()
    }

    // ---- EventChannel ----

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        BlockerEventBridge.attach(events)
    }

    override fun onCancel(arguments: Any?) {
        BlockerEventBridge.detach()
    }

    // ---- MethodChannel ----

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            // -- permissions / status --
            "isAccessibilityEnabled" -> result.success(isAccessibilityEnabled())
            "openAccessibilitySettings" -> {
                context.startActivity(
                    Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS)
                        .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                )
                result.success(null)
            }
            "isOverlayGranted" -> result.success(canDrawOverlays())
            "requestOverlayPermission" -> {
                val intent = Intent(
                    Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                    Uri.parse("package:${context.packageName}")
                ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                context.startActivity(intent)
                result.success(null)
            }
            "hasUsageStatsPermission" -> result.success(hasUsageStatsPermission())
            "openUsageStatsSettings" -> {
                context.startActivity(
                    Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS)
                        .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                )
                result.success(null)
            }

            // -- service control --
            "startService" -> {
                AppBlockerForegroundService.start(context)
                result.success(null)
            }
            "stopService" -> {
                AppBlockerForegroundService.stop(context)
                result.success(null)
            }
            "isServiceRunning" -> result.success(isServiceRunning())

            // -- blocked set --
            "setBlockedPackages" -> {
                val raw = call.argument<List<Any?>>("packages") ?: emptyList()
                val pkgs = raw.mapNotNull { it as? String }
                BlockedSet.replace(context, pkgs)
                result.success(null)
            }
            "allowTemporary" -> {
                val pkg = call.argument<String>("package").orEmpty()
                val seconds = call.argument<Int>("seconds") ?: 60
                if (pkg.isNotEmpty()) {
                    AppBlockerForegroundService.grantTemporary(context, pkg, seconds)
                }
                result.success(null)
            }
            "revokeAllTemporary" -> {
                AppBlockerForegroundService.revokeAllTemporary(context)
                result.success(null)
            }

            else -> result.notImplemented()
        }
    }

    // ---- helpers ----

    private fun isAccessibilityEnabled(): Boolean {
        val expected = "${context.packageName}/" +
                MindGateAccessibilityService::class.java.canonicalName
        val enabled = Settings.Secure.getInt(
            context.contentResolver,
            Settings.Secure.ACCESSIBILITY_ENABLED,
            0
        ) == 1
        if (!enabled) return false
        val services = Settings.Secure.getString(
            context.contentResolver,
            Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES
        ) ?: return false
        val splitter = TextUtils.SimpleStringSplitter(':').apply { setString(services) }
        while (splitter.hasNext()) {
            if (splitter.next().equals(expected, ignoreCase = true)) return true
        }
        return false
    }

    private fun canDrawOverlays(): Boolean {
        return Settings.canDrawOverlays(context)
    }

    private fun hasUsageStatsPermission(): Boolean {
        val appOps = context.getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
        val mode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            appOps.unsafeCheckOpNoThrow(
                AppOpsManager.OPSTR_GET_USAGE_STATS,
                Process.myUid(),
                context.packageName
            )
        } else {
            @Suppress("DEPRECATION")
            appOps.checkOpNoThrow(
                AppOpsManager.OPSTR_GET_USAGE_STATS,
                Process.myUid(),
                context.packageName
            )
        }
        return mode == AppOpsManager.MODE_ALLOWED
    }

    @Suppress("DEPRECATION")
    private fun isServiceRunning(): Boolean {
        val am = context.getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager
        // getRunningServices is deprecated/hidden for third-party on O+,
        // but still returns this app's own services. That's all we need.
        val services = am.getRunningServices(Int.MAX_VALUE) ?: return false
        val name = AppBlockerForegroundService::class.java.name
        return services.any { it.service.className == name }
    }

    companion object {
        const val METHOD_CHANNEL = "com.mindgate/blocker"
        const val EVENT_CHANNEL = "com.mindgate/blocker/events"
    }
}
