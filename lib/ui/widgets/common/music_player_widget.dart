import 'package:flutter/material.dart';
import 'mini_player_widget.dart';

enum PlayerWidgetVariant { full, mini }

class MusicPlayerWidget extends StatelessWidget {
  final PlayerWidgetVariant variant;
  const MusicPlayerWidget({super.key, required this.variant});

  @override
  Widget build(BuildContext context) {
    if (variant == PlayerWidgetVariant.mini) {
      return const MiniPlayer();
    }
    // Full player is usually a screen, but for preview we show a placeholder
    return Container(
      height: 200,
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Center(
        child: Text('Full Player Preview', style: TextStyle(color: Colors.white)),
      ),
    );
  }
}
