import 'package:flutter/material.dart';
import '../../core/services/haptic_service.dart';

/// ============================================
/// MUDOO INK WELL — Tapable avec retour haptique
/// ============================================
/// Remplace GestureDetector / InkWell partout dans
/// l'app pour garantir un retour tactile cohérent.

class MudooInkWell extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final HapticType hapticType;
  final BorderRadius? borderRadius;
  final Color? splashColor;
  final Color? highlightColor;

  const MudooInkWell({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.hapticType = HapticType.light,
    this.borderRadius,
    this.splashColor,
    this.highlightColor,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap == null
            ? null
            : () {
                HapticService().feedback(hapticType);
                onTap!();
              },
        onLongPress: onLongPress == null
            ? null
            : () {
                HapticService().feedback(HapticType.heavy);
                onLongPress!();
              },
        borderRadius: borderRadius ?? BorderRadius.circular(8),
        splashColor: splashColor,
        highlightColor: highlightColor,
        child: child,
      ),
    );
  }
}

/// Bouton icône avec haptic intégré
class MudooIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onPressed;
  final Color? color;
  final double size;
  final HapticType hapticType;
  final String? tooltip;

  const MudooIconButton({
    super.key,
    required this.icon,
    this.onPressed,
    this.color,
    this.size = 24,
    this.hapticType = HapticType.light,
    this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: Icon(icon, color: color, size: size),
      tooltip: tooltip,
      onPressed: onPressed == null
          ? null
          : () {
              HapticService().feedback(hapticType);
              onPressed!();
            },
    );
  }
}
