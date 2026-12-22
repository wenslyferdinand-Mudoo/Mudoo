package com.mudoo.player

import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import com.ryanheise.audioservice.AudioServiceFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// AudioServiceFragmentActivity extends FlutterFragmentActivity and provides the
// shared FlutterEngine ("audio_service_engine") required by the audio_service
// plugin; a plain FlutterFragmentActivity triggers a PlatformException at
// AudioService.init() ("wrong or has not provided the correct FlutterEngine").
class MainActivity : AudioServiceFragmentActivity() {

  private val mainHandler = Handler(Looper.getMainLooper())

  override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)
    MethodChannel(
      flutterEngine.dartExecutor.binaryMessenger,
      "com.mudoo.player/mediastore"
    ).setMethodCallHandler { call, result ->
      when (call.method) {
        "queryAudio" -> {
          Thread {
            try {
              val items = queryAudioFiles()
              mainHandler.post { result.success(items) }
            } catch (e: Exception) {
              mainHandler.post {
                result.error("QUERY_FAILED", e.message, null)
              }
            }
          }.start()
        }
        else -> result.notImplemented()
      }
    }
  }

  // Interroge MediaStore.Audio — index système déjà peuplé par Android,
  // ce qui évite de parser chaque fichier (scan en secondes au lieu de minutes).
  private fun queryAudioFiles(): List<Map<String, Any?>> {
    val items = mutableListOf<Map<String, Any?>>()
    val projection = arrayOf(
      MediaStore.Audio.Media.DATA,
      MediaStore.Audio.Media.TITLE,
      MediaStore.Audio.Media.ARTIST,
      MediaStore.Audio.Media.ALBUM,
      MediaStore.Audio.Media.DURATION,
      MediaStore.Audio.Media.ALBUM_ID,
      MediaStore.Audio.Media.DATE_MODIFIED,
      MediaStore.Audio.Media.SIZE,
      MediaStore.Audio.Media.TRACK,
      MediaStore.Audio.Media.YEAR
    )
    val selection = "${MediaStore.Audio.Media.IS_MUSIC} != 0"
    val sortOrder = "${MediaStore.Audio.Media.TITLE} ASC"

    contentResolver.query(
      MediaStore.Audio.Media.EXTERNAL_CONTENT_URI,
      projection,
      selection,
      null,
      sortOrder
    )?.use { cursor ->
      val cData = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.DATA)
      val cTitle = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.TITLE)
      val cArtist = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.ARTIST)
      val cAlbum = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.ALBUM)
      val cDuration = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.DURATION)
      val cAlbumId = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.ALBUM_ID)
      val cModified = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.DATE_MODIFIED)
      val cSize = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.SIZE)
      val cTrack = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.TRACK)
      val cYear = cursor.getColumnIndexOrThrow(MediaStore.Audio.Media.YEAR)

      while (cursor.moveToNext()) {
        val path = cursor.getString(cData) ?: continue
        if (path.isEmpty()) continue
        items.add(
          mapOf(
            "path" to path,
            "title" to (cursor.getString(cTitle) ?: ""),
            "artist" to (cursor.getString(cArtist) ?: ""),
            "album" to (cursor.getString(cAlbum) ?: ""),
            "durationMs" to cursor.getLong(cDuration),
            "albumId" to cursor.getLong(cAlbumId),
            "dateModified" to cursor.getLong(cModified),
            "fileSize" to cursor.getLong(cSize),
            "trackNumber" to cursor.getInt(cTrack),
            "year" to cursor.getInt(cYear)
          )
        )
      }
    }
    return items
  }
}
