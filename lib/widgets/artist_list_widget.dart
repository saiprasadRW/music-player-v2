import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/providers/audio_provider.dart';
import 'package:music_player/screens/artist_detail_screen.dart';

// Provider for artist search query
final artistSearchQueryProvider = StateProvider<String>((ref) => '');

class ArtistListWidget extends ConsumerStatefulWidget {
  const ArtistListWidget({super.key});

  @override
  ConsumerState<ArtistListWidget> createState() => _ArtistListWidgetState();
}

class _ArtistListWidgetState extends ConsumerState<ArtistListWidget> {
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

  List<dynamic> _filterArtists(List<dynamic> artists, String query) {
    if (query.isEmpty) return artists;

    final lowercaseQuery = query.toLowerCase();
    return artists.where((artist) {
      return artist.artist.toLowerCase().contains(lowercaseQuery);
    }).toList();
  }

  void _clearSearch() {
    _searchController.clear();
    ref.read(artistSearchQueryProvider.notifier).state = '';
    _focusNode.unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final audioWatcher = ref.watch(audioProvider);
    final searchQuery = ref.watch(artistSearchQueryProvider);

    if (audioWatcher.artists.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    // Filter artists based on search query
    final filteredArtists = _filterArtists(audioWatcher.artists, searchQuery);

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
                    ref.read(artistSearchQueryProvider.notifier).state = value;
                  },
                  decoration: InputDecoration(
                    hintText: 'Search artists',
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
              '${filteredArtists.length} artist${filteredArtists.length != 1 ? 's' : ''} found',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
                fontWeight: FontWeight.w500,
              ),
            ),
          ),

        // Artist list
        Expanded(
          child: filteredArtists.isEmpty && searchQuery.isNotEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.person,
                        size: 64,
                        color: Colors.grey[400],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No artists found',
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
                  itemCount: filteredArtists.length,
                  itemBuilder: (context, index) {
                    final artist = filteredArtists[index];
                    return ListTile(
                      tileColor: Colors.orange[200],
                      title: Text(
                        artist.artist,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        "${artist.tracks.toString()} ${artist.tracks > 1 ? 'tracks' : 'track'}",
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                ArtistDetailScreen(artist: artist),
                          ),
                        );
                      },
                    );
                  },
                ),
        ),
      ],
    );
  }
}
