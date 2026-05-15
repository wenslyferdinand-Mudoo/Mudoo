// cspell:disable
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

  String _lang = 'fr';

  /// Update the language used for notification texts (no logic change).
  void setLocale(String langCode) {
    if ({'en', 'fr', 'ht', 'es'}.contains(langCode)) _lang = langCode;
  }

  String _t(String key) => _notifTr[_lang]?[key] ?? _notifTr['fr']![key] ?? key;

  static const Map<String, Map<String, String>> _notifTr = {
    'en': {
      'scanTitle': 'Scanning...',
      'scanBody': '{n} files discovered',
      'scanDoneTitle': 'Scan complete!',
      'scanDoneBody': 'Your library is ready — {n} songs',
      'dupTitle': 'Duplicates detected',
      'dupBody': '{n} duplicate(s) found — check your library',
      'cleanTitle': 'Library optimized',
      'cleanBody': '{n} duplicate(s) removed',
      'prev': 'Previous',
      'playPause': 'Play/Pause',
      'next': 'Next',
    },
    'fr': {
      'scanTitle': 'Scan en cours...',
      'scanBody': '{n} fichiers couverts',
      'scanDoneTitle': 'Scan termin\u00e9\u00a0!',
      'scanDoneBody':
          'Votre biblioth\u00e8que est pr\u00eate \u2014 {n} chansons',
      'dupTitle': 'Doublons d\u00e9tect\u00e9s',
      'dupBody':
          '{n} doublon(s) trouv\u00e9(s) \u2014 V\u00e9rifiez votre biblioth\u00e8que',
      'cleanTitle': 'Biblioth\u00e8que optimis\u00e9e',
      'cleanBody': '{n} doublon(s) supprim\u00e9(s)',
      'prev': 'Pr\u00e9c\u00e9dent',
      'playPause': 'Pause / Lecture',
      'next': 'Suivant',
    },
    'ht': {
      'scanTitle': 'Eskan\u00e8 ap f\u00e8t...',
      'scanBody': '{n} fich\u00e8 dekouvri',
      'scanDoneTitle': 'Eskan an fini\u00a0!',
      'scanDoneBody': 'Bibliyot\u00e8k ou pr\u00e8 \u2014 {n} chante',
      'dupTitle': 'Doublon detekte',
      'dupBody': '{n} doublon(s) jwenn \u2014 V\u00e9rifye bibliyot\u00e8k ou',
      'cleanTitle': 'Bibliyot\u00e8k optimize',
      'cleanBody': '{n} doublon(s) efase',
      'prev': 'Anvan',
      'playPause': 'Poz / Jwe',
      'next': 'Apr\u00e8',
    },
    'es': {
      'scanTitle': 'Escaneando...',
      'scanBody': '{n} archivos descubiertos',
      'scanDoneTitle': '\u00a1Escaneo completo!',
      'scanDoneBody': 'Tu biblioteca est\u00e1 lista \u2014 {n} canciones',
      'dupTitle': 'Duplicados detectados',
      'dupBody': '{n} duplicado(s) encontrado(s) \u2014 Revisa tu biblioteca',
      'cleanTitle': 'Biblioteca optimizada',
      'cleanBody': '{n} duplicado(s) eliminado(s)',
      'prev': 'Anterior',
      'playPause': 'Pausa / Reproducir',
      'next': 'Siguiente',
    },
  };

  static const String _channelIdScan = 'mudoo_scan';
  static const String _channelIdAlert = 'mudoo_alert';

  static const int _idScanProgress = 1;
  static const int _idScanComplete = 2;
  static const int _idDuplicate = 3;
  static const int _idCleanup = 4;
  static const int _idPlayback = 5;

  static const String _channelIdPlayback = 'mudoo_playback';

  /// Callback invoked when a notification action button is tapped.
  /// Set via [setActionCallback] after UnifiedAudioService is ready.
  void Function(String actionId)? _onActionCallback;

  /// Register a handler for notification action button taps.
  /// Must be called after UnifiedAudioService is initialized.
  set actionCallback(void Function(String actionId) callback) {
    _onActionCallback = callback;
  }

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

      await _plugin.initialize(
        settings,
        onDidReceiveNotificationResponse: (NotificationResponse response) {
          final actionId = response.actionId;
          if (actionId != null) {
            _onActionCallback?.call(actionId);
          }
        },
      );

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
    await androidPlugin.createNotificationChannel(
      const AndroidNotificationChannel(
        _channelIdPlayback,
        'Lecture en cours',
        description: 'Contrôles de lecture musicale',
        importance: Importance.low,
        showBadge: false,
        playSound: false,
        enableVibration: false,
      ),
    );
  }

  /// Show scan progress notification.
  ///
  /// [percentage] : 0–100. Si fourni et > 0, la barre de progression
  ///               Android est déterminée ; sinon elle est indéterminée.
  Future<void> showScanProgress(
    int found, {
    String? message,
    int? percentage,
  }) async {
    if (!_isInitialized) return;
    try {
      final isDeterminate = percentage != null && percentage > 0;
      await _plugin.show(
        _idScanProgress,
        _t('scanTitle'),
        message ?? _t('scanBody').replaceAll('{n}', '$found'),
        NotificationDetails(
          android: AndroidNotificationDetails(
            _channelIdScan,
            'Scan Musique',
            channelDescription: 'Progression du scan',
            importance: Importance.low,
            priority: Priority.low,
            ongoing: true,
            showProgress: true,
            maxProgress: isDeterminate ? 100 : 0,
            progress: isDeterminate ? percentage : 0,
            indeterminate: !isDeterminate,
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
        _t('scanDoneTitle'),
        _t('scanDoneBody').replaceAll('{n}', '$totalTracks'),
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
        _t('dupTitle'),
        _t('dupBody').replaceAll('{n}', '$count'),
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
        _t('cleanTitle'),
        _t('cleanBody').replaceAll('{n}', '$removed'),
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

  /// Affiche la notification de lecture en cours avec titre et artiste
  Future<void> showPlaybackNotification({
    required String title,
    required String artist,
    String? coverPath,
    bool isPlaying = true,
  }) async {
    if (!_isInitialized) return;
    try {
      final largeIcon = _resolveLargeIcon(coverPath);
      await _plugin.show(
        _idPlayback,
        title,
        artist,
        NotificationDetails(
          android: AndroidNotificationDetails(
            _channelIdPlayback,
            'Lecture en cours',
            channelDescription: 'Contrôles de lecture musicale',
            importance: Importance.low,
            priority: Priority.low,
            ongoing: isPlaying,
            autoCancel: !isPlaying,
            icon: '@mipmap/ic_launcher',
            largeIcon: largeIcon,
            playSound: false,
            enableVibration: false,
            category: AndroidNotificationCategory.transport,
            actions: [
              AndroidNotificationAction(
                'action_prev',
                _t('prev'),
                showsUserInterface: false,
                cancelNotification: false,
              ),
              AndroidNotificationAction(
                'action_play_pause',
                _t('playPause'),
                showsUserInterface: false,
                cancelNotification: false,
              ),
              AndroidNotificationAction(
                'action_next',
                _t('next'),
                showsUserInterface: false,
                cancelNotification: false,
              ),
            ],
          ),
        ),
      );
    } catch (e) {
      Logger.error('showPlaybackNotification error: $e');
    }
  }

  /// Met à jour la notification de lecture (titre/artiste/état)
  Future<void> updatePlaybackNotification({
    required String title,
    required String artist,
    required bool isPlaying,
    String? coverPath,
  }) => showPlaybackNotification(
    title: title,
    artist: artist,
    isPlaying: isPlaying,
    coverPath: coverPath,
  );

  /// Supprime la notification de lecture en cours
  Future<void> dismissPlaybackNotification() async {
    await cancelNotification(_idPlayback);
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

  AndroidBitmap<Object>? _resolveLargeIcon(String? coverPath) {
    if (coverPath == null || coverPath.isEmpty) return null;
    final file = File(coverPath);
    if (!file.existsSync()) return null;
    return FilePathAndroidBitmap(coverPath);
  }
}
