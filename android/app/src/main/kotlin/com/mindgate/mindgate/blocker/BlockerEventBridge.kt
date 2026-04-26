package com.mindgate.mindgate.blocker

import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.EventChannel

/**
 * Process-local pump that lets the accessibility service (which has no
 * Flutter engine handle) forward events to the EventChannel hosted by
 * [BlockerPlugin]. Both producer and consumer live in the same app process,
 * so a plain object with a volatile sink is sufficient.
 */
object BlockerEventBridge {

    private val mainHandler = Handler(Looper.getMainLooper())

    @Volatile
    private var sink: EventChannel.EventSink? = null

    /** Called by [BlockerPlugin] when Flutter starts listening. */
    fun attach(newSink: EventChannel.EventSink?) {
        sink = newSink
    }

    fun detach() {
        sink = null
    }

    fun emitBlocked(pkg: String, timestampMillis: Long) {
        val payload = mapOf<String, Any?>(
            "package" to pkg,
            "timestamp" to timestampMillis,
        )
        // EventSink must be called on the platform thread.
        mainHandler.post {
            sink?.success(payload)
        }
    }
}
