import 'dart:async';
import '../core/logger.dart';

/// Modèle utilisateur pour Mudoo
class User {
  final String id;
  final String email;
  final String username;
  final String? avatar;
  final DateTime createdAt;
  final DateTime lastLogin;
  final bool isPremium;
  final Map<String, dynamic> preferences;
  final List<String> favoriteGenres;
  final List<String> favoriteArtists;

  const User({
    required this.id,
    required this.email,
    required this.username,
    this.avatar,
    required this.createdAt,
    required this.lastLogin,
    this.isPremium = false,
    this.preferences = const {},
    this.favoriteGenres = const [],
    this.favoriteArtists = const [],
  });

  /// Créer depuis JSON
  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] as String,
      email: json['email'] as String,
      username: json['username'] as String,
      avatar: json['avatar'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
      lastLogin: DateTime.parse(json['lastLogin'] as String),
      isPremium: json['isPremium'] as bool? ?? false,
      preferences: Map<String, dynamic>.from(json['preferences'] ?? {}),
      favoriteGenres:
          (json['favoriteGenres'] as List<dynamic>?)?.cast<String>() ?? [],
      favoriteArtists:
          (json['favoriteArtists'] as List<dynamic>?)?.cast<String>() ?? [],
    );
  }

  /// Convertir en JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'username': username,
      'avatar': avatar,
      'createdAt': createdAt.toIso8601String(),
      'lastLogin': lastLogin.toIso8601String(),
      'isPremium': isPremium,
      'preferences': preferences,
      'favoriteGenres': favoriteGenres,
      'favoriteArtists': favoriteArtists,
    };
  }

  /// Créer une copie avec des champs modifiés
  User copyWith({
    String? id,
    String? email,
    String? username,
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
      email: email ?? this.email,
      username: username ?? this.username,
      avatar: avatar ?? this.avatar,
      createdAt: createdAt ?? this.createdAt,
      lastLogin: lastLogin ?? this.lastLogin,
      isPremium: isPremium ?? this.isPremium,
      preferences: preferences ?? this.preferences,
      favoriteGenres: favoriteGenres ?? this.favoriteGenres,
      favoriteArtists: favoriteArtists ?? this.favoriteArtists,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is User && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    return 'User{id: $id, email: $email, username: $username}';
  }
}

/// Types d'erreurs d'authentification
enum AuthError {
  emailAlreadyInUse,
  invalidEmail,
  weakPassword,
  userNotFound,
  wrongPassword,
  tooManyRequests,
  networkError,
  unknownError,
}

/// Résultat d'opération d'authentification
class AuthResult {
  final bool success;
  final User? user;
  final AuthError? error;
  final String message;

  const AuthResult({
    required this.success,
    this.user,
    this.error,
    required this.message,
  });

  factory AuthResult.success([User? user, String message = '']) {
    return AuthResult(success: true, user: user, message: message);
  }

  factory AuthResult.failure(AuthError error, String message) {
    return AuthResult(success: false, error: error, message: message);
  }
}

/// Service d'authentification pour Mudoo
/// Prêt pour intégration Firebase Auth
class AuthService {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  // État actuel
  User? _currentUser;
  bool _isInitialized = false;

  // Contrôleurs de stream
  final StreamController<User?> _userController =
      StreamController<User?>.broadcast();
  final StreamController<String> _notificationController =
      StreamController<String>.broadcast();

  // Stockage local simulé (remplacé par Firebase/Firestore)
  final Map<String, User> _usersDatabase = {};
  final Map<String, String> _passwords = {};

  // Getters pour les streams
  Stream<User?> get userStream => _userController.stream;
  Stream<String> get notificationStream => _notificationController.stream;

  // Getters pour l'état actuel
  User? get currentUser => _currentUser;
  bool get isInitialized => _isInitialized;
  bool get isLoggedIn => _currentUser != null;

  /// Initialiser le service (remplacé par Firebase.initializeApp)
  Future<void> initialize() async {
    try {
      // Simuler une initialisation
      await Future.delayed(const Duration(milliseconds: 500));

      // Vérifier s'il y a un utilisateur persistant (remplacé par Firebase Auth)
      await _checkPersistedUser();

      _isInitialized = true;
      _sendNotification('AuthService initialisé avec succès');

      Logger.info('AuthService initialisé', 'AuthService');
    } catch (e) {
      _sendNotification('Erreur lors de l\'initialisation: $e');
      Logger.error(
        'Erreur d\'initialisation AuthService: $e',
        'AuthService',
        e,
      );
    }
  }

