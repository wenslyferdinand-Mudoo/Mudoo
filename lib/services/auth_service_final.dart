// cspell:disable
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import '../core/logger.dart';

/// Modèle utilisateur pour Mudoo
@immutable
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
      preferences: Map<String, dynamic>.from(
        (json['preferences'] as Map<dynamic, dynamic>?) ?? {},
      ),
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

  /// Créer un User depuis un Firebase User
  factory User.fromFirebaseUser(
    firebase_auth.User firebaseUser, {
    String? username,
  }) {
    return User(
      id: firebaseUser.uid,
      email: firebaseUser.email ?? '',
      username:
          username ??
          firebaseUser.displayName ??
          _generateUsernameFromEmail(firebaseUser.email ?? ''),
      avatar: firebaseUser.photoURL,
      createdAt: firebaseUser.metadata.creationTime ?? DateTime.now(),
      lastLogin: firebaseUser.metadata.lastSignInTime ?? DateTime.now(),
    );
  }

  static String _generateUsernameFromEmail(String email) {
    final localPart = email.split('@').first;
    return localPart.replaceAll(RegExp('[^a-zA-Z0-9]'), '');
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
  userDisabled,
  operationNotAllowed,
  requiresRecentLogin,
  invalidCredential,
  accountExistsWithDifferentCredential,
  invalidVerificationCode,
  invalidVerificationId,
  cancelledByUser,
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
/// Intégration complète avec Firebase Auth
class AuthService {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  // Instances Firebase
  firebase_auth.FirebaseAuth? _firebaseAuth;
  GoogleSignIn? _googleSignIn;

  // État actuel
  User? _currentUser;
  bool _isInitialized = false;

  // Contrôleurs de stream
  final StreamController<User?> _userController =
      StreamController<User?>.broadcast();
  final StreamController<String> _notificationController =
      StreamController<String>.broadcast();

  // Getters pour les streams
  Stream<User?> get userStream => _userController.stream;
  Stream<String> get notificationStream => _notificationController.stream;

  // Getters pour l'état actuel
  User? get currentUser => _currentUser;
  bool get isInitialized => _isInitialized;
  bool get isLoggedIn => _currentUser != null;

  /// Stream des changements d'état d'authentification Firebase
  Stream<User?> get authStateChanges {
    if (_firebaseAuth == null) {
      return Stream.value(null);
    }
    return _firebaseAuth!.authStateChanges().asyncMap((firebaseUser) async {
      if (firebaseUser == null) {
        _currentUser = null;
        return null;
      }
      _currentUser = User.fromFirebaseUser(firebaseUser);
      return _currentUser;
    });
  }

  /// Initialiser le service avec Firebase
  Future<void> initialize() async {
    try {
      // Initialiser Firebase si ce n'est pas déjà fait
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }

      // Initialiser les instances Firebase
      _firebaseAuth = firebase_auth.FirebaseAuth.instance;
      _googleSignIn = GoogleSignIn();

      // Écouter les changements d'état d'authentification
      _firebaseAuth!.authStateChanges().listen((firebaseUser) {
        if (firebaseUser != null) {
          _currentUser = User.fromFirebaseUser(firebaseUser);
        } else {
          _currentUser = null;
        }
        _userController.add(_currentUser);
      });

      // Vérifier s'il y a un utilisateur déjà connecté
      final currentFirebaseUser = _firebaseAuth!.currentUser;
      if (currentFirebaseUser != null) {
        _currentUser = User.fromFirebaseUser(currentFirebaseUser);
        _userController.add(_currentUser);
      }

      _isInitialized = true;
      _sendNotification('AuthService initialisé avec succès');

      Logger.info('AuthService initialisé avec Firebase', 'AuthService');
    } catch (e) {
      _sendNotification('Erreur lors de l\'initialisation: $e');
      Logger.error(
        'Erreur d\'initialisation AuthService: $e',
        'AuthService',
        e,
      );
    }
  }

  /// Connexion utilisateur avec email/password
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

      // Vérifier que Firebase est initialisé
      if (_firebaseAuth == null) {
        return AuthResult.failure(
          AuthError.unknownError,
          'Firebase Auth non initialisé',
        );
      }

      // Connexion avec Firebase Auth
      final credential = await _firebaseAuth!.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (credential.user == null) {
        return AuthResult.failure(
          AuthError.unknownError,
          'Erreur lors de la connexion',
        );
      }

      // Créer l'utilisateur Mudoo
      final user = User.fromFirebaseUser(credential.user!);
      _currentUser = user;

      // Notifier les changements
      _userController.add(_currentUser);
      _sendNotification('Connexion réussie! Bienvenue ${user.username}');

      Logger.info('Utilisateur connecté: ${user.email}', 'AuthService');
      return AuthResult.success(user, 'Connexion réussie');
    } on firebase_auth.FirebaseAuthException catch (e) {
      final error = _mapFirebaseError(e);
      _sendNotification('Erreur de connexion: ${error.message}');
      return AuthResult.failure(error.error, error.message);
    } catch (e) {
      final error = _mapExceptionToError(e);
      _sendNotification('Erreur de connexion: ${error.message}');
      return AuthResult.failure(error.error, error.message);
    }
  }

  /// Inscription utilisateur avec email/password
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

      // Vérifier que Firebase est initialisé
      if (_firebaseAuth == null) {
        return AuthResult.failure(
          AuthError.unknownError,
          'Firebase Auth non initialisé',
        );
      }

      // Créer l'utilisateur avec Firebase Auth
      final credential = await _firebaseAuth!.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (credential.user == null) {
        return AuthResult.failure(
          AuthError.unknownError,
          'Erreur lors de la création du compte',
        );
      }

      // Mettre à jour le profil avec le username
      if (username != null && username.isNotEmpty) {
        await credential.user!.updateDisplayName(username);
      }

      // Créer l'utilisateur Mudoo
      final user = User.fromFirebaseUser(credential.user!, username: username);
      _currentUser = user;

      // Notifier les changements
      _userController.add(_currentUser);
      _sendNotification('Compte créé avec succès! Bienvenue ${user.username}');

      Logger.info('Nouvel utilisateur créé: ${user.email}', 'AuthService');
      return AuthResult.success(user, 'Inscription réussie');
    } on firebase_auth.FirebaseAuthException catch (e) {
      final error = _mapFirebaseError(e);
      _sendNotification('Erreur d\'inscription: ${error.message}');
      return AuthResult.failure(error.error, error.message);
    } catch (e) {
      final error = _mapExceptionToError(e);
      _sendNotification('Erreur d\'inscription: ${error.message}');
      return AuthResult.failure(error.error, error.message);
    }
  }

  /// Connexion avec Google
  Future<AuthResult> signInWithGoogle() async {
    try {
      _sendNotification('Connexion avec Google en cours...');

      if (_googleSignIn == null || _firebaseAuth == null) {
        return AuthResult.failure(
          AuthError.unknownError,
          'Services non initialisés',
        );
      }

      // Déclencher le flux d'authentification Google
      final GoogleSignInAccount? googleUser = await _googleSignIn!.signIn();

      if (googleUser == null) {
        return AuthResult.failure(
          AuthError.cancelledByUser,
          'Connexion annulée par l\'utilisateur',
        );
      }

      // Obtenir les détails d'authentification
      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;

      // Créer les credentials Firebase
      final credential = firebase_auth.GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // Connexion à Firebase avec les credentials Google
      final userCredential = await _firebaseAuth!.signInWithCredential(
        credential,
      );

      if (userCredential.user == null) {
        return AuthResult.failure(
          AuthError.unknownError,
          'Erreur lors de la connexion Google',
        );
      }

      // Créer l'utilisateur Mudoo
      final user = User.fromFirebaseUser(userCredential.user!);
      _currentUser = user;

      // Notifier les changements
      _userController.add(_currentUser);
      _sendNotification('Connexion Google réussie! Bienvenue ${user.username}');

      Logger.info(
        'Utilisateur connecté avec Google: ${user.email}',
        'AuthService',
      );
      return AuthResult.success(user, 'Connexion Google réussie');
    } on firebase_auth.FirebaseAuthException catch (e) {
      final error = _mapFirebaseError(e);
      _sendNotification('Erreur Google Sign-In: ${error.message}');
      return AuthResult.failure(error.error, error.message);
    } catch (e) {
      final error = _mapExceptionToError(e);
      _sendNotification('Erreur Google Sign-In: ${error.message}');
      return AuthResult.failure(error.error, error.message);
    }
  }

  /// Connexion avec Apple
  Future<AuthResult> signInWithApple() async {
    try {
      _sendNotification('Connexion avec Apple en cours...');

      if (_firebaseAuth == null) {
        return AuthResult.failure(
          AuthError.unknownError,
          'Firebase Auth non initialisé',
        );
      }

      // Déclencher le flux d'authentification Apple
      final credential = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
      );

      // Créer les credentials Firebase
      final oauthCredential = firebase_auth.OAuthProvider('apple.com')
          .credential(
            idToken: credential.identityToken,
            accessToken: credential.authorizationCode,
          );

      // Connexion à Firebase avec les credentials Apple
      final userCredential = await _firebaseAuth!.signInWithCredential(
        oauthCredential,
      );

      if (userCredential.user == null) {
        return AuthResult.failure(
          AuthError.unknownError,
          'Erreur lors de la connexion Apple',
        );
      }

      // Mettre à jour le display name si disponible
      if (credential.givenName != null || credential.familyName != null) {
        final fullName =
            '${credential.givenName ?? ''} ${credential.familyName ?? ''}'
                .trim();
        if (fullName.isNotEmpty) {
          await userCredential.user!.updateDisplayName(fullName);
        }
      }

      // Créer l'utilisateur Mudoo
      final user = User.fromFirebaseUser(userCredential.user!);
      _currentUser = user;

      // Notifier les changements
      _userController.add(_currentUser);
      _sendNotification(
        'Compte créé avec succès via Apple réussie! Bienvenue ${user.username}',
      );

      Logger.info(
        'Utilisateur connecté avec Apple: ${user.email}',
        'AuthService',
      );
      return AuthResult.success(user, 'Connexion Apple réussie');
    } on SignInWithAppleAuthorizationException catch (e) {
      if (e.code == AuthorizationErrorCode.canceled) {
        return AuthResult.failure(
          AuthError.cancelledByUser,
          'Connexion annulée par l\'utilisateur',
        );
      }
      final error = _mapExceptionToError(e);
      _sendNotification('Erreur Apple Sign-In: ${error.message}');
      return AuthResult.failure(error.error, error.message);
    } on firebase_auth.FirebaseAuthException catch (e) {
      final error = _mapFirebaseError(e);
      _sendNotification('Erreur Apple Sign-In: ${error.message}');
      return AuthResult.failure(error.error, error.message);
    } catch (e) {
      final error = _mapExceptionToError(e);
      _sendNotification('Erreur Apple Sign-In: ${error.message}');
      return AuthResult.failure(error.error, error.message);
    }
  }

  /// Vérification de numéro de téléphone
  /// Retourne un Stream pour gérer les différentes étapes de vérification
  Stream<PhoneAuthState> verifyPhoneNumber(String phoneNumber) async* {
    if (_firebaseAuth == null) {
      yield PhoneAuthState.error('Firebase Auth non initialisé');
      return;
    }

    final streamController = StreamController<PhoneAuthState>();

    try {
      await _firebaseAuth!.verifyPhoneNumber(
        phoneNumber: phoneNumber,
        verificationCompleted:
            (firebase_auth.PhoneAuthCredential credential) async {
              try {
                final userCredential = await _firebaseAuth!
                    .signInWithCredential(credential);
                if (userCredential.user != null) {
                  final user = User.fromFirebaseUser(userCredential.user!);
                  _currentUser = user;
                  _userController.add(_currentUser);
                  streamController.add(PhoneAuthState.completed(user));
                }
              } catch (e) {
                streamController.add(PhoneAuthState.error(e.toString()));
              }
            },
        verificationFailed: (firebase_auth.FirebaseAuthException e) {
          final error = _mapFirebaseError(e);
          streamController.add(PhoneAuthState.error(error.message));
        },
        codeSent: (String verificationId, int? resendToken) {
          streamController.add(
            PhoneAuthState.codeSent(verificationId, resendToken),
          );
        },
        codeAutoRetrievalTimeout: (String verificationId) {
          streamController.add(PhoneAuthState.timeout(verificationId));
        },
      );

      yield* streamController.stream;
    } finally {
      await streamController.close();
    }
  }

  /// Vérifier le code SMS et connecter l'utilisateur
  Future<AuthResult> verifyPhoneCode(
    String verificationId,
    String smsCode,
  ) async {
    try {
      if (_firebaseAuth == null) {
        return AuthResult.failure(
          AuthError.unknownError,
          'Firebase Auth non initialisé',
        );
      }

      final credential = firebase_auth.PhoneAuthProvider.credential(
        verificationId: verificationId,
        smsCode: smsCode,
      );

      final userCredential = await _firebaseAuth!.signInWithCredential(
        credential,
      );

      if (userCredential.user == null) {
        return AuthResult.failure(
          AuthError.unknownError,
          'Erreur lors de la vérification',
        );
      }

      final user = User.fromFirebaseUser(userCredential.user!);
      _currentUser = user;
      _userController.add(_currentUser);

      _sendNotification('Vérification réussie! Bienvenue ${user.username}');
      return AuthResult.success(user, 'Connexion par téléphone réussie');
    } on firebase_auth.FirebaseAuthException catch (e) {
      final error = _mapFirebaseError(e);
      _sendNotification('Erreur de vérification: ${error.message}');
      return AuthResult.failure(error.error, error.message);
    } catch (e) {
      final error = _mapExceptionToError(e);
      _sendNotification('Erreur de vérification: ${error.message}');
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

      // Déconnexion de Firebase
      if (_firebaseAuth != null) {
        await _firebaseAuth!.signOut();
      }

      // Déconnexion de Google si nécessaire
      if (_googleSignIn != null) {
        await _googleSignIn!.signOut();
      }

      _currentUser = null;
      _userController.add(null);

      _sendNotification('Déconnexion réussie');
      Logger.info('Utilisateur déconnecté: $userEmail', 'AuthService');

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

      final firebaseUser = _firebaseAuth?.currentUser;
      if (firebaseUser == null) {
        return AuthResult.failure(
          AuthError.unknownError,
          'Utilisateur Firebase non trouvé',
        );
      }

      // Mettre à jour le displayName sur Firebase si le username change
      if (username != null && username.isNotEmpty) {
        await firebaseUser.updateDisplayName(username);
      }

      // Mettre à jour la photo si fournie
      if (avatar != null && avatar.isNotEmpty) {
        await firebaseUser.updatePhotoURL(avatar);
      }

      // Recharger l'utilisateur pour obtenir les dernières données
      await firebaseUser.reload();

      final updatedUser = _currentUser!.copyWith(
        username: username,
        avatar: avatar ?? firebaseUser.photoURL,
        preferences: preferences,
        favoriteGenres: favoriteGenres,
        favoriteArtists: favoriteArtists,
      );

      _currentUser = updatedUser;
      _userController.add(_currentUser);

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

      if (_firebaseAuth == null) {
        return AuthResult.failure(
          AuthError.unknownError,
          'Firebase Auth non initialisé',
        );
      }

      await _firebaseAuth!.sendPasswordResetEmail(email: email);

      _sendNotification('Email de réinitialisation envoyé à $email');
      return AuthResult.success(null, 'Email de réinitialisation envoyé');
    } on firebase_auth.FirebaseAuthException catch (e) {
      final error = _mapFirebaseError(e);
      _sendNotification('Erreur de réinitialisation: ${error.message}');
      return AuthResult.failure(error.error, error.message);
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

      final firebaseUser = _firebaseAuth?.currentUser;
      if (firebaseUser == null) {
        return AuthResult.failure(
          AuthError.unknownError,
          'Utilisateur Firebase non trouvé',
        );
      }

      // Supprimer le compte Firebase
      await firebaseUser.delete();

      // Déconnexion locale
      _currentUser = null;
      _userController.add(null);

      _sendNotification('Compte supprimé avec succès');
      return AuthResult.success(null, 'Compte supprimé');
    } on firebase_auth.FirebaseAuthException catch (e) {
      if (e.code == 'requires-recent-login') {
        return AuthResult.failure(
          AuthError.requiresRecentLogin,
          'Veuillez vous reconnecter avant de supprimer votre compte',
        );
      }
      final error = _mapFirebaseError(e);
      _sendNotification('Erreur de suppression: ${error.message}');
      return AuthResult.failure(error.error, error.message);
    } catch (e) {
      final error = _mapExceptionToError(e);
      _sendNotification('Erreur de suppression: ${error.message}');
      return AuthResult.failure(error.error, error.message);
    }
  }

  /// Changer le mot de passe
  Future<AuthResult> changePassword(
    String currentPassword,
    String newPassword,
  ) async {
    try {
      if (_currentUser == null || _firebaseAuth?.currentUser == null) {
        return AuthResult.failure(
          AuthError.unknownError,
          'Aucun utilisateur connecté',
        );
      }

      final passwordValidation = _validatePassword(
        newPassword,
        isRegistration: true,
      );
      if (!passwordValidation.isValid) {
        return AuthResult.failure(
          AuthError.weakPassword,
          passwordValidation.message,
        );
      }

      // Réauthentifier l'utilisateur
      final credential = firebase_auth.EmailAuthProvider.credential(
        email: _currentUser!.email,
        password: currentPassword,
      );

      await _firebaseAuth!.currentUser!.reauthenticateWithCredential(
        credential,
      );

      // Changer le mot de passe
      await _firebaseAuth!.currentUser!.updatePassword(newPassword);

      _sendNotification('Mot de passe changé avec succès');
      return AuthResult.success(
        _currentUser,
        'Mot de passe changé avec succès',
      );
    } on firebase_auth.FirebaseAuthException catch (e) {
      final error = _mapFirebaseError(e);
      _sendNotification('Erreur: ${error.message}');
      return AuthResult.failure(error.error, error.message);
    } catch (e) {
      final error = _mapExceptionToError(e);
      _sendNotification('Erreur: ${error.message}');
      return AuthResult.failure(error.error, error.message);
    }
  }

  /// Réauthentifier l'utilisateur
  Future<AuthResult> reauthenticate(String password) async {
    try {
      if (_currentUser == null || _firebaseAuth?.currentUser == null) {
        return AuthResult.failure(
          AuthError.unknownError,
          'Aucun utilisateur connecté',
        );
      }

      final credential = firebase_auth.EmailAuthProvider.credential(
        email: _currentUser!.email,
        password: password,
      );

      await _firebaseAuth!.currentUser!.reauthenticateWithCredential(
        credential,
      );

      return AuthResult.success(_currentUser, 'Réauthentification réussie');
    } on firebase_auth.FirebaseAuthException catch (e) {
      final error = _mapFirebaseError(e);
      return AuthResult.failure(error.error, error.message);
    } catch (e) {
      final error = _mapExceptionToError(e);
      return AuthResult.failure(error.error, error.message);
    }
  }

  /// Validation d'email
  ValidationResult _validateEmail(String email) {
    if (email.isEmpty) {
      return const ValidationResult(false, 'L\'email ne peut pas être vide');
    }

    final emailRegex = RegExp(
      r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
    );
    if (!emailRegex.hasMatch(email)) {
      return const ValidationResult(false, 'Format d\'email invalide');
    }

    return const ValidationResult(true, 'Email valide');
  }

  /// Validation de mot de passe
  ValidationResult _validatePassword(
    String password, {
    bool isRegistration = false,
  }) {
    if (password.isEmpty) {
      return const ValidationResult(
        false,
        'Le mot de passe ne peut pas être vide',
      );
    }

    if (isRegistration) {
      if (password.length < 6) {
        return const ValidationResult(
          false,
          'Le mot de passe doit contenir au moins 6 caractères',
        );
      }

      if (!password.contains(RegExp('[A-Z]'))) {
        return const ValidationResult(
          false,
          'Le mot de passe doit contenir au moins une majuscule',
        );
      }

      if (!password.contains(RegExp('[a-z]'))) {
        return const ValidationResult(
          false,
          'Le mot de passe doit contenir au moins une minuscule',
        );
      }

      if (!password.contains(RegExp('[0-9]'))) {
        return const ValidationResult(
          false,
          'Le mot de passe doit contenir au moins un chiffre',
        );
      }
    }

    return const ValidationResult(true, 'Mot de passe valide');
  }

  /// Mapper les erreurs Firebase Auth en AuthError
  AuthErrorResult _mapFirebaseError(firebase_auth.FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return const AuthErrorResult(
          AuthError.invalidEmail,
          'Format d\'email invalide',
        );
      case 'user-disabled':
        return const AuthErrorResult(
          AuthError.userDisabled,
          'Ce compte a été désactivé',
        );
      case 'user-not-found':
        return const AuthErrorResult(
          AuthError.userNotFound,
          'Aucun compte trouvé avec cet email',
        );
      case 'wrong-password':
        return const AuthErrorResult(
          AuthError.wrongPassword,
          'Mot de passe incorrect',
        );
      case 'email-already-in-use':
        return const AuthErrorResult(
          AuthError.emailAlreadyInUse,
          'Cet email est déjà utilisé',
        );
      case 'weak-password':
        return const AuthErrorResult(
          AuthError.weakPassword,
          'Le mot de passe est trop faible',
        );
      case 'operation-not-allowed':
        return const AuthErrorResult(
          AuthError.operationNotAllowed,
          'Cette opération n\'est pas autorisée',
        );
      case 'too-many-requests':
        return const AuthErrorResult(
          AuthError.tooManyRequests,
          'Trop de tentatives. Veuillez réessayer plus tard',
        );
      case 'network-request-failed':
        return const AuthErrorResult(
          AuthError.networkError,
          'Erreur de connexion réseau',
        );
      case 'invalid-credential':
        return const AuthErrorResult(
          AuthError.invalidCredential,
          'Les informations d\'identification sont invalides',
        );
      case 'account-exists-with-different-credential':
        return const AuthErrorResult(
          AuthError.accountExistsWithDifferentCredential,
          'Un compte existe déjà avec cette email mais avec une méthode de connexion différente',
        );
      case 'invalid-verification-code':
        return const AuthErrorResult(
          AuthError.invalidVerificationCode,
          'Code de vérification invalide',
        );
      case 'invalid-verification-id':
        return const AuthErrorResult(
          AuthError.invalidVerificationId,
          'ID de vérification invalide',
        );
      case 'requires-recent-login':
        return const AuthErrorResult(
          AuthError.requiresRecentLogin,
          'Veuillez vous reconnecter avant de faire cette action',
        );
      default:
        return AuthErrorResult(
          AuthError.unknownError,
          'Erreur: ${e.message ?? e.code}',
        );
    }
  }

  /// Mapper les exceptions génériques en erreurs d'authentification
  AuthErrorResult _mapExceptionToError(dynamic exception) {
    final errorString = exception.toString().toLowerCase();

    if (errorString.contains('network')) {
      return const AuthErrorResult(
        AuthError.networkError,
        'Erreur de connexion réseau',
      );
    }

    if (errorString.contains('timeout')) {
      return const AuthErrorResult(
        AuthError.tooManyRequests,
        'Délai d\'attente dépassé',
      );
    }

    if (errorString.contains('cancel')) {
      return const AuthErrorResult(
        AuthError.cancelledByUser,
        'Opération annulée',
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
    Logger.info('Notification: $message', 'AuthService');
  }

  /// Libérer les ressources
  void dispose() {
    _userController.close();
    _notificationController.close();
    Logger.info('AuthService disposé', 'AuthService');
  }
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

/// État de la vérification par téléphone
class PhoneAuthState {
  final PhoneAuthStatus status;
  final User? user;
  final String? verificationId;
  final int? resendToken;
  final String? errorMessage;

  const PhoneAuthState._({
    required this.status,
    this.user,
    this.verificationId,
    this.resendToken,
    this.errorMessage,
  });

  factory PhoneAuthState.codeSent(String verificationId, int? resendToken) {
    return PhoneAuthState._(
      status: PhoneAuthStatus.codeSent,
      verificationId: verificationId,
      resendToken: resendToken,
    );
  }

  factory PhoneAuthState.completed(User user) {
    return PhoneAuthState._(status: PhoneAuthStatus.completed, user: user);
  }

  factory PhoneAuthState.timeout(String verificationId) {
    return PhoneAuthState._(
      status: PhoneAuthStatus.timeout,
      verificationId: verificationId,
    );
  }

  factory PhoneAuthState.error(String message) {
    return PhoneAuthState._(
      status: PhoneAuthStatus.error,
      errorMessage: message,
    );
  }
}

/// Statut de la vérification par téléphone
enum PhoneAuthStatus { codeSent, completed, timeout, error }
