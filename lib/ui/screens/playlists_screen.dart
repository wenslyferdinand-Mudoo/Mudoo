import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/services/haptic_service.dart';
import '../../core/services/play_history_service.dart';
import '../../localization/app_localizations.dart';
import '../../models/audio_track.dart';
import '../../models/playlist_model.dart';
import '../../providers/library_provider.dart';
import '../../providers/playlist_provider.dart';
import '../../providers/quick_playlists_provider.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/theme_extensions.dart';
import 'playlist_detail_screen.dart';

// ─── Neon palette ─────────────────────────────────────────────────────────────
const Color _kOrange = Color(0xFFFF7043);

// System playlist accent colors
const List<List<Color>> _kSysGradients = [
  [Color(0xFF00C897), Color(0xFF00A67C)], // 0 — favorites
  [Color(0xFF00D1FF), Color(0xFF0099CC)], // 1 — recently added
  [Color(0xFF8B7EF0), Color(0xFF6C5CE7)], // 2 — recently played
  [Color(0xFFFF6B9D), Color(0xFFE91E8C)], // 3 — top tracks
  [Color(0xFFFF9800), Color(0xFFE65100)], // 4 — never played
  [Color(0xFF2196F3), Color(0xFF0D47A1)], // 5 — long tracks
];

// ─────────────────────────────────────────────────────────────────────────────
/// Écran de gestion des playlists Mudoo.
/// Playlists système + playlists utilisateur + création / édition / suppression.
// ─────────────────────────────────────────────────────────────────────────────
class PlaylistsScreen extends ConsumerStatefulWidget {
  const PlaylistsScreen({super.key});

  @override
  ConsumerState<PlaylistsScreen> createState() => _PlaylistsScreenState();
}

