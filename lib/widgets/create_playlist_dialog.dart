// ignore_for_file: use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:music_player/models/audio_file.dart';
import 'package:music_player/providers/playlist_manager.dart';

void createPlaylistDialog(BuildContext context, AudioFile song) {
  final TextEditingController nameController = TextEditingController();
  final TextEditingController descController = TextEditingController();
  final ValueNotifier<String?> nameError = ValueNotifier<String?>(null);

  nameController.addListener(() {
    if (nameController.text.trim().isNotEmpty && nameError.value != null) {
      nameError.value = null;
    }
  });

  showDialog(
    context: context,
    builder: (BuildContext context) {
      return AlertDialog(
        title: const Text('Create New Playlist'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ValueListenableBuilder<String?>(
              valueListenable: nameError,
              builder: (context, errorText, child) {
                return TextField(
                  controller: nameController,
                  decoration: InputDecoration(
                    hintText: 'Enter playlist name',
                    border: const OutlineInputBorder(),
                    errorText: errorText,
                  ),
                  autofocus: true,
                );
              },
            ),
            const SizedBox(height: 12),
            TextField(
              controller: descController,
              decoration: const InputDecoration(
                hintText: 'Enter playlist description (optional)',
                border: OutlineInputBorder(),
              ),
              maxLines: 2,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (nameController.text.trim().isEmpty) {
                nameError.value = 'Playlist name cannot be empty';
                return;
              } else {
                nameError.value = null;
              }
              Navigator.pop(context);
              int? playlistId = await PlaylistManager.instance.createPlaylist(
                nameController.text.trim(),
                description: descController.text.trim(),
              );
              if (playlistId != null) {
                PlaylistManager.instance
                    .addToPlaylist(playlistId.toString(), song);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                        'Created "${nameController.text.trim()}" and added "${song.title}"'),
                    backgroundColor: Colors.green,
                  ),
                );
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Failed to create playlist'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            child: const Text('Create'),
          ),
        ],
      );
    },
  );
}
