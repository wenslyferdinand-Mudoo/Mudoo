// cspell:disable
import 'dart:async';
import 'package:flutter/material.dart';

/// ============================================
/// BLUETOOTH AUDIO SERVICE - Mudoo
/// ============================================
/// Gestion des appareils Bluetooth audio (casques, enceintes)
/// Connexion automatique, contrôle du volume, métadonnées AVRCP
///
/// Note: Pour une intégration complète, ajouter flutter_bluetooth_serial
/// dans pubspec.yaml:
/// flutter_bluetooth_serial: ^0.4.0

class BluetoothDevice {
  final String name;
  final String address;
  final int bluetoothClass;
  final bool bonded;
  final bool connected;

  const BluetoothDevice({
    required this.name,
    required this.address,
    this.bluetoothClass = 0,
    this.bonded = false,
    this.connected = false,
  });

  bool get isA2dpDevice {
    final deviceClass = bluetoothClass;
    final isAudioDevice = (deviceClass & 0x1F00) == 0x0400;
    final minorClass = deviceClass & 0xFC;
    final isAudioPeripheral = [
      0x04,
      0x08,
      0x14,
      0x18,
      0x1C,
      0x24,
    ].contains(minorClass);
    return isAudioDevice ||
        isAudioPeripheral ||
        name.toLowerCase().contains('audio');
  }
}

class BluetoothAudioService {
  static final BluetoothAudioService _instance =
      BluetoothAudioService._internal();
  factory BluetoothAudioService() => _instance;
  BluetoothAudioService._internal();

  bool _isInitialized = false;
  bool _isScanning = false;
  bool _isBluetoothEnabled = false;

  // List des appareils appairés/découverts
  final List<BluetoothDevice> _devices = [];
  final StreamController<List<BluetoothDevice>> _devicesController =
      StreamController<List<BluetoothDevice>>.broadcast();

  // État de la connexion
  final ValueNotifier<bool> isConnectedNotifier = ValueNotifier<bool>(false);
  final ValueNotifier<String?> connectedDeviceNameNotifier =
      ValueNotifier<String?>(null);
  final ValueNotifier<bool> isBluetoothEnabledNotifier = ValueNotifier<bool>(
    false,
  );

  /// Initialiser le service Bluetooth
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      // Vérifier l'état du Bluetooth
      // Note: Utiliser flutter_bluetooth_serial ou permission_handler pour l'état réel
      _isBluetoothEnabled = false; // À remplacer par l'état réel
      isBluetoothEnabledNotifier.value = _isBluetoothEnabled;

      _isInitialized = true;
      debugPrint('✅ BluetoothAudioService initialized (stub mode)');
      debugPrint(
        '💡 Ajouter flutter_bluetooth_serial: ^0.4.0 pour la fonctionnalité complète',
      );
    } catch (e) {
      debugPrint('❌ BluetoothAudioService initialization error: $e');
    }
  }

  /// Activer/désactiver le Bluetooth
  Future<void> setEnabled(bool enabled) async {
    if (!_isInitialized) return;

    try {
      // Note: Nécessite flutter_bluetooth_serial pour l'activation réelle
      _isBluetoothEnabled = enabled;
      isBluetoothEnabledNotifier.value = enabled;
      debugPrint('Bluetooth ${enabled ? 'enabled' : 'disabled'} (stub)');
    } catch (e) {
      debugPrint('❌ Error setting Bluetooth state: $e');
    }
  }

  /// Démarrer le scan des appareils
  Future<void> startScan() async {
    if (!_isInitialized || _isScanning) return;

    _isScanning = true;
    _devices.clear();

    try {
      // Simuler des appareils pour démonstration
      // Note: Remplacer par la découverte réelle avec flutter_bluetooth_serial
      _devices.addAll([
        const BluetoothDevice(
          name: 'AirPods Pro',
          address: 'AA:BB:CC:DD:EE:01',
          bluetoothClass: 0x041C,
          bonded: true,
        ),
        const BluetoothDevice(
          name: 'Sony WH-1000XM4',
          address: 'AA:BB:CC:DD:EE:02',
          bluetoothClass: 0x0418,
          bonded: true,
        ),
        const BluetoothDevice(
          name: 'JBL Flip 6',
          address: 'AA:BB:CC:DD:EE:03',
          bluetoothClass: 0x0414,
          bonded: false,
        ),
      ]);

      _devicesController.add(List.from(_devices));

      // Arrêter après 12 secondes
      Timer(const Duration(seconds: 12), stopScan);

      debugPrint('🔍 Bluetooth scan started (stub mode)');
    } catch (e) {
      debugPrint('❌ Error starting Bluetooth scan: $e');
      _isScanning = false;
    }
  }

  /// Arrêter le scan
  void stopScan() {
    if (!_isScanning) return;

    _isScanning = false;
    debugPrint('🛑 Bluetooth scan stopped');
  }

  /// Se connecter à un appareil
  Future<bool> connect(BluetoothDevice device) async {
    try {
      // Simuler la connexion
      await disconnect();

      await Future.delayed(
        const Duration(seconds: 1),
      ); // Simuler le temps de connexion

      isConnectedNotifier.value = true;
      connectedDeviceNameNotifier.value = device.name;

      debugPrint('🔗 Connected to ${device.name} (stub mode)');
      return true;
    } catch (e) {
      debugPrint('❌ Error connecting to device: $e');
      return false;
    }
  }

  /// Se déconnecter
  Future<void> disconnect() async {
    try {
      await Future.delayed(const Duration(milliseconds: 500));

      isConnectedNotifier.value = false;
      connectedDeviceNameNotifier.value = null;

      debugPrint('🔌 Disconnected from Bluetooth device');
    } catch (e) {
      debugPrint('❌ Error disconnecting: $e');
    }
  }

  /// Envoyer les métadonnées de la piste en cours (AVRCP)
  Future<void> sendTrackMetadata({
    required String title,
    required String artist,
    required String album,
    required int duration,
  }) async {
    if (!isConnectedNotifier.value) return;

    try {
      // Format AVRCP pour affichage sur l'appareil Bluetooth
      debugPrint('📤 Track metadata sent: $title - $artist (stub mode)');
    } catch (e) {
      debugPrint('❌ Error sending track metadata: $e');
    }
  }

  /// Envoyer l'état de lecture (play/pause)
  Future<void> sendPlaybackState(bool isPlaying) async {
    if (!isConnectedNotifier.value) return;

    try {
      debugPrint('📤 Playback state: ${isPlaying ? 'playing' : 'paused'}');
    } catch (e) {
      debugPrint('❌ Error sending playback state: $e');
    }
  }

  /// Stream des appareils découverts
  Stream<List<BluetoothDevice>> get devicesStream => _devicesController.stream;

  /// Liste actuelle des appareils
  List<BluetoothDevice> get devices => List.unmodifiable(_devices);

  /// Vérifier si un scan est en cours
  bool get isScanning => _isScanning;

  /// Vérifier si connecté
  bool get isConnected => isConnectedNotifier.value;

  /// Libérer les ressources
  void dispose() {
    disconnect();
    _devicesController.close();
    isConnectedNotifier.dispose();
    connectedDeviceNameNotifier.dispose();
    isBluetoothEnabledNotifier.dispose();
  }
}
