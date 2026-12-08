// cspell:disable
import 'dart:io';

import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

/// Artwork partagé des pistes.
/// Utilise la pochette locale lorsqu'elle existe et le logo Mudoo sinon.
class TrackArtwork extends StatelessWidget {
  final String? artworkPath;
  final double size;
  final double borderRadius;

  const TrackArtwork({
    super.key,
    required this.artworkPath,
    this.size = 48,
    this.borderRadius = 12,
  });

  @override
  Widget build(BuildContext context) {
    final path = artworkPath?.trim();

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: SizedBox(
        width: size,
        height: size,
        child: path == null || path.isEmpty
            ? _buildFallback()
            : Image.file(
                File(path),
                width: size,
                height: size,
                fit: BoxFit.cover,
                cacheWidth: (size * MediaQuery.devicePixelRatioOf(context))
                    .round()
                    .clamp(1, 2048)
                    .toInt(),
                errorBuilder: (_, _, _) => _buildFallback(),
              ),
      ),
    );
  }

  Widget _buildFallback() {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: MudooTheme.accentGradient,
      ),
      child: Padding(
        padding: EdgeInsets.all(size * 0.16),
        child: Image.asset(
          'assets/icon/app_icon.png',
          fit: BoxFit.contain,
          errorBuilder: (_, _, _) => const Icon(
            Icons.music_note_rounded,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}
