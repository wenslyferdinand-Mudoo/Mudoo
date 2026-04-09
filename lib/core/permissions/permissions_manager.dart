// cspell:disable
/// ============================================
/// CORE - PERMISSIONS MANAGER
/// ============================================
/// Gestion intelligente des permissions système
/// pour Android (storage, audio, notifications)
/// Compatible Android 10/11/12+/13+ et iOS
library;

import 'dart:io';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:permission_handler/permission_handler.dart';

// ==========================================
// ENUMS
// ==========================================

/// Types de permissions requises par Mudoo
enum MudooPermission { storage, audio, notification, mediaLibrary }

/// Statut de permission étendu
enum PermissionStatusExtended {
  granted,
  denied,
  permanentlyDenied,
  restricted,
  provisional,
  limited,
  unknown,
}

// ==========================================
// RÉSULTAT DE PERMISSIONS
// ==========================================

/// Résultat détaillé des demandes de permissions Mudoo
class PermissionsResult {
  final bool audioGranted;
  final bool notificationGranted;
  final bool storageGranted;

  const PermissionsResult({
    required this.audioGranted,
    required this.notificationGranted,
    required this.storageGranted,
  });

  /// Toutes les permissions critiques sont accordées
  bool get allGranted => audioGranted && notificationGranted && storageGranted;

  /// Permission minimale pour lire de la musique
  bool get canPlayMusic => audioGranted;

  /// Statuts détaillés sous forme de map
  Map<String, bool> toMap() => {
    'audio': audioGranted,
    'notification': notificationGranted,
    'storage': storageGranted,
  };

  @override
  String toString() =>
      'PermissionsResult('
      'audio: $audioGranted, '
      'notification: $notificationGranted, '
      'storage: $storageGranted)';
}

// ==========================================
// PERMISSIONS MANAGER
// ==========================================

/// Gestionnaire de permissions Mudoo — Singleton
/// Gère les permissions de façon adaptative selon la version Android
class PermissionsManager {
  static final PermissionsManager _instance = PermissionsManager._internal();
  factory PermissionsManager() => _instance;
  PermissionsManager._internal();

  final DeviceInfoPlugin _deviceInfo = DeviceInfoPlugin();
  int? _androidSdkVersion;

  // ==========================================
  // DÉTECTION ANDROID SDK
  // ==========================================

  /// Initialise et met en cache la version SDK Android
  Future<int> _getAndroidSdkVersion() async {
    if (_androidSdkVersion != null) return _androidSdkVersion!;
    if (!Platform.isAndroid) return 0;
    final info = await _deviceInfo.androidInfo;
    _androidSdkVersion = info.version.sdkInt;
    return _androidSdkVersion!;
  }

  // ==========================================
  // RÉSOLUTION DES PERMISSIONS
  // ==========================================

  /// Retourne les permissions audio adaptées à la version Android
  /// - Android 13+ (API 33+) : READ_MEDIA_AUDIO
  /// - Android 10-12 (API 29-32) : READ_EXTERNAL_STORAGE (scoped)
  /// - Android < 10 (API < 29) : READ_EXTERNAL_STORAGE + WRITE
  Future<List<Permission>> _resolveAudioPermissions() async {
    if (Platform.isIOS) return [Permission.mediaLibrary];
    final sdk = await _getAndroidSdkVersion();
    if (sdk >= 33) {
      return [Permission.audio];
    } else {
      return [Permission.storage];
    }
  }

  /// Retourne les permissions de notification adaptées à la version Android
  /// - Android 13+ (API 33+) : POST_NOTIFICATIONS requis
  /// - Avant Android 13 : accordé automatiquement
  Future<List<Permission>> _resolveNotificationPermissions() async {
    if (Platform.isIOS) return [Permission.notification];
    final sdk = await _getAndroidSdkVersion();
    if (sdk >= 33) {
      return [Permission.notification];
    }
    return [];
  }

  /// Résout une MudooPermission en liste de Permission réelles
  Future<List<Permission>> _resolve(MudooPermission p) async {
    switch (p) {
      case MudooPermission.audio:
        return _resolveAudioPermissions();
      case MudooPermission.storage:
        return [Permission.storage];
      case MudooPermission.notification:
        return _resolveNotificationPermissions();
      case MudooPermission.mediaLibrary:
        return [Permission.mediaLibrary];
    }
  }

  // ==========================================
  // VÉRIFICATION
  // ==========================================

  /// Vérifie le statut d'une MudooPermission
  Future<PermissionStatus> checkPermission(MudooPermission permission) async {
    final permissions = await _resolve(permission);
    if (permissions.isEmpty) return PermissionStatus.granted;

    PermissionStatus worst = PermissionStatus.granted;
    for (final p in permissions) {
      final status = await p.status;
      if (status.isPermanentlyDenied) return PermissionStatus.permanentlyDenied;
      if (status.isDenied) worst = PermissionStatus.denied;
    }
    return worst;
  }

  /// Vérifie le statut d'une Permission brute
  Future<PermissionStatus> checkRawPermission(Permission permission) async {
    return permission.status;
  }

  /// Vérifie si toutes les permissions Mudoo sont accordées
  Future<bool> areAllPermissionsGranted() async {
    for (final p in MudooPermission.values) {
      final status = await checkPermission(p);
      if (!status.isGranted) return false;
    }
    return true;
  }

  /// Vérifie si une permission est définitivement refusée
  Future<bool> isPermanentlyDenied(MudooPermission permission) async {
    final status = await checkPermission(permission);
    return status.isPermanentlyDenied;
  }

  /// Vérifie si le rationale doit être affiché avant de demander la permission
  /// (Android uniquement — retourne false sur iOS)
  Future<bool> shouldShowRationale(MudooPermission permission) async {
    if (!Platform.isAndroid) return false;
    final permissions = await _resolve(permission);
    for (final p in permissions) {
      if (await p.shouldShowRequestRationale) return true;
    }
    return false;
  }

