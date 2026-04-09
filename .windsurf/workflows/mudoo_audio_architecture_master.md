---
description: Mudoo Audio Architecture Master — Ultra-complete workflow for professional audio player architecture, UI/UX synchronization, and real-time playback control
---

# 🎧 MUDOO AUDIO ARCHITECTURE MASTER WORKFLOW

## 📋 VERSION & MANDAT

**Version:** 1.0.0  
**Mandat:** OBLIGATOIRE — À consulter AVANT toute modification audio/playback/UI  
**Scope:** Tout le système audio de Mudoo (Service, UI, Permissions, Synchronisation)

---

## 🎯 OBJECTIF GLOBAL

Transformer Mudoo en **lecteur audio Android professionnel**, stable, synchronisé temps réel, comparable à VLC Android (audio uniquement) avec UX immersive.

### Architecture Cible
```
UI Layer (Screens/Widgets)
    ↕ ValueListenableBuilder / StreamProvider
State Layer (Riverpod Providers)
    ↕ _valueNotifierToStream
Service Layer (UnifiedAudioService)
    ↕ BaseAudioHandler + just_audio
Native Layer (ExoPlayer/Media3)
    ↕ Android Audio Framework
```

---

## ⚠️ ABSOLUTE RULES — NON NEGOTIABLE

| # | Rule | Violation Consequence |
|---|------|----------------------|
| 1 | **NEVER** accéder directement à `.value` hors ValueListenableBuilder | UI désynchronisée |
| 2 | **NEVER** contrôler le player directement depuis UI | Architecture cassée |
| 3 | **NEVER** ignorer les callbacks lifecycle (dispose, initState) | Memory leaks |
| 4 | **ALWAYS** utiliser UnifiedAudioService.instance comme source unique | État incohérent |
| 5 | **ALWAYS** wrapper les widgets dynamiques dans ValueListenableBuilder | Synchro temps réel |
| 6 | **NEVER** modifier UI design tokens sans approbation | UX inconsistante |
| 7 | **ALWAYS** tester flutter analyze avant commit | Code non valide |
| 8 | **NEVER** casser fonctionnalités existantes lors des corrections | Régression |

---

## 🔧 ARCHITECTURE AUDIO PROFESSIONNELLE

### 1. UnifiedAudioService — Source Unique de Vérité

**Fichier:** `lib/services/unified_audio_service.dart`

```dart
class UnifiedAudioService extends BaseAudioHandler
    with SeekHandler, QueueHandler {
  
  // ValueNotifiers pour synchronisation temps réel UI ↔ Player
  final ValueNotifier<bool> isPlaying = ValueNotifier(false);
  final ValueNotifier<Duration> position = ValueNotifier(Duration.zero);
  final ValueNotifier<Duration> duration = ValueNotifier(Duration.zero);
  final ValueNotifier<TrackEntity?> currentTrack = ValueNotifier(null);
  final ValueNotifier<bool> isShuffled = ValueNotifier(false);
  final ValueNotifier<RepeatMode> repeatMode = ValueNotifier(RepeatMode.off);
  
  // Pattern Singleton avec initialisation sécurisée
  static UnifiedAudioService? _instance;
  static UnifiedAudioService get instance { 
    if (_instance == null) throw StateError('Not initialized');
    return _instance!;
  }
}
```

**Règles d'utilisation:**
- Toujours appeler `UnifiedAudioService.initialize()` avant usage
- Toujours accéder via `UnifiedAudioService.instance`
- Toujours écouter les changements via ValueListenableBuilder

### 2. Providers Riverpod — Pont UI/Service

**Fichier:** `lib/providers/audio_provider.dart`

```dart
// ✅ CORRECT: StreamProvider écoutant ValueNotifier
final positionProvider = StreamProvider<Duration>((ref) async* {
  final service = ref.read(unifiedAudioServiceProvider);
  yield service.position.value;
  await for (final pos in _valueNotifierToStream(service.position)) {
    yield pos;
  }
});

// Helper pour convertir ValueNotifier en Stream
Stream<T> _valueNotifierToStream<T>(ValueNotifier<T> notifier) {
  return Stream.multi((controller) {
    void listener() => controller.add(notifier.value);
    notifier.addListener(listener);
    controller.onCancel = () => notifier.removeListener(listener);
  });
}
```

### 3. UI Synchronization — ValueListenableBuilder

**Pattern OBLIGATOIRE dans tous les écrans Now Playing:**

