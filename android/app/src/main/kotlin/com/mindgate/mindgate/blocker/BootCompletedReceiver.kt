package com.mindgate.mindgate.blocker

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log

/**
 * Re-arms the blocker foreground service after the device boots or the
 * app is updated. The accessibility service survives reboots automatically
 * (it's tied to the system-wide accessibility subsystem), but the
 * foreground service + in-memory grace window state are volatile. Without
 * this receiver, the first blocked-app launch after a reboot would
 * silently succeed until the user opened MindGate manually.
 */
class BootCompletedReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action ?: return
        if (action != Intent.ACTION_BOOT_COMPLETED &&
            action != Intent.ACTION_MY_PACKAGE_REPLACED &&
            action != "android.intent.action.QUICKBOOT_POWERON"
        ) {
            return
        }

        BlockedSet.init(context.applicationContext)
        // Only re-arm if the user has actually configured at least one
        // blocked app. Otherwise there is nothing to guard against yet.
        if (BlockedSet.all(context.applicationContext).isEmpty()) return

        try {
            AppBlockerForegroundService.start(context.applicationContext)
            Log.i(TAG, "Blocker service re-armed after $action")
        } catch (t: Throwable) {
            Log.w(TAG, "Failed to re-arm blocker service: ${t.message}")
        }
    }

    companion object {
        private const val TAG = "MindGateBoot"
    }
}
