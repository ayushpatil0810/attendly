package com.attendly.attendly

import android.content.Intent
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onNewIntent(intent: Intent) {
        if (intent.action == HomeWidgetLaunchIntent.HOME_WIDGET_LAUNCH_ACTION) {
            // A restored task can receive this before the Flutter listener attaches.
            setIntent(intent)
        }
        super.onNewIntent(intent)
    }
}