```dart
// ✅ CORRECT: Synchronisation temps réel
ValueListenableBuilder<Duration>(
  valueListenable: audioService.position,
  builder: (context, position, child) {
    return Text(_formatDuration(position));
  },
)

// ✅ CORRECT: Écoute multiple imbriquée
ValueListenableBuilder<bool>(
  valueListenable: audioService.isPlaying,
  builder: (context, isPlaying, child) {
    return ValueListenableBuilder<Duration>(
      valueListenable: audioService.position,
      builder: (context, position, child) {
        return ProgressBar(position: position, isPlaying: isPlaying);
      },
    );
  },
)
```

**❌ INTERDIT — Accès direct hors builder:**
```dart
// NEVER DO THIS — Valeur ne se met pas à jour
Text(audioService.position.value.toString())

// NEVER DO THIS — Synchronisation cassée
_buildButton(audioService.isPlaying.value)
```

---

## 🎨 NOW PLAYING — SYNCHRONISATION TEMPS RÉEL

### Écouteurs Obligatoires

Tout écran Now Playing DOIT écouter:

1. **Position** — Mise à jour chaque 250ms
2. **Duration** — Quand le track change
3. **isPlaying** — Play/Pause state
4. **currentTrack** — Track metadata
5. **isShuffled** — Queue state
6. **repeatMode** — Repeat state

### Exemple Complet — Now Playing Screen

```dart
class NowPlayingScreen extends StatefulWidget {
  @override
  _NowPlayingScreenState createState() => _NowPlayingScreenState();
}

class _NowPlayingScreenState extends State<NowPlayingScreen> {
  late final UnifiedAudioService _audioService;
  
  @override
  void initState() {
    super.initState();
    _audioService = UnifiedAudioService.instance;
    // Initialiser animations selon état actuel
    if (_audioService.isPlaying.value) {
      _startAnimations();
    }
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Background synchronisé avec état lecture
          ValueListenableBuilder<bool>(
            valueListenable: _audioService.isPlaying,
            builder: (context, isPlaying, child) {
              return AnimatedBackground(isPlaying: isPlaying);
            },
          ),
          
          // Contrôles synchronisés
          ValueListenableBuilder<TrackEntity?>(
            valueListenable: _audioService.currentTrack,
            builder: (context, track, child) {
              return ValueListenableBuilder<bool>(
                valueListenable: _audioService.isPlaying,
                builder: (context, isPlaying, child) {
                  return PlayerControls(
                    track: track,
                    isPlaying: isPlaying,
                    onPlayPause: () => _audioService.togglePlayPause(),
                  );
                },
              );
            },
          ),
          
          // Progress bar temps réel
          ValueListenableBuilder<Duration>(
            valueListenable: _audioService.position,
            builder: (context, position, child) {
              return ValueListenableBuilder<Duration>(
                valueListenable: _audioService.duration,
                builder: (context, duration, child) {
                  return SeekBar(
                    position: position,
                    duration: duration,
                    onSeek: (pos) => _audioService.seek(pos),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}
```

---

## 🔘 CONTRÔLES PLAYBACK — COMMANDES TEMPS RÉEL

### Boutons Play/Pause

```dart
ValueListenableBuilder<bool>(
  valueListenable: audioService.isPlaying,
  builder: (context, isPlaying, child) {
    return IconButton(
      icon: Icon(isPlaying ? Icons.pause : Icons.play_arrow),
      onPressed: () => audioService.togglePlayPause(),
    );
  },
)
```

### Seek Bar Interactive

```dart
ValueListenableBuilder<Duration>(
  valueListenable: audioService.position,
  builder: (context, position, child) {
    return ValueListenableBuilder<Duration>(
      valueListenable: audioService.duration,
      builder: (context, duration, child) {
        return Slider(
          value: position.inMilliseconds.toDouble(),
          max: duration.inMilliseconds.toDouble(),
          onChanged: (value) {
            // Seek pendant le drag
            audioService.seek(Duration(milliseconds: value.toInt()));
          },
        );
      },
    );
  },
)
```

### Next/Previous

```dart
IconButton(
  icon: Icon(Icons.skip_next),
  onPressed: () => audioService.skipToNext(),
)

IconButton(
  icon: Icon(Icons.skip_previous),
  onPressed: () => audioService.skipToPrevious(),
)
```

---

## 📱 ANDROID CONFIGURATION

### Permissions AndroidManifest.xml

```xml
<!-- Audio Playback -->
<uses-permission android:name="android.permission.FOREGROUND_SERVICE"/>
<uses-permission android:name="android.permission.FOREGROUND_SERVICE_MEDIA_PLAYBACK"/>
<uses-permission android:name="android.permission.WAKE_LOCK"/>
<uses-permission android:name="android.permission.MODIFY_AUDIO_SETTINGS"/>

<!-- Storage (Audio files) -->
<uses-permission android:name="android.permission.READ_MEDIA_AUDIO"/>
<uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE"/>

<!-- Network (Metadata, Streaming) -->
<uses-permission android:name="android.permission.INTERNET"/>
<uses-permission android:name="android.permission.ACCESS_NETWORK_STATE"/>

<!-- Notifications -->
<uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>

<!-- Bluetooth (Casques, enceintes) -->
<uses-permission android:name="android.permission.BLUETOOTH"/>
<uses-permission android:name="android.permission.BLUETOOTH_CONNECT"/>
```

