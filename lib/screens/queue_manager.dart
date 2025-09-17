import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/providers/player_provider.dart';
import 'package:music_player/services/util_functions.dart';

class QueueManager extends ConsumerWidget {
  const QueueManager({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playerWatcher = ref.watch(playerProvider);
    final playerReader = ref.read(playerProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Now Playing Queue'),
        actions: [
          // Shuffle button
          IconButton(
            onPressed: playerReader.toggleShuffle,
            icon: Icon(
              Icons.shuffle,
              color: playerWatcher.shuffleMode == ShuffleMode.on
                  ? Theme.of(context).colorScheme.primary
                  : Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
            ),
          ),
          // Repeat button
          IconButton(
            onPressed: playerReader.toggleRepeatMode,
            icon: Icon(
              playerWatcher.repeatMode == RepeatMode.one
                  ? Icons.repeat_one
                  : Icons.repeat,
              color: playerWatcher.repeatMode != RepeatMode.none
                  ? Theme.of(context).colorScheme.primary
                  : Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
            ),
          ),
          // Clear queue button
          IconButton(
            onPressed: () => _showClearQueueDialog(context, playerReader),
            icon: const Icon(Icons.clear_all),
          ),
        ],
      ),
      body: playerWatcher.queue.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.queue_music,
                    size: 64,
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withOpacity(0.3),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No songs in queue',
                    style: TextStyle(
                      fontSize: 18,
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withOpacity(0.6),
                    ),
                  ),
                ],
              ),
            )
          : Column(
              children: [
                // Queue info header
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primaryContainer,
                    borderRadius: const BorderRadius.vertical(
                      bottom: Radius.circular(16),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Playing from queue',
                        style: TextStyle(
                          fontSize: 14,
                          color: Theme.of(context)
                              .colorScheme
                              .onPrimaryContainer
                              .withOpacity(0.7),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${playerWatcher.queue.length} songs • ${playerWatcher.getQueueInfo()}',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color:
                              Theme.of(context).colorScheme.onPrimaryContainer,
                        ),
                      ),
                    ],
                  ),
                ),
                // Queue list
                Expanded(
                  child: ReorderableListView.builder(
                    itemCount: playerWatcher.queue.length,
                    onReorder: (oldIndex, newIndex) {
                      if (newIndex > oldIndex) newIndex--;
                      playerReader.moveSongInQueue(oldIndex, newIndex);
                    },
                    itemBuilder: (context, index) {
                      final song = playerWatcher.queue[index];
                      final isCurrentSong = index == playerWatcher.currentIndex;

                      return Dismissible(
                        key: Key('${song.path}_$index'),
                        direction: DismissDirection.endToStart,
                        confirmDismiss: (direction) async {
                          if (isCurrentSong) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                    'Cannot remove currently playing song'),
                                duration: Duration(seconds: 2),
                              ),
                            );
                            return false;
                          }
                          return true;
                        },
                        onDismissed: (direction) {
                          playerReader.removeFromQueue(index);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content:
                                  Text('Removed "${song.title}" from queue'),
                              duration: const Duration(seconds: 2),
                              action: SnackBarAction(
                                label: 'UNDO',
                                onPressed: () {
                                  // Add back to queue at the same position
                                  playerReader.queue.insert(
                                    index.clamp(0, playerReader.queue.length),
                                    song,
                                  );
                                },
                              ),
                            ),
                          );
                        },
                        background: Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 20),
                          color: Colors.red,
                          child: const Icon(
                            Icons.delete,
                            color: Colors.white,
                          ),
                        ),
                        child: ListTile(
                          key: Key('tile_${song.path}_$index'),
                          leading: Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(8),
                              color: isCurrentSong
                                  ? Theme.of(context)
                                      .colorScheme
                                      .primary
                                      .withOpacity(0.2)
                                  : Theme.of(context).colorScheme.surface,
                            ),
                            child: isCurrentSong
                                ? Icon(
                                    playerWatcher.isPlaying
                                        ? Icons.graphic_eq
                                        : Icons.play_arrow,
                                    color:
                                        Theme.of(context).colorScheme.primary,
                                  )
                                : CircleAvatar(
                                    backgroundColor: Colors.transparent,
                                    child: Text(
                                      '${index + 1}',
                                      style: TextStyle(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface
                                            .withOpacity(0.6),
                                        fontSize: 12,
                                      ),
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
                                  ? Theme.of(context).colorScheme.primary
                                  : null,
                            ),
                          ),
                          subtitle: Text(
                            song.artist,
                            style: TextStyle(
                              color: isCurrentSong
                                  ? Theme.of(context)
                                      .colorScheme
                                      .primary
                                      .withOpacity(0.7)
                                  : Theme.of(context)
                                      .colorScheme
                                      .onSurface
                                      .withOpacity(0.6),
                            ),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                UtilFunctions().formatDuration(song.duration),
                                style: TextStyle(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurface
                                      .withOpacity(0.5),
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Icon(Icons.drag_handle, color: Colors.grey),
                            ],
                          ),
                          onTap: () {
                            if (!isCurrentSong) {
                              playerReader.jumpToSong(index);
                            }
                          },
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }

  void _showClearQueueDialog(
      BuildContext context, PlayerNotifier playerReader) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear Queue'),
        content: const Text(
            'Are you sure you want to clear the entire queue? This will stop playback.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              playerReader.clearQueue();
              Navigator.of(context).pop();
            },
            child: const Text('Clear'),
          ),
        ],
      ),
    );
  }
}
