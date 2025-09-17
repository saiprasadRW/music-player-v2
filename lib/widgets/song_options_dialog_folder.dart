import 'package:flutter/material.dart';
import 'package:music_player/models/album_data.dart';
import 'package:music_player/screens/album_detail_screen.dart';
import 'package:music_player/services/util_functions.dart';
import 'package:music_player/widgets/add_to_playlist_dialog.dart';

void showSongOptionsFolder(BuildContext context, dynamic song,
    dynamic audioReader, dynamic audioWatcher) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true, // Allow the sheet to be scrollable
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (context) => Container(
      padding: const EdgeInsets.all(20),
      // Constrain the height to prevent overflow
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height *
            0.5, // Max 80% of screen height
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header section (non-scrollable)
          Text(
            song.title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            UtilFunctions().getFileName(song.path),
            style: const TextStyle(
              fontSize: 12,
              color: Colors.grey,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),

          // Scrollable options section
          Expanded(
            child: ListView(
              shrinkWrap: true,
              children: [
                ListTile(
                  leading: const Icon(Icons.play_arrow, color: Colors.green),
                  title: const Text('Play'),
                  onTap: () {
                    Navigator.pop(context);
                    audioReader.setSong(song.path);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.playlist_add, color: Colors.blue),
                  title: const Text('Add to Playlist'),
                  onTap: () {
                    Navigator.pop(context);
                    addToPlaylistDialog(context, song);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.album, color: Colors.purple),
                  title: const Text('Go to Album'),
                  onTap: () {
                    Navigator.pop(context);

                    // Find the album that matches this song's album name
                    final AlbumData albumToNavigate =
                        audioWatcher.albums.firstWhere(
                      (album) => album.album == song.album,
                      orElse: () => AlbumData(
                          id: 0,
                          album: '',
                          artist: '',
                          numberOfSongs: 0,
                          year: ''),
                    );

                    if (albumToNavigate.id != 0) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => AlbumDetailScreen(
                            album: albumToNavigate,
                          ),
                        ),
                      );
                    } else {
                      // Show a snackbar if album is not found
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Album "${song.album}" not found'),
                          backgroundColor: Colors.red.shade400,
                        ),
                      );
                    }
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.folder, color: Colors.orange),
                  title: const Text('Show in Folder'),
                  onTap: () {
                    Navigator.pop(context);
                    // Already in folder view
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.share, color: Colors.teal),
                  title: const Text('Share'),
                  onTap: () {
                    UtilFunctions().shareSong(context, song);
                    Navigator.pop(context);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.info, color: Colors.grey),
                  title: const Text('File Info'),
                  onTap: () {
                    Navigator.pop(context);
                    showFileInfo(context, song);
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

void showFileInfo(BuildContext context, dynamic song) {
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('File Information'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Title: ${song.title}'),
          Text('Artist: ${song.artist}'),
          Text('Album: ${song.album}'),
          Text('Duration: ${UtilFunctions().formatDuration(song.duration)}'),
          Text('Size: ${UtilFunctions().formatFileSize(song.size)}'),
          Text('Path: ${song.path}'),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    ),
  );
}
