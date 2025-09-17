import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:logger/logger.dart';
import 'package:music_player/services/util_functions.dart';
import 'package:palette_generator/palette_generator.dart';

class ColorUtilFunctions {
  Future<List<Color>> extractColorsFromAlbumArt(dynamic albumArt) async {
    try {
      if (albumArt.isNotEmpty) {
        ImageProvider? imageProvider;

        if (albumArt.startsWith('content://')) {
          final bytes = await UtilFunctions().getAlbumArtBytes(albumArt);
          if (bytes != null) {
            imageProvider = MemoryImage(bytes);
          }
        } else if (albumArt.startsWith('file://')) {
          imageProvider = FileImage(File(albumArt.replaceFirst('file://', '')));
        } else {
          imageProvider = AssetImage(albumArt);
        }

        if (imageProvider != null) {
          final PaletteGenerator paletteGenerator =
              await PaletteGenerator.fromImageProvider(imageProvider);

          final Color dominantColor =
              paletteGenerator.dominantColor?.color ?? Colors.red.shade600;
          final Color accentColor = paletteGenerator.vibrantColor?.color ??
              paletteGenerator.mutedColor?.color ??
              dominantColor.withOpacity(0.8);
          return [dominantColor, accentColor];
        }
      }
    } catch (fallbackError) {
      Logger().e("Fallback color extraction also failed: $fallbackError");
    }
    // Always return a default color list if extraction fails
    return [Colors.red.shade600, Colors.red.shade600.withOpacity(0.8)];
  }

  Future<List<Color>> extractColorsFromAlbumArtImage(Uint8List albumArt) async {
    try {
      if (albumArt.isNotEmpty) {
        ImageProvider? imageProvider;

        if (albumArt.isNotEmpty) {
          imageProvider = MemoryImage(albumArt);
        }

        if (imageProvider != null) {
          final PaletteGenerator paletteGenerator =
              await PaletteGenerator.fromImageProvider(imageProvider);

          final Color dominantColor =
              paletteGenerator.dominantColor?.color ?? Colors.red.shade600;
          final Color accentColor = paletteGenerator.vibrantColor?.color ??
              paletteGenerator.mutedColor?.color ??
              dominantColor.withOpacity(0.8);
          return [dominantColor, accentColor];
        }
      }
    } catch (fallbackError) {
      Logger().e("Fallback color extraction also failed: $fallbackError");
    }
    // Always return a default color list if extraction fails
    return [Colors.red.shade600, Colors.red.shade600.withOpacity(0.8)];
  }

  Color getTextColor(Color backgroundColor) {
    // Calculate the luminance of the background color
    double luminance = backgroundColor.computeLuminance();
    // Logger().d('Luminance: $luminance');
    return luminance > 0.75 ? Colors.black : Colors.white;
  }

  Color getSubTextColor(Color backgroundColor) {
    // Calculate the luminance of the background color
    double luminance = backgroundColor.computeLuminance();
    return luminance > 0.75 ? Colors.black87 : Colors.white70;
  }
}
