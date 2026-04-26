package com.mindgate.mindgate.blocker

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder
import androidx.core.app.NotificationCompat
import com.mindgate.mindgate.MainActivity
import com.mindgate.mindgate.R

/**
 * Long-lived service that keeps the app "armed" — its real job is to be a
 * stable target for the AccessibilityService to post block events to, and
 * to debounce repeated dispatches so we don't spam the overlay when an app
 * rapidly fires TYPE_WINDOW_STATE_CHANGED.
 */
class AppBlockerForegroundService : Service() {

    private var lastDispatchMs: Long = 0L
    private var lastDispatchedPkg: String? = null

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        BlockedSet.init(applicationContext)
        ensureChannel()
        startAsForegroundCompat()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_BLOCKED_FOREGROUND -> {
                val pkg = intent.getStringExtra(EXTRA_PACKAGE).orEmpty()
                if (pkg.isNotEmpty()) {
                    maybeDispatch(pkg)
                }
            }
            ACTION_GRANT_TEMPORARY -> {
                val pkg = intent.getStringExtra(EXTRA_PACKAGE).orEmpty()
                val seconds = intent.getIntExtra(EXTRA_SECONDS, 60)
                if (pkg.isNotEmpty()) BlockedSet.grant(pkg, seconds)
            }
            ACTION_REVOKE_TEMPORARY -> {
                BlockedSet.revokeAll()
            }
        }
        // Sticky so the service restarts if the system kills it.
        return START_STICKY
    }

    private fun maybeDispatch(pkg: String) {
        val now = System.currentTimeMillis()
        if (pkg == lastDispatchedPkg && now - lastDispatchMs < DEBOUNCE_MS) return
        lastDispatchedPkg = pkg
        lastDispatchMs = now

        // 1. Bounce user off the blocked app instantly via transparent overlay.
        val overlay = Intent(this, ChallengeOverlayActivity::class.java)
            .addFlags(
                Intent.FLAG_ACTIVITY_NEW_TASK or
                        Intent.FLAG_ACTIVITY_CLEAR_TASK or
                        Intent.FLAG_ACTIVITY_NO_ANIMATION
            )
            .putExtra(EXTRA_PACKAGE, pkg)
        startActivity(overlay)

        // 2. Launch MainActivity so Flutter can route to /challenge?pkg=.
        val main = Intent(this, MainActivity::class.java)
            .addFlags(
                Intent.FLAG_ACTIVITY_NEW_TASK or
                        Intent.FLAG_ACTIVITY_REORDER_TO_FRONT or
                        Intent.FLAG_ACTIVITY_SINGLE_TOP
            )
            .setAction(ACTION_SHOW_CHALLENGE)
            .putExtra(EXTRA_PACKAGE, pkg)
        startActivity(main)

        // 3. Inform the Dart side over the EventChannel, in case the app is
        // already foregrounded.
        BlockerEventBridge.emitBlocked(pkg, now)
    }

    private fun ensureChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            if (nm.getNotificationChannel(CHANNEL_ID) == null) {
                val channel = NotificationChannel(
                    CHANNEL_ID,
                    getString(R.string.blocker_channel_name),
                    NotificationManager.IMPORTANCE_LOW
                ).apply {
                    description = getString(R.string.blocker_channel_description)
                    setShowBadge(false)
                }
                nm.createNotificationChannel(channel)
            }
        }
    }

    private fun startAsForegroundCompat() {
        val tap = PendingIntent.getActivity(
            this,
            0,
            Intent(this, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        )
        val notification = NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle(getString(R.string.blocker_notification_title))
            .setContentText(getString(R.string.blocker_notification_text))
            .setSmallIcon(android.R.drawable.ic_lock_lock)
            .setOngoing(true)
            .setContentIntent(tap)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setCategory(NotificationCompat.CATEGORY_SERVICE)
            .build()

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            startForeground(
                NOTIFICATION_ID,
                notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE
            )
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }
    }

    companion object {
        const val ACTION_BLOCKED_FOREGROUND = "com.mindgate.blocker.BLOCKED_FOREGROUND"
        const val ACTION_GRANT_TEMPORARY = "com.mindgate.blocker.GRANT_TEMPORARY"
        const val ACTION_REVOKE_TEMPORARY = "com.mindgate.blocker.REVOKE_TEMPORARY"

        /** Intent action carried into MainActivity so Flutter can deep-link. */
        const val ACTION_SHOW_CHALLENGE = "com.mindgate.blocker.SHOW_CHALLENGE"
        const val EXTRA_PACKAGE = "blocked_pkg"
        const val EXTRA_SECONDS = "grace_seconds"

        private const val CHANNEL_ID = "mindgate.blocker.focus"
        private const val NOTIFICATION_ID = 42
        private const val DEBOUNCE_MS = 1200L

        fun start(context: Context) {
            val intent = Intent(context, AppBlockerForegroundService::class.java)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(intent)
            } else {
                context.startService(intent)
            }
        }

        fun stop(context: Context) {
            context.stopService(Intent(context, AppBlockerForegroundService::class.java))
        }

        fun grantTemporary(context: Context, pkg: String, seconds: Int) {
            val i = Intent(context, AppBlockerForegroundService::class.java)
                .setAction(ACTION_GRANT_TEMPORARY)
                .putExtra(EXTRA_PACKAGE, pkg)
                .putExtra(EXTRA_SECONDS, seconds)
            context.startService(i)
        }

        fun revokeAllTemporary(context: Context) {
            val i = Intent(context, AppBlockerForegroundService::class.java)
                .setAction(ACTION_REVOKE_TEMPORARY)
            context.startService(i)
        }
    }
}
