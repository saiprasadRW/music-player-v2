package com.example.music_player

import android.Manifest
import android.content.ContentUris
import android.content.pm.PackageManager
import android.database.Cursor
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.net.Uri
import android.provider.MediaStore
import android.util.Base64
import android.util.Log
import android.util.Size
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.FileInputStream
import android.os.Build

class MainActivity: FlutterActivity(){
    private val CHANNEL = "audio_scanner"
    private val PERMISSION_REQUEST_CODE = 123

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "scanAudioFiles" -> {
                        val audioFiles = scanAudioFiles()
                        result.success(audioFiles)
                    }
                    "scanAlbums" -> {
                        val albums = scanAlbums()
                        result.success(albums)
                    }
                    "scanArtists" -> {
                        val artists = scanArtists()
                        result.success(artists)
                    }
                    "scanGenres" -> {
                        val genres = scanGenres()
                        result.success(genres)
                    }
                    "scanFolders" -> {
                        val folders = scanFolders()
                        result.success(folders.toList())
                    }
                    "scanPlaylists" -> {
                        val playlists = scanPlaylists()
                        result.success(playlists)
                    }
                    "getAlbumArt" -> {
                        val albumId = call.argument<Long>("albumId")
                        if (albumId != null) {
                            val albumArt = getAlbumArtBase64(albumId)
                            result.success(albumArt)
                        } else {
                            result.error("INVALID_ARGUMENT", "Album ID is required", null)
                        }
                    }
                    "requestPermissions" -> {
                        val hasPermission = requestPermissions()
                        result.success(hasPermission)
                    }
                    "getAlbumArtBytes" -> {
                        val uriString = call.argument<String>("uri")
                        val bytes = getImageDataFromContentUri(uriString!!)
                        if (bytes != null) {
                            result.success(bytes)
                        } else {
                            result.error("UNAVAILABLE", "Album art not available", null)
                        }
                    }
                    else -> result.notImplemented()
                }
            } catch (e: Exception) {
                Log.e("MethodChannel", "Error in method ${call.method}: ${e.message}")
                result.error("SCAN_ERROR", "Failed to execute ${call.method}: ${e.message}", null)
            }
        }
    }

    private fun requestPermissions(): Boolean {
        return if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.TIRAMISU) {
            ContextCompat.checkSelfPermission(this, Manifest.permission.READ_MEDIA_AUDIO) == PackageManager.PERMISSION_GRANTED
        } else {
            ContextCompat.checkSelfPermission(this, Manifest.permission.READ_EXTERNAL_STORAGE) == PackageManager.PERMISSION_GRANTED
        }
    }

    private fun scanAudioFiles(): List<Map<String, Any>> {
        val audioFiles = mutableListOf<Map<String, Any>>()
        
        return try {
            val projection = arrayOf(
                MediaStore.Audio.Media._ID,
                MediaStore.Audio.Media.TITLE,
                MediaStore.Audio.Media.ARTIST,
                MediaStore.Audio.Media.ALBUM,
                MediaStore.Audio.Media.ALBUM_ID,
                MediaStore.Audio.Media.DATA,
                MediaStore.Audio.Media.DURATION,
                MediaStore.Audio.Media.SIZE,
                MediaStore.Audio.Media.DISPLAY_NAME,
                MediaStore.Audio.Media.DATE_ADDED,
                MediaStore.Audio.Media.GENRE
            )

            val cursor: Cursor? = contentResolver.query(
                MediaStore.Audio.Media.EXTERNAL_CONTENT_URI,
                projection,
                "${MediaStore.Audio.Media.IS_MUSIC} = 1",
                null,
                MediaStore.Audio.Media.TITLE + " ASC"
            )

            cursor?.use {
                val idColumn = it.getColumnIndexOrThrow(MediaStore.Audio.Media._ID)
                val titleColumn = it.getColumnIndexOrThrow(MediaStore.Audio.Media.TITLE)
                val artistColumn = it.getColumnIndexOrThrow(MediaStore.Audio.Media.ARTIST)
                val albumColumn = it.getColumnIndexOrThrow(MediaStore.Audio.Media.ALBUM)
                val albumIdColumn = it.getColumnIndexOrThrow(MediaStore.Audio.Media.ALBUM_ID)
                val pathColumn = it.getColumnIndexOrThrow(MediaStore.Audio.Media.DATA)
                val durationColumn = it.getColumnIndexOrThrow(MediaStore.Audio.Media.DURATION)
                val sizeColumn = it.getColumnIndexOrThrow(MediaStore.Audio.Media.SIZE)
                val displayNameColumn = it.getColumnIndexOrThrow(MediaStore.Audio.Media.DISPLAY_NAME)
                val dateAddedColumn = it.getColumnIndexOrThrow(MediaStore.Audio.Media.DATE_ADDED)
                val genreColumn = it.getColumnIndexOrThrow(MediaStore.Audio.Media.GENRE)

                while (it.moveToNext()) {
                    try {
                        val id = it.getLong(idColumn)
                        val title = it.getString(titleColumn) ?: "Unknown"
                        val artist = it.getString(artistColumn) ?: "Unknown Artist"
                        val album = it.getString(albumColumn) ?: "Unknown Album"
                        val albumId = it.getLong(albumIdColumn)
                        val path = it.getString(pathColumn) ?: ""
                        val duration = it.getInt(durationColumn)
                        val size = it.getInt(sizeColumn)
                        val displayName = it.getString(displayNameColumn) ?: ""
                        val dateAdded = it.getInt(dateAddedColumn)
                        val genre = it.getString(genreColumn) ?: "Unknown Genre"

                        // Get album art URI (faster approach)
                        val albumArtUri = getAlbumArtUri(albumId)

                        val audioFile = mapOf(
                            "id" to id,
                            "title" to title,
                            "artist" to artist,
                            "album" to album,
                            "albumId" to albumId,
                            "path" to path,
                            "duration" to duration,
                            "size" to size,
                            "displayName" to displayName,
                            "dateAdded" to dateAdded,
                            "genre" to genre,
                            "albumArtUri" to albumArtUri
                        )
                        audioFiles.add(audioFile)
                        
                    } catch (e: Exception) {
                        Log.d("AudioScan", "Skipped audio file due to error: ${e.message}")
                        continue
                    }
                }
            }

            audioFiles
            
        } catch (e: Exception) {
            Log.e("AudioScan", "Error scanning audio files: ${e.message}")
            audioFiles
        }
    }

    private fun scanAlbums(): List<Map<String, Any>> {
        val albums = mutableListOf<Map<String, Any>>()

        return try {
            val projection = arrayOf(
                MediaStore.Audio.Albums._ID,
                MediaStore.Audio.Albums.ALBUM,
                MediaStore.Audio.Albums.ARTIST,
                MediaStore.Audio.Albums.NUMBER_OF_SONGS,
                MediaStore.Audio.Albums.FIRST_YEAR
            )

            val cursor = contentResolver.query(
                MediaStore.Audio.Albums.EXTERNAL_CONTENT_URI,
                projection,
                null,
                null,
                MediaStore.Audio.Albums.ALBUM + " ASC"
            )

            cursor?.use {
                val idColumn = it.getColumnIndexOrThrow(MediaStore.Audio.Albums._ID)
                val albumColumn = it.getColumnIndexOrThrow(MediaStore.Audio.Albums.ALBUM)
                val artistColumn = it.getColumnIndexOrThrow(MediaStore.Audio.Albums.ARTIST)
                val songCountColumn = it.getColumnIndexOrThrow(MediaStore.Audio.Albums.NUMBER_OF_SONGS)
                val yearColumn = it.getColumnIndexOrThrow(MediaStore.Audio.Albums.FIRST_YEAR)

                while (it.moveToNext()) {
                    try {
                        val albumId = it.getLong(idColumn)
                        
                        // Get album art URI (faster approach for list views)
                        val albumArtUri = getAlbumArtUri(albumId)
                        
                        val album = HashMap<String, Any>().apply {
                            put("id", albumId)
                            put("album", it.getString(albumColumn) ?: "Unknown")
                            put("artist", it.getString(artistColumn) ?: "Unknown Artist")
                            put("numberOfSongs", it.getInt(songCountColumn))
                            put("year", it.getInt(yearColumn))
                            put("albumArtUri", albumArtUri)
                        }
                        
                        albums.add(album)
                        
                    } catch (e: Exception) {
                        Log.d("AlbumScan", "Skipped album due to error: ${e.message}")
                        continue
                    }
                }
            }

            albums
            
        } catch (e: Exception) {
            Log.e("AlbumScan", "Error scanning albums: ${e.message}")
            albums
        }
    }

    private fun scanArtists(): List<Map<String, Any>> {
        val artists = mutableListOf<Map<String, Any>>()

        val projection = arrayOf(
            MediaStore.Audio.Artists._ID,
            MediaStore.Audio.Artists.ARTIST,
            MediaStore.Audio.Artists.NUMBER_OF_ALBUMS,
            MediaStore.Audio.Artists.NUMBER_OF_TRACKS
        )

        val cursor = contentResolver.query(
            MediaStore.Audio.Artists.EXTERNAL_CONTENT_URI,
            projection,
            null,
            null,
            MediaStore.Audio.Artists.ARTIST + " ASC"
        )

        cursor?.use {
            val idColumn = it.getColumnIndexOrThrow(MediaStore.Audio.Artists._ID)
            val artistColumn = it.getColumnIndexOrThrow(MediaStore.Audio.Artists.ARTIST)
            val albumCountColumn = it.getColumnIndexOrThrow(MediaStore.Audio.Artists.NUMBER_OF_ALBUMS)
            val trackCountColumn = it.getColumnIndexOrThrow(MediaStore.Audio.Artists.NUMBER_OF_TRACKS)

            while (it.moveToNext()) {
                val artist = HashMap<String, Any>().apply {
                    put("id", it.getLong(idColumn))
                    put("artist", it.getString(artistColumn) ?: "Unknown Artist")
                    put("albums", it.getInt(albumCountColumn))
                    put("tracks", it.getInt(trackCountColumn))
                }
                artists.add(artist)
            }
        }

        return artists
    }

    private fun scanGenres(): List<Map<String, Any>> {
        val genres = mutableListOf<Map<String, Any>>()

        val uri = MediaStore.Audio.Genres.EXTERNAL_CONTENT_URI
        val projection = arrayOf(
            MediaStore.Audio.Genres._ID,
            MediaStore.Audio.Genres.NAME
        )

        val cursor = contentResolver.query(uri, projection, null, null, null)

        cursor?.use {
            val idColumn = it.getColumnIndexOrThrow(MediaStore.Audio.Genres._ID)
            val nameColumn = it.getColumnIndexOrThrow(MediaStore.Audio.Genres.NAME)

            while (it.moveToNext()) {
                val genre = HashMap<String, Any>().apply {
                    put("id", it.getLong(idColumn))
                    put("name", it.getString(nameColumn) ?: "Unknown Genre")
                }
                genres.add(genre)
            }
        }

        return genres
    }

    private fun scanFolders(): Set<String> {
        val folders = mutableSetOf<String>()

        val projection = arrayOf(MediaStore.Audio.Media.DATA)
        val cursor = contentResolver.query(
            MediaStore.Audio.Media.EXTERNAL_CONTENT_URI,
            projection,
            "${MediaStore.Audio.Media.IS_MUSIC} = 1",
            null,
            null
        )

        cursor?.use {
            val pathColumn = it.getColumnIndexOrThrow(MediaStore.Audio.Media.DATA)

            while (it.moveToNext()) {
                val path = it.getString(pathColumn)
                val folder = path.substringBeforeLast("/")
                folders.add(folder)
            }
        }

        return folders
    }

    private fun scanPlaylists(): List<Map<String, Any>> {
        val playlists = mutableListOf<Map<String, Any>>()

        val projection = arrayOf(
            MediaStore.Audio.Playlists._ID,
            MediaStore.Audio.Playlists.NAME
        )

        val cursor = contentResolver.query(
            MediaStore.Audio.Playlists.EXTERNAL_CONTENT_URI,
            projection,
            null,
            null,
            MediaStore.Audio.Playlists.NAME + " ASC"
        )

        cursor?.use {
            val idColumn = it.getColumnIndexOrThrow(MediaStore.Audio.Playlists._ID)
            val nameColumn = it.getColumnIndexOrThrow(MediaStore.Audio.Playlists.NAME)

            while (it.moveToNext()) {
                val playlist = HashMap<String, Any>().apply {
                    put("id", it.getLong(idColumn))
                    put("name", it.getString(nameColumn) ?: "Unnamed Playlist")
                }
                playlists.add(playlist)
            }
        }

        return playlists
    }

    /**
     * Get album art URI - fast method for displaying images
     * Returns a content URI that can be used directly with image loading libraries
     */
    private fun getAlbumArtUri(albumId: Long): String {
        return try {
            val uri = ContentUris.withAppendedId(MediaStore.Audio.Albums.EXTERNAL_CONTENT_URI, albumId)
            uri.toString()
        } catch (e: Exception) {
            Log.d("AlbumArt", "Failed to get album art URI: ${e.message}")
            ""
        }
    }

    /**
     * Get album art as Base64 string - use this when you need the actual image data
     * This method is slower and should be called on demand, not during scanning
     */
    private fun getAlbumArtBase64(albumId: Long): String? {
        return try {
            val uri = ContentUris.withAppendedId(MediaStore.Audio.Albums.EXTERNAL_CONTENT_URI, albumId)
            
            // Try multiple methods based on API level
            val bitmap = when {
                android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.Q -> {
                    // Modern approach using loadThumbnail
                    try {
                        val size = Size(512, 512)
                        contentResolver.loadThumbnail(uri, size, null)
                    } catch (e: Exception) {
                        Log.d("AlbumArt", "loadThumbnail failed, trying fallback: ${e.message}")
                        getBitmapFromUri(uri)
                    }
                }
                else -> {
                    // Fallback for older Android versions
                    getBitmapFromUri(uri)
                }
            }

            bitmap?.let { bmp ->
                val outputStream = ByteArrayOutputStream()
                bmp.compress(Bitmap.CompressFormat.JPEG, 85, outputStream)
                val byteArray = outputStream.toByteArray()
                Base64.encodeToString(byteArray, Base64.DEFAULT)
            }
            
        } catch (e: Exception) {
            Log.e("AlbumArt", "Failed to get album art as Base64: ${e.message}")
            null
        }
    }

    /**
     * Fallback method to get bitmap from URI
     */
    private fun getBitmapFromUri(uri: Uri): Bitmap? {
        return try {
            contentResolver.openInputStream(uri)?.use { inputStream ->
                BitmapFactory.decodeStream(inputStream)
            }
        } catch (e: Exception) {
            Log.d("AlbumArt", "Failed to decode bitmap from URI: ${e.message}")
            // Try alternative method using deprecated ALBUM_ART column
            getAlbumArtFromPath(uri)
        }
    }

    /**
     * Last resort method using the deprecated ALBUM_ART column
     */
    private fun getAlbumArtFromPath(albumUri: Uri): Bitmap? {
        return try {
            val albumId = ContentUris.parseId(albumUri)
            val projection = arrayOf(MediaStore.Audio.Albums.ALBUM_ART)
            val selection = "${MediaStore.Audio.Albums._ID} = ?"
            val selectionArgs = arrayOf(albumId.toString())

            contentResolver.query(
                MediaStore.Audio.Albums.EXTERNAL_CONTENT_URI,
                projection,
                selection,
                selectionArgs,
                null
            )?.use { cursor ->
                if (cursor.moveToFirst()) {
                    val albumArtPath = cursor.getString(0)
                    if (!albumArtPath.isNullOrEmpty()) {
                        val file = File(albumArtPath)
                        if (file.exists() && file.length() > 0) {
                            FileInputStream(file).use { fis ->
                                BitmapFactory.decodeStream(fis)
                            }
                        } else null
                    } else null
                } else null
            }
        } catch (e: Exception) {
            Log.d("AlbumArt", "Failed to get album art from path: ${e.message}")
            null
        }
    }

    private fun getImageDataFromContentUri(uriString: String): ByteArray? {
        return try {
            val uri = Uri.parse(uriString)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                val size = Size(512, 512)
                val bitmap = contentResolver.loadThumbnail(uri, size, null)
                val outputStream = ByteArrayOutputStream()
                bitmap.compress(Bitmap.CompressFormat.JPEG, 90, outputStream)
                outputStream.toByteArray()
            } else {
                contentResolver.openInputStream(uri)?.use { it.readBytes() }
            }
        } catch (e: Exception) {
            Log.d("ContentURI", "Failed to read image data: ${e.message}")
            null
        }
    }

}