import 'dart:async';
import '../core/logger.dart';

/// Utilisateur de l'application Mudoo
class User {
  final String id;
  final String username;
  final String email;
  final String avatar;
  final DateTime createdAt;
  final DateTime lastLogin;
  final bool isPremium;
  final Map<String, dynamic> preferences;
  final List<String> favoriteGenres;
  final List<String> favoriteArtists;

  const User({
    required this.id,
    required this.username,
    required this.email,
    required this.avatar,
    required this.createdAt,
    required this.lastLogin,
    this.isPremium = false,
    this.preferences = const {},
    this.favoriteGenres = const [],
    this.favoriteArtists = const [],
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] as String,
      username: json['username'] as String,
      email: json['email'] as String,
      avatar: json['avatar'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      lastLogin: DateTime.parse(json['lastLogin'] as String),
      isPremium: json['isPremium'] as bool? ?? false,
      preferences: json['preferences'] as Map<String, dynamic>? ?? {},
      favoriteGenres:
          (json['favoriteGenres'] as List<dynamic>?)?.cast<String>() ?? [],
      favoriteArtists:
          (json['favoriteArtists'] as List<dynamic>?)?.cast<String>() ?? [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'username': username,
      'email': email,
      'avatar': avatar,
      'createdAt': createdAt.toIso8601String(),
      'lastLogin': lastLogin.toIso8601String(),
      'isPremium': isPremium,
      'preferences': preferences,
      'favoriteGenres': favoriteGenres,
      'favoriteArtists': favoriteArtists,
    };
  }

  User copyWith({
    String? id,
    String? username,
    String? email,
    String? avatar,
    DateTime? createdAt,
    DateTime? lastLogin,
    bool? isPremium,
    Map<String, dynamic>? preferences,
    List<String>? favoriteGenres,
    List<String>? favoriteArtists,
  }) {
    return User(
      id: id ?? this.id,
      username: username ?? this.username,
      email: email ?? this.email,
      avatar: avatar ?? this.avatar,
      createdAt: createdAt ?? this.createdAt,
      lastLogin: lastLogin ?? this.lastLogin,
      isPremium: isPremium ?? this.isPremium,
      preferences: preferences ?? this.preferences,
      favoriteGenres: favoriteGenres ?? this.favoriteGenres,
      favoriteArtists: favoriteArtists ?? this.favoriteArtists,
    );
  }
}

/// Service d'authentification pour Mudoo
/// Gère l'inscription, la connexion, et les sessions utilisateur
class AuthService {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  User? _currentUser;
  final StreamController<User?> _userController =
      StreamController<User?>.broadcast();

  // Getters
  User? get currentUser => _currentUser;
  Stream<User?> get userStream => _userController.stream;
  bool get isLoggedIn => _currentUser != null;

  /// Initialiser le service
  Future<void> initialize() async {
    try {
      // Charger l'utilisateur depuis le stockage local
      await _loadCurrentUser();
      Logger.info('AuthService initialisé', 'lib\services\auth_service');
    } catch (e) {
      Logger.debug(
        'Erreur lors de l\'initialisation d\'AuthService: $e',
        'auth_service',
      );
    }
  }

  /// Inscrire un nouvel utilisateur
  Future<bool> signUp({
    required String username,
    required String email,
    required String password,
  }) async {
    try {
      // Valider les entrées
      if (!_validateEmail(email)) {
        throw Exception('Email invalide');
      }

      if (password.length < 6) {
        throw Exception('Le mot de passe doit contenir au moins 6 caractères');
      }

      // Simuler l'inscription (remplacer par appel API réel)
      await Future.delayed(const Duration(seconds: 1));

      // Créer le nouvel utilisateur
      final newUser = User(
        id: 'user_${DateTime.now().millisecondsSinceEpoch}',
        username: username,
        email: email,
        avatar: 'assets/images/default_avatar.png',
        createdAt: DateTime.now(),
        lastLogin: DateTime.now(),
        preferences: {
          'theme': 'dark',
          'autoPlay': true,
          'audioQuality': 'high',
          'notifications': true,
        },
      );

      // Sauvegarder l'utilisateur
      await _saveCurrentUser(newUser);
      _currentUser = newUser;
      _userController.add(newUser);

      Logger.info(
        'Utilisateur inscrit: $username',
        'lib\services\auth_service',
      );
      return true;
    } catch (e) {
      Logger.debug('Erreur lors de l\'inscription: $e', 'auth_service');
      return false;
    }
  }

