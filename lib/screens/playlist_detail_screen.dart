// ignore_for_file: use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:logger/logger.dart';
import 'package:music_player/models/playlist_model.dart';
import 'package:music_player/providers/audio_provider.dart';
import 'package:music_player/providers/playlist_manager.dart';
import 'package:music_player/services/util_functions.dart';
import 'package:music_player/widgets/album_art_widgets.dart';
import 'package:music_player/widgets/audio_player.dart';
import 'package:music_player/widgets/playlist_dialogs.dart';
import 'package:music_player/widgets/show_song_info_dialog.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class PlaylistDetailScreen extends StatefulWidget {
  final PlayListModel playlist;

  const PlaylistDetailScreen({super.key, required this.playlist});

  @override
  State<PlaylistDetailScreen> createState() => _PlaylistDetailScreenState();
}

class _PlaylistDetailScreenState extends State<PlaylistDetailScreen> {
  late PlayListModel _playlist;
  Logger logger = Logger();

  @override
  void initState() {
    super.initState();
    _playlist = widget.playlist;
  }

  void refreshPlaylist() {
    final updatedPlaylist =
        PlaylistManager.instance.getPlaylistById(_playlist.id.toString());
    if (updatedPlaylist != null) {
      setState(() {
        _playlist = updatedPlaylist;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final audioFiles =
        PlaylistManager.instance.getPlaylistAudioFiles(_playlist.id.toString());
    final stats =
        PlaylistManager.instance.getPlaylistStats(_playlist.id.toString());

    return Scaffold(
      appBar: AppBar(
        title: Text(_playlist.name),
        actions: [
          IconButton(
              icon: const Icon(Icons.edit),
              onPressed: () async {
                final edited = await showEditPlaylistDialog(
                  context,
                  _playlist,
                  onPlaylistUpdated:
                      refreshPlaylist, // Use the refreshPlaylist method
                );

                // Also refresh after the dialog closes, in case the callback wasn't enough
                if (edited == true) {
                  refreshPlaylist();
                }
              }),
          IconButton(
            icon: const Icon(Icons.delete),
            onPressed: () async {
              final deleted = await showDeleteConfirmation(context, _playlist);
              if (deleted == true) {
                // If playlist was deleted, pop back to previous screen
                if (mounted) {
                  Navigator.pop(context);
                }
              }
            },
          ),
        ],
      ),
      body: Consumer(
        builder: (context, ref, _) {
          final audioReader = ref.read(audioProvider);
          final audioWatcher = ref.watch(audioProvider);

          return Column(
            children: [
              // Playlist header
              Container(
                padding: const EdgeInsets.all(16),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            audioFiles.isNotEmpty &&
                                    audioFiles.last.albumArt != null &&
                                    audioFiles.last.albumArt!.isNotEmpty
                                ? buildAlbumArtSmall(audioFiles.last.albumArt!)
                                : Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: Colors.purple.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(
                                      Icons.queue_music,
                                      color: Colors.purple[700],
                                      size: 32,
                                    ),
                                  ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _playlist.name,
                                    style: const TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${stats['count']} songs • ${UtilFunctions().formatDuration(stats['totalDuration'])}',
                                    style: TextStyle(
                                      color: Colors.grey[600],
                                      fontSize: 14,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        if (_playlist.description.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Text(
                            _playlist.description,
                            style: TextStyle(
                              color: Colors.grey[700],
                              fontSize: 14,
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            if (audioFiles.isNotEmpty)
                              ElevatedButton.icon(
                                onPressed: () {
                                  // Play all songs in playlist
                                  audioReader.setSong(audioFiles.first.path);
                                },
                                icon: const Icon(Icons.play_arrow),
                                label: const Text('Play All'),
                              ),
                            const SizedBox(width: 8),
                            OutlinedButton.icon(
                              onPressed: audioFiles.isNotEmpty
                                  ? () {
                                      // Shuffle play
                                      var shuffled = [...audioFiles]..shuffle();
                                      // Ensure the first song is not the same as the previous one
                                      if (audioWatcher.currentSong ==
                                              shuffled.first.path &&
                                          shuffled.length > 1) {
                                        int swapIndex;
                                        if (shuffled.length == 2) {
                                          swapIndex =
                                              1; // only one other option
                                        } else {
                                          swapIndex = 1 +
                                              (DateTime.now()
                                                      .millisecondsSinceEpoch %
                                                  (shuffled.length - 1));
                                        }

                                        var temp = shuffled[0];
                                        shuffled[0] = shuffled[swapIndex];
                                        shuffled[swapIndex] = temp;
                                      }

                                      logger.i(
                                          "Shuffled album songs: ${shuffled.first.title}");
                                      audioReader.setSong(shuffled.first.path);
                                    }
                                  : null,
                              icon: const Icon(Icons.shuffle),
                              label: const Text('Shuffle'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Songs list
              Expanded(
                child: audioFiles.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.music_note,
                              size: 64,
                              color: Colors.grey[400],
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'No songs in this playlist',
                              style: TextStyle(
                                fontSize: 18,
                                color: Colors.grey[600],
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Add some songs to get started!',
                              style: TextStyle(
                                color: Colors.grey[500],
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        itemCount: audioFiles.length,
                        itemBuilder: (context, index) {
                          final audioFile = audioFiles[index];
                          return Card(
                            margin: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 4),
                            child: ListTile(
                              leading: audioFile.albumArt != null &&
                                      audioFile.albumArt!.isNotEmpty
                                  ? Container(
                                      decoration: BoxDecoration(
                                        color: audioFile.path ==
                                                audioWatcher.currentSong
                                            ? Colors.pink.withOpacity(0.2)
                                            : Colors.transparent,
                                        border: audioFile.path ==
                                                audioWatcher.currentSong
                                            ? Border.all(
                                                color: Colors.pink, width: 2)
                                            : null,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: buildAlbumArtSmall(
                                          audioFile.albumArt!),
                                    )
                                  : Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: Colors.blue.withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Icon(
                                        Icons.music_note,
                                        color: Colors.blue,
                                        size: 20,
                                      ),
                                    ),
                              title: Text(
                                audioFile.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              subtitle: Text(
                                '${audioFile.artist} • ${UtilFunctions().formatDuration(audioFile.duration)}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              trailing: PopupMenuButton(
                                itemBuilder: (context) => [
                                  const PopupMenuItem(
                                    value: 'play',
                                    child: Row(
                                      children: [
                                        Icon(Icons.play_arrow, size: 20),
                                        SizedBox(width: 8),
                                        Text('Play'),
                                      ],
                                    ),
                                  ),
                                  const PopupMenuItem(
                                    value: 'remove',
                                    child: Row(
                                      children: [
                                        Icon(Icons.remove,
                                            size: 20, color: Colors.red),
                                        SizedBox(width: 8),
                                        Text('Remove from Playlist',
                                            style:
                                                TextStyle(color: Colors.red)),
                                      ],
                                    ),
                                  ),
                                  const PopupMenuItem(
                                    value: 'info',
                                    child: Row(
                                      children: [
                                        Icon(Icons.info, size: 20),
                                        SizedBox(width: 8),
                                        Text('Song Info'),
                                      ],
                                    ),
                                  ),
                                ],
                                onSelected: (value) async {
                                  switch (value) {
                                    case 'play':
                                      audioReader.setSong(audioFile.path);
                                      break;
                                    case 'remove':
                                      final removed = await removeFromPlaylist(
                                          context, _playlist, audioFile);
                                      if (removed == true) {
                                        refreshPlaylist();
                                      }
                                      break;
                                    case 'info':
                                      showSongInfoDialog(context, audioFile);
                                      break;
                                  }
                                },
                              ),
                              onTap: () {
                                // Play this song
                                audioReader.setSong(audioFile.path);
                              },
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
      bottomNavigationBar: const MusicPlayer(),
    );
  }
}
