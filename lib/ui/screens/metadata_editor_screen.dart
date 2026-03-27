import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../localization/app_localizations.dart';
import '../../ui/theme/app_theme.dart';

/// ============================================
/// METADATA EDITOR SCREEN - MUDOO
/// ============================================
/// Édition avancée des métadonnées audio
/// Permet de modifier: titre, artiste, album,
/// genre, lyrics et cover image

class MetadataEditorScreen extends StatefulWidget {
  final Map<String, dynamic>? song;

  const MetadataEditorScreen({super.key, this.song});

  @override
  State<MetadataEditorScreen> createState() => _MetadataEditorScreenState();
}

class _MetadataEditorScreenState extends State<MetadataEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  final ImagePicker _imagePicker = ImagePicker();

  final _titleController = TextEditingController();
  final _artistController = TextEditingController();
  final _albumController = TextEditingController();
  final _genreController = TextEditingController();
  final _lyricsController = TextEditingController();

  File? _selectedCoverImage;
  bool _isSaving = false;

  @override
  void dispose() {
    _titleController.dispose();
    _artistController.dispose();
    _albumController.dispose();
    _genreController.dispose();
    _lyricsController.dispose();
    super.dispose();
  }

  Future<void> _pickCoverImage() async {
    try {
      final XFile? pickedFile = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 85,
      );

      if (pickedFile != null) {
        setState(() {
          _selectedCoverImage = File(pickedFile.path);
        });
      }
    } catch (e) {
      _showErrorSnackBar('Erreur lors de la sélection de l\'image');
    }
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: MudooTheme.error,
      ),
    );
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: MudooTheme.success,
      ),
    );
  }

  Future<void> _saveMetadata() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSaving = true;
    });

    // Simuler la sauvegarde
    await Future.delayed(const Duration(seconds: 1));

    setState(() {
      _isSaving = false;
    });

    if (mounted) {
      _showSuccessSnackBar('Métadonnées sauvegardées avec succès');
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: MudooTheme.background,
      appBar: AppBar(
        title: const Text('Éditer les métadonnées'),
        actions: [
          TextButton(
            onPressed: _isSaving ? null : _saveMetadata,
            child: _isSaving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: MudooTheme.accent,
                    ),
                  )
                : const Text('Sauvegarder'),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(MudooTheme.spaceMd),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Cover image selector
              _buildCoverImageSelector(),
              const SizedBox(height: MudooTheme.spaceLg),

              // Title field
              _buildTextField(
                controller: _titleController,
                label: 'Titre',
                icon: Icons.music_note_rounded,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Le titre est requis';
                  }
                  return null;
                },
              ),
              const SizedBox(height: MudooTheme.spaceMd),

              // Artist field
              _buildTextField(
                controller: _artistController,
                label: 'Artiste',
                icon: Icons.person_rounded,
              ),
              const SizedBox(height: MudooTheme.spaceMd),

              // Album field
              _buildTextField(
                controller: _albumController,
                label: 'Album',
                icon: Icons.album_rounded,
              ),
              const SizedBox(height: MudooTheme.spaceMd),

              // Genre dropdown
              _buildGenreDropdown(),
              const SizedBox(height: MudooTheme.spaceMd),

              // Lyrics field
              _buildTextField(
                controller: _lyricsController,
                label: 'Paroles',
                icon: Icons.lyrics_rounded,
                maxLines: 8,
              ),
              const SizedBox(height: MudooTheme.spaceLg),

              // Save button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _isSaving ? null : _saveMetadata,
                  icon: _isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: MudooTheme.onBackground,
                          ),
                        )
                      : const Icon(Icons.save_rounded),
                  label: Text(_isSaving ? 'Sauvegarde...' : 'Sauvegarder'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: MudooTheme.accent,
                    foregroundColor: MudooTheme.onBackground,
                    padding: const EdgeInsets.symmetric(
                      vertical: MudooTheme.spaceMd,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCoverImageSelector() {
    return Center(
      child: GestureDetector(
        onTap: _pickCoverImage,
        child: Container(
          width: 200,
          height: 200,
          decoration: BoxDecoration(
            color: MudooTheme.surface,
            borderRadius: BorderRadius.circular(MudooTheme.radiusLg),
            image: _selectedCoverImage != null
                ? DecorationImage(
                    image: FileImage(_selectedCoverImage!),
                    fit: BoxFit.cover,
                  )
                : null,
          ),
          child: _selectedCoverImage == null
              ? Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.add_photo_alternate_rounded,
                      size: 48,
                      color: MudooTheme.onSurfaceMuted,
                    ),
                    const SizedBox(height: MudooTheme.spaceSm),
                    Text(
                      'Changer la cover',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: MudooTheme.onSurfaceMuted,
                      ),
                    ),
                  ],
                )
              : Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.3),
                        borderRadius:
                            BorderRadius.circular(MudooTheme.radiusLg),
                      ),
                    ),
                    Icon(
                      Icons.edit_rounded,
                      size: 48,
                      color: MudooTheme.onBackground,
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      validator: validator,
      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
        color: MudooTheme.onBackground,
      ),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: MudooTheme.accent),
        filled: true,
        fillColor: MudooTheme.surface,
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
        labelStyle: Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: MudooTheme.onSurfaceMuted,
        ),
      ),
    );
  }

  Widget _buildGenreDropdown() {
    final genres = [
      'Compas',
      'Zouk',
      'Gospel',
      'Worship',
      'Rap',
      'R&B',
      'Techno',
      'Afro',
      'Jazz',
      'Autre',
    ];

    return DropdownButtonFormField<String>(
      value: _genreController.text.isEmpty ? null : _genreController.text,
      decoration: InputDecoration(
        labelText: 'Genre',
        prefixIcon: const Icon(Icons.category_rounded, color: MudooTheme.accent),
        filled: true,
        fillColor: MudooTheme.surface,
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
        labelStyle: Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: MudooTheme.onSurfaceMuted,
        ),
      ),
      dropdownColor: MudooTheme.surface,
      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
        color: MudooTheme.onBackground,
      ),
      items: genres.map((String genre) {
        return DropdownMenuItem<String>(
          value: genre,
          child: Text(genre),
        );
      }).toList(),
      onChanged: (String? newValue) {
        if (newValue != null) {
          setState(() {
            _genreController.text = newValue;
          });
        }
      },
    );
  }
}
