/// ============================================
/// CORE - PERMISSIONS MANAGER
/// ============================================
/// Gestion intelligente des permissions système
/// pour Android (storage, audio, notifications)

import 'dart:io';
import 'package:permission_handler/permission_handler.dart';

/// Types de permissions requises par Mudoo
enum MudooPermission {
  storage,
  audio,
  notification,
}

/// Statut de permission étendu
enum PermissionStatusExtended {
  granted,
  denied,
  permanentlyDenied,
  restricted,
  provisional,
  unknown,
}

/// Gestionnaire de permissions Mudoo
class PermissionsManager {
  static final PermissionsManager _instance = PermissionsManager._internal();
  factory PermissionsManager() => _instance;
  PermissionsManager._internal();

  /// Permissions requises pour le fonctionnement complet
  List<Permission> get _requiredPermissions {
    if (Platform.isAndroid) {
      return [
        Permission.storage,
        Permission.audio,
        Permission.notification,
      ];
    } else if (Platform.isIOS) {
      return [
        Permission.mediaLibrary,
        Permission.notification,
      ];
    }
    return [];
  }

  /// Vérifier toutes les permissions d'un coup
  Future<Map<Permission, PermissionStatus>> checkAllPermissions() async {
    final Map<Permission, PermissionStatus> statuses = {};
    
    for (final permission in _requiredPermissions) {
      statuses[permission] = await permission.status;
    }
    
    return statuses;
  }

  /// Vérifier si toutes les permissions sont accordées
  Future<bool> areAllPermissionsGranted() async {
    final statuses = await checkAllPermissions();
    return statuses.values.every((status) => status.isGranted);
  }

  /// Demander toutes les permissions
  /// Retourne true si toutes sont accordées
  Future<bool> requestAllPermissions() async {
    final Map<Permission, PermissionStatus> results = {};
    
    for (final permission in _requiredPermissions) {
      final status = await permission.request();
      results[permission] = status;
    }
    
    return results.values.every((status) => status.isGranted);
  }

  /// Demander une permission spécifique
  Future<PermissionStatus> requestPermission(Permission permission) async {
    return await permission.request();
  }

  /// Vérifier si une permission est définitivement refusée
  Future<bool> isPermanentlyDenied(Permission permission) async {
    final status = await permission.status;
    return status.isPermanentlyDenied;
  }

  /// Ouvrir les paramètres système
  Future<void> openAppSettings() async {
    await openAppSettings();
  }

  /// Stream pour surveiller les changements de permission
  Stream<PermissionStatus> watchPermission(Permission permission) async* {
    while (true) {
      yield await permission.status;
      await Future.delayed(const Duration(seconds: 1));
    }
  }

  /// Message explicatif pour chaque permission
  String getPermissionRationale(Permission permission) {
    switch (permission) {
      case Permission.storage:
        return 'Mudoo a besoin d\'accéder à vos fichiers audio pour scanner votre bibliothèque musicale.';
      case Permission.audio:
        return 'L\'accès audio est nécessaire pour la lecture de musique en arrière-plan.';
      case Permission.notification:
        return 'Les notifications permettent d\'afficher les contrôles de lecture sur l\'écran de verrouillage.';
      case Permission.mediaLibrary:
        return 'Mudoo a besoin d\'accéder à votre bibliothèque musicale.';
      default:
        return 'Cette permission est nécessaire pour le fonctionnement de l\'application.';
    }
  }
}

/// Extension pour convertir PermissionStatus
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
        return PermissionStatusExtended.unknown;
    }
  }
}
