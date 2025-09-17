import 'dart:async';
import 'dart:typed_data';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logger/logger.dart';
import 'package:music_player/models/audio_file.dart';
import 'package:music_player/providers/audio_provider.dart';
import 'package:music_player/providers/player_provider.dart';
import 'package:music_player/screens/queue_manager.dart';
import 'package:music_player/services/color_util_functions.dart';
import 'package:music_player/services/util_functions.dart';
import 'package:palette_generator/palette_generator.dart';

class FullScreenMusicPlayer extends ConsumerStatefulWidget {
  final AudioFile? audioFile;
  final String currentPath;

  const FullScreenMusicPlayer({
    super.key,
    required this.audioFile,
    required this.currentPath,
  });

  @override
  ConsumerState<FullScreenMusicPlayer> createState() =>
      _FullScreenMusicPlayerState();
}

class _FullScreenMusicPlayerState extends ConsumerState<FullScreenMusicPlayer> {
  final Logger logger = Logger();
  Timer? _timer;
  Future<Uint8List?>? _albumArtFuture;
  Color _dominantColor = Colors.grey.shade900;
  Color _accentColor = Colors.grey.shade700;
  bool _colorsExtracted = false;
  Color _textColor = Colors.white;
  Color _subTextColor = Colors.white70;
  String _lastAlbumArtPath = '';

