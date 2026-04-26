package com.mindgate.mindgate.blocker

import android.app.Activity
import android.content.Intent
import android.os.Bundle

/**
 * Transparent activity whose only job is to become the top window so the
 * blocked app loses focus. It immediately hands off to MainActivity and
 * finishes itself, leaving no visual trail.
 */
class ChallengeOverlayActivity : Activity() {

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        overridePendingTransition(0, 0)
        // Nothing to draw — we finish immediately.
        finish()
    }

    override fun onResume() {
        super.onResume()
        finish()
    }

    override fun finish() {
        super.finish()
        overridePendingTransition(0, 0)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        finish()
    }
}