  /// Connecter un utilisateur
  Future<bool> signIn({required String email, required String password}) async {
    try {
      // Valider les entrées
      if (!_validateEmail(email)) {
        throw Exception('Email invalide');
      }

      // Simuler la connexion (remplacer par appel API réel)
      await Future.delayed(const Duration(seconds: 1));

      // Pour la démo, accepter n'importe quel email valide avec mot de passe de 6+ caractères
      if (password.length >= 6) {
        final user = User(
          id: 'user_${DateTime.now().millisecondsSinceEpoch}',
          username: email.split('@')[0],
          email: email,
          avatar: 'assets/images/default_avatar.png',
          createdAt: DateTime.now().subtract(const Duration(days: 30)),
          lastLogin: DateTime.now(),
          preferences: {
            'theme': 'dark',
            'autoPlay': true,
            'audioQuality': 'high',
            'notifications': true,
          },
        );

        await _saveCurrentUser(user);
        _currentUser = user;
        _userController.add(user);

        Logger.info(
          'Utilisateur connecté: $email',
          'lib\services\auth_service',
        );
        return true;
      } else {
        throw Exception('Mot de passe incorrect');
      }
    } catch (e) {
      Logger.info(
        'Erreur lors de la connexion: $e',
        'lib\services\auth_service',
      );
      return false;
    }
  }

  /// Déconnecter l'utilisateur
  Future<void> signOut() async {
    try {
      await _clearCurrentUser();
      _currentUser = null;
      _userController.add(null);
      Logger.info('Utilisateur déconnecté', 'lib\services\auth_service');
    } catch (e) {
      Logger.info(
        'Erreur lors de la déconnexion: $e',
        'lib\services\auth_service',
      );
    }
  }

  /// Mettre à jour le profil utilisateur
  Future<bool> updateProfile({
    String? username,
    String? email,
    String? avatar,
  }) async {
    try {
      if (_currentUser == null) return false;

      final updatedUser = _currentUser!.copyWith(
        username: username,
        email: email,
        avatar: avatar,
      );

      await _saveCurrentUser(updatedUser);
      _currentUser = updatedUser;
      _userController.add(updatedUser);

      Logger.info('Profil mis à jour', 'lib\services\auth_service');
      return true;
    } catch (e) {
      Logger.info(
        'Erreur lors de la mise à jour du profil: $e',
        'lib\services\auth_service',
      );
      return false;
    }
  }

  /// Mettre à jour les préférences utilisateur
  Future<bool> updatePreferences(Map<String, dynamic> preferences) async {
    try {
      if (_currentUser == null) return false;

      final updatedPreferences = Map<String, dynamic>.from(
        _currentUser!.preferences,
      );
      updatedPreferences.addAll(preferences);

      final updatedUser = _currentUser!.copyWith(
        preferences: updatedPreferences,
      );

      await _saveCurrentUser(updatedUser);
      _currentUser = updatedUser;
      _userController.add(updatedUser);

      Logger.info('Préférences mises à jour', 'lib\services\auth_service');
      return true;
    } catch (e) {
      Logger.info(
        'Erreur lors de la mise à jour des préférences: $e',
        'lib\services\auth_service',
      );
      return false;
    }
  }

  /// Ajouter un genre favori
  Future<bool> addFavoriteGenre(String genre) async {
    try {
      if (_currentUser == null) return false;

      final favorites = List<String>.from(_currentUser!.favoriteGenres);
      if (!favorites.contains(genre)) {
        favorites.add(genre);

        final updatedUser = _currentUser!.copyWith(favoriteGenres: favorites);

        await _saveCurrentUser(updatedUser);
        _currentUser = updatedUser;
        _userController.add(updatedUser);

        Logger.info('Genre favori ajouté: $genre', 'lib\services\auth_service');
      }
      return true;
    } catch (e) {
      Logger.debug(
        'Erreur lors de l\'ajout du genre favori: $e',
        'auth_service',
      );
      return false;
    }
  }

