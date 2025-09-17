import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/providers/audio_provider.dart';
import 'package:music_player/screens/genre_detail_screen.dart';

// Provider for genre search query
final genreSearchQueryProvider = StateProvider<String>((ref) => '');

class GenreListWidget extends ConsumerStatefulWidget {
  const GenreListWidget({super.key});

  @override
  ConsumerState<GenreListWidget> createState() => _GenreListWidgetState();
}

class _GenreListWidgetState extends ConsumerState<GenreListWidget> {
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

  List<dynamic> _filterGenres(List<dynamic> genres, String query) {
    if (query.isEmpty) return genres;

    final lowercaseQuery = query.toLowerCase();
    return genres.where((genre) {
      return genre.name.toLowerCase().contains(lowercaseQuery);
    }).toList();
  }

  void _clearSearch() {
    _searchController.clear();
    ref.read(genreSearchQueryProvider.notifier).state = '';
    _focusNode.unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final audioWatcher = ref.watch(audioProvider);
    final searchQuery = ref.watch(genreSearchQueryProvider);

    if (audioWatcher.songs.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    // Filter genres based on search query
    final filteredGenres = _filterGenres(audioWatcher.genres, searchQuery);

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
                    ref.read(genreSearchQueryProvider.notifier).state = value;
                  },
                  decoration: InputDecoration(
                    hintText: 'Search genres',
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
              '${filteredGenres.length} genre${filteredGenres.length != 1 ? 's' : ''} found',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
                fontWeight: FontWeight.w500,
              ),
            ),
          ),

        // Genre list
        Expanded(
          child: filteredGenres.isEmpty && searchQuery.isNotEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.library_music,
                        size: 64,
                        color: Colors.grey[400],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No genres found',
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
                  itemCount: filteredGenres.length,
                  itemBuilder: (context, index) {
                    final genre = filteredGenres[index];
                    return ListTile(
                      tileColor: Colors.blue[200],
                      title: Text(
                        genre.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                GenreDetailScreen(genre: genre),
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