  /// Connexion utilisateur
  Future<AuthResult> login(String email, String password) async {
    try {
      _sendNotification('Tentative de connexion en cours...');

      // Validation des entrées
      final emailValidation = _validateEmail(email);
      if (!emailValidation.isValid) {
        return AuthResult.failure(
          AuthError.invalidEmail,
          emailValidation.message,
        );
      }

      final passwordValidation = _validatePassword(password);
      if (!passwordValidation.isValid) {
        return AuthResult.failure(
          AuthError.wrongPassword,
          passwordValidation.message,
        );
      }

      // Simuler un délai réseau
      await Future.delayed(const Duration(seconds: 1));

      // Vérifier les identifiants (remplacé par Firebase Auth)
      final user = _usersDatabase.values
          .where((u) => u.email.toLowerCase() == email.toLowerCase())
          .firstOrNull;

      if (user == null) {
        return AuthResult.failure(
          AuthError.userNotFound,
          'Aucun compte trouvé avec cet email',
        );
      }

      final storedPassword = _passwords[user.id];
      if (storedPassword != _hashPassword(password)) {
        return AuthResult.failure(
          AuthError.wrongPassword,
          'Mot de passe incorrect',
        );
      }

      // Mettre à jour la dernière connexion
      final updatedUser = user.copyWith(lastLogin: DateTime.now());
      _usersDatabase[user.id] = updatedUser;
      _currentUser = updatedUser;

      // Notifier les changements
      _userController.add(_currentUser);
      _sendNotification('Connexion réussie! Bienvenue ${updatedUser.username}');

      // Simuler la persistance (remplacé par Firebase Auth)
      await _persistUser(updatedUser);

      Logger.info(
        'Utilisateur connecté: ${updatedUser.email}',
        'lib\services\auth_service_final',
      );
      return AuthResult.success(updatedUser, 'Connexion réussie');
    } catch (e) {
      final error = _mapExceptionToError(e);
      _sendNotification('Erreur de connexion: ${error.message}');
      return AuthResult.failure(error.error, error.message);
    }
  }

  /// Inscription utilisateur
  Future<AuthResult> register(
    String email,
    String password, {
    String? username,
  }) async {
    try {
      _sendNotification('Création du compte en cours...');

      // Validation des entrées
      final emailValidation = _validateEmail(email);
      if (!emailValidation.isValid) {
        return AuthResult.failure(
          AuthError.invalidEmail,
          emailValidation.message,
        );
      }

      final passwordValidation = _validatePassword(
        password,
        isRegistration: true,
      );
      if (!passwordValidation.isValid) {
        return AuthResult.failure(
          AuthError.weakPassword,
          passwordValidation.message,
        );
      }

      // Simuler un délai réseau
      await Future.delayed(const Duration(seconds: 1));

      // Vérifier si l'email existe déjà (remplacé par Firebase Auth)
      final existingUser = _usersDatabase.values
          .where((u) => u.email.toLowerCase() == email.toLowerCase())
          .firstOrNull;

      if (existingUser != null) {
        return AuthResult.failure(
          AuthError.emailAlreadyInUse,
          'Cet email est déjà utilisé',
        );
      }

      // Créer le nouvel utilisateur
      final newUser = User(
        id: _generateUserId(),
        email: email,
        username: username ?? _generateUsername(email),
        createdAt: DateTime.now(),
        lastLogin: DateTime.now(),
      );

      // Sauvegarder l'utilisateur (remplacé par Firebase Auth/Firestore)
      _usersDatabase[newUser.id] = newUser;
      _passwords[newUser.id] = _hashPassword(password);

      _currentUser = newUser;

      // Notifier les changements
      _userController.add(_currentUser);
      _sendNotification(
        'Compte créé avec succès! Bienvenue ${newUser.username}',
      );

      // Simuler la persistance (remplacé par Firebase Auth)
      await _persistUser(newUser);

      Logger.info(
        'Nouvel utilisateur créé: ${newUser.email}',
        'lib\services\auth_service_final',
      );
      return AuthResult.success(newUser, 'Inscription réussie');
    } catch (e) {
      final error = _mapExceptionToError(e);
      _sendNotification('Erreur d\'inscription: ${error.message}');
      return AuthResult.failure(error.error, error.message);
    }
  }

