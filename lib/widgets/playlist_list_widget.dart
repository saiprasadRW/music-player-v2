// ignore_for_file: use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:logger/logger.dart';
import 'package:music_player/models/playlist_model.dart';
import 'package:music_player/providers/playlist_manager.dart';
import 'package:music_player/screens/playlist_detail_screen.dart';
import 'package:music_player/widgets/album_art_widgets.dart';
import 'package:music_player/widgets/playlist_dialogs.dart';

class PlaylistListWidget extends StatefulWidget {
  const PlaylistListWidget({super.key});

  @override
  State<PlaylistListWidget> createState() => _PlaylistListWidgetState();
}

class _PlaylistListWidgetState extends State<PlaylistListWidget> {
  Logger logger = Logger();
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  bool _hasFocus = false;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _initializePlaylistManager();
    _focusNode.addListener(_onFocusChange);
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChange);
    _focusNode.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onFocusChange() {
    setState(() {
      _hasFocus = _focusNode.hasFocus;
    });
  }

  Future<void> _initializePlaylistManager() async {
    await PlaylistManager.instance.initialize();
    setState(() {});
  }

  List<PlayListModel> _filterPlaylists(
      List<PlayListModel> playlists, String query) {
    if (query.isEmpty) return playlists;

    final lowercaseQuery = query.toLowerCase();
    return playlists.where((playlist) {
      return playlist.name.toLowerCase().contains(lowercaseQuery);
    }).toList();
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() {
      _searchQuery = '';
    });
    _focusNode.unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final playlists = PlaylistManager.instance.playlists;
    final filteredPlaylists = _filterPlaylists(playlists, _searchQuery);

    return Scaffold(
      body: Column(
        children: [
          // Search bar
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: TextField(
              controller: _searchController,
              focusNode: _focusNode,
              onChanged: (value) {
                setState(() {
                  _searchQuery = value;
                });
              },
              decoration: InputDecoration(
                hintText: 'Search playlists',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _hasFocus
                    ? IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: _clearSearch,
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8.0),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16.0,
                  vertical: 8.0,
                ),
              ),
            ),
          ),

          // Results count (when searching)
          if (_searchQuery.isNotEmpty)
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
              alignment: Alignment.centerLeft,
              child: Text(
                '${filteredPlaylists.length} playlist${filteredPlaylists.length != 1 ? 's' : ''} found',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),

          // Playlist content
          Expanded(
            child: playlists.isEmpty
                ? _buildEmptyState()
                : filteredPlaylists.isEmpty && _searchQuery.isNotEmpty
                    ? _buildNoSearchResults()
                    : GridView.builder(
                        padding: const EdgeInsets.all(16),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12.0,
                          mainAxisSpacing: 12.0,
                          childAspectRatio: 0.85,
                        ),
                        itemCount: filteredPlaylists.length,
                        itemBuilder: (context, index) {
                          final playlist = filteredPlaylists[index];
                          final audioFiles = PlaylistManager.instance
                              .getPlaylistAudioFiles(playlist.id.toString());
                          // logger.i(
                          //     'Audio Files: ${audioFiles.map((e) => e.displayName).join(", ")} ${audioFiles.map((e) => e.albumArt).join(", ")}');
                          final originalIndex = playlists.indexOf(playlist);
                          final playlistAlbumArt = audioFiles.isNotEmpty
                              ? audioFiles.last.albumArt
                              : "";
                          // UtilFunctions().getPlaylistAlbumArt(playlist);
                          // logger.i(
                          //     'Building playlist card for "${playlist.name}" with ${playlistAlbumArt ?? 'no album art'}');

                          return Card(
                            elevation: 3,
                            clipBehavior: Clip.antiAlias,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: InkWell(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => PlaylistDetailScreen(
                                        playlist: playlist),
                                  ),
                                ).then((_) => setState(
                                    () {})); // Refresh when coming back
                              },
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  // Album Art / Icon Section
                                  Expanded(
                                    flex: 3,
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: getPlaylistColor(originalIndex)
                                            .withOpacity(0.1),
                                      ),
                                      child: Stack(
                                        children: [
                                          // Album art or default icon
                                          if (playlistAlbumArt != null &&
                                              playlistAlbumArt.isNotEmpty)
                                            Positioned.fill(
                                              child: buildAlbumArtMedium(
                                                playlistAlbumArt,
                                                size: double.infinity,
                                              ),
                                            )
                                          else
                                            Center(
                                              child: Icon(
                                                _getPlaylistIcon(playlist.name),
                                                size: 60,
                                                color: getPlaylistColor(
                                                    originalIndex),
                                              ),
                                            ),

                                          // Overlay gradient for better text readability
                                          Positioned.fill(
                                            child: Container(
                                              decoration: BoxDecoration(
                                                gradient: LinearGradient(
                                                  begin: Alignment.topCenter,
                                                  end: Alignment.bottomCenter,
                                                  colors: [
                                                    Colors.transparent,
                                                    Colors.black
                                                        .withOpacity(0.3),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),

                                          // More options button
                                          Positioned(
                                            top: 8,
                                            right: 8,
                                            child: Container(
                                              decoration: BoxDecoration(
                                                color: Colors.black
                                                    .withOpacity(0.5),
                                                borderRadius:
                                                    BorderRadius.circular(20),
                                              ),
                                              child: PopupMenuButton(
                                                padding: EdgeInsets.zero,
                                                icon: const Icon(
                                                  Icons.more_vert,
                                                  color: Colors.white,
                                                  size: 20,
                                                ),
                                                itemBuilder: (context) =>
                                                    <PopupMenuEntry<String>>[
                                                  PopupMenuItem<String>(
                                                    value: 'play_all',
                                                    enabled:
                                                        audioFiles.isNotEmpty,
                                                    child: const Row(
                                                      children: [
                                                        Icon(Icons.play_arrow,
                                                            size: 20),
                                                        SizedBox(width: 8),
                                                        Text('Play All'),
                                                      ],
                                                    ),
                                                  ),
                                                  PopupMenuItem<String>(
                                                    value: 'shuffle',
                                                    enabled:
                                                        audioFiles.isNotEmpty,
                                                    child: const Row(
                                                      children: [
                                                        Icon(Icons.shuffle,
                                                            size: 20),
                                                        SizedBox(width: 8),
                                                        Text('Shuffle'),
                                                      ],
                                                    ),
                                                  ),
                                                  const PopupMenuDivider(),
                                                  const PopupMenuItem<String>(
                                                    value: 'edit',
                                                    child: Row(
                                                      children: [
                                                        Icon(Icons.edit,
                                                            size: 20),
                                                        SizedBox(width: 8),
                                                        Text('Edit'),
                                                      ],
                                                    ),
                                                  ),
                                                  const PopupMenuItem<String>(
                                                    value: 'share',
                                                    child: Row(
                                                      children: [
                                                        Icon(Icons.share,
                                                            size: 20),
                                                        SizedBox(width: 8),
                                                        Text('Share'),
                                                      ],
                                                    ),
                                                  ),
                                                  if (!_isDefaultPlaylist(
                                                      playlist.name))
                                                    const PopupMenuItem<String>(
                                                      value: 'delete',
                                                      child: Row(
                                                        children: [
                                                          Icon(Icons.delete,
                                                              size: 20,
                                                              color:
                                                                  Colors.red),
                                                          SizedBox(width: 8),
                                                          Text('Delete',
                                                              style: TextStyle(
                                                                  color: Colors
                                                                      .red)),
                                                        ],
                                                      ),
                                                    ),
                                                ],
                                                onSelected: (value) async {
                                                  bool? handled =
                                                      await _handlePlaylistAction(
                                                          playlist,
                                                          value.toString());
                                                  // logger.i(
                                                  //     'Playlist action: $value, handled: $handled in playlist popup options');
                                                  if (handled == true) {
                                                    setState(() {});
                                                  }
                                                },
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),

                                  // Playlist Info Section
                                  Padding(
                                    padding: const EdgeInsets.all(12.0),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          playlist.name,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 16,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 4),
                                        if (playlist.description.isNotEmpty)
                                          Text(
                                            playlist.description,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.grey[600],
                                            ),
                                          ),
                                        const SizedBox(height: 8),
                                        Text(
                                          '${audioFiles.length} song${audioFiles.length != 1 ? 's' : ''}',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey[500],
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showCreatePlaylistDialog,
        tooltip: 'Create Playlist',
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.queue_music,
            size: 80,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'No Playlists Yet',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Create your first playlist to organize your music',
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey[500],
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _showCreatePlaylistDialog,
            icon: const Icon(Icons.add),
            label: const Text('Create Playlist'),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoSearchResults() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.queue_music,
            size: 64,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'No playlists found',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w500,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Try searching with different keywords',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[500],
            ),
          ),
        ],
      ),
    );
  }

  void _showCreatePlaylistDialog() {
    final TextEditingController nameController = TextEditingController();
    final TextEditingController descriptionController = TextEditingController();

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Create New Playlist'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: 'Playlist Name',
                  hintText: 'My Awesome Playlist',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.queue_music),
                ),
                autofocus: true,
                maxLength: 50,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: descriptionController,
                decoration: const InputDecoration(
                  labelText: 'Description (Optional)',
                  hintText: 'Describe your playlist...',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.description),
                ),
                maxLines: 2,
                maxLength: 200,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final name = nameController.text.trim();
                if (name.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Please enter a playlist name'),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }

                Navigator.pop(context);

                final success = await PlaylistManager.instance.createPlaylist(
                  name,
                  description: descriptionController.text.trim(),
                );

                if (success != null) {
                  setState(() {});
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Created playlist "$name"'),
                      backgroundColor: Colors.green,
                      action: SnackBarAction(
                        label: 'View',
                        onPressed: () {
                          final playlist =
                              PlaylistManager.instance.getPlaylistByName(name);
                          if (playlist != null) {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    PlaylistDetailScreen(playlist: playlist),
                              ),
                            );
                          }
                        },
                      ),
                    ),
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                          'Failed to create playlist. Name might already exist.'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              },
              child: const Text('Create'),
            ),
          ],
        );
      },
    );
  }

  Future<bool> _handlePlaylistAction(
      PlayListModel playlist, String action) async {
    switch (action) {
      case 'play_all':
        // audioReader.setPlaylist(PlaylistManager.instance.getPlaylistAudioFiles(playlist.id));
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Playing ${playlist.name}')),
        );
        return true;

      case 'shuffle':
        // final songs = PlaylistManager.instance.getPlaylistAudioFiles(playlist.id);
        // audioReader.shufflePlaylist(songs);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Shuffling ${playlist.name}')),
        );
        return true;

      case 'edit':
        bool? edited = await showEditPlaylistDialog(
          context,
          playlist,
          onPlaylistUpdated: () {
            setState(() {}); // Refresh the UI immediately after update
          },
        );
        return edited;

      case 'share':
        sharePlaylist(playlist);
        return true;

      case 'delete':
        bool? deleted = await showDeleteConfirmation(context, playlist);
        // logger.i('Delete action completed: $deleted in handlePlaylistAction');
        return deleted;

      default:
        return false;
    }
  }

  Color getPlaylistColor(int index) {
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

  bool _isDefaultPlaylist(String name) {
    const defaultNames = ['Favorites', 'Recently Added', 'Most Played'];
    return defaultNames.contains(name);
  }

  void sharePlaylist(PlayListModel playlist) {
    // TODO: Implement sharing functionality, e.g., using the 'share_plus' package.
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Sharing ${playlist.name}')),
    );
  }
}
