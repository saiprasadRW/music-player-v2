import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logger/logger.dart';
import 'package:music_player/animations/bloom_clipper.dart';
import 'package:music_player/models/audio_file.dart';
import 'package:music_player/providers/player_provider.dart';
import 'package:music_player/screens/full_screen_music_player.dart';
import 'package:music_player/services/util_functions.dart';
import 'package:music_player/widgets/marquee_text.dart';
import 'dart:async';

class MusicPlayer extends ConsumerStatefulWidget {
  const MusicPlayer({
    super.key,
  });

  @override
  ConsumerState<MusicPlayer> createState() => _MusicPlayerState();
}

class _MusicPlayerState extends ConsumerState<MusicPlayer> {
  final Logger logger = Logger();
  Timer? _timer;
  Future<Uint8List?>? _albumArtFuture;
  String _lastSongPath = '';

  @override
  void initState() {
    super.initState();
    // Start timer for updating timestamps every second
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        final playerReader = ref.read(playerProvider);
        playerReader.onProgress();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void updateAlbumArt(AudioFile? audioFile) {
    if (audioFile == null) return;
    if (audioFile.path != _lastSongPath) {
      _albumArtFuture = UtilFunctions().getAlbumArtBytes(audioFile.albumArt!);
      _lastSongPath = audioFile.path;
    }
  }

  void openFullScreenPlayer(AudioFile? audioFile, String currentPath) {
    if (audioFile == null && currentPath.isEmpty) return;

    Navigator.of(context).push(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) =>
            FullScreenMusicPlayer(
          audioFile: audioFile,
          currentPath: currentPath,
        ),
        transitionDuration: const Duration(milliseconds: 600),
        reverseTransitionDuration: const Duration(milliseconds: 400),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          // Create a curved animation for smoother transition
          final curvedAnimation = CurvedAnimation(
            parent: animation,
            curve: Curves.easeInOutCubic,
          );

          // Create the bloom effect from bottom right to top left
          return AnimatedBuilder(
            animation: curvedAnimation,
            builder: (context, child) {
              return ClipPath(
                clipper: BloomClipper(curvedAnimation.value),
                child: child,
              );
            },
            child: child,
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final playerWatcher = ref.watch(playerProvider);
    final playerReader = ref.read(playerProvider);
    // final audioWatcher = ref.watch(audioProvider);

    // Get current song from player queue
    AudioFile? currentAudioFile = playerWatcher.currentSong;
    final currentPath = currentAudioFile?.path ?? '';

    updateAlbumArt(currentAudioFile);

    return GestureDetector(
      onTap: () => openFullScreenPlayer(currentAudioFile, currentPath),
      onVerticalDragStart: (details) {
        openFullScreenPlayer(currentAudioFile, currentPath);
      },
      child: Container(
        padding: const EdgeInsets.all(16.0),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 8,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Queue info row (optional)
            if (playerWatcher.queue.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        if (playerWatcher.shuffleMode == ShuffleMode.on)
                          Icon(
                            Icons.shuffle,
                            size: 16,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        if (playerWatcher.shuffleMode == ShuffleMode.on)
                          const SizedBox(width: 4),
                        if (playerWatcher.repeatMode != RepeatMode.none)
                          Icon(
                            playerWatcher.repeatMode == RepeatMode.one
                                ? Icons.repeat_one
                                : Icons.repeat,
                            size: 16,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                      ],
                    ),
                    Text(
                      playerWatcher.getQueueInfo(),
                      style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withOpacity(0.6),
                      ),
                    ),
                  ],
                ),
              ),

            // Album Art and Song Info Row
            Row(
              children: [
                // Album Art
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    color:
                        Theme.of(context).colorScheme.primary.withOpacity(0.1),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: FutureBuilder<Uint8List?>(
                      future: _albumArtFuture,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return Center(
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Theme.of(context).colorScheme.primary,
                              ),
                            ),
                          );
                        } else if (snapshot.hasData && snapshot.data != null) {
                          return Image.memory(
                            snapshot.data!,
                            fit: BoxFit.cover,
                            width: 60,
                            height: 60,
                          );
                        } else {
                          return Icon(Icons.music_note,
                              size: 30,
                              color: Theme.of(context).colorScheme.primary);
                        }
                      },
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                // Song Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      MarqueeText(
                        text: currentAudioFile?.title ??
                            (currentPath
                                    .split('/')
                                    .last
                                    .replaceAll(RegExp(r'\.[^.]*$'), '')
                                    .isNotEmpty
                                ? currentPath
                                    .split('/')
                                    .last
                                    .replaceAll(RegExp(r'\.[^.]*$'), '')
                                : '-----'),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      MarqueeText(
                        text: currentAudioFile?.artist ?? '-----',
                        style: TextStyle(
                          fontSize: 14,
                          color: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withOpacity(0.7),
                        ),
                      ),
                    ],
                  ),
                ),
                // Volume Control (Commented out as requested)
                /*
                IconButton(
                  onPressed: playerReader.onMuteChanged,
                  icon: Icon(
                    playerWatcher.isMuted ? Icons.volume_off : Icons.volume_up,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                SizedBox(
                  width: 60,
                  child: Slider(
                    min: 0,
                    max: 1,
                    value: playerWatcher.volumeValue,
                    onChanged: (value) => playerReader.onVolumeChange(value),
                    activeColor: Theme.of(context).colorScheme.primary,
                  ),
                ),
                */
              ],
            ),
            const SizedBox(height: 10),

            // Progress Bar with Timestamps
            Column(
              children: [
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 3,
                    thumbShape:
                        const RoundSliderThumbShape(enabledThumbRadius: 6),
                    overlayShape:
                        const RoundSliderOverlayShape(overlayRadius: 12),
                  ),
                  child: Slider(
                    min: 0,
                    max: 1,
                    value: playerWatcher.currentPosition,
                    onChanged: (value) => playerReader.onSeekBarChange(value),
                    activeColor: Theme.of(context).colorScheme.primary,
                    inactiveColor:
                        Theme.of(context).colorScheme.primary.withOpacity(0.3),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        UtilFunctions().formatDurationFromDuration(Duration(
                          milliseconds: (playerWatcher.currentPosition *
                                  playerWatcher.totalDuration)
                              .round(),
                        )),
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withOpacity(0.7),
                        ),
                      ),
                      Text(
                        UtilFunctions().formatDurationFromDuration(Duration(
                            milliseconds: playerWatcher.totalDuration.round())),
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withOpacity(0.7),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 6),

            // Control Buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                IconButton(
                  onPressed: playerWatcher.hasPrevious
                      ? playerReader.onPrevious
                      : null,
                  icon: const Icon(Icons.skip_previous),
                  iconSize: 32,
                  color: playerWatcher.hasPrevious
                      ? Theme.of(context).colorScheme.primary
                      : Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withOpacity(0.3),
                ),
                Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  child: IconButton(
                    onPressed: playerReader.onPlay,
                    icon: Icon(
                      playerWatcher.isPlaying ? Icons.pause : Icons.play_arrow,
                      color: Theme.of(context).colorScheme.onPrimary,
                    ),
                    iconSize: 32,
                  ),
                ),
                IconButton(
                  onPressed: playerWatcher.hasNext ? playerReader.onNext : null,
                  icon: const Icon(Icons.skip_next),
                  iconSize: 32,
                  color: playerWatcher.hasNext
                      ? Theme.of(context).colorScheme.primary
                      : Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withOpacity(0.3),
                ),
                IconButton(
                  onPressed: playerReader.onStop,
                  icon: const Icon(Icons.stop),
                  iconSize: 28,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
