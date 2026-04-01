import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../logger.dart';

/// Service de notifications locales pour Mudoo
/// Gère : scan progress, scan completed, duplicates, cleanup
class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _isInitialized = false;
  bool get isInitialized => _isInitialized;

  static const String _channelIdScan = 'mudoo_scan';
  static const String _channelIdAlert = 'mudoo_alert';

  static const int _idScanProgress = 1;
  static const int _idScanComplete = 2;
  static const int _idDuplicate = 3;
  static const int _idCleanup = 4;

  /// Initialize notification service
  Future<void> initialize() async {
    if (_isInitialized) return;
    try {
      const androidSettings = AndroidInitializationSettings(
        '@mipmap/ic_launcher',
      );
      const iosSettings = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      const settings = InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      );

      await _plugin.initialize(settings);

      if (Platform.isAndroid) {
        await _createChannels();
      }

      _isInitialized = true;
      Logger.info('NotificationService initialized');
    } catch (e) {
      Logger.error('NotificationService init failed: $e');
    }
  }

  Future<void> _createChannels() async {
    final androidPlugin = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (androidPlugin == null) return;

    await androidPlugin.createNotificationChannel(
      const AndroidNotificationChannel(
        _channelIdScan,
        'Scan Musique',
        description: 'Progression du scan de la bibliothèque musicale',
        importance: Importance.low,
        showBadge: false,
      ),
    );
    await androidPlugin.createNotificationChannel(
      AndroidNotificationChannel(
        _channelIdAlert,
        'Alertes Mudoo',
        description: 'Alertes et notifications importantes',
        importance: Importance.high,
        playSound: true,
        enableVibration: true,
        vibrationPattern: Int64List.fromList([0, 250, 100, 250]),
      ),
    );
  }

  /// Show scan progress notification
  Future<void> showScanProgress(int found, {String? message}) async {
    if (!_isInitialized) return;
    try {
      await _plugin.show(
        _idScanProgress,
        'Scan en cours...',
        message ?? '$found fichiers découverts',
        const NotificationDetails(
          android: AndroidNotificationDetails(
            _channelIdScan,
            'Scan Musique',
            channelDescription: 'Progression du scan',
            importance: Importance.low,
            priority: Priority.low,
            ongoing: true,
            showProgress: true,
            indeterminate: true,
            icon: '@mipmap/ic_launcher',
          ),
        ),
      );
    } catch (e) {
      Logger.error('showScanProgress error: $e');
    }
  }

  /// Show scan completed notification
  Future<void> showScanCompleted(int totalTracks) async {
    if (!_isInitialized) return;
    try {
      await _plugin.cancel(_idScanProgress);
      await _plugin.show(
        _idScanComplete,
        '✅ Scan terminé !',
        'Votre bibliothèque est prête — $totalTracks chansons',
        NotificationDetails(
          android: AndroidNotificationDetails(
            _channelIdAlert,
            'Alertes Mudoo',
            channelDescription: 'Scan terminé',
            importance: Importance.high,
            priority: Priority.high,
            icon: '@mipmap/ic_launcher',
            playSound: true,
            enableVibration: true,
            vibrationPattern: Int64List.fromList([0, 200, 100, 200]),
          ),
        ),
      );
    } catch (e) {
      Logger.error('showScanCompleted error: $e');
    }
  }

  /// Show duplicate detected notification
  Future<void> showDuplicatesDetected(int count) async {
    if (!_isInitialized) return;
    try {
      await _plugin.show(
        _idDuplicate,
        '⚠️ Doublons détectés',
        '$count doublon${count > 1 ? 's' : ''} trouvé${count > 1 ? 's' : ''} — Vérifiez votre bibliothèque',
        NotificationDetails(
          android: AndroidNotificationDetails(
            _channelIdAlert,
            'Alertes Mudoo',
            channelDescription: 'Doublons détectés',
            importance: Importance.high,
            priority: Priority.high,
            icon: '@mipmap/ic_launcher',
            playSound: true,
            enableVibration: true,
            vibrationPattern: Int64List.fromList([0, 300, 150, 300, 150, 300]),
          ),
        ),
      );
    } catch (e) {
      Logger.error('showDuplicatesDetected error: $e');
    }
  }

  /// Show library cleanup completed notification
  Future<void> showCleanupCompleted(int removed) async {
    if (!_isInitialized) return;
    try {
      await _plugin.show(
        _idCleanup,
        '🎵 Bibliothèque optimisée',
        '$removed doublon${removed > 1 ? 's' : ''} supprimé${removed > 1 ? 's' : ''}',
        NotificationDetails(
          android: AndroidNotificationDetails(
            _channelIdAlert,
            'Alertes Mudoo',
            channelDescription: 'Nettoyage terminé',
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
            icon: '@mipmap/ic_launcher',
            playSound: true,
            enableVibration: true,
            vibrationPattern: Int64List.fromList([0, 150, 100, 150]),
          ),
        ),
      );
    } catch (e) {
      Logger.error('showCleanupCompleted error: $e');
    }
  }

  /// Cancel a notification by id
  Future<void> cancelNotification(int id) async {
    try {
      await _plugin.cancel(id);
    } catch (e) {
      Logger.error('cancelNotification error: $e');
    }
  }

  /// Cancel all notifications
  Future<void> cancelAll() async {
    try {
      await _plugin.cancelAll();
    } catch (e) {
      Logger.error('cancelAll error: $e');
    }
  }

  /// Request notification permission (Android 13+)
  Future<bool> requestPermission() async {
    try {
      if (Platform.isAndroid) {
        final androidPlugin = _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        final granted =
            await androidPlugin?.requestNotificationsPermission() ?? false;
        return granted;
      } else if (Platform.isIOS) {
        final iosPlugin = _plugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >();
        final granted =
            await iosPlugin?.requestPermissions(
              alert: true,
              badge: true,
              sound: true,
            ) ??
            false;
        return granted;
      }
      return true;
    } catch (e) {
      Logger.error('requestPermission error: $e');
      return false;
    }
  }
}
