import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logger/logger.dart';
import 'package:music_player/providers/audio_provider.dart';
import 'package:music_player/services/color_util_functions.dart';
import 'package:music_player/services/util_functions.dart';
import 'package:music_player/widgets/album_art_widgets.dart';
import 'package:music_player/widgets/audio_player.dart';
import 'package:music_player/widgets/song_options_dialog.dart';
import 'package:palette_generator/palette_generator.dart';
import 'dart:io';

class AlbumDetailScreen extends ConsumerStatefulWidget {
  final dynamic album; // Replace with your Album model type

  const AlbumDetailScreen({super.key, required this.album});

  @override
  ConsumerState<AlbumDetailScreen> createState() => _AlbumDetailScreenState();
}

class _AlbumDetailScreenState extends ConsumerState<AlbumDetailScreen> {
  Color _dominantColor = Colors.white;
  Color _accentColor = Colors.white;
  bool _colorsExtracted = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_colorsExtracted) {
      _extractColors();
      _colorsExtracted = true;
    }
  }

  Future<void> _extractColors() async {
    try {
      // Use your existing UtilFunctions method
      final colors = await ColorUtilFunctions()
          .extractColorsFromAlbumArt(widget.album.albumArt);

      if (mounted && colors.isNotEmpty) {
        setState(() {
          _dominantColor = colors[0];
          _accentColor =
              colors.length > 1 ? colors[1] : colors[0].withOpacity(0.8);
        });
      }
    } catch (e) {
      Logger().e("Error extracting colors from album: $e");

      // Fallback: try manual extraction if your method fails
      try {
        if (widget.album.albumArt != null && widget.album.albumArt.isNotEmpty) {
          ImageProvider? imageProvider;

          if (widget.album.albumArt.startsWith('content://')) {
            final bytes =
                await UtilFunctions().getAlbumArtBytes(widget.album.albumArt);
            if (bytes != null) {
              imageProvider = MemoryImage(bytes);
            }
          } else if (widget.album.albumArt.startsWith('file://')) {
            imageProvider = FileImage(
                File(widget.album.albumArt.replaceFirst('file://', '')));
          } else {
            imageProvider = AssetImage(widget.album.albumArt);
          }

          if (imageProvider != null) {
            final PaletteGenerator paletteGenerator =
                await PaletteGenerator.fromImageProvider(imageProvider);

            if (mounted) {
              setState(() {
                _dominantColor = paletteGenerator.dominantColor?.color ??
                    Colors.red.shade600;
                _accentColor = paletteGenerator.vibrantColor?.color ??
                    paletteGenerator.mutedColor?.color ??
                    _dominantColor.withOpacity(0.8);
              });
            }
          }
        }
      } catch (fallbackError) {
        Logger().e("Fallback color extraction also failed: $fallbackError");
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    Logger logger = Logger();
    final audioWatcher = ref.watch(audioProvider);
    final audioReader = ref.read(audioProvider);

    // Get songs that belong to this album
    final albumSongs = audioWatcher.songs
        .where((song) => song.album == widget.album.album)
        .toList();

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // Album Header with Cover Art and Gradient Background
          SliverAppBar(
            expandedHeight: 350,
            pinned: true,
            backgroundColor: _dominantColor,
            flexibleSpace: LayoutBuilder(
              builder: (context, constraints) {
                final percent = (constraints.maxHeight - kToolbarHeight) /
                    (350 - kToolbarHeight);

                return FlexibleSpaceBar(
                  title: Opacity(
                    opacity: percent < 0.3 ? 1.0 : 0.0,
                    child: Text(
                      widget.album.album,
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
                          _dominantColor,
                          _accentColor,
                          _dominantColor.withOpacity(0.8),
                        ],
                        stops: const [0.0, 0.6, 1.0],
                      ),
                    ),
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withOpacity(0.3),
                            Colors.black.withOpacity(0.5),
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
                              // Album Art using your widget
                              Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.4),
                                      blurRadius: 20,
                                      offset: const Offset(0, 10),
                                    ),
                                  ],
                                ),
                                child: buildAlbumArtXXL(
                                  widget.album.albumArt,
                                  size: 180,
                                ),
                              ),
                              const SizedBox(height: 20),
                              // Album Info
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 20),
                                child: Column(
                                  children: [
                                    Text(
                                      widget.album.album,
                                      maxLines: 3,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 24,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                    Text(
                                      "${widget.album.year != '0' && widget.album.year != 'Unknown' ? '${widget.album.year} • ' : ''}${widget.album.numberOfSongs} ${widget.album.numberOfSongs > 1 ? 'songs' : 'song'}",
                                      style: const TextStyle(
                                        fontSize: 14,
                                        color: Colors.white60,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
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
                      onPressed: albumSongs.isNotEmpty
                          ? () {
                              // Play first song of the album
                              // audioReader.setSong(albumSongs.first.path);
                              audioReader.playAlbum(widget.album.album,
                                  startingSong: albumSongs.first);
                            }
                          : null,
                      icon: const Icon(Icons.play_arrow),
                      label: const Text('Play All'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _dominantColor,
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
                      onPressed: albumSongs.isNotEmpty
                          ? () {
                              // Shuffle play
                              var shuffled = [...albumSongs]..shuffle();
                              // Ensure the first song is not the same as the previous one
                              if (audioWatcher.currentSong ==
                                      shuffled.first.path &&
                                  shuffled.length > 1) {
                                int swapIndex;
                                if (shuffled.length == 2) {
                                  swapIndex = 1; // only one other option
                                } else {
                                  swapIndex = 1 +
                                      (DateTime.now().millisecondsSinceEpoch %
                                          (shuffled.length - 1));
                                }

                                var temp = shuffled[0];
                                shuffled[0] = shuffled[swapIndex];
                                shuffled[swapIndex] = temp;
                              }
                              logger.i(
                                  "Shuffled album songs: ${shuffled.first.title}");
                              audioReader.playFromList(
                                  shuffled, shuffled.first);
                            }
                          : null,
                      icon: const Icon(Icons.shuffle),
                      label: const Text('Shuffle'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _dominantColor.withOpacity(0.2),
                        foregroundColor: _dominantColor,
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
          albumSongs.isEmpty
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
                      final song = albumSongs[index];
                      final isCurrentSong =
                          audioWatcher.currentSong == song.path;

                      return Container(
                        decoration: BoxDecoration(
                          color: isCurrentSong
                              ? _dominantColor.withOpacity(0.1)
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
                                  ? _dominantColor
                                  : Colors.grey.shade300,
                              borderRadius: BorderRadius.circular(8),
                              border: isCurrentSong
                                  ? Border.all(
                                      color: _accentColor,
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
                                  ? _dominantColor
                                  : Colors.black87,
                            ),
                          ),
                          subtitle: Text(
                            song.artist,
                            style: TextStyle(
                              color: isCurrentSong
                                  ? _dominantColor.withOpacity(0.7)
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
                    childCount: albumSongs.length,
                  ),
                ),
        ],
      ),
      bottomNavigationBar: const MusicPlayer(),
    );
  }
}
