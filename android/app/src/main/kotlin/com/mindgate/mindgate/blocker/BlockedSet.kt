package com.mindgate.mindgate.blocker

import android.content.Context
import android.content.SharedPreferences
import androidx.core.content.edit

/**
 * Process-wide source of truth for which packages are currently gated and
 * which have an active grace window (temporary allowance after a user
 * successfully solves a challenge).
 *
 * Persisted to SharedPreferences so the Accessibility service survives
 * process death and user toggles from the Flutter UI survive reboots.
 */
object BlockedSet {
    private const val PREFS = "mindgate.blocker"
    private const val KEY_PACKAGES = "blocked_packages"

    @Volatile
    private var cache: Set<String> = emptySet()

    /**
     * Package -> epoch-millis at which its temporary grace expires.
     * Not persisted: grace windows are session-local by design.
     */
    private val grace = HashMap<String, Long>()

    fun init(context: Context) {
        cache = prefs(context).getStringSet(KEY_PACKAGES, emptySet())
            ?.toSet() ?: emptySet()
    }

    fun all(context: Context): Set<String> {
        if (cache.isEmpty()) init(context)
        return cache
    }

    fun replace(context: Context, packages: Collection<String>) {
        val sanitized = packages.map { it.trim() }.filter { it.isNotEmpty() }.toSet()
        cache = sanitized
        prefs(context).edit { putStringSet(KEY_PACKAGES, sanitized) }
    }

    fun isBlocked(context: Context, pkg: String): Boolean {
        if (pkg.isEmpty()) return false
        return all(context).contains(pkg)
    }

    fun inGrace(pkg: String): Boolean {
        val until = grace[pkg] ?: return false
        return System.currentTimeMillis() < until
    }

    fun grant(pkg: String, seconds: Int) {
        grace[pkg] = System.currentTimeMillis() + (seconds.coerceAtLeast(1) * 1000L)
    }

    fun revokeAll() {
        grace.clear()
    }

    private fun prefs(context: Context): SharedPreferences {
        return context.applicationContext.getSharedPreferences(
            PREFS,
            Context.MODE_PRIVATE
        )
    }
}
