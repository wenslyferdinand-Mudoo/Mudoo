import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

/// ============================================
/// SECTION HEADER WIDGET - MUDOO
/// ============================================
/// En-tête de section réutilisable avec titre,
/// icône optionnelle et action

class SectionHeader extends StatelessWidget {
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;
  final IconData? icon;
  final bool showDivider;

  const SectionHeader({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
    this.icon,
    this.showDivider = true,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showDivider)
          const Divider(height: 1, color: MudooTheme.outline),
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: MudooTheme.spaceMd,
            vertical: MudooTheme.spaceLg,
          ),
          child: Row(
            children: [
              if (icon != null) ...[
                Container(
                  padding: const EdgeInsets.all(MudooTheme.spaceSm),
                  decoration: BoxDecoration(
                    color: MudooTheme.accent.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(MudooTheme.radiusSm),
                  ),
                  child: Icon(
                    icon,
                    size: 18,
                    color: MudooTheme.accent,
                  ),
                ),
                const SizedBox(width: MudooTheme.spaceSm),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: MudooTheme.onBackground,
                      ),
                    ),
                    if (showDivider)
                      Container(
                        margin: const EdgeInsets.only(top: 4),
                        width: 40,
                        height: 3,
                        decoration: BoxDecoration(
                          gradient: MudooTheme.accentGradient,
                          borderRadius: BorderRadius.circular(1.5),
                        ),
                      ),
                  ],
                ),
              ),
              if (actionLabel != null)
                TextButton(
                  onPressed: onAction,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        actionLabel!,
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: MudooTheme.accent,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.arrow_forward_rounded,
                        size: 16,
                        color: MudooTheme.accent,
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Simple section title without divider
class SectionTitle extends StatelessWidget {
  final String title;
  final IconData? icon;

  const SectionTitle({
    super.key,
    required this.title,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: MudooTheme.spaceMd,
        vertical: MudooTheme.spaceSm,
      ),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(
              icon,
              size: 20,
              color: MudooTheme.accent,
            ),
            const SizedBox(width: MudooTheme.spaceSm),
          ],
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: MudooTheme.onBackground,
            ),
          ),
        ],
      ),
    );
  }
}
