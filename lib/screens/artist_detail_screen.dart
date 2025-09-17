import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/providers/audio_provider.dart';
import 'package:music_player/services/util_functions.dart';
import 'package:music_player/widgets/album_art_widgets.dart';
import 'package:music_player/widgets/audio_player.dart';
import 'package:music_player/widgets/marquee_text.dart';
import 'package:music_player/widgets/song_options_dialog.dart';

class ArtistDetailScreen extends ConsumerWidget {
  final dynamic artist; // Replace with your Artist model type

  const ArtistDetailScreen({super.key, required this.artist});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final audioWatcher = ref.watch(audioProvider);
    final audioReader = ref.read(audioProvider);

    // Get songs that belong to this artist
    final artistSongs = audioWatcher.getSongsByArtist(artist.artist);
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // Artist Header with Cover Art
          SliverAppBar(
            expandedHeight: 200,
            pinned: true,
            backgroundColor: Colors.amber.shade600,
            flexibleSpace: LayoutBuilder(
              builder: (context, constraints) {
                final percent = (constraints.maxHeight - kToolbarHeight) /
                    (200 - kToolbarHeight);

                return FlexibleSpaceBar(
                  title: Opacity(
                    opacity:
                        percent < 0.3 ? 1.0 : 0.0, // 👈 only when collapsed
                    child: Text(
                      artist.artist,
                      maxLines: 1,
                      overflow: TextOverflow.fade,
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
                          Colors.amber.shade400,
                          Colors.amber.shade700,
                        ],
                      ),
                    ),
                    child: SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16.0, vertical: 8.0),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            // Artist Info (big marquee when expanded)
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 20),
                              child: MarqueeText(
                                text: artist.artist,
                                style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                                textAlign: TextAlign.center,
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
                      onPressed: artistSongs.isNotEmpty
                          ? () {
                              // Play first song of the artist
                              audioReader.setSong(artistSongs.first.path);
                            }
                          : null,
                      icon: const Icon(Icons.play_arrow),
                      label: const Text('Play All'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.amber.shade600,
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
                      onPressed: artistSongs.isNotEmpty
                          ? () {
                              // Shuffle play
                              final shuffled = [...artistSongs]..shuffle();
                              audioReader.setSong(shuffled.first.path);
                            }
                          : null,
                      icon: const Icon(Icons.shuffle),
                      label: const Text('Shuffle'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.amber.shade100,
                        foregroundColor: Colors.amber.shade700,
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
          artistSongs.isEmpty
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
                            'No songs found in this album',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              : SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final song = artistSongs[index];
                      final isCurrentSong =
                          audioWatcher.currentSong == song.path;

                      return Container(
                        decoration: BoxDecoration(
                          color: isCurrentSong
                              ? Colors.amber.shade50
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
                                  ? Colors.amber.shade300
                                  : Colors.grey.shade300,
                              borderRadius: BorderRadius.circular(8),
                              border: isCurrentSong
                                  ? Border.all(
                                      color: Colors.amber.shade400,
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
                                  ? Colors.amber.shade700
                                  : Colors.black87,
                            ),
                          ),
                          subtitle: Text(
                            song.artist,
                            style: TextStyle(
                              color: isCurrentSong
                                  ? Colors.amber.shade500
                                  : Colors.grey.shade600,
                            ),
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
                                    showSongOptions(context, ref, song),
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
                    childCount: artistSongs.length,
                  ),
                ),
        ],
      ),
      bottomNavigationBar:
          const MusicPlayer(),
    );
  }
}
