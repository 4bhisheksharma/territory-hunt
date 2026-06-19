import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:territory_hunt/core/widgets/user_avatar.dart';

/// Map marker: circular avatar with optional heading pointer.
class AvatarHeadingMarker extends StatelessWidget {
  const AvatarHeadingMarker({
    super.key,
    this.photoUrl,
    required this.initials,
    required this.color,
    this.headingDegrees,
    this.size = 44,
  });

  final String? photoUrl;
  final String initials;
  final Color color;
  final double? headingDegrees;
  final double size;

  @override
  Widget build(BuildContext context) {
    final heading = headingDegrees ?? 0;

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Transform.rotate(
            angle: heading * math.pi / 180,
            child: Align(
              alignment: Alignment.topCenter,
              child: Icon(
                Icons.navigation,
                size: size * 0.38,
                color: color,
              ),
            ),
          ),
          UserAvatar(
            photoUrl: photoUrl,
            initials: initials,
            color: color,
            radius: size * 0.36,
          ),
        ],
      ),
    );
  }
}
