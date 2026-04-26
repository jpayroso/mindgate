package com.mindgate.mindgate.blocker

import android.accessibilityservice.AccessibilityService
import android.content.Intent
import android.util.Log
import android.view.accessibility.AccessibilityEvent

/**
 * Observes TYPE_WINDOW_STATE_CHANGED events and, when a blocked app comes
 * to the foreground with no active grace window, notifies the foreground
 * service which in turn shows the overlay + launches the challenge.
 */
class MindGateAccessibilityService : AccessibilityService() {

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        if (event == null) return
        if (event.eventType != AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED) return

        val pkg = event.packageName?.toString() ?: return
        // Filter internal/system UI churn.
        if (pkg.isEmpty()) return
        if (pkg == applicationContext.packageName) return
        if (pkg.startsWith("com.android.systemui")) return
        if (pkg == "android") return

        if (!BlockedSet.isBlocked(applicationContext, pkg)) return
        if (BlockedSet.inGrace(pkg)) return

        dispatchBlocked(pkg)
    }

    override fun onInterrupt() = Unit

    private fun dispatchBlocked(pkg: String) {
        Log.i(TAG, "Blocked app foregrounded: $pkg")
        val intent = Intent(applicationContext, AppBlockerForegroundService::class.java)
            .setAction(AppBlockerForegroundService.ACTION_BLOCKED_FOREGROUND)
            .putExtra(AppBlockerForegroundService.EXTRA_PACKAGE, pkg)
        // startService is enough — the service is already running as a
        // foreground service; this just delivers the new intent.
        applicationContext.startService(intent)
    }

    companion object {
        private const val TAG = "MindGateA11y"
    }
}