class _PlaylistsScreenState extends ConsumerState<PlaylistsScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _shimmerCtrl;

  // ── Navigation ───────────────────────────────────────────────

  void _openSystemPlaylist(_SysPlaylist sp) {
    final libState = ref.read(libraryProvider);
    final history = PlayHistoryService();

    List<AudioTrack> tracks;
    Color color;
    switch (sp.id) {
      case 'sys_fav':
        final favIds = history.favoriteTrackIds.toSet();
        tracks = libState.tracks.where((t) => favIds.contains(t.id)).toList();
        color = _kSysGradients[0][0];
      case 'sys_added':
        final sorted = [...libState.tracks]
          ..sort(
            (a, b) => (b.lastModified ?? DateTime(0)).compareTo(
              a.lastModified ?? DateTime(0),
            ),
          );
        tracks = sorted.take(30).toList();
        color = _kSysGradients[1][0];
      case 'sys_recent':
        final recentIds = history.recentTrackIds;
        final trackMap = {for (final t in libState.tracks) t.id: t};
        tracks = recentIds
            .map((id) => trackMap[id])
            .whereType<AudioTrack>()
            .take(30)
            .toList();
        color = _kSysGradients[2][0];
      case 'sys_top':
        final sorted = [...libState.tracks]
          ..sort(
            (a, b) => history
                .getPlayCount(b.id)
                .compareTo(history.getPlayCount(a.id)),
          );
        tracks = sorted.take(30).toList();
        color = _kSysGradients[3][0];
      case 'sys_never':
        final quick = ref.read(quickPlaylistsProvider);
        tracks = quick.neverPlayed;
        color = _kSysGradients[4][0];
      case 'sys_long':
        final quick = ref.read(quickPlaylistsProvider);
        tracks = quick.longTracks;
        color = _kSysGradients[5][0];
      default:
        tracks = [];
        color = _kSysGradients[0][0];
    }

    HapticService().tap();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PlaylistDetailScreen(
          title: sp.name,
          icon: sp.icon,
          color: color,
          tracks: tracks,
        ),
      ),
    );
  }

  void _openUserPlaylist(Playlist playlist) {
    HapticService().tap();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PlaylistDetailScreen(
          title: playlist.name,
          icon: Icons.playlist_play_rounded,
          color: MudooTheme.accent,
          tracks: playlist.tracks,
          userPlaylist: playlist,
        ),
      ),
    );
  }

  // System playlists built dynamically with localized names
  List<_SysPlaylist> _buildSystemPlaylists(AppLocalizations l10n) => [
    _SysPlaylist(
      id: 'sys_fav',
      name: l10n.favorites,
      icon: Icons.favorite_rounded,
      gradientIdx: 0,
    ),
    _SysPlaylist(
      id: 'sys_added',
      name: l10n.playlistRecentlyAdded,
      icon: Icons.add_circle_rounded,
      gradientIdx: 1,
    ),
    _SysPlaylist(
      id: 'sys_recent',
      name: l10n.recentlyPlayed,
      icon: Icons.history_rounded,
      gradientIdx: 2,
    ),
    _SysPlaylist(
      id: 'sys_top',
      name: l10n.playlistTopTracks,
      icon: Icons.trending_up_rounded,
      gradientIdx: 3,
    ),
    _SysPlaylist(
      id: 'sys_never',
      name: l10n.neverPlayed,
      icon: Icons.visibility_off_rounded,
      gradientIdx: 4,
    ),
    _SysPlaylist(
      id: 'sys_long',
      name: l10n.moreThanFiveMin,
      icon: Icons.timer_rounded,
      gradientIdx: 5,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _shimmerCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
  }

  @override
  void dispose() {
    _shimmerCtrl.dispose();
    super.dispose();
  }

  // ─── Create dialog ────────────────────────────────────────

  void _showCreateDialog() {
    HapticService().tap();
    final l10n = AppLocalizations.of(context);
    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
          ),
          child: _CreatePlaylistSheet(
            nameCtrl: nameCtrl,
            descCtrl: descCtrl,
            title: l10n.newPlaylist,
            confirmLabel: l10n.save,
            nameLabel: l10n.playlistNameLabel,
            nameHint: l10n.playlistNameHint,
            descLabel: l10n.playlistDescLabel,
            descHint: l10n.playlistDescHint,
            onConfirm: (name, desc) async {
              if (name.trim().isEmpty) return;
              await ref
                  .read(playlistProvider.notifier)
                  .create(name, description: desc.isEmpty ? null : desc);
              HapticService().action();
              if (ctx.mounted) Navigator.pop(ctx);
            },
          ),
        );
      },
    ).whenComplete(() {
      nameCtrl.dispose();
      descCtrl.dispose();
    });
  }

  // ─── Rename / delete menu ─────────────────────────────────

  void _showPlaylistMenu(BuildContext context, Playlist playlist) {
    HapticService().tap();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: context.adaptiveSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(MudooTheme.radiusXl),
        ),
      ),
      builder: (ctx) => _PlaylistMenuSheet(
        playlist: playlist,
        onRename: () {
          Navigator.pop(ctx);
          _showRenameDialog(playlist);
        },
        onDelete: () {
          Navigator.pop(ctx);
          _confirmDelete(playlist);
        },
      ),
    );
  }

  void _showRenameDialog(Playlist playlist) {
    final l10n = AppLocalizations.of(context);
    final nameCtrl = TextEditingController(text: playlist.name);
    final descCtrl = TextEditingController(text: playlist.description ?? '');
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: _CreatePlaylistSheet(
          nameCtrl: nameCtrl,
          descCtrl: descCtrl,
          title: l10n.renamePlaylist,
          confirmLabel: l10n.save,
          nameLabel: l10n.playlistNameLabel,
          nameHint: l10n.playlistNameHint,
          descLabel: l10n.playlistDescLabel,
          descHint: l10n.playlistDescHint,
          onConfirm: (name, desc) async {
            if (name.trim().isEmpty) return;
            await ref
                .read(playlistProvider.notifier)
                .rename(
                  playlist.id,
                  name,
                  description: desc.isEmpty ? null : desc,
                );
            HapticService().action();
            if (ctx.mounted) Navigator.pop(ctx);
          },
        ),
      ),
    );
  }

  Future<void> _confirmDelete(Playlist playlist) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: context.adaptiveSurfaceElevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(MudooTheme.radiusXl),
        ),
        title: Text(
          l10n.deletePlaylist,
          style: TextStyle(
            color: context.adaptiveText,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: Text(
          l10n.deletePlaylistConfirm(playlist.name),
          style: TextStyle(color: context.adaptiveMutedText),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cancel),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: MudooTheme.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(playlistProvider.notifier).delete(playlist.id);
      HapticService().action();
    }
  }

  // ─────────────────────────────────────────────────────────
  //  BUILD
  // ─────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final systemPlaylists = _buildSystemPlaylists(l10n);
    final playlists = ref.watch(playlistProvider);
    final total = systemPlaylists.length + playlists.length;

    return Scaffold(
      backgroundColor: context.adaptiveBackground,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(total, context, l10n),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.only(bottom: MudooTheme.spaceLg),
                children: [
                  // ─ System playlists ─────────────────────
                  ...systemPlaylists.asMap().entries.map((e) {
                    return _SystemPlaylistTile(
                      playlist: e.value,
                      gradientColors: _kSysGradients[e.value.gradientIdx],
                      onTap: () => _openSystemPlaylist(e.value),
                    );
                  }),

                  // ─ Create new playlist ───────────────────
                  _CreatePlaylistTile(
                    label: l10n.createNewPlaylist,
                    onTap: _showCreateDialog,
                  ),

                  // ─ Divider ──────────────────────────────
                  if (playlists.isNotEmpty) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: MudooTheme.spaceMd,
                        vertical: MudooTheme.spaceSm,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Divider(color: context.adaptiveOutline),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: Text(
                              l10n.myPlaylists,
                              style: TextStyle(
                                color: context.adaptiveMutedText,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.5,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Divider(color: context.adaptiveOutline),
                          ),
                        ],
                      ),
                    ),
                    // ─ User playlists ──────────────────────
                    ...playlists.asMap().entries.map((e) {
                      return _UserPlaylistTile(
                        playlist: e.value,
                        colorIndex: e.key,
                        onMoreTap: () => _showPlaylistMenu(context, e.value),
                        onTap: () => _openUserPlaylist(e.value),
                      );
                    }),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(int total, BuildContext context, AppLocalizations l10n) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        MudooTheme.spaceMd,
        MudooTheme.spaceMd,
        MudooTheme.spaceSm,
        MudooTheme.spaceSm,
      ),
      child: Row(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Playlists',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: context.adaptiveText,
                ),
              ),
              Text(
                '$total playlists',
                style: TextStyle(
                  color: context.adaptiveMutedText,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const Spacer(),
          // Create button
          GestureDetector(
            onTap: _showCreateDialog,
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: MudooTheme.accentGradient,
                boxShadow: [
                  BoxShadow(
                    color: MudooTheme.accent.withValues(alpha: 0.4),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Icon(
                Icons.add_rounded,
                color: Colors.white,
                size: 22,
              ),
            ),
          ),
          const SizedBox(width: MudooTheme.spaceSm),
          PopupMenuButton<String>(
            icon: Icon(
              Icons.more_vert_rounded,
              color: context.adaptiveTextOnSurface,
            ),
            color: context.adaptiveSurfaceElevated,
            onSelected: (v) {
              if (v == 'create') _showCreateDialog();
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'create',
                child: Row(
                  children: [
                    const Icon(
                      Icons.playlist_add_rounded,
                      size: 18,
                      color: MudooTheme.accent,
                    ),
                    const SizedBox(width: 8),
                    Text(l10n.newPlaylist),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
/// Tuile playlist système (non-supprimable).
// ─────────────────────────────────────────────────────────────────────────────
class _SystemPlaylistTile extends StatelessWidget {
  final _SysPlaylist playlist;
  final List<Color> gradientColors;
  final VoidCallback onTap;

  const _SystemPlaylistTile({
    required this.playlist,
    required this.gradientColors,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(
        horizontal: MudooTheme.spaceMd,
        vertical: MudooTheme.spaceXs,
      ),
      leading: Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: gradientColors,
          ),
        ),
        child: Icon(playlist.icon, color: Colors.white, size: 24),
      ),
      title: Text(
        playlist.name,
        style: TextStyle(
          color: context.adaptiveText,
          fontWeight: FontWeight.w600,
          fontSize: 15,
        ),
      ),
      subtitle: Text(
        AppLocalizations.of(context).systemPlaylist,
        style: TextStyle(color: context.adaptiveMutedText, fontSize: 12),
      ),
      trailing: Icon(
        Icons.more_vert_rounded,
        color: context.adaptiveMutedText,
        size: 20,
      ),
      onTap: onTap,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
/// Tuile "Créer une nouvelle playlist".
// ─────────────────────────────────────────────────────────────────────────────
class _CreatePlaylistTile extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _CreatePlaylistTile({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(
        horizontal: MudooTheme.spaceMd,
        vertical: MudooTheme.spaceXs,
      ),
      leading: Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_kOrange, Color(0xFFFF3D00)],
          ),
        ),
        child: const Icon(Icons.add_rounded, color: Colors.white, size: 28),
      ),
      title: Text(
        label,
        style: TextStyle(
          color: context.adaptiveText,
          fontWeight: FontWeight.w600,
          fontSize: 15,
        ),
      ),
      onTap: onTap,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
/// Tuile playlist utilisateur.
// ─────────────────────────────────────────────────────────────────────────────
class _UserPlaylistTile extends StatelessWidget {
  final Playlist playlist;
  final int colorIndex;
  final VoidCallback onMoreTap;
  final VoidCallback onTap;

  static const List<List<Color>> _colors = [
    [MudooTheme.accent, Color(0xFF8B5CF6)],
    [Color(0xFF00D1FF), Color(0xFF0099CC)],
    [Color(0xFFFF6B9D), Color(0xFFE91E8C)],
    [Color(0xFF00C897), Color(0xFF00896E)],
    [Color(0xFFFFB800), Color(0xFFFF8C00)],
  ];

  const _UserPlaylistTile({
    required this.playlist,
    required this.colorIndex,
    required this.onMoreTap,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = _colors[colorIndex % _colors.length];
    final count = playlist.trackCount;

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(
        horizontal: MudooTheme.spaceMd,
        vertical: MudooTheme.spaceXs,
      ),
      leading: Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: colors,
          ),
          boxShadow: [
            BoxShadow(color: colors[0].withValues(alpha: 0.3), blurRadius: 8),
          ],
        ),
        child: Center(
          child: Text(
            playlist.name.isNotEmpty ? playlist.name[0].toUpperCase() : '?',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
      title: Text(
        playlist.name,
        style: TextStyle(
          color: context.adaptiveText,
          fontWeight: FontWeight.w600,
          fontSize: 15,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Builder(
        builder: (ctx) {
          final l = AppLocalizations.of(ctx);
          return Text(
            count == 0 ? l.playlistEmpty : l.playlistSongsCount(count),
            style: TextStyle(color: context.adaptiveMutedText, fontSize: 12),
          );
        },
      ),
      trailing: GestureDetector(
        onTap: onMoreTap,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Icon(
            Icons.more_vert_rounded,
            color: context.adaptiveMutedText,
            size: 20,
          ),
        ),
      ),
      onTap: onTap,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
/// Bottom sheet — créer / renommer playlist.
// ─────────────────────────────────────────────────────────────────────────────
class _CreatePlaylistSheet extends StatefulWidget {
  final TextEditingController nameCtrl;
  final TextEditingController descCtrl;
  final String title;
  final String confirmLabel;
  final Future<void> Function(String name, String desc) onConfirm;

  final String nameLabel;
  final String nameHint;
  final String descLabel;
  final String descHint;

  const _CreatePlaylistSheet({
    required this.nameCtrl,
    required this.descCtrl,
    required this.onConfirm,
    required this.title,
    required this.confirmLabel,
    required this.nameLabel,
    required this.nameHint,
    required this.descLabel,
    required this.descHint,
  });

  @override
  State<_CreatePlaylistSheet> createState() => _CreatePlaylistSheetState();
}

class _CreatePlaylistSheetState extends State<_CreatePlaylistSheet> {
  bool _loading = false;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.adaptiveSurfaceElevated,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(MudooTheme.radiusXl),
        ),
      ),
      padding: const EdgeInsets.all(MudooTheme.spaceLg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Handle
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: context.adaptiveOutline,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: MudooTheme.spaceMd),

          // Title
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  gradient: MudooTheme.accentGradient,
                  borderRadius: BorderRadius.circular(MudooTheme.radiusSm),
                ),
                child: const Icon(
                  Icons.playlist_add_rounded,
                  color: Colors.white,
                  size: 18,
                ),
              ),
              const SizedBox(width: MudooTheme.spaceSm),
              Text(
                widget.title,
                style: TextStyle(
                  color: context.adaptiveText,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: MudooTheme.spaceLg),

          // Name field
          _InputField(
            controller: widget.nameCtrl,
            label: widget.nameLabel,
            hint: widget.nameHint,
            icon: Icons.music_note_rounded,
            textColor: context.adaptiveText,
            mutedColor: context.adaptiveMutedText,
            fillColor: context.adaptiveSurface,
          ),
          const SizedBox(height: MudooTheme.spaceMd),

          // Description field
          _InputField(
            controller: widget.descCtrl,
            label: widget.descLabel,
            hint: widget.descHint,
            icon: Icons.notes_rounded,
            maxLines: 2,
            textColor: context.adaptiveText,
            mutedColor: context.adaptiveMutedText,
            fillColor: context.adaptiveSurface,
          ),
          const SizedBox(height: MudooTheme.spaceLg),

          // Confirm button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  vertical: MudooTheme.spaceMd,
                ),
                backgroundColor: MudooTheme.accent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(MudooTheme.radiusFull),
                ),
              ),
              onPressed: _loading
                  ? null
                  : () async {
                      setState(() => _loading = true);
                      await widget.onConfirm(
                        widget.nameCtrl.text,
                        widget.descCtrl.text,
                      );
                      if (mounted) setState(() => _loading = false);
                    },
              child: _loading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      widget.confirmLabel,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
            ),
          ),
          const SizedBox(height: MudooTheme.spaceSm),
        ],
      ),
    );
  }
}

