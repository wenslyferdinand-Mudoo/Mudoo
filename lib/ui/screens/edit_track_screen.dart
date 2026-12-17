// cspell:disable
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import '../../models/audio_model.dart' show Song;
import '../../services/metadata_service.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/theme_extensions.dart';

/// ============================================
/// EDIT TRACK SCREEN - MUDOO
/// Édition complète des métadonnées musicales
/// ============================================

class EditTrackScreen extends StatefulWidget {
  final Song track;
  final Function(Song) onSave;

  const EditTrackScreen({super.key, required this.track, required this.onSave});

  @override
  State<EditTrackScreen> createState() => _EditTrackScreenState();
}

class _EditTrackScreenState extends State<EditTrackScreen> {
  final _formKey = GlobalKey<FormState>();
  final _metadataService = MetadataService();

  late TextEditingController _titleController;
  late TextEditingController _artistController;
  late TextEditingController _albumController;
  late TextEditingController _genreController;
  late TextEditingController _categoryController;
  late TextEditingController _moodController;
  late TextEditingController _lyricsController;
  late TextEditingController _notesController;
  late TextEditingController _composerController;
  late TextEditingController _commentController;

  int? _year;
  int? _trackNumber;
  int? _discNumber;
  int _rating = 0;
  List<String> _tags = [];
  DateTime? _releaseDate;
  String? _customCoverPath;

  final List<String> _predefinedGenres = [
    'Pop',
    'Rock',
    'Hip-Hop',
    'R&B',
    'Jazz',
    'Classical',
    'Electronic',
    'Dance',
    'Country',
    'Folk',
    'Reggae',
    'Latin',
    'Metal',
    'Blues',
    'Soul',
    'Funk',
    'World',
    'Ambient',
    'Soundtrack',
    'Other',
  ];

  final List<String> _predefinedCategories = [
    'Favoris',
    'À écouter',
    'Récents',
    'Top',
    'Relax',
    'Sport',
    'Travail',
    'Voyage',
    'Soirée',
    'Autre',
  ];

  final List<String> _predefinedMoods = [
    'Joyeux',
    'Calme',
    'Énergique',
    'Triste',
    'Romantique',
    'Concentration',
    'Festif',
    'Mélancolique',
    'Motivant',
    'Détendu',
  ];

  @override
  void initState() {
    super.initState();
    _initializeControllers();
    _loadExistingMetadata();
  }

  void _initializeControllers() {
    _titleController = TextEditingController(text: widget.track.title);
    _artistController = TextEditingController(text: widget.track.artist);
    _albumController = TextEditingController(text: widget.track.album);
    _genreController = TextEditingController(text: widget.track.genre);
    _categoryController = TextEditingController();
    _moodController = TextEditingController();
    _lyricsController = TextEditingController(text: widget.track.lyrics);
    _notesController = TextEditingController();
    _composerController = TextEditingController();
    _commentController = TextEditingController();

    _year = widget.track.year;
    _trackNumber = widget.track.trackNumber;
    _customCoverPath = widget.track.albumArt;
  }

