import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/providers/audio_provider.dart';
import 'package:music_player/services/util_functions.dart';
import 'package:music_player/widgets/album_art_widgets.dart';
import 'package:music_player/widgets/song_options_dialog.dart';
import 'package:music_player/models/audio_file.dart';

// Provider for search query
final songSearchQueryProvider = StateProvider<String>((ref) => '');

// Provider to notify search widgets when page changes (import this from your home screen file)
final pageChangeNotifierProvider = StateProvider<int>((ref) => 0);

class SongListWidget extends ConsumerStatefulWidget {
  const SongListWidget({super.key});

  @override
  ConsumerState<SongListWidget> createState() => _SongListWidgetState();
}

class _SongListWidgetState extends ConsumerState<SongListWidget> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  bool _hasFocus = false;

  @override
  void initState() {
    super.initState();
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

  List<AudioFile> _filterSongs(List<AudioFile> songs, String query) {
    if (query.isEmpty) return songs;

    final lowercaseQuery = query.toLowerCase();
    return songs.where((song) {
      return song.title.toLowerCase().contains(lowercaseQuery);
    }).toList();
  }

  void _clearSearch() {
    _searchController.clear();
    ref.read(songSearchQueryProvider.notifier).state = '';
    _focusNode.unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final audioWatcher = ref.watch(audioProvider);
    final audioReader = ref.read(audioProvider);
    final searchQuery = ref.watch(songSearchQueryProvider);

    if (audioWatcher.songs.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    // Filter songs based on search query
    final filteredSongs = _filterSongs(audioWatcher.songs, searchQuery);

    return Column(
      children: [
        // Search bar
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  focusNode: _focusNode,
                  onChanged: (value) {
                    ref.read(songSearchQueryProvider.notifier).state = value;
                  },
                  decoration: InputDecoration(
                    hintText: 'Search songs',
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
            ],
          ),
        ),

        // Results count (when searching)
        if (searchQuery.isNotEmpty)
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
            alignment: Alignment.centerLeft,
            child: Text(
              '${filteredSongs.length} result${filteredSongs.length != 1 ? 's' : ''} found',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
                fontWeight: FontWeight.w500,
              ),
            ),
          ),

        // Song list
        Expanded(
          child: filteredSongs.isEmpty && searchQuery.isNotEmpty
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
                        'No songs found',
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
                )
              : ListView.builder(
                  itemCount: filteredSongs.length,
                  itemBuilder: (context, index) {
                    final song = filteredSongs[index];
                    return ListTile(
                      tileColor: Colors.pink[200],
                      title: Text(
                        song.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        song.artist,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      leading: buildAlbumArtSmall(song.albumArt),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                UtilFunctions().formatDuration(song.duration),
                                style: const TextStyle(
                                  fontSize: 12,
                                ),
                              ),
                              Text(
                                UtilFunctions().formatFileSize(song.size),
                                style: const TextStyle(
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                          IconButton(
                            onPressed: () =>
                                showSongOptions(context, ref, song),
                            icon: const Icon(Icons.more_vert),
                            iconSize: 20,
                          ),
                        ],
                      ),
                      onTap: () {
                        audioReader.playSong(song);
                        // audioReader.setSong(song.path);
                      },
                    );
                  },
                ),
        ),
      ],
    );
  }
}
