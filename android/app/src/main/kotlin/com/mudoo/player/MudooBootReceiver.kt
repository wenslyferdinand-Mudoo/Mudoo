package com.mudoo.player

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

class MudooBootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        if (intent?.action != Intent.ACTION_BOOT_COMPLETED) return

        val prefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        prefs.edit()
            .putBoolean("flutter.startup_scan_boot_pending", true)
            .apply()
    }
}