### Services Déclarés

```xml
<!-- Audio Service -->
<service android:name="com.ryanheise.audioservice.AudioService"
    android:exported="true"
    android:foregroundServiceType="mediaPlayback">
    <intent-filter>
        <action android:name="android.media.browse.MediaBrowserService" />
    </intent-filter>
</service>

<!-- Media Button Receiver -->
<receiver android:name="com.ryanheise.audioservice.MediaButtonReceiver"
    android:exported="true">
    <intent-filter>
        <action android:name="android.intent.action.MEDIA_BUTTON" />
    </intent-filter>
</receiver>
```

---

## 🔄 LIFECYCLE MANAGEMENT

### Initialisation Sécurisée

**Fichier:** `lib/core/services/initialization_manager.dart`

```dart
Future<void> initialize() async {
  // Étape 10: Unified Audio Service (avant UI)
  await _runStep('Service Audio', () async {
    await UnifiedAudioService.initialize();
  });
}
```

### Nettoyage (dispose)

```dart
@override
void dispose() {
  // Toujours nettoyer les listeners
  _audioService.isPlaying.removeListener(_onPlayingChange);
  _audioService.position.removeListener(_onPositionChange);
  
  // Arrêter animations
  _animationController.dispose();
  
  super.dispose();
}
```

---

## 🐛 DEBUGGING & DIAGNOSTIC

### Vérification Synchronisation

```dart
// Dans les callbacks pour vérifier la synchro
void _onPositionChange() {
  final position = audioService.position.value;
  final duration = audioService.duration.value;
  
  Logger.debug(
    'Position: ${position.inSeconds}s / ${duration.inSeconds}s',
    'NowPlaying',
  );
  
  if (mounted) {
    setState(() {
      _currentPosition = position;
    });
  }
}
```

### Test de connectivité Service/UI

```dart
// Test: Le bouton play doit toggle l'état
void testPlayButton() {
  final before = audioService.isPlaying.value;
  audioService.togglePlayPause();
  final after = audioService.isPlaying.value;
  
  assert(after != before, 'Play/Pause ne fonctionne pas!');
}
```

---

## ✅ CHECKLIST — AVANT CHAQUE COMMIT

- [ ] `flutter analyze` passe avec 0 issues
- [ ] Aucun accès direct à `.value` hors ValueListenableBuilder
- [ ] Tous les widgets dynamiques utilisent ValueListenableBuilder
- [ ] Les boutons playback appellent bien le Service
- [ ] Les animations suivent l'état isPlaying
- [ ] Le seek bar met à jour position ET duration
- [ ] Le nettoyage dispose() est présent
- [ ] Aucune régression sur fonctionnalités existantes

---

## 📚 RÉFÉRENCES

### Fichiers Critiques
| Fichier | Rôle |
|---------|------|
| `lib/services/unified_audio_service.dart` | Service audio central |
| `lib/providers/audio_provider.dart` | Ponts Riverpod |
| `lib/ui/screens/futurist_now_playing_screen.dart` | Now Playing principal |
| `lib/ui/widgets/common/mini_player_widget.dart` | Mini player synchro |
| `android/app/src/main/AndroidManifest.xml` | Config native |

### Packages Essentiels
```yaml
audio_service: ^0.18.0      # Background playback
just_audio: ^0.9.0          # Audio engine
audio_session: ^0.1.0        # Audio focus
flutter_riverpod: ^2.0.0    # State management
```

---

## 🚀 PROCÉDURE DE CORRECTION

### Quand un bug de synchronisation est détecté:

1. **Identifier** les accès directs à `.value`
2. **Wrapper** dans ValueListenableBuilder
3. **Tester** la synchronisation temps réel
4. **Vérifier** `flutter analyze`
5. **Documenter** la correction

### Template de correction:

```dart
// AVANT (Bug: valeur statique)
Text('${audioService.position.value}')

// APRÈS (Fix: temps réel)
ValueListenableBuilder<Duration>(
  valueListenable: audioService.position,
  builder: (context, position, child) {
    return Text('${position}');
  },
)
```

---

**END OF MUDOO AUDIO ARCHITECTURE MASTER WORKFLOW**

*Consultez ce workflow AVANT toute modification audio/playback.*