  /// Déconnexion utilisateur
  Future<AuthResult> logout() async {
    try {
      if (_currentUser == null) {
        return AuthResult.failure(
          AuthError.unknownError,
          'Aucun utilisateur connecté',
        );
      }

      final userEmail = _currentUser!.email;

      // Simuler un délai réseau
      await Future.delayed(const Duration(milliseconds: 500));

      // Déconnexion (remplacé par Firebase Auth.signOut())
      _currentUser = null;
      _userController.add(null);

      // Nettoyer la persistance (remplacé par Firebase Auth)
      await _clearPersistedUser();

      _sendNotification('Déconnexion réussie');
      Logger.info(
        'Utilisateur déconnecté: $userEmail',
        'lib\services\auth_service_final',
      );

      return AuthResult.success(null, 'Déconnexion réussie');
    } catch (e) {
      final error = _mapExceptionToError(e);
      _sendNotification('Erreur de déconnexion: ${error.message}');
      return AuthResult.failure(error.error, error.message);
    }
  }

  /// Obtenir l'utilisateur actuel
  User? getCurrentUser() {
    return _currentUser;
  }

  /// Mettre à jour le profil utilisateur
  Future<AuthResult> updateProfile({
    String? username,
    String? avatar,
    Map<String, dynamic>? preferences,
    List<String>? favoriteGenres,
    List<String>? favoriteArtists,
  }) async {
    try {
      if (_currentUser == null) {
        return AuthResult.failure(
          AuthError.unknownError,
          'Aucun utilisateur connecté',
        );
      }

      final updatedUser = _currentUser!.copyWith(
        username: username,
        avatar: avatar,
        preferences: preferences,
        favoriteGenres: favoriteGenres,
        favoriteArtists: favoriteArtists,
      );

      // Mettre à jour la base de données (remplacé par Firestore)
      _usersDatabase[updatedUser.id] = updatedUser;
      _currentUser = updatedUser;

      // Notifier les changements
      _userController.add(_currentUser);
      await _persistUser(updatedUser);

      _sendNotification('Profil mis à jour avec succès');
      return AuthResult.success(updatedUser, 'Profil mis à jour');
    } catch (e) {
      final error = _mapExceptionToError(e);
      _sendNotification('Erreur de mise à jour: ${error.message}');
      return AuthResult.failure(error.error, error.message);
    }
  }

  /// Réinitialiser le mot de passe
  Future<AuthResult> resetPassword(String email) async {
    try {
      final emailValidation = _validateEmail(email);
      if (!emailValidation.isValid) {
        return AuthResult.failure(
          AuthError.invalidEmail,
          emailValidation.message,
        );
      }

      // Simuler l'envoi d'email (remplacé par Firebase Auth)
      await Future.delayed(const Duration(seconds: 1));

      _sendNotification('Email de réinitialisation envoyé à $email');
      return AuthResult.success(null, 'Email de réinitialisation envoyé');
    } catch (e) {
      final error = _mapExceptionToError(e);
      _sendNotification('Erreur de réinitialisation: ${error.message}');
      return AuthResult.failure(error.error, error.message);
    }
  }

  /// Supprimer le compte utilisateur
  Future<AuthResult> deleteAccount() async {
    try {
      if (_currentUser == null) {
        return AuthResult.failure(
          AuthError.unknownError,
          'Aucun utilisateur connecté',
        );
      }

      final userId = _currentUser!.id;

      // Supprimer de la base de données (remplacé par Firebase Auth/Firestore)
      _usersDatabase.remove(userId);
      _passwords.remove(userId);

      // Déconnexion
      await logout();

      _sendNotification('Compte supprimé avec succès');
      return AuthResult.success(null, 'Compte supprimé');
    } catch (e) {
      final error = _mapExceptionToError(e);
      _sendNotification('Erreur de suppression: ${error.message}');
      return AuthResult.failure(error.error, error.message);
    }
  }

  /// Validation d'email
  ValidationResult _validateEmail(String email) {
    if (email.isEmpty) {
      return ValidationResult(false, 'L\'email ne peut pas être vide');
    }

    final emailRegex = RegExp(
      r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
    );
    if (!emailRegex.hasMatch(email)) {
      return ValidationResult(false, 'Format d\'email invalide');
    }

    return ValidationResult(true, 'Email valide');
  }

