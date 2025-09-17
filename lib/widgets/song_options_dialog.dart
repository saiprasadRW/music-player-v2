import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/providers/audio_provider.dart';
import 'package:music_player/services/util_functions.dart';
import 'package:music_player/widgets/add_to_playlist_dialog.dart';
import 'package:music_player/widgets/show_song_info_dialog.dart';

void showSongOptions(BuildContext context, WidgetRef ref, dynamic song) {
  final audioReader = ref.read(audioProvider);

  showModalBottomSheet(
    context: context,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (context) => Container(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            song.title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          ListTile(
            leading: const Icon(Icons.play_arrow, color: Colors.green),
            title: const Text('Play'),
            onTap: () {
              Navigator.pop(context);
              audioReader.playSong(song);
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
            leading: const Icon(Icons.share, color: Colors.orange),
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
  );
}
