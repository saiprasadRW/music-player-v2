import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logger/logger.dart';
import 'package:music_player/providers/audio_provider.dart';
import 'package:music_player/services/util_functions.dart';
import 'package:music_player/widgets/album_art_widgets.dart';
import 'package:music_player/widgets/audio_player.dart';
import 'package:music_player/widgets/song_options_dialog_genre.dart';

class GenreDetailScreen extends ConsumerWidget {
  final dynamic genre; // Replace with your Genre model type
  const GenreDetailScreen({super.key, required this.genre});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final audioWatcher = ref.watch(audioProvider);
    final audioReader = ref.read(audioProvider);
    Logger logger = Logger();

    // Get songs that belong to this genre
    // Note: MediaStore doesn't always have reliable genre info for individual songs,
    // so this is a simplified approach. You might need to enhance this based on your data structure
    final genreSongs = audioWatcher.getSongsByGenre(genre.name);
    logger.i(
        "Genre Songs: ${genreSongs.map((e) => e.displayName).join(", ")} ${genreSongs.map((e) => e.albumArt).join(", ")}");

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // Genre Header
          SliverAppBar(
            expandedHeight: 350,
            pinned: true,
            backgroundColor: Colors.blue.shade600,
            flexibleSpace: LayoutBuilder(
              builder: (context, constraints) {
                // Check how collapsed the app bar is
                final percent = (constraints.maxHeight - kToolbarHeight) /
                    (350 - kToolbarHeight);

                return FlexibleSpaceBar(
                  title: Opacity(
                    opacity: percent < 0.3
                        ? 1.0
                        : 0.0, // 👈 only show when collapsed
                    child: Text(
                      genre.name,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  background: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.blue.shade400,
                          Colors.blue.shade700,
                        ],
                      ),
                    ),
                    child: SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 16),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              genre.name,
                              style: const TextStyle(
                                fontSize: 32,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${genreSongs.length} ${genreSongs.length > 1 ? 'songs' : 'song'}',
                              style: const TextStyle(
                                fontSize: 16,
                                color: Colors.white70,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          // Play All Button
          SliverToBoxAdapter(
            child: Container(
              margin: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: genreSongs.isNotEmpty
                          ? () {
                              // Play first song of the genre
                              audioReader.setSong(genreSongs.first.path);
                            }
                          : null,
                      icon: const Icon(Icons.play_arrow),
                      label: const Text('Play All'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue.shade600,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: genreSongs.isNotEmpty
                          ? () {
                              // Shuffle play
                              final shuffled = [...genreSongs]..shuffle();
                              audioReader.setSong(shuffled.first.path);
                            }
                          : null,
                      icon: const Icon(Icons.shuffle),
                      label: const Text('Shuffle'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue.shade100,
                        foregroundColor: Colors.blue.shade700,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Songs List
          genreSongs.isEmpty
              ? const SliverToBoxAdapter(
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.all(50),
                      child: Column(
                        children: [
                          Icon(
                            Icons.music_off,
                            size: 64,
                            color: Colors.grey,
                          ),
                          SizedBox(height: 16),
                          Text(
                            'No songs found for this genre',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          SizedBox(height: 8),
                          Text(
                            'This might be due to limited genre metadata in your music files',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              : SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final song = genreSongs[index];
                      final isCurrentSong =
                          audioWatcher.currentSong == song.path;

                      return Container(
                        decoration: BoxDecoration(
                          color: isCurrentSong
                              ? Colors.blue.shade50
                              : Colors.transparent,
                        ),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 8,
                          ),
                          leading: Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: isCurrentSong
                                  ? Colors.blue.shade300
                                  : Colors.grey.shade300,
                              borderRadius: BorderRadius.circular(8),
                              border: isCurrentSong
                                  ? Border.all(
                                      color: Colors.blue.shade400,
                                      width: 2,
                                    )
                                  : null,
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: buildAlbumArtSmall(
                                song.albumArt,
                              ),
                            ),
                          ),
                          title: Text(
                            song.title,
                            style: TextStyle(
                              fontWeight: isCurrentSong
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                              color: isCurrentSong
                                  ? Colors.blue.shade700
                                  : Colors.black87,
                            ),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                song.artist,
                                style: TextStyle(
                                  color: isCurrentSong
                                      ? Colors.blue.shade500
                                      : Colors.grey.shade600,
                                ),
                              ),
                              Text(
                                song.album,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade500,
                                ),
                              ),
                            ],
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    UtilFunctions()
                                        .formatDuration(song.duration),
                                    style: const TextStyle(
                                      color: Colors.grey,
                                      fontSize: 12,
                                    ),
                                  ),
                                  Text(
                                    UtilFunctions().formatFileSize(song.size),
                                    style: const TextStyle(
                                      color: Colors.grey,
                                      fontSize: 10,
                                    ),
                                  ),
                                ],
                              ),
                              IconButton(
                                onPressed: () =>
                                    showSongOptionsGenre(context, ref, song),
                                icon: const Icon(Icons.more_vert),
                                iconSize: 20,
                                color: Colors.grey.shade600,
                              ),
                            ],
                          ),
                          onTap: () => audioReader.setSong(song.path),
                        ),
                      );
                    },
                    childCount: genreSongs.length,
                  ),
                ),
        ],
      ),
      bottomNavigationBar:
          const MusicPlayer(),
    );
  }
}