  /// Validation de mot de passe
  ValidationResult _validatePassword(
    String password, {
    bool isRegistration = false,
  }) {
    if (password.isEmpty) {
      return ValidationResult(false, 'Le mot de passe ne peut pas être vide');
    }

    if (isRegistration) {
      if (password.length < 6) {
        return ValidationResult(
          false,
          'Le mot de passe doit contenir au moins 6 caractères',
        );
      }

      if (!password.contains(RegExp(r'[A-Z]'))) {
        return ValidationResult(
          false,
          'Le mot de passe doit contenir au moins une majuscule',
        );
      }

      if (!password.contains(RegExp(r'[a-z]'))) {
        return ValidationResult(
          false,
          'Le mot de passe doit contenir au moins une minuscule',
        );
      }

      if (!password.contains(RegExp(r'[0-9]'))) {
        return ValidationResult(
          false,
          'Le mot de passe doit contenir au moins un chiffre',
        );
      }
    }

    return ValidationResult(true, 'Mot de passe valide');
  }

  /// Mapper les exceptions en erreurs d'authentification
  AuthErrorResult _mapExceptionToError(dynamic exception) {
    // Simulation de différents types d'erreurs
    if (exception.toString().contains('network')) {
      return AuthErrorResult(
        AuthError.networkError,
        'Erreur de connexion réseau',
      );
    }

    if (exception.toString().contains('timeout')) {
      return AuthErrorResult(
        AuthError.tooManyRequests,
        'Délai d\'attente dépassé',
      );
    }

    return AuthErrorResult(
      AuthError.unknownError,
      'Erreur inconnue: $exception',
    );
  }

  /// Envoyer une notification
  void _sendNotification(String message) {
    _notificationController.add(message);
    Logger.info('Notification: $message', 'lib\services\auth_service_final');
  }

  /// Générer un ID utilisateur unique
  String _generateUserId() {
    return 'user_${DateTime.now().millisecondsSinceEpoch}_${_randomString(8)}';
  }

  /// Générer un nom d'utilisateur depuis l'email
  String _generateUsername(String email) {
    final localPart = email.split('@').first;
    return localPart.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '');
  }

  /// Générer une chaîne aléatoire
  String _randomString(int length) {
    const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
    final random = DateTime.now().millisecondsSinceEpoch;
    String result = '';

    for (int i = 0; i < length; i++) {
      result += chars[(random + i) % chars.length];
    }

    return result;
  }

  /// Hasher le mot de passe (simulation, remplacé par Firebase Auth)
  String _hashPassword(String password) {
    // Simulation de hash (remplacé par le hashage sécurisé de Firebase)
    return 'hashed_${password.hashCode}_$password';
  }

  /// Persister l'utilisateur (remplacé par Firebase Auth)
  Future<void> _persistUser(User user) async {
    // Simulation de persistance locale
    await Future.delayed(const Duration(milliseconds: 100));
    // En production, utiliser Firebase Auth persistence
  }

  /// Vérifier l'utilisateur persisté (remplacé par Firebase Auth)
  Future<void> _checkPersistedUser() async {
    // Simulation de vérification de persistance
    await Future.delayed(const Duration(milliseconds: 100));
    // En production, utiliser Firebase Auth.currentUser
  }

  /// Nettoyer la persistance (remplacé par Firebase Auth)
  Future<void> _clearPersistedUser() async {
    // Simulation de nettoyage
    await Future.delayed(const Duration(milliseconds: 100));
    // En production, utiliser Firebase Auth.signOut()
  }

  /// Libérer les ressources
  void dispose() {
    _userController.close();
    _notificationController.close();
    Logger.info('AuthService disposé', 'lib\services\auth_service_final');
  }

  /// Méthodes Firebase Auth à implémenter dans le futur
  // TODO: Implémenter avec Firebase Auth
  /*
  Future<AuthResult> signInWithGoogle() async {
    // Implémentation Google Sign-In avec Firebase
  }
  
  Future<AuthResult> signInWithApple() async {
    // Implémentation Apple Sign-In avec Firebase
  }
  
  Future<void> verifyPhoneNumber(String phoneNumber) async {
    // Implémentation vérification téléphone avec Firebase
  }
  
  Stream<User?> get authStateChanges {
    // Remplacer par FirebaseAuth.instance.authStateChanges()
  }
  */
}

/// Résultat de validation
class ValidationResult {
  final bool isValid;
  final String message;

  const ValidationResult(this.isValid, this.message);
}

/// Résultat d'erreur d'authentification
class AuthErrorResult {
  final AuthError error;
  final String message;

  const AuthErrorResult(this.error, this.message);
}
