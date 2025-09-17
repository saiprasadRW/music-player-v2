// Flutter widget to display album art with proper error handling
import 'dart:io';
import 'dart:typed_data';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:logger/logger.dart';
import 'package:music_player/services/util_functions.dart';

Widget buildAlbumArtSmall(String? albumArtUrl, {double size = 50.0}) {
  return buildAlbumArt(albumArtUrl, size: size);
}

Widget buildAlbumArtMedium(String? albumArtUrl, {double size = 100.0}) {
  return buildAlbumArt(albumArtUrl, size: size);
}

Widget buildAlbumArtLarge(String? albumArtUrl, {double size = 150.0}) {
  return buildAlbumArt(albumArtUrl, size: size);
}

Widget buildAlbumArtXL(String? albumArtUrl, {double size = 200.0}) {
  return buildAlbumArt(albumArtUrl, size: size);
}

Widget buildAlbumArtXXL(String? albumArtUrl, {double size = 250.0}) {
  return buildAlbumArt(albumArtUrl, size: size);
}

// Shared implementation for all sizes
Widget buildAlbumArt(String? albumArtUrl, {required double size}) {
  Logger logger = Logger();
  if (albumArtUrl == null || albumArtUrl.isEmpty) {
    logger.e("Album art URL is null or empty");
    return _defaultAlbumArt(size);
  }

  // Handle content:// URIs by showing default image
  if (albumArtUrl.startsWith('content://')) {
    return FutureBuilder<Uint8List?>(
      future: UtilFunctions().getAlbumArtBytes(albumArtUrl),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _loadingAlbumArt(size);
        }
        if (snapshot.hasData && snapshot.data != null) {
          return ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.memory(
              snapshot.data!,
              width: size,
              height: size,
              fit: BoxFit.cover,
            ),
          );
        }
        return _defaultAlbumArt(size);
      },
    );
  }

  logger.i("Loading album art from URL: $albumArtUrl");

  // Handle file:// URIs and HTTP URLs
  return SizedBox(
    width: size,
    height: size,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: albumArtUrl.startsWith('file://')
          ? Image.file(
              File(albumArtUrl.replaceFirst('file://', '')),
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return _defaultAlbumArt(size);
              },
            )
          : CachedNetworkImage(
              imageUrl: albumArtUrl,
              fit: BoxFit.cover,
              placeholder: (context, url) => _loadingAlbumArt(size),
              errorWidget: (context, url, error) => _defaultAlbumArt(size),
            ),
    ),
  );
}

Widget _defaultAlbumArt(double size) => Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.grey[300],
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(
        Icons.music_note,
        size: (size.isFinite) ? size * 0.6 : 30.0,
        color: Colors.grey[600],
      ),
    );

Widget _loadingAlbumArt(double size) => Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      child: const CircularProgressIndicator(strokeWidth: 2),
    );

Widget buildUrlAlbumArt(String url, double size) {
  if (url.startsWith('file://')) {
    return Image.file(File(url.replaceFirst('file://', '')),
        width: size, height: size, fit: BoxFit.cover);
  }
  return Image.network(url, width: size, height: size, fit: BoxFit.cover);
}