  /// Supprimer un genre favori
  Future<bool> removeFavoriteGenre(String genre) async {
    try {
      if (_currentUser == null) return false;

      final favorites = List<String>.from(_currentUser!.favoriteGenres);
      favorites.remove(genre);

      final updatedUser = _currentUser!.copyWith(favoriteGenres: favorites);

      await _saveCurrentUser(updatedUser);
      _currentUser = updatedUser;
      _userController.add(updatedUser);

      Logger.info('Genre favori supprimé: $genre', 'lib\services\auth_service');
      return true;
    } catch (e) {
      Logger.info(
        'Erreur lors de la suppression du genre favori: $e',
        'lib\services\auth_service',
      );
      return false;
    }
  }

  /// Ajouter un artiste favori
  Future<bool> addFavoriteArtist(String artist) async {
    try {
      if (_currentUser == null) return false;

      final favorites = List<String>.from(_currentUser!.favoriteArtists);
      if (!favorites.contains(artist)) {
        favorites.add(artist);

        final updatedUser = _currentUser!.copyWith(favoriteArtists: favorites);

        await _saveCurrentUser(updatedUser);
        _currentUser = updatedUser;
        _userController.add(updatedUser);

        Logger.info(
          'Artiste favori ajouté: $artist',
          'lib\services\auth_service',
        );
      }
      return true;
    } catch (e) {
      Logger.debug(
        'Erreur lors de l\'ajout de l\'artiste favori: $e',
        'auth_service',
      );
      return false;
    }
  }

  /// Supprimer un artiste favori
  Future<bool> removeFavoriteArtist(String artist) async {
    try {
      if (_currentUser == null) return false;

      final favorites = List<String>.from(_currentUser!.favoriteArtists);
      favorites.remove(artist);

      final updatedUser = _currentUser!.copyWith(favoriteArtists: favorites);

      await _saveCurrentUser(updatedUser);
      _currentUser = updatedUser;
      _userController.add(updatedUser);

      Logger.info(
        'Artiste favori supprimé: $artist',
        'lib\services\auth_service',
      );
      return true;
    } catch (e) {
      Logger.debug(
        'Erreur lors de la suppression de l\'artiste favori: $e',
        'auth_service',
      );
      return false;
    }
  }

  /// Réinitialiser le mot de passe
  Future<bool> resetPassword(String email) async {
    try {
      if (!_validateEmail(email)) {
        throw Exception('Email invalide');
      }

      // Simuler l'envoi d'email de réinitialisation
      await Future.delayed(const Duration(seconds: 1));

      Logger.info(
        'Email de réinitialisation envoyé à: $email',
        'lib\services\auth_service',
      );
      return true;
    } catch (e) {
      Logger.info(
        'Erreur lors de la réinitialisation du mot de passe: $e',
        'lib\services\auth_service',
      );
      return false;
    }
  }

  /// Valider un email
  bool _validateEmail(String email) {
    return RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(email);
  }

  /// Sauvegarder l'utilisateur courant (simulation)
  Future<void> _saveCurrentUser(User user) async {
    // En réalité, ceci utiliserait SharedPreferences ou un stockage sécurisé
    Logger.info(
      'Utilisateur sauvegardé: ${user.username}',
      'lib\services\auth_service',
    );
  }

  /// Charger l'utilisateur courant (simulation)
  Future<void> _loadCurrentUser() async {
    // En réalité, ceci chargerait depuis SharedPreferences
    // Pour la démo, on ne charge aucun utilisateur automatiquement
    Logger.debug('Chargement de l\'utilisateur...', 'auth_service');
  }

  /// Effacer l'utilisateur courant (simulation)
  Future<void> _clearCurrentUser() async {
    // En réalité, ceci effacerait depuis SharedPreferences
    Logger.info('Utilisateur effacé du stockage', 'lib\services\auth_service');
  }

  /// Libérer les ressources
  void dispose() {
    _userController.close();
  }
}