// ... rest of your code ...

class _InputField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData icon;
  final int maxLines;
  final Color textColor;
  final Color mutedColor;
  final Color fillColor;

  const _InputField({
    required this.controller,
    required this.label,
    required this.hint,
    required this.icon,
    required this.textColor,
    required this.mutedColor,
    required this.fillColor,
    this.maxLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: mutedColor,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          maxLines: maxLines,
          style: TextStyle(color: textColor),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: mutedColor),
            prefixIcon: Icon(icon, color: MudooTheme.accent, size: 18),
            filled: true,
            fillColor: fillColor,
            contentPadding: const EdgeInsets.symmetric(
              vertical: MudooTheme.spaceMd,
              horizontal: MudooTheme.spaceMd,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
              borderSide: const BorderSide(
                color: MudooTheme.accent,
                width: 1.5,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
/// Bottom sheet — menu playlist (renommer / supprimer).
// ─────────────────────────────────────────────────────────────────────────────
class _PlaylistMenuSheet extends StatelessWidget {
  final Playlist playlist;
  final VoidCallback onRename;
  final VoidCallback onDelete;

  const _PlaylistMenuSheet({
    required this.playlist,
    required this.onRename,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(MudooTheme.spaceLg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: context.adaptiveOutline,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: MudooTheme.spaceMd),
          Text(
            playlist.name,
            style: TextStyle(
              color: context.adaptiveText,
              fontWeight: FontWeight.w700,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: MudooTheme.spaceMd),
          ListTile(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
            ),
            leading: const Icon(Icons.edit_rounded, color: MudooTheme.accent),
            title: Text(
              AppLocalizations.of(context).rename,
              style: TextStyle(color: context.adaptiveText),
            ),
            onTap: onRename,
          ),
          ListTile(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
            ),
            leading: const Icon(Icons.delete_rounded, color: MudooTheme.error),
            title: Text(
              AppLocalizations.of(context).delete,
              style: const TextStyle(color: MudooTheme.error),
            ),
            onTap: onDelete,
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
/// Modèle interne pour les playlists système (const).
// ─────────────────────────────────────────────────────────────────────────────
class _SysPlaylist {
  final String id;
  final String name;
  final IconData icon;
  final int gradientIdx;

  const _SysPlaylist({
    required this.id,
    required this.name,
    required this.icon,
    required this.gradientIdx,
  });
}
