import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/providers/audio_provider.dart';
import 'package:music_player/services/util_functions.dart';
import 'package:music_player/widgets/album_art_widgets.dart';
import 'package:music_player/widgets/audio_player.dart';
import 'package:music_player/widgets/song_options_dialog_folder.dart';

class FolderDetailScreen extends ConsumerWidget {
  final String folderPath;

  const FolderDetailScreen({super.key, required this.folderPath});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final audioWatcher = ref.watch(audioProvider);
    final audioReader = ref.read(audioProvider);

    // Get songs that belong to this folder
    final folderSongs = audioWatcher.getSongsByFolder(folderPath);
    final folderName = UtilFunctions().getFolderName(folderPath);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // Folder Header
          SliverAppBar(
            expandedHeight: 260,
            pinned: true,
            backgroundColor: Colors.green.shade600,
            flexibleSpace: LayoutBuilder(
              builder: (context, constraints) {
                final percent = (constraints.maxHeight - kToolbarHeight) /
                    (260 - kToolbarHeight);

                return FlexibleSpaceBar(
                  title: Opacity(
                    opacity:
                        percent < 0.3 ? 1.0 : 0.0, // only show when collapsed
                    child: Text(
                      folderName,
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
                          Colors.green.shade400,
                          Colors.green.shade700,
                        ],
                      ),
                    ),
                    child: SafeArea(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // Folder Icon
                          Container(
                            width: 100,
                            height: 100,
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.3),
                                  blurRadius: 20,
                                  offset: const Offset(0, 10),
                                ),
                              ],
                            ),
                            child: Icon(
                              Icons.folder_open,
                              size: 50,
                              color: Colors.white.withOpacity(0.9),
                            ),
                          ),
                          const SizedBox(height: 20),
                          // Folder Info
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: Column(
                              children: [
                                Text(
                                  folderName,
                                  style: const TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  '${folderSongs.length} ${folderSongs.length > 1 ? 'songs' : 'song'}',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    color: Colors.white70,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  folderPath,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Colors.white60,
                                  ),
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          // Action Buttons
          SliverToBoxAdapter(
            child: Container(
              margin: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: folderSongs.isNotEmpty
                              ? () {
                                  // Play first song of the folder
                                  audioReader.setSong(folderSongs.first.path);
                                }
                              : null,
                          icon: const Icon(Icons.play_arrow),
                          label: const Text('Play All'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green.shade600,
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
                          onPressed: folderSongs.isNotEmpty
                              ? () {
                                  // Shuffle play
                                  final shuffled = [...folderSongs]..shuffle();
                                  audioReader.setSong(shuffled.first.path);
                                }
                              : null,
                          icon: const Icon(Icons.shuffle),
                          label: const Text('Shuffle'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green.shade100,
                            foregroundColor: Colors.green.shade700,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Folder Actions
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => _showFolderInfo(context),
                      icon: const Icon(Icons.info_outline),
                      label: const Text('Folder Info'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.green.shade600,
                        side: BorderSide(color: Colors.green.shade600),
                        padding: const EdgeInsets.symmetric(vertical: 12),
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
          folderSongs.isEmpty
              ? const SliverToBoxAdapter(
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.all(50),
                      child: Column(
                        children: [
                          Icon(
                            Icons.folder_off,
                            size: 64,
                            color: Colors.grey,
                          ),
                          SizedBox(height: 16),
                          Text(
                            'No songs found in this folder',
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
                      final song = folderSongs[index];
                      final isCurrentSong =
                          audioWatcher.currentSong == song.path;
                      final fileName = UtilFunctions().getFileName(song.path);

                      return Container(
                        decoration: BoxDecoration(
                          color: isCurrentSong
                              ? Colors.green.shade50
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
                                  ? Colors.green.shade600
                                  : Colors.grey.shade300,
                              borderRadius: BorderRadius.circular(8),
                              border: isCurrentSong
                                  ? Border.all(
                                      color: Colors.green.shade600,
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
                                  ? Colors.green.shade700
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
                                      ? Colors.green.shade500
                                      : Colors.grey.shade600,
                                ),
                              ),
                              Text(
                                fileName,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.grey.shade500,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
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
                                onPressed: () => showSongOptionsFolder(
                                    context, song, audioReader, audioWatcher),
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
                    childCount: folderSongs.length,
                  ),
                ),
        ],
      ),
      bottomNavigationBar:
          const MusicPlayer(),
    );
  }

  void _showFolderInfo(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Folder Information'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Path: $folderPath'),
            const SizedBox(height: 8),
            Text('Name: ${UtilFunctions().getFolderName(folderPath)}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}
