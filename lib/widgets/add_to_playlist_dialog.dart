// ignore_for_file: use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:logger/logger.dart';
import 'package:music_player/models/audio_file.dart';
import 'package:music_player/providers/playlist_manager.dart';
import 'package:music_player/widgets/create_playlist_dialog.dart';

void addToPlaylistDialog(BuildContext context, AudioFile song) {
  showDialog(
    context: context,
    builder: (BuildContext context) {
      return AddToPlaylistDialog(song: song);
    },
  );
}

class AddToPlaylistDialog extends StatefulWidget {
  final AudioFile song;

  const AddToPlaylistDialog({
    super.key,
    required this.song,
  });

  @override
  State<AddToPlaylistDialog> createState() => _AddToPlaylistDialogState();
}

class _AddToPlaylistDialogState extends State<AddToPlaylistDialog> {
  bool _isLoading = true;
  List<dynamic> _playlists = [];
  Logger logger = Logger();

  @override
  void initState() {
    super.initState();
    _loadPlaylists();
  }

  Future<void> _loadPlaylists() async {
    try {
      // Ensure PlaylistManager is initialized
      await PlaylistManager.instance.initialize();

      setState(() {
        _playlists = PlaylistManager.instance.playlists;
        _isLoading = false;
      });

      logger.i('Loaded ${_playlists.length} playlists'); // Debug
    } catch (e) {
      logger.i('Error loading playlists: $e'); // Debug
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add to Playlist'),
      content: SizedBox(
        width: double.maxFinite,
        height: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Create new playlist option
            ListTile(
              leading: const Icon(Icons.add, color: Colors.blue),
              title: const Text('Create New Playlist'),
              onTap: () {
                Navigator.pop(context);
                createPlaylistDialog(context, widget.song);
              },
            ),
            const Divider(),
            // Loading or playlist list
            Expanded(
              child: _isLoading
                  ? const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CircularProgressIndicator(),
                          SizedBox(height: 16),
                          Text('Loading playlists...'),
                        ],
                      ),
                    )
                  : _playlists.isEmpty
                      ? const Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.queue_music,
                                size: 48,
                                color: Colors.grey,
                              ),
                              SizedBox(height: 16),
                              Text(
                                'No playlists found',
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Colors.grey,
                                ),
                              ),
                              Text(
                                'Create your first playlist above',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey,
                                ),
                              ),
                            ],
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: _loadPlaylists,
                          child: ListView.builder(
                            itemCount: _playlists.length,
                            itemBuilder: (context, index) {
                              final playlist = _playlists[index];
                              return ListTile(
                                leading: Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: _getPlaylistColor(index)
                                        .withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Icon(
                                    _getPlaylistIcon(playlist.name),
                                    color: _getPlaylistColor(index),
                                    size: 20,
                                  ),
                                ),
                                title: Text(playlist.name),
                                subtitle: Text(
                                  '${playlist.songIds.length} songs',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey[600],
                                  ),
                                ),
                                onTap: () async {
                                  await _addToPlaylist(playlist);
                                },
                              );
                            },
                          ),
                        ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
      ],
    );
  }

  Future<void> _addToPlaylist(dynamic playlist) async {
    Navigator.pop(context);

    final success = await PlaylistManager.instance.addToPlaylist(
      playlist.id.toString(),
      widget.song,
    );

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Added "${widget.song.title}" to ${playlist.name}'),
          backgroundColor: Colors.green,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Song already exists in ${playlist.name}'),
          backgroundColor: Colors.orange,
        ),
      );
    }
  }

  Color _getPlaylistColor(int index) {
    final colors = [
      Colors.blue,
      Colors.purple,
      Colors.green,
      Colors.orange,
      Colors.red,
      Colors.teal,
      Colors.indigo,
      Colors.pink,
    ];
    return colors[index % colors.length];
  }

  IconData _getPlaylistIcon(String name) {
    switch (name.toLowerCase()) {
      case 'favorites':
      case 'favourite':
        return Icons.favorite;
      case 'recently added':
        return Icons.access_time;
      case 'most played':
        return Icons.trending_up;
      default:
        return Icons.queue_music;
    }
  }
}

// Alternative simpler version if you prefer the original approach
void addToPlaylistDialogSimple(BuildContext context, AudioFile song) async {
  // Ensure playlists are loaded before showing dialog
  await PlaylistManager.instance.initialize();

  if (!context.mounted) return;

  showDialog(
    context: context,
    builder: (BuildContext context) {
      final playlists = PlaylistManager.instance.playlists;

      return AlertDialog(
        title: const Text('Add to Playlist'),
        content: SizedBox(
          width: double.maxFinite,
          height: 300,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Create new playlist option
              ListTile(
                leading: const Icon(Icons.add, color: Colors.blue),
                title: const Text('Create New Playlist'),
                onTap: () {
                  Navigator.pop(context);
                  createPlaylistDialog(context, song);
                },
              ),
              const Divider(),
              // Debug info
              if (playlists.isEmpty)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: Text(
                      'No playlists found.\nMake sure PlaylistManager is initialized.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey),
                    ),
                  ),
                )
              else
                // Existing playlists
                Expanded(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: playlists.length,
                    itemBuilder: (context, index) {
                      final playlist = playlists[index];
                      return ListTile(
                        leading: const Icon(Icons.queue_music),
                        title: Text(playlist.name),
                        subtitle: Text('${playlist.songIds.length} songs'),
                        onTap: () async {
                          Navigator.pop(context);

                          final success =
                              await PlaylistManager.instance.addToPlaylist(
                            playlist.id.toString(),
                            song,
                          );

                          if (success) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                    'Added "${song.title}" to ${playlist.name}'),
                                backgroundColor: Colors.green,
                              ),
                            );
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                    'Song already exists in ${playlist.name}'),
                                backgroundColor: Colors.orange,
                              ),
                            );
                          }
                        },
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      );
    },
  );
}
