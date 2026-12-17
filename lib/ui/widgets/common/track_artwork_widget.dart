// cspell:disable
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';

import '../../../data/repositories/artwork_repository.dart';

/// ============================================================
/// TrackArtwork — Widget cover unifié (Bibliothèque, Home, Now Playing)
/// ============================================================
///
/// - Lit depuis ArtworkRepository (cache mémoire + ValueNotifier)
/// - Déclenche la résolution async si pas encore en cache
/// - Aucun rebuild global — seul ce widget se met à jour
/// - Fallback : gradient Mudoo + icône note de musique
class TrackArtwork extends StatefulWidget {
  final String trackId;

  /// Path direct depuis AudioTrack.albumArtPath (fallback si pas de custom cover)
  final String? albumArtPath;

  final double size;
  final BorderRadius? borderRadius;

  /// Widget affiché en attendant la résolution (null = placeholder par défaut)
  final Widget? placeholder;

  const TrackArtwork({
    super.key,
    required this.trackId,
    this.albumArtPath,
    required this.size,
    this.borderRadius,
    this.placeholder,
  });

  @override
  State<TrackArtwork> createState() => _TrackArtworkState();
}

class _TrackArtworkState extends State<TrackArtwork> {
  final _repo = ArtworkRepository();

  @override
  void initState() {
    super.initState();
    _triggerResolve();
  }

  @override
  void didUpdateWidget(TrackArtwork old) {
    super.didUpdateWidget(old);
    if (old.trackId != widget.trackId ||
        old.albumArtPath != widget.albumArtPath) {
      _triggerResolve();
    }
  }

  void _triggerResolve() {
    if (!_repo.isResolved(widget.trackId)) {
      unawaited(
        _repo.resolve(widget.trackId, albumArtPath: widget.albumArtPath),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String?>(
      valueListenable: _repo.notifierFor(widget.trackId),
      builder: (context, path, _) => _buildImage(context, path),
    );
  }

  Widget _buildImage(BuildContext context, String? path) {
    final radius =
        widget.borderRadius ?? BorderRadius.circular(8);
    final fallback = widget.placeholder ?? _defaultPlaceholder(context, radius);

    if (path == null || path.isEmpty) return fallback;

    return ClipRRect(
      borderRadius: radius,
      child: Image.file(
        File(path),
        width: widget.size,
        height: widget.size,
        fit: BoxFit.cover,
        cacheWidth: (widget.size * 2).toInt(),
        cacheHeight: (widget.size * 2).toInt(),
        errorBuilder: (_, __, ___) => fallback,
      ),
    );
  }

  Widget _defaultPlaceholder(BuildContext context, BorderRadius radius) {
    return Container(
      width: widget.size,
      height: widget.size,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF6C3CF7), Color(0xFFB04CF7)],
        ),
        borderRadius: radius,
      ),
      child: Icon(
        Icons.music_note_rounded,
        color: Colors.white.withAlpha(200),
        size: widget.size * 0.4,
      ),
    );
  }
}
