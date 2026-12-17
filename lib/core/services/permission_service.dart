import 'dart:io';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import '../logger.dart';

/// Résultat d'une demande de permission
class PermissionResult {
  final bool audioGranted;
  final bool notificationGranted;
  final bool storageGranted;

  const PermissionResult({
    required this.audioGranted,
    required this.notificationGranted,
    required this.storageGranted,
  });

  bool get canScanMusic => audioGranted || storageGranted;
  bool get allGranted => audioGranted && notificationGranted;

  PermissionResult copyWith({
    bool? audioGranted,
    bool? notificationGranted,
    bool? storageGranted,
  }) {
    return PermissionResult(
      audioGranted: audioGranted ?? this.audioGranted,
      notificationGranted: notificationGranted ?? this.notificationGranted,
      storageGranted: storageGranted ?? this.storageGranted,
    );
  }

  @override
  String toString() =>
      'PermissionResult('
      'audio: $audioGranted, '
      'notification: $notificationGranted, '
      'storage: $storageGranted)';
}

/// Service de gestion des permissions adapté selon la version Android
class PermissionService {
  static final PermissionService _instance = PermissionService._internal();
  factory PermissionService() => _instance;
  PermissionService._internal();

  final DeviceInfoPlugin _deviceInfo = DeviceInfoPlugin();

  /// Android SDK version (cached)
  int? _androidSdkVersion;

  Future<int> _getAndroidSdkVersion() async {
    if (_androidSdkVersion != null) return _androidSdkVersion!;
    try {
      if (Platform.isAndroid) {
        final info = await _deviceInfo.androidInfo;
        _androidSdkVersion = info.version.sdkInt;
        return _androidSdkVersion!;
      }
    } catch (e) {
      Logger.error('DeviceInfo error: $e');
    }
    return 0;
  }

  /// Request all required permissions, returns result
  Future<PermissionResult> requestAllPermissions() async {
    bool audioGranted = false;
    bool notificationGranted = false;
    bool storageGranted = false;

    try {
      if (Platform.isAndroid) {
        final sdk = await _getAndroidSdkVersion();

        if (sdk >= 33) {
          // Android 13+ — READ_MEDIA_AUDIO + POST_NOTIFICATIONS
          final audio = await Permission.audio.request();
          audioGranted = audio.isGranted;

          final notif = await Permission.notification.request();
          notificationGranted = notif.isGranted;
          storageGranted = audioGranted;
        } else if (sdk >= 30) {
          // Android 11-12 — READ_EXTERNAL_STORAGE
          final storage = await Permission.storage.request();
          storageGranted = storage.isGranted;
          audioGranted = storageGranted;
          notificationGranted = true; // Not required below API 33
        } else {
          // Android 10 and below
          final storage = await Permission.storage.request();
          storageGranted = storage.isGranted;
          audioGranted = storageGranted;
          notificationGranted = true;
        }
      } else if (Platform.isIOS) {
        final media = await Permission.mediaLibrary.request();
        audioGranted = media.isGranted;
        storageGranted = media.isGranted;

        final notif = await Permission.notification.request();
        notificationGranted = notif.isGranted;
      } else {
        audioGranted = true;
        storageGranted = true;
        notificationGranted = true;
      }
    } catch (e) {
      Logger.error('requestAllPermissions error: $e');
    }

    final result = PermissionResult(
      audioGranted: audioGranted,
      notificationGranted: notificationGranted,
      storageGranted: storageGranted,
    );

    Logger.info(
      'Permissions — audio: $audioGranted, notif: $notificationGranted, storage: $storageGranted',
    );

    return result;
  }

  /// Check current permission status without requesting
  Future<PermissionResult> checkPermissions() async {
    bool audioGranted = false;
    bool notificationGranted = false;
    bool storageGranted = false;

    try {
      if (Platform.isAndroid) {
        final sdk = await _getAndroidSdkVersion();

        if (sdk >= 33) {
          audioGranted = await Permission.audio.isGranted;
          notificationGranted = await Permission.notification.isGranted;
          storageGranted = audioGranted;
        } else {
          storageGranted = await Permission.storage.isGranted;
          audioGranted = storageGranted;
          notificationGranted = true;
        }
      } else if (Platform.isIOS) {
        audioGranted = await Permission.mediaLibrary.isGranted;
        storageGranted = audioGranted;
        notificationGranted = await Permission.notification.isGranted;
      } else {
        audioGranted = true;
        storageGranted = true;
        notificationGranted = true;
      }
    } catch (e) {
      Logger.error('checkPermissions error: $e');
    }

    return PermissionResult(
      audioGranted: audioGranted,
      notificationGranted: notificationGranted,
      storageGranted: storageGranted,
    );
  }

  /// Open app settings if permissions are permanently denied
  Future<void> openSettings() async {
    try {
      await openAppSettings();
    } catch (e) {
      Logger.error('openSettings error: $e');
    }
  }

  /// Check if storage/audio permission is permanently denied
  Future<bool> isAudioPermanentlyDenied() async {
    try {
      if (Platform.isAndroid) {
        final sdk = await _getAndroidSdkVersion();
        if (sdk >= 33) {
          return await Permission.audio.isPermanentlyDenied;
        } else {
          return await Permission.storage.isPermanentlyDenied;
        }
      }
    } catch (e) {
      Logger.error('isAudioPermanentlyDenied error: $e');
    }
    return false;
  }

  /// Check if notification permission is permanently denied
  Future<bool> isNotificationPermanentlyDenied() async {
    try {
      if (Platform.isAndroid) {
        final sdk = await _getAndroidSdkVersion();
        if (sdk >= 33) {
          return await Permission.notification.isPermanentlyDenied;
        }
        return false; // auto-granted below API 33
      }
      if (Platform.isIOS) {
        return await Permission.notification.isPermanentlyDenied;
      }
    } catch (e) {
      Logger.error('isNotificationPermanentlyDenied error: $e');
    }
    return false;
  }

  /// Returns true if the user should see a rationale dialog before requesting
  /// audio/storage permission (Android only)
  Future<bool> shouldShowAudioRationale() async {
    try {
      if (!Platform.isAndroid) return false;
      final sdk = await _getAndroidSdkVersion();
      if (sdk >= 33) {
        return await Permission.audio.shouldShowRequestRationale;
      } else {
        return await Permission.storage.shouldShowRequestRationale;
      }
    } catch (e) {
      Logger.error('shouldShowAudioRationale error: $e');
    }
    return false;
  }

  /// Returns true if the user should see a rationale dialog before requesting
  /// notification permission (Android 13+ only)
  Future<bool> shouldShowNotificationRationale() async {
    try {
      if (!Platform.isAndroid) return false;
      final sdk = await _getAndroidSdkVersion();
      if (sdk >= 33) {
        return await Permission.notification.shouldShowRequestRationale;
      }
    } catch (e) {
      Logger.error('shouldShowNotificationRationale error: $e');
    }
    return false;
  }
}