  Future<void> _loadExistingMetadata() async {
    final userMetadata = await _metadataService.getUserMetadata(
      widget.track.id,
    );
    if (userMetadata != null) {
      setState(() {
        _categoryController.text = userMetadata.category ?? '';
        _moodController.text = userMetadata.mood ?? '';
        _notesController.text = userMetadata.userNotes ?? '';
        _rating = userMetadata.rating ?? 0;
        _tags = userMetadata.tags ?? [];
        _releaseDate = userMetadata.releaseDate;
        _discNumber = userMetadata.discNumber;
        if (userMetadata.customCoverPath != null) {
          _customCoverPath = userMetadata.customCoverPath;
        }
      });
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _artistController.dispose();
    _albumController.dispose();
    _genreController.dispose();
    _categoryController.dispose();
    _moodController.dispose();
    _lyricsController.dispose();
    _notesController.dispose();
    _composerController.dispose();
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _pickCoverImage() async {
    try {
      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 90,
      );

      if (pickedFile != null) {
        final appDir = await getApplicationDocumentsDirectory();
        final coversDir = Directory('${appDir.path}/covers');
        if (!coversDir.existsSync()) {
          coversDir.createSync(recursive: true);
        }

        final fileName =
            'cover_${widget.track.id}_${DateTime.now().millisecondsSinceEpoch}.jpg';
        final newPath = '${coversDir.path}/$fileName';

        await File(pickedFile.path).copy(newPath);

        setState(() {
          _customCoverPath = newPath;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors du changement de cover: $e'),
            backgroundColor: MudooTheme.error,
          ),
        );
      }
    }
  }

  Future<void> _saveMetadata() async {
    if (!_formKey.currentState!.validate()) return;

    final updatedTrack = widget.track.copyWith(
      title: _titleController.text.trim(),
      artist: _artistController.text.trim(),
      album: _albumController.text.trim(),
      genre: _genreController.text.trim().isNotEmpty
          ? _genreController.text.trim()
          : 'Unknown',
      lyrics: _lyricsController.text.trim().isNotEmpty
          ? _lyricsController.text.trim()
          : null,
      year: _year ?? 0,
      trackNumber: _trackNumber ?? 0,
      albumArt: _customCoverPath ?? widget.track.albumArt,
    );

    final userMetadata = UserEditableMetadata(
      trackId: widget.track.id,
      category: _categoryController.text.trim().isNotEmpty
          ? _categoryController.text.trim()
          : null,
      mood: _moodController.text.trim().isNotEmpty
          ? _moodController.text.trim()
          : null,
      userNotes: _notesController.text.trim().isNotEmpty
          ? _notesController.text.trim()
          : null,
      rating: _rating > 0 ? _rating : null,
      tags: _tags.isNotEmpty ? _tags : null,
      releaseDate: _releaseDate,
      discNumber: _discNumber,
      customCoverPath: _customCoverPath,
      lastModified: DateTime.now(),
    );

    await _metadataService.saveUserMetadata(userMetadata);

    widget.onSave(updatedTrack);

    if (mounted) {
      Navigator.pop(context);
    }
  }

  void _addTag() {
    showDialog(
      context: context,
      builder: (context) {
        final tagController = TextEditingController();
        return AlertDialog(
          backgroundColor: context.adaptiveSurface,
          title: Text(
            'Ajouter un tag',
            style: TextStyle(color: context.adaptiveText),
          ),
          content: TextField(
            controller: tagController,
            style: TextStyle(color: context.adaptiveText),
            decoration: InputDecoration(
              hintText: 'Nom du tag',
              hintStyle: TextStyle(color: context.adaptiveMutedText),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                'Annuler',
                style: TextStyle(color: context.adaptiveTextOnSurface),
              ),
            ),
            TextButton(
              onPressed: () {
                final tag = tagController.text.trim();
                if (tag.isNotEmpty && !_tags.contains(tag)) {
                  setState(() {
                    _tags.add(tag);
                  });
                }
                Navigator.pop(context);
              },
              child: const Text(
                'Ajouter',
                style: TextStyle(color: MudooTheme.accent),
              ),
            ),
          ],
        );
      },
    );
  }

