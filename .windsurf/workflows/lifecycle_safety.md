---
description: Mudoo Lifecycle Safety Pattern — contrat d'ingénierie pour tout nouveau widget Flutter
---

# Mudoo — Lifecycle Safety Pattern

> Contrat obligatoire pour tout `StatefulWidget` ou `ConsumerStatefulWidget` ajouté au projet.
> Vérifié automatiquement par `flutter analyze` et lors des code reviews.

---

## ⚙️ Règle 1 — Listeners : initState → dispose

```dart
// ✅ CORRECT
@override
void initState() {
  super.initState();
  UnifiedAudioService.instance.isPlaying.addListener(_onPlayingChanged);
}

@override
void dispose() {
  UnifiedAudioService.instance.isPlaying.removeListener(_onPlayingChanged);
  super.dispose();
}

// ❌ INTERDIT
@override
Widget build(BuildContext context) {
  // addListener ici = fuite à chaque rebuild
  UnifiedAudioService.instance.isPlaying.addListener(_onPlayingChanged);
  ...
}
```

---

## ⚙️ Règle 2 — AnimationController : late + dispose explicite

```dart
// ✅ CORRECT
late AnimationController _ctrl;

@override
void initState() {
  super.initState();
  _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 300));
}

@override
void dispose() {
  _ctrl.dispose(); // TOUJOURS avant super.dispose()
  super.dispose();
}

// ❌ INTERDIT — créer sans utiliser (dead code = allocation inutile)
late AnimationController _unusedCtrl;
// puis ne jamais l'utiliser dans build() ou une animation
```

---

## ⚙️ Règle 3 — StreamSubscription : stocker + cancel

```dart
// ✅ CORRECT
StreamSubscription<void>? _sub;

@override
void initState() {
  super.initState();
  _sub = someService.stream.listen(_onEvent);
}

@override
void dispose() {
  _sub?.cancel();
  super.dispose();
}

// ❌ INTERDIT — listen sans stocker la subscription
someService.stream.listen(_onEvent); // jamais annulable
```

---

## ⚙️ Règle 4 — Timer : nullable + cancel

```dart
// ✅ CORRECT
Timer? _timer;

void _startPolling() {
  _timer?.cancel(); // annuler l'ancien avant d'en créer un nouveau
  _timer = Timer.periodic(const Duration(seconds: 1), _tick);
}

@override
void dispose() {
  _timer?.cancel();
  super.dispose();
}
```

---

## ⚙️ Règle 5 — Reactive UI sans setState global

```dart
// ✅ CORRECT — ValueListenableBuilder = rebuild ciblé
ValueListenableBuilder<bool>(
  valueListenable: UnifiedAudioService.instance.isPlaying,
  builder: (context, isPlaying, _) => Icon(
    isPlaying ? Icons.pause : Icons.play_arrow,
  ),
)

// ❌ INTERDIT — .value direct dans build() = valeur figée, non réactive
final isPlaying = UnifiedAudioService.instance.isPlaying.value;
```

---

## ⚙️ Règle 6 — Singleton service : jamais dispose depuis un widget

```dart
// ❌ INTERDIT — tue le singleton pour toute l'app
@override
void dispose() {
  UnifiedAudioService.instance.dispose(); // JAMAIS
  super.dispose();
}
```

---

## ⚙️ Règle 7 — Guard mounted avant tout setState asynchrone

```dart
// ✅ CORRECT
void _onEvent() {
  if (!mounted) return;
  setState(() { ... });
}

// Ou avec async :
Future<void> _loadData() async {
  final result = await someService.fetch();
  if (!mounted) return;
  setState(() { _data = result; });
}
```

---

## 📋 Checklist pré-merge pour tout nouveau widget

```
[ ] Tous les addListener sont dans initState() ou _setup*()
[ ] Tous les removeListener correspondants sont dans dispose()
[ ] Tous les AnimationController déclarés sont effectivement utilisés
[ ] Tous les AnimationController sont disposed avant super.dispose()
[ ] Toutes les StreamSubscription sont stockées (StreamSubscription? _sub)
[ ] Tous les _sub?.cancel() sont dans dispose()
[ ] Tous les Timer? sont cancellés dans dispose()
[ ] Aucun addListener, listen(), Timer dans build()
[ ] Aucun setState asynchrone sans guard mounted
[ ] Aucun singleton service disposé depuis un widget
[ ] flutter analyze --no-fatal-infos → 0 nouveaux issues
```

---

## 🔬 Singletons — Pattern documenté

Les singletons comme `ArtworkRepository`, `UnifiedAudioService`, `RecognitionQueueService`
sont créés une fois pour la durée de vie de l'app. Leurs `ValueNotifier` internes ne sont
jamais `dispose()`-és depuis un widget. Seul le singleton lui-même peut se dispose.

`ArtworkRepository` expose `pruneNotifiers(Set<String> liveIds)` pour libérer les notifiers
de tracks disparues après un rescan. Appelé automatiquement par `repairAfterRescan()`.

---

## 📊 Résultat audit Jun 2026

| Composant | Status |
|-----------|--------|
| `MiniPlayer` (widgets/mini_player.dart) | ✅ Clean |
| `MiniPlayer` (ui/widgets/common/mini_player_widget.dart) | ✅ Clean |
| `NowPlayingScreen` | ✅ Clean |
| `LibraryScreen` | ✅ Clean |
| `SettingsScreen` | ✅ Clean |
| `ProfileScreen` | ✅ Clean |
| `HomeScreen` | ✅ Clean |
| `ArtworkRepository` | ✅ Fixed — pruneNotifiers() |
| `LyricsService` | ✅ Clean |
| `HomeWidgetService` | ✅ Clean |
| `DashboardService` | ✅ Clean |
| `AudioEventBridge` | ✅ Clean |
