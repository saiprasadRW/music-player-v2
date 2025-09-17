import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/models/album_data.dart';
import 'package:music_player/models/artist_data.dart';
import 'package:music_player/providers/audio_provider.dart';
import 'package:music_player/screens/album_detail_screen.dart';
import 'package:music_player/screens/artist_detail_screen.dart';
import 'package:music_player/services/util_functions.dart';
import 'package:music_player/widgets/add_to_playlist_dialog.dart';
import 'package:music_player/widgets/show_song_info_dialog.dart';

void showSongOptionsGenre(BuildContext context, WidgetRef ref, dynamic song) {
  final audioReader = ref.read(audioProvider);
  final audioWatcher = ref.watch(audioProvider);

  showModalBottomSheet(
    context: context,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    isScrollControlled: true, // allow full height if needed
    builder: (context) => Container(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header section (fixed)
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
            '${song.artist} • ${song.album}',
            style: const TextStyle(
              fontSize: 14,
              color: Colors.grey,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),

          // Options section (scrollable)
          Flexible(
            child: SingleChildScrollView(
              child: Column(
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
                    leading: const Icon(Icons.person, color: Colors.orange),
                    title: const Text('Go to Artist'),
                    onTap: () {
                      Navigator.pop(context);
                      final ArtistData artistToNavigate =
                          audioWatcher.artists.firstWhere(
                        (artist) => artist.artist == song.artist,
                        orElse: () =>
                            ArtistData(id: 0, artist: '', albums: 0, tracks: 0),
                      );
                      if (artistToNavigate.id != 0) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => ArtistDetailScreen(
                              artist: artistToNavigate,
                            ),
                          ),
                        );
                      } else {
                        // Show a snackbar if artist is not found
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Artist "${song.artist}" not found'),
                            backgroundColor: Colors.red.shade400,
                          ),
                        );
                      }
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
                    title: const Text('Song Info'),
                    onTap: () {
                      Navigator.pop(context);
                      showSongInfoDialog(context, song);
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