  @override
  void initState() {
    super.initState();
    _initializeAlbumArt();

    // Start timer for updating timestamps every second
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        final playerReader = ref.read(playerProvider);
        playerReader.onProgress();
      }
    });
  }

  void _initializeAlbumArt() {
    final playerWatcher = ref.read(playerProvider);
    final currentSong = playerWatcher.currentSong;

    if (currentSong?.albumArt != null && currentSong!.albumArt!.isNotEmpty) {
      if (_lastAlbumArtPath != currentSong.albumArt!) {
        _albumArtFuture =
            UtilFunctions().getAlbumArtBytes(currentSong.albumArt!);
        _lastAlbumArtPath = currentSong.albumArt!;
        _colorsExtracted = false;
        _extractColors();
      }
    }
  }

  @override
  void didUpdateWidget(FullScreenMusicPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    // This will be called when widget rebuilds, but we need to check for song changes
    _checkForSongChange();
  }

  void _checkForSongChange() {
    final playerWatcher = ref.read(playerProvider);
    final currentSong = playerWatcher.currentSong;

    // Check if the song has changed by comparing album art path
    final newAlbumArtPath = currentSong?.albumArt ?? '';
    if (_lastAlbumArtPath != newAlbumArtPath) {
      _colorsExtracted = false;
      _initializeAlbumArt();
    }
  }

  Future<void> _extractColors() async {
    final playerWatcher = ref.read(playerProvider);
    final currentSong = playerWatcher.currentSong;

    if (_colorsExtracted ||
        currentSong?.albumArt == null ||
        currentSong!.albumArt!.isEmpty) return;

    try {
      // Use your existing ColorUtilFunctions method
      // final colors = await ColorUtilFunctions()
      //     .extractColorsFromAlbumArt(currentSong.albumArt!);

      final albumArtBytes =
          _albumArtFuture != null ? await _albumArtFuture! : Uint8List(0);
      final colors = await ColorUtilFunctions()
          .extractColorsFromAlbumArtImage(albumArtBytes ?? Uint8List(0));

      if (mounted && colors.isNotEmpty) {
        setState(() {
          _dominantColor = colors[0];
          _accentColor =
              colors.length > 1 ? colors[1] : colors[0].withOpacity(0.8);
          _textColor = ColorUtilFunctions().getTextColor(_dominantColor);
          _subTextColor = ColorUtilFunctions().getSubTextColor(_dominantColor);
          _colorsExtracted = true;
        });
      }
    } catch (e) {
      logger.e("Error extracting colors from album: $e");

      // Fallback: try manual extraction if your method fails
      try {
        if (currentSong.albumArt!.isNotEmpty) {
          ImageProvider? imageProvider;

          if (currentSong.albumArt!.startsWith('content://')) {
            final bytes =
                await UtilFunctions().getAlbumArtBytes(currentSong.albumArt!);
            if (bytes != null) {
              imageProvider = MemoryImage(bytes);
            }
          } else if (currentSong.albumArt!.startsWith('file://')) {
            imageProvider = FileImage(
                File(currentSong.albumArt!.replaceFirst('file://', '')));
          } else {
            imageProvider = AssetImage(currentSong.albumArt!);
          }

          if (imageProvider != null) {
            final PaletteGenerator paletteGenerator =
                await PaletteGenerator.fromImageProvider(imageProvider);

            if (mounted) {
              setState(() {
                _dominantColor = paletteGenerator.dominantColor?.color ??
                    Colors.deepPurple.shade900;
                _accentColor = paletteGenerator.vibrantColor?.color ??
                    paletteGenerator.mutedColor?.color ??
                    _dominantColor.withOpacity(0.8);
                _textColor = ColorUtilFunctions().getTextColor(_dominantColor);
                _subTextColor =
                    ColorUtilFunctions().getSubTextColor(_dominantColor);
                _colorsExtracted = true;
              });
            }
          }
        }
      } catch (fallbackError) {
        logger.e("Fallback color extraction also failed: $fallbackError");
        if (mounted) {
          setState(() {
            _colorsExtracted = true;
          });
        }
      }
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final playerWatcher = ref
        .watch(playerProvider); // This will rebuild when player state changes
    final playerReader = ref.read(playerProvider);
    final audioWatcher = ref.watch(audioProvider);

    // Get current song from the player provider - this ensures we always have the latest
    AudioFile? currentAudioFile = playerWatcher.currentSong;

    // Fallback logic if currentSong is null but we have a path
    if (currentAudioFile == null) {
      final currentPath = playerWatcher.filePath.isNotEmpty
          ? playerWatcher.filePath
          : audioWatcher.currentSong;

      if (currentPath.isNotEmpty) {
        try {
          currentAudioFile = audioWatcher.songs.firstWhere(
            (song) => song.path == currentPath,
          );
        } catch (e) {
          logger.w('AudioFile not found for path: $currentPath');
        }
      }
    }

    // Check for song changes and update album art accordingly
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkForSongChange();
    });

    // Update album art future when song changes
    if (currentAudioFile?.albumArt != null &&
        currentAudioFile!.albumArt!.isNotEmpty &&
        _lastAlbumArtPath != currentAudioFile.albumArt!) {
      _albumArtFuture =
          UtilFunctions().getAlbumArtBytes(currentAudioFile.albumArt!);
    }

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onVerticalDragEnd: (details) {
        if (details.primaryVelocity != null && details.primaryVelocity! > 0) {
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        body: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                _dominantColor,
                _accentColor,
                _dominantColor.withOpacity(0.8),
                Colors.black.withOpacity(0.9),
              ],
              stops: const [0.0, 0.3, 0.7, 1.0],
            ),
          ),
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withOpacity(0.2),
                  Colors.black.withOpacity(0.4),
                ],
              ),
            ),
            child: Scaffold(
              backgroundColor: Colors.transparent,
              appBar: AppBar(
                backgroundColor: Colors.transparent,
                elevation: 0,
                automaticallyImplyLeading: false,
                leading: IconButton(
                  icon: Icon(
                    Icons.keyboard_arrow_down,
                    size: 32,
                    color: _textColor,
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                ),
                title: Text(
                  'Now Playing',
                  style: TextStyle(
                    color: _textColor,
                    fontSize: 18,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                centerTitle: true,
              ),
              body: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    children: [
                      const Spacer(flex: 1),

                      // Large Album Art
                      Container(
                        width: double.infinity,
                        height: MediaQuery.of(context).size.width - 48,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          color: Colors.white.withOpacity(0.1),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.3),
                              blurRadius: 30,
                              offset: const Offset(0, 15),
                            ),
                            BoxShadow(
                              color: _accentColor.withOpacity(0.2),
                              blurRadius: 40,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: FutureBuilder<Uint8List?>(
                            future: _albumArtFuture,
                            builder: (context, snapshot) {
                              if (snapshot.connectionState ==
                                  ConnectionState.waiting) {
                                return Center(
                                  child: CircularProgressIndicator(
                                    strokeWidth: 3,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      Colors.white.withOpacity(0.8),
                                    ),
                                  ),
                                );
                              } else if (snapshot.hasData &&
                                  snapshot.data != null) {
                                return Image.memory(
                                  snapshot.data!,
                                  fit: BoxFit.cover,
                                  width: double.infinity,
                                  height: double.infinity,
                                );
                              } else {
                                return Icon(
                                  Icons.music_note,
                                  size: 120,
                                  color: Colors.white.withOpacity(0.6),
                                );
                              }
                            },
                          ),
                        ),
                      ),

                      const Spacer(flex: 1),

                      // Song Information - Updated to reflect current song
                      Column(
                        children: [
                          Text(
                            currentAudioFile?.title ??
                                (playerWatcher.filePath.isNotEmpty
                                    ? playerWatcher.filePath
                                        .split('/')
                                        .last
                                        .replaceAll(RegExp(r'\.[^.]*$'), '')
                                    : 'Unknown Title'),
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: _textColor,
                            ),
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            currentAudioFile?.artist ?? 'Unknown Artist',
                            style: TextStyle(
                              fontSize: 18,
                              color: _subTextColor,
                            ),
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (currentAudioFile?.album != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              currentAudioFile!.album,
                              style: TextStyle(
                                fontSize: 16,
                                color: _subTextColor,
                              ),
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ],
                      ),

                      const Spacer(flex: 1),

                      // Progress Bar with Timestamps
                      Column(
                        children: [
                          SliderTheme(
                            data: SliderTheme.of(context).copyWith(
                              trackHeight: 4,
                              thumbShape: const RoundSliderThumbShape(
                                  enabledThumbRadius: 8),
                              overlayShape: const RoundSliderOverlayShape(
                                  overlayRadius: 16),
                            ),
                            child: Slider(
                              min: 0,
                              max: 1,
                              value: playerWatcher.currentPosition,
                              onChanged: (value) =>
                                  playerReader.onSeekBarChange(value),
                              thumbColor: _textColor,
                              activeColor: _textColor,
                              inactiveColor: Colors.white.withOpacity(0.3),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 24),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  UtilFunctions()
                                      .formatDurationFromDuration(Duration(
                                    milliseconds:
                                        (playerWatcher.currentPosition *
                                                playerWatcher.totalDuration)
                                            .round(),
                                  )),
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: _subTextColor,
                                  ),
                                ),
                                Text(
                                  UtilFunctions().formatDurationFromDuration(
                                      Duration(
                                          milliseconds: playerWatcher
                                              .totalDuration
                                              .round())),
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: _subTextColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 40),

                      // Control Buttons
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          IconButton(
                            onPressed: playerWatcher.hasPrevious
                                ? playerReader.onPrevious
                                : null,
                            icon: const Icon(Icons.skip_previous),
                            iconSize: 48,
                            color: playerWatcher.hasPrevious
                                ? _textColor
                                : _textColor.withOpacity(0.5),
                          ),
                          Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: _accentColor,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.2),
                                  blurRadius: 20,
                                  offset: const Offset(0, 8),
                                ),
                                BoxShadow(
                                  color: _accentColor.withOpacity(0.3),
                                  blurRadius: 30,
                                  offset: const Offset(0, 5),
                                ),
                              ],
                            ),
                            child: IconButton(
                              onPressed: playerReader.onPlay,
                              icon: Icon(
                                playerWatcher.isPlaying
                                    ? Icons.pause
                                    : Icons.play_arrow,
                                color: _textColor,
                              ),
                              iconSize: 48,
                            ),
                          ),
                          IconButton(
                            onPressed: playerWatcher.hasNext
                                ? playerReader.onNext
                                : null,
                            icon: const Icon(Icons.skip_next),
                            iconSize: 48,
                            color: playerWatcher.hasNext
                                ? _textColor
                                : _textColor.withOpacity(0.5),
                          ),
                          IconButton(
                            onPressed: playerReader.onStop,
                            icon: const Icon(Icons.stop),
                            iconSize: 36,
                            color: _textColor,
                          ),
                          IconButton(
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (context) => const QueueManager(),
                                ),
                              );
                            },
                            icon: const Icon(Icons.playlist_play_rounded),
                            iconSize: 36,
                            color: _textColor,
                          ),
                        ],
                      ),

                      const Spacer(flex: 1),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
