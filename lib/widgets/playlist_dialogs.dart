// ignore_for_file: use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:logger/logger.dart';
import 'package:music_player/models/audio_file.dart';
import 'package:music_player/models/playlist_model.dart';
import 'package:music_player/providers/playlist_manager.dart';

Future<bool> showEditPlaylistDialog(
    BuildContext context, PlayListModel playlist,
    {VoidCallback? onPlaylistUpdated}) async {
  final Logger logger = Logger();
  final TextEditingController nameController =
      TextEditingController(text: playlist.name);
  final TextEditingController descriptionController =
      TextEditingController(text: playlist.description);

  final formKey = GlobalKey<FormState>();

  bool success = false;

  await showDialog(
    context: context,
    builder: (BuildContext context) {
      return StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: const Text('Edit Playlist'),
            content: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nameController,
                    decoration: const InputDecoration(
                      labelText: 'Playlist Name',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.queue_music),
                    ),
                    maxLength: 50,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Please enter a playlist name';
                      }
                      if (value.trim().length < 3) {
                        return 'Name must be at least 3 characters';
                      }
                      return null;
                    },
                    onChanged: (_) {
                      setState(() {
                        formKey.currentState?.validate();
                      });
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: descriptionController,
                    decoration: const InputDecoration(
                      labelText: 'Description',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.description),
                    ),
                    maxLines: 2,
                    maxLength: 200,
                    validator: (value) {
                      if (value != null &&
                          value.trim().isNotEmpty &&
                          value.trim().length < 3) {
                        return 'Description must be at least 3 characters';
                      }
                      return null;
                    },
                    onChanged: (_) {
                      setState(() {
                        formKey.currentState?.validate();
                      });
                    },
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () async {
                  if (formKey.currentState?.validate() != true) {
                    return;
                  }

                  final name = nameController.text.trim();

                  Navigator.pop(context);

                  success = await PlaylistManager.instance.updatePlaylist(
                    playlist.id.toString(),
                    name: name,
                    description: descriptionController.text.trim(),
                  );

                  if (success) {
                    logger.i('Playlist updated: $name');

                    // Call the callback to refresh the parent UI
                    onPlaylistUpdated?.call();

                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Playlist updated successfully'),
                        backgroundColor: Colors.green,
                      ),
                    );
                  } else {
                    logger.e('Failed to update playlist: $name');
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                            'Failed to update playlist. Name might already exist.'),
                        backgroundColor: Colors.red,
                      ),
                    );
                  }
                },
                child: const Text('Save'),
              ),
            ],
          );
        },
      );
    },
  );
  return success;
}

Future<bool> showDeleteConfirmation(
    BuildContext context, PlayListModel playlist) async {
  Logger logger = Logger();

  // Use showDialog with return value instead of local variable
  final bool? result = await showDialog<bool>(
    context: context,
    builder: (BuildContext dialogContext) {
      return AlertDialog(
        title: const Text('Delete Playlist'),
        content: Text(
            'Are you sure you want to delete "${playlist.name}"? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              // Close dialog and return true to indicate user confirmed
              Navigator.of(dialogContext).pop(true);
            },
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      );
    },
  );

  // If user didn't confirm, return false
  if (result != true) {
    logger.i('Delete cancelled by user');
    return false;
  }

  // User confirmed, now perform the deletion
  try {
    final success =
        await PlaylistManager.instance.deletePlaylist(playlist.id.toString());

    logger.i('Delete action completed: $success in showDeleteConfirmation');

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Playlist deleted successfully'),
          backgroundColor: Colors.green,
        ),
      );
      return true; // Return true to trigger UI refresh
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cannot delete this playlist'),
          backgroundColor: Colors.red,
        ),
      );
      return false;
    }
  } catch (e) {
    logger.e('Error during deletion: $e');
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Error deleting playlist: $e'),
        backgroundColor: Colors.red,
      ),
    );
    return false;
  }
}

Future<bool> removeFromPlaylist(
    BuildContext context, PlayListModel playlist, AudioFile audioFile) async {
  final success = await PlaylistManager.instance
      .removeFromPlaylist(playlist.id.toString(), audioFile.id);

  if (success) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Removed "${audioFile.title}" from playlist'),
        backgroundColor: Colors.green,
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () async {
            await PlaylistManager.instance
                .addToPlaylist(playlist.id.toString(), audioFile);
            // _refreshPlaylist(context);
          },
        ),
      ),
    );
    return true;
  } else {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Failed to remove song from playlist'),
        backgroundColor: Colors.red,
      ),
    );
    return false;
  }
}

void _refreshPlaylist(BuildContext context) {
  // Use Navigator to find the PlaylistDetailScreen's state and call its refresh method.
  // This assumes PlaylistDetailScreen is a StatefulWidget and exposes a static refresh method or similar.
  // Alternatively, use a provider or state management solution for better architecture.

  // Example using InheritedWidget or Provider (recommended):
  // Provider.of<PlaylistDetailProvider>(context, listen: false).refresh();

  // If you use setState in PlaylistDetailScreen, you can use a callback or event.
  // For now, just pop and push to force a refresh (not optimal, but works for simple cases):
  Navigator.pop(context);
  // Optionally, you can push the PlaylistDetailScreen again or trigger a rebuild via a state management solution.
}
