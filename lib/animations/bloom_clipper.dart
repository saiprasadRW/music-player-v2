// Custom clipper for the bloom transition effect
import 'dart:math' as math;
import 'package:flutter/material.dart';

class BloomClipper extends CustomClipper<Path> {
  final double animationValue;

  BloomClipper(this.animationValue);

  @override
  Path getClip(Size size) {
    final path = Path();

    // Calculate the maximum distance from bottom right corner to any corner
    final maxDistance =
        math.sqrt(size.width * size.width + size.height * size.height);

    // Start point: bottom right corner
    final center = Offset(size.width, size.height);

    // Calculate current radius based on animation progress
    final currentRadius = maxDistance * animationValue;

    if (animationValue == 0) {
      // At the start, clip everything (invisible)
      return path;
    } else if (animationValue == 1) {
      // At the end, show everything
      path.addRect(Rect.fromLTWH(0, 0, size.width, size.height));
      return path;
    } else {
      // During animation, create expanding circle from bottom right
      path.addOval(
        Rect.fromCircle(
          center: center,
          radius: currentRadius,
        ),
      );
      return path;
    }
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) {
    return oldClipper is BloomClipper &&
        oldClipper.animationValue != animationValue;
  }
}