  // ==========================================
  // DEMANDES DE PERMISSIONS
  // ==========================================

  /// Demande les permissions audio adaptées à la version Android
  Future<bool> requestAudioPermissions() async {
    final permissions = await _resolveAudioPermissions();
    for (final p in permissions) {
      final status = await p.request();
      if (status.isGranted) return true;
    }
    return false;
  }

  /// Demande une MudooPermission spécifique
  /// Retourne true si au moins une des permissions sous-jacentes est accordée
  Future<bool> requestPermission(MudooPermission permission) async {
    final permissions = await _resolve(permission);
    if (permissions.isEmpty) return true;

    bool anyGranted = false;
    for (final p in permissions) {
      final status = await p.request();
      if (status.isGranted) anyGranted = true;
    }
    return anyGranted;
  }

  /// Demande une Permission brute directement
  Future<PermissionStatus> requestRawPermission(Permission permission) async {
    return permission.request();
  }

  /// Demande toutes les permissions requises par Mudoo
  /// Retourne un [PermissionsResult] détaillé
  Future<PermissionsResult> requestAllPermissions() async {
    final audioGranted = await requestAudioPermissions();

    final notifPerms = await _resolveNotificationPermissions();
    bool notifGranted = notifPerms.isEmpty; // accordé implicitement si vide
    for (final p in notifPerms) {
      final status = await p.request();
      if (status.isGranted) {
        notifGranted = true;
        break;
      }
    }

    return PermissionsResult(
      audioGranted: audioGranted,
      notificationGranted: notifGranted,
      storageGranted: audioGranted,
    );
  }

  // ==========================================
  // UTILITAIRES
  // ==========================================

  /// Ouvre les paramètres système de l'application
  Future<void> openSystemSettings() async {
    await openAppSettings();
  }

  /// Message explicatif (rationale) pour chaque type de permission
  String getRationale(MudooPermission permission) {
    switch (permission) {
      case MudooPermission.audio:
        return "Mudoo a besoin d'accéder à vos fichiers audio "
            'pour scanner et lire votre bibliothèque musicale.';
      case MudooPermission.storage:
        return "L'accès au stockage permet à Mudoo de trouver "
            'les fichiers musicaux sur votre appareil.';
      case MudooPermission.notification:
        return "Les notifications permettent d'afficher les contrôles "
            'de lecture sur l\'écran de verrouillage et dans la barre de statut.';
      case MudooPermission.mediaLibrary:
        return "Mudoo a besoin d'accéder à votre bibliothèque musicale "
            'pour afficher et lire vos chansons.';
    }
  }

  /// Message explicatif pour une Permission brute
  String getRationaleForRaw(Permission permission) {
    if (permission == Permission.storage) {
      return getRationale(MudooPermission.storage);
    } else if (permission == Permission.audio) {
      return getRationale(MudooPermission.audio);
    } else if (permission == Permission.notification) {
      return getRationale(MudooPermission.notification);
    } else if (permission == Permission.mediaLibrary) {
      return getRationale(MudooPermission.mediaLibrary);
    }
    return "Cette permission est nécessaire pour le fonctionnement de l'application.";
  }

  /// Surveille les changements de statut d'une permission
  /// Émet un nouveau statut à chaque [interval]
  /// Arrête automatiquement après [maxChecks] vérifications (0 = infini)
  Stream<PermissionStatus> watchPermission(
    MudooPermission permission, {
    Duration interval = const Duration(seconds: 2),
    int maxChecks = 30,
  }) async* {
    int checks = 0;
    while (maxChecks == 0 || checks < maxChecks) {
      yield await checkPermission(permission);
      checks++;
      await Future.delayed(interval);
    }
  }

  /// Vérifie les statuts de toutes les permissions Mudoo
  Future<Map<MudooPermission, PermissionStatus>> checkAllStatuses() async {
    final Map<MudooPermission, PermissionStatus> result = {};
    for (final p in MudooPermission.values) {
      result[p] = await checkPermission(p);
    }
    return result;
  }
}

// ==========================================
// EXTENSIONS
// ==========================================

/// Convertit un [PermissionStatus] en [PermissionStatusExtended]
extension PermissionStatusExtension on PermissionStatus {
  PermissionStatusExtended toExtended() {
    switch (this) {
      case PermissionStatus.granted:
        return PermissionStatusExtended.granted;
      case PermissionStatus.denied:
        return PermissionStatusExtended.denied;
      case PermissionStatus.permanentlyDenied:
        return PermissionStatusExtended.permanentlyDenied;
      case PermissionStatus.restricted:
        return PermissionStatusExtended.restricted;
      case PermissionStatus.provisional:
        return PermissionStatusExtended.provisional;
      case PermissionStatus.limited:
        return PermissionStatusExtended.limited;
    }
  }

  /// Vrai si la permission est utilisable (granted ou provisional)
  bool get isUsable =>
      this == PermissionStatus.granted || this == PermissionStatus.provisional;
}

/// Extension utilitaire sur MudooPermission
extension MudooPermissionExtension on MudooPermission {
  String get displayName {
    switch (this) {
      case MudooPermission.audio:
        return 'Accès Audio';
      case MudooPermission.storage:
        return 'Stockage';
      case MudooPermission.notification:
        return 'Notifications';
      case MudooPermission.mediaLibrary:
        return 'Bibliothèque Musicale';
    }
  }

  bool get isRequired {
    switch (this) {
      case MudooPermission.audio:
      case MudooPermission.storage:
        return true;
      case MudooPermission.notification:
      case MudooPermission.mediaLibrary:
        return false;
    }
  }
}
