package com.mudoo.player

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.media.AudioManager
import android.os.Build
import android.view.KeyEvent
import android.widget.RemoteViews
import java.io.File

// ============================================================
// MUDOO PLAYER — Android Home Screen Widget
// ============================================================
// AppWidgetProvider that shows current track + controls.
// Reads state from SharedPreferences written by home_widget.
// Controls send MediaKey events to the existing MediaSession
// managed by audio_service (UnifiedAudioService).
// ============================================================

class MudooWidgetProvider : AppWidgetProvider() {

    companion object {
        const val ACTION_PLAY_PAUSE = "com.mudoo.player.WIDGET_PLAY_PAUSE"
        const val ACTION_NEXT       = "com.mudoo.player.WIDGET_NEXT"
        const val ACTION_PREV       = "com.mudoo.player.WIDGET_PREV"

        // Keys must match HomeWidgetService constants in Dart
        private const val KEY_TITLE   = "widget_title"
        private const val KEY_ARTIST  = "widget_artist"
        private const val KEY_PLAYING = "widget_is_playing"
        private const val KEY_POS     = "widget_progress"
        private const val KEY_DUR     = "widget_duration"
        private const val KEY_COVER   = "widget_cover_path"

        // SharedPreferences name used by the home_widget Flutter package
        private const val PREFS_NAME  = "HomeWidgetPlugin"

        fun dispatchMediaKey(context: Context, keyCode: Int) {
            val am = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
            am.dispatchMediaKeyEvent(KeyEvent(KeyEvent.ACTION_DOWN, keyCode))
            am.dispatchMediaKeyEvent(KeyEvent(KeyEvent.ACTION_UP,   keyCode))
        }
    }

    // ── AppWidgetProvider callbacks ────────────────────────────

    override fun onUpdate(
        context: Context,
        manager: AppWidgetManager,
        widgetIds: IntArray
    ) {
        for (id in widgetIds) {
            updateSingleWidget(context, manager, id)
        }
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        when (intent.action) {
            ACTION_PLAY_PAUSE -> dispatchMediaKey(context, KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE)
            ACTION_NEXT       -> dispatchMediaKey(context, KeyEvent.KEYCODE_MEDIA_NEXT)
            ACTION_PREV       -> dispatchMediaKey(context, KeyEvent.KEYCODE_MEDIA_PREVIOUS)
        }
    }

    // ── Widget rendering ───────────────────────────────────────

    private fun updateSingleWidget(
        context: Context,
        manager:  AppWidgetManager,
        widgetId: Int
    ) {
        val prefs    = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val title    = prefs.getString(KEY_TITLE,   "") ?: ""
        val artist   = prefs.getString(KEY_ARTIST,  "") ?: ""
        val playing  = prefs.getBoolean(KEY_PLAYING, false)
        val posSec   = prefs.getInt(KEY_POS, 0)
        val durSec   = prefs.getInt(KEY_DUR, 0)
        val cover    = prefs.getString(KEY_COVER, "") ?: ""

        val views = RemoteViews(context.packageName, R.layout.mudoo_player_widget)

        // Reset cover to placeholder and attempt to load bitmap if provided
        views.setImageViewResource(R.id.widget_cover, R.drawable.mudoo_widget_cover_icon)
        val coverBitmap = loadCoverBitmap(cover)
        if (coverBitmap != null) {
            views.setImageViewBitmap(R.id.widget_cover, coverBitmap)
        }

        // Track info
        views.setTextViewText(R.id.widget_title,  if (title.isEmpty())  "Mudoo" else title)
        views.setTextViewText(R.id.widget_artist, artist)

        // Play/pause icon
        views.setImageViewResource(
            R.id.widget_play_pause,
            if (playing) android.R.drawable.ic_media_pause
            else         android.R.drawable.ic_media_play
        )

        // Progress bar (0..100)
        val progress = if (durSec > 0) (posSec * 100 / durSec).coerceIn(0, 100) else 0
        views.setProgressBar(R.id.widget_progress_bar, 100, progress, false)

        // Time label
        views.setTextViewText(
            R.id.widget_time,
            "${formatTime(posSec)} / ${formatTime(durSec)}"
        )

        // Button intents
        views.setOnClickPendingIntent(
            R.id.widget_prev,
            buildIntent(context, ACTION_PREV, 10)
        )
        views.setOnClickPendingIntent(
            R.id.widget_play_pause,
            buildIntent(context, ACTION_PLAY_PAUSE, 11)
        )
        views.setOnClickPendingIntent(
            R.id.widget_next,
            buildIntent(context, ACTION_NEXT, 12)
        )

        // Tap widget → open app
        val launch = context.packageManager.getLaunchIntentForPackage(context.packageName)
        if (launch != null) {
            val flags = pendingIntentFlags()
            views.setOnClickPendingIntent(
                R.id.widget_container,
                PendingIntent.getActivity(context, 0, launch, flags)
            )
        }

        manager.updateAppWidget(widgetId, views)
    }

    // ── Helpers ────────────────────────────────────────────────

    private fun loadCoverBitmap(path: String): Bitmap? {
        if (path.isEmpty()) return null
        val file = File(path)
        if (!file.exists() || !file.canRead()) return null

        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeFile(path, bounds)
        val sampleSize = calculateInSampleSize(bounds, 112, 112)

        val options = BitmapFactory.Options().apply { inSampleSize = sampleSize }
        return try {
            BitmapFactory.decodeFile(path, options)
        } catch (_: Throwable) {
            null
        }
    }

    private fun calculateInSampleSize(options: BitmapFactory.Options, reqWidth: Int, reqHeight: Int): Int {
        val (height: Int, width: Int) = options.outHeight to options.outWidth
        var inSampleSize = 1

        if (height > reqHeight || width > reqWidth) {
            var halfHeight = height / 2
            var halfWidth = width / 2

            while (halfHeight / inSampleSize >= reqHeight && halfWidth / inSampleSize >= reqWidth) {
                inSampleSize *= 2
            }
        }
        return inSampleSize
    }

    private fun buildIntent(context: Context, action: String, reqCode: Int): PendingIntent {
        val intent = Intent(context, MudooWidgetProvider::class.java).apply {
            this.action = action
        }
        return PendingIntent.getBroadcast(context, reqCode, intent, pendingIntentFlags())
    }

    private fun pendingIntentFlags(): Int {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M)
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        else
            PendingIntent.FLAG_UPDATE_CURRENT
    }

    private fun formatTime(seconds: Int): String {
        val m = seconds / 60
        val s = seconds % 60
        return "%d:%02d".format(m, s)
    }
}
