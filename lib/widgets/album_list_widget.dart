import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/providers/audio_provider.dart';
import 'package:music_player/screens/album_detail_screen.dart';
import 'package:music_player/models/album_data.dart';
import 'package:music_player/widgets/album_art_widgets.dart';

// Provider for album search query
final albumSearchQueryProvider = StateProvider<String>((ref) => '');

class AlbumListWidget extends ConsumerStatefulWidget {
  const AlbumListWidget({super.key});

  @override
  ConsumerState<AlbumListWidget> createState() => _AlbumListWidgetState();
}

class _AlbumListWidgetState extends ConsumerState<AlbumListWidget> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<AlbumData> _filterAlbums(List<AlbumData> albums, String query) {
    if (query.isEmpty) return albums;

    final lowercaseQuery = query.toLowerCase();
    return albums.where((album) {
      return album.album.toLowerCase().contains(lowercaseQuery);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final audioWatcher = ref.watch(audioProvider);
    final searchQuery = ref.watch(albumSearchQueryProvider);

    if (audioWatcher.songs.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    // Filter albums based on search query
    final filteredAlbums = _filterAlbums(audioWatcher.albums, searchQuery);

    return Column(
      children: [
        // Search bar and toggle button
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
          child: Row(
            children: [
              Expanded(
                child: Focus(
                  onFocusChange: (hasFocus) {
                    setState(() {});
                  },
                  child: TextField(
                    controller: _searchController,
                    onChanged: (value) {
                      ref.read(albumSearchQueryProvider.notifier).state = value;
                    },
                    decoration: InputDecoration(
                      hintText: 'Search albums',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: FocusScope.of(context).hasFocus
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                _searchController.clear();
                                ref
                                    .read(albumSearchQueryProvider.notifier)
                                    .state = '';
                                FocusScope.of(context).unfocus();
                              },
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
              '${filteredAlbums.length} album${filteredAlbums.length != 1 ? 's' : ''} found',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
                fontWeight: FontWeight.w500,
              ),
            ),
          ),

        // Album grid
        Expanded(
          child: filteredAlbums.isEmpty && searchQuery.isNotEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.album,
                        size: 64,
                        color: Colors.grey[400],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No albums found',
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
              : GridView.builder(
                  padding: const EdgeInsets.all(8.0),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 8.0,
                    mainAxisSpacing: 8.0,
                    childAspectRatio: 0.8, // Adjust this ratio as needed
                  ),
                  itemCount: filteredAlbums.length,
                  itemBuilder: (context, index) {
                    final album = filteredAlbums[index];
                    return Card(
                      elevation: 2,
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  AlbumDetailScreen(album: album),
                            ),
                          );
                        },
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Album Art
                            Expanded(
                              flex: 3,
                              child: Container(
                                color: Colors.grey[200],
                                child: buildAlbumArtMedium(
                                  album
                                      .albumArt, // Assuming this property exists
                                  size: double.infinity,
                                ),
                              ),
                            ),
                            // Album Info
                            Expanded(
                              flex: 2,
                              child: Padding(
                                padding: const EdgeInsets.all(8.0),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      album.album,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 14,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      "${album.year != '0' && album.year != 'Unknown' ? '${album.year} • ' : ''}${album.numberOfSongs} ${album.numberOfSongs > 1 ? 'songs' : 'song'}",
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey[600],
                                      ),
                                    ),
                                  ],
                                ),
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
    );
  }
}