  void _removeTag(String tag) {
    setState(() {
      _tags.remove(tag);
    });
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _releaseDate ?? DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme(
              brightness: Theme.of(context).brightness,
              primary: MudooTheme.accent,
              onPrimary: context.adaptiveText,
              secondary: MudooTheme.secondaryAccent,
              onSecondary: context.adaptiveText,
              error: MudooTheme.error,
              onError: Colors.white,
              surface: context.adaptiveSurface,
              onSurface: context.adaptiveText,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _releaseDate = picked;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.adaptiveBackground,
      appBar: AppBar(
        backgroundColor: context.adaptiveBackground,
        elevation: 0,
        title: Text(
          'Modifier les informations',
          style: TextStyle(color: context.adaptiveText),
        ),
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_rounded,
            color: context.adaptiveTextOnSurface,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          TextButton(
            onPressed: _saveMetadata,
            child: const Text(
              'Sauvegarder',
              style: TextStyle(
                color: MudooTheme.accent,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(MudooTheme.spaceLg),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildCoverSection(),
              const SizedBox(height: MudooTheme.spaceLg),
              _buildSectionTitle('Informations principales'),
              _buildTextField(
                controller: _titleController,
                label: 'Titre',
                icon: Icons.music_note_rounded,
                validator: (value) =>
                    value?.trim().isEmpty ?? true ? 'Titre requis' : null,
              ),
              _buildTextField(
                controller: _artistController,
                label: 'Artiste',
                icon: Icons.person_rounded,
              ),
              _buildTextField(
                controller: _albumController,
                label: 'Album',
                icon: Icons.album_rounded,
              ),
              _buildDropdownField(
                controller: _genreController,
                label: 'Genre',
                icon: Icons.category_rounded,
                items: _predefinedGenres,
              ),
              _buildDropdownField(
                controller: _categoryController,
                label: 'Catégorie personnalisée',
                icon: Icons.folder_rounded,
                items: _predefinedCategories,
              ),
              _buildDropdownField(
                controller: _moodController,
                label: 'Humeur',
                icon: Icons.sentiment_satisfied_rounded,
                items: _predefinedMoods,
              ),
              const SizedBox(height: MudooTheme.spaceLg),
              _buildSectionTitle('Détails'),
              _buildNumberField(
                value: _year,
                label: 'Année',
                icon: Icons.calendar_today_rounded,
                onChanged: (value) => setState(() => _year = value),
              ),
              _buildNumberField(
                value: _trackNumber,
                label: 'Numéro de piste',
                icon: Icons.format_list_numbered_rounded,
                onChanged: (value) => setState(() => _trackNumber = value),
              ),
              _buildNumberField(
                value: _discNumber,
                label: 'Numéro de disque',
                icon: Icons.disc_full_rounded,
                onChanged: (value) => setState(() => _discNumber = value),
              ),
              _buildDateField(),
              const SizedBox(height: MudooTheme.spaceLg),
              _buildSectionTitle('Contributions'),
              _buildTextField(
                controller: _composerController,
                label: 'Compositeur',
                icon: Icons.piano_rounded,
              ),
              _buildTextField(
                controller: _commentController,
                label: 'Commentaire',
                icon: Icons.comment_rounded,
                maxLines: 2,
              ),
              const SizedBox(height: MudooTheme.spaceLg),
              _buildSectionTitle('Évaluation'),
              _buildRatingSection(),
              const SizedBox(height: MudooTheme.spaceLg),
              _buildSectionTitle('Tags'),
              _buildTagsSection(),
              const SizedBox(height: MudooTheme.spaceLg),
              _buildSectionTitle('Paroles'),
              _buildLyricsSection(),
              const SizedBox(height: MudooTheme.spaceLg),
              _buildSectionTitle('Notes personnelles'),
              _buildNotesSection(),
              const SizedBox(height: MudooTheme.spaceXl),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCoverSection() {
    return Center(
      child: Column(
        children: [
          GestureDetector(
            onTap: _pickCoverImage,
            child: Container(
              width: 200,
              height: 200,
              decoration: BoxDecoration(
                color: context.adaptiveSurface,
                borderRadius: BorderRadius.circular(MudooTheme.radiusLg),
                image: _customCoverPath != null
                    ? DecorationImage(
                        image: FileImage(File(_customCoverPath!)),
                        fit: BoxFit.cover,
                      )
                    : null,
              ),
              child: _customCoverPath == null
                  ? Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.add_photo_alternate_rounded,
                          size: 64,
                          color: context.adaptiveMutedText,
                        ),
                        const SizedBox(height: MudooTheme.spaceSm),
                        Text(
                          'Ajouter une cover',
                          style: TextStyle(
                            color: context.adaptiveMutedText,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    )
                  : null,
            ),
          ),
          const SizedBox(height: MudooTheme.spaceMd),
          TextButton.icon(
            onPressed: _pickCoverImage,
            icon: const Icon(Icons.image_rounded, color: MudooTheme.accent),
            label: Text(
              _customCoverPath != null
                  ? 'Changer la cover'
                  : 'Sélectionner une image',
              style: const TextStyle(color: MudooTheme.accent),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: MudooTheme.spaceMd),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          color: MudooTheme.accent,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? Function(String?)? validator,
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: MudooTheme.spaceMd),
      child: TextFormField(
        controller: controller,
        validator: validator,
        maxLines: maxLines,
        style: TextStyle(color: context.adaptiveText),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(color: context.adaptiveMutedText),
          prefixIcon: Icon(icon, color: context.adaptiveMutedText),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
            borderSide: BorderSide(color: context.adaptiveOutline),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
            borderSide: BorderSide(color: context.adaptiveOutline),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
            borderSide: const BorderSide(color: MudooTheme.accent, width: 2),
          ),
          filled: true,
          fillColor: context.adaptiveSurface,
        ),
      ),
    );
  }

  Widget _buildDropdownField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required List<String> items,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: MudooTheme.spaceMd),
      child: TextFormField(
        controller: controller,
        style: TextStyle(color: context.adaptiveText),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(color: context.adaptiveMutedText),
          prefixIcon: Icon(icon, color: context.adaptiveMutedText),
          suffixIcon: PopupMenuButton<String>(
            icon: Icon(
              Icons.arrow_drop_down,
              color: context.adaptiveTextOnSurface,
            ),
            onSelected: (value) {
              controller.text = value;
            },
            itemBuilder: (context) => items.map((item) {
              return PopupMenuItem(
                value: item,
                child: Text(
                  item,
                  style: TextStyle(color: context.adaptiveText),
                ),
              );
            }).toList(),
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
            borderSide: BorderSide(color: context.adaptiveOutline),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
            borderSide: BorderSide(color: context.adaptiveOutline),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
            borderSide: const BorderSide(color: MudooTheme.accent, width: 2),
          ),
          filled: true,
          fillColor: context.adaptiveSurface,
        ),
      ),
    );
  }

  Widget _buildNumberField({
    required int? value,
    required String label,
    required IconData icon,
    required Function(int?) onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: MudooTheme.spaceMd),
      child: TextFormField(
        initialValue: value?.toString() ?? '',
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        style: TextStyle(color: context.adaptiveText),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(color: context.adaptiveMutedText),
          prefixIcon: Icon(icon, color: context.adaptiveMutedText),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
            borderSide: BorderSide(color: context.adaptiveOutline),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
            borderSide: BorderSide(color: context.adaptiveOutline),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
            borderSide: const BorderSide(color: MudooTheme.accent, width: 2),
          ),
          filled: true,
          fillColor: context.adaptiveSurface,
        ),
        onChanged: (text) {
          onChanged(text.isEmpty ? null : int.tryParse(text));
        },
      ),
    );
  }

  Widget _buildDateField() {
    return Padding(
      padding: const EdgeInsets.only(bottom: MudooTheme.spaceMd),
      child: InkWell(
        onTap: _selectDate,
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: 'Date de sortie',
            labelStyle: TextStyle(color: context.adaptiveMutedText),
            prefixIcon: Icon(
              Icons.date_range_rounded,
              color: context.adaptiveMutedText,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
              borderSide: BorderSide(color: context.adaptiveOutline),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
              borderSide: BorderSide(color: context.adaptiveOutline),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
              borderSide: const BorderSide(color: MudooTheme.accent, width: 2),
            ),
            filled: true,
            fillColor: context.adaptiveSurface,
          ),
          child: Text(
            _releaseDate != null
                ? '${_releaseDate!.day.toString().padLeft(2, '0')}/${_releaseDate!.month.toString().padLeft(2, '0')}/${_releaseDate!.year}'
                : 'Non définie',
            style: TextStyle(
              color: _releaseDate != null
                  ? context.adaptiveText
                  : context.adaptiveMutedText,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRatingSection() {
    return Container(
      padding: const EdgeInsets.all(MudooTheme.spaceMd),
      decoration: BoxDecoration(
        color: MudooTheme.surface,
        borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
        border: Border.all(color: MudooTheme.outline),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(5, (index) {
          return IconButton(
            onPressed: () {
              setState(() {
                _rating = index + 1;
              });
            },
            icon: Icon(
              index < _rating ? Icons.star_rounded : Icons.star_border_rounded,
              color: index < _rating ? Colors.amber : MudooTheme.onSurfaceMuted,
              size: 32,
            ),
          );
        }),
      ),
    );
  }

  Widget _buildTagsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _tags.map((tag) {
            return Chip(
              label: Text(
                tag,
                style: const TextStyle(
                  color: MudooTheme.onBackground,
                  fontSize: 12,
                ),
              ),
              backgroundColor: MudooTheme.accent.withValues(alpha: 0.15),
              deleteIconColor: MudooTheme.onSurface,
              onDeleted: () => _removeTag(tag),
            );
          }).toList(),
        ),
        if (_tags.isNotEmpty) const SizedBox(height: MudooTheme.spaceSm),
        TextButton.icon(
          onPressed: _addTag,
          icon: const Icon(Icons.add_rounded, color: MudooTheme.accent),
          label: const Text(
            'Ajouter un tag',
            style: TextStyle(color: MudooTheme.accent),
          ),
        ),
      ],
    );
  }

  Widget _buildLyricsSection() {
    return TextFormField(
      controller: _lyricsController,
      maxLines: 10,
      style: const TextStyle(color: MudooTheme.onBackground, height: 1.6),
      decoration: InputDecoration(
        hintText:
            'Collez ou tapez les paroles ici...\n\nFormat suggéré:\n[Couplet 1]\nTexte...\n\n[Refrain]\nTexte...',
        hintStyle: TextStyle(
          color: MudooTheme.onSurfaceMuted.withValues(alpha: 0.7),
          height: 1.6,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
          borderSide: const BorderSide(color: MudooTheme.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
          borderSide: const BorderSide(color: MudooTheme.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
          borderSide: const BorderSide(color: MudooTheme.accent, width: 2),
        ),
        filled: true,
        fillColor: MudooTheme.surface,
      ),
    );
  }

  Widget _buildNotesSection() {
    return TextFormField(
      controller: _notesController,
      maxLines: 4,
      style: const TextStyle(color: MudooTheme.onBackground),
      decoration: InputDecoration(
        hintText: 'Vos notes personnelles sur cette musique...',
        hintStyle: TextStyle(
          color: MudooTheme.onSurfaceMuted.withValues(alpha: 0.7),
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
          borderSide: const BorderSide(color: MudooTheme.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
          borderSide: const BorderSide(color: MudooTheme.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(MudooTheme.radiusMd),
          borderSide: const BorderSide(color: MudooTheme.accent, width: 2),
        ),
        filled: true,
        fillColor: MudooTheme.surface,
      ),
    );
  }
}
