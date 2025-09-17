// ignore_for_file: use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:logger/logger.dart';
import 'package:share_plus/share_plus.dart';
import 'package:music_player/models/audio_file.dart';
import 'package:music_player/models/playlist_model.dart';
import 'package:music_player/providers/playlist_manager.dart';

class UtilFunctions {
  static const MethodChannel channel = MethodChannel('audio_scanner');
  Logger logger = Logger();

  String formatDuration(int milliseconds) {
    final duration = Duration(milliseconds: milliseconds);
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  String formatDurationFromDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);

    if (hours > 0) {
      return '$hours:${twoDigits(minutes)}:${twoDigits(seconds)}';
    } else {
      return '${twoDigits(minutes)}:${twoDigits(seconds)}';
    }
  }

  IconData getGenreIcon(String genreName) {
    final genre = genreName.toLowerCase();

    if (genre.contains('rock')) return Icons.music_note;
    if (genre.contains('pop')) return Icons.star;
    if (genre.contains('jazz')) return Icons.piano;
    if (genre.contains('classical')) return Icons.music_note;
    if (genre.contains('hip hop') || genre.contains('rap')) return Icons.mic;
    if (genre.contains('country')) return Icons.landscape;
    if (genre.contains('electronic') || genre.contains('techno')) {
      return Icons.equalizer;
    }
    if (genre.contains('blues')) return Icons.sentiment_very_dissatisfied;
    if (genre.contains('folk')) return Icons.nature_people;
    if (genre.contains('reggae')) return Icons.waves;
    if (genre.contains('metal')) return Icons.flash_on;
    if (genre.contains('punk')) return Icons.whatshot;

    return Icons.library_music; // Default icon
  }

  String formatFileSize(int bytes) {
    if (bytes < 1024) return '${bytes}B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)}KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)}MB';
  }

  String getFolderName(String folderPath) {
    return folderPath.split('/').last;
  }

  String getFileName(String filePath) {
    return filePath.split('/').last;
  }

  IconData getFileTypeIcon(String fileName) {
    final extension = fileName.toLowerCase().split('.').last;

    switch (extension) {
      case 'mp3':
        return Icons.audiotrack;
      case 'flac':
        return Icons.high_quality;
      case 'wav':
        return Icons.graphic_eq;
      case 'm4a':
      case 'aac':
        return Icons.music_note;
      case 'ogg':
        return Icons.audio_file;
      default:
        return Icons.music_note;
    }
  }

  void shareSong(BuildContext context, AudioFile song) async {
    try {
      // Option 1: Share song file (if you want to share the actual file)
      // await Share.shareXFiles([XFile(song.path)], text: 'Check out this song: ${song.title} by ${song.artist}');

      // Option 2: Share song information (more common approach)
      final String shareText = '''
🎵 ${song.title}
👤 ${song.artist}
💿 ${song.album}

Shared from Music App
''';

      await SharePlus.instance
          .share(ShareParams(files: [XFile(song.path)], text: shareText));
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error sharing song: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<Uint8List?> getAlbumArtBytes(String uri) async {
    try {
      final bytes =
          await channel.invokeMethod('getAlbumArtBytes', {'uri': uri});
      return bytes;
    } catch (e) {
      debugPrint("Error fetching album art: $e");
      return null;
    }
  }

  String? getPlaylistAlbumArt(PlayListModel playlist) {
    logger.i('Getting album art for playlist: ${playlist.name}');
    final audioFiles =
        PlaylistManager.instance.getPlaylistAudioFiles(playlist.id.toString());
    if (audioFiles.isNotEmpty) {
      logger.i('Found album art for playlist: ${playlist.name}');
      logger.i('Album art path: ${audioFiles.first.albumArt}');
      return audioFiles.first.albumArt;
    }
    return null;
  }
}
