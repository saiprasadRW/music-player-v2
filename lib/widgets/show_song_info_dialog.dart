import 'package:flutter/material.dart';
import 'package:music_player/models/audio_file.dart';
import 'package:music_player/services/util_functions.dart';
import "package:path/path.dart" as path;

void showSongInfoDialog(BuildContext context, AudioFile song) {
  showDialog(
    context: context,
    builder: (BuildContext context) {
      return AlertDialog(
        title: const Text('Song Information'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              buildInfoRow('Title', song.title),
              buildInfoRow('Artist', song.artist),
              buildInfoRow('Album', song.album),
              buildInfoRow('File Name', path.basename(song.path)),
              buildInfoRow('File Path', song.path),
              buildInfoRow(
                  'Duration', UtilFunctions().formatDuration(song.duration)),
              buildInfoRow(
                  'File Size', UtilFunctions().formatFileSize(song.size)),
              buildInfoRow('Format', path.extension(song.path).toUpperCase()),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      );
    },
  );
}

Widget buildInfoRow(String label, String value) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 80,
          child: Text(
            '$label:',
            style: const TextStyle(
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              color: Colors.grey[700],
            ),
          ),
        ),
      ],
    ),
  );
}
