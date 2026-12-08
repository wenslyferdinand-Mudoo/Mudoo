# MUDOO - Design System Documentation
## Lecteur Audio Intelligent - UI/UX Semi-Futuriste

---

## 1. Overview

### Concept
Mudoo est un lecteur audio intelligent avec une interface **semi-futuriste** qui allie modernité, lisibilité et élégance classique.

### Philosophie de Design
- **Clarté avant tout** : Interface lisible et intuitive
- **Accents néon subtils** : Touches électriques sans surcharger
- **Animations fluides** : Transitions naturelles et réactives
- **Design adaptatif** : Responsive pour mobile et tablette

---

## 2. Color Palette

**Source de vérité Flutter :** `lib/ui/theme/app_theme.dart` (`MudooTheme`). Les valeurs ci-dessous documentent les tokens réellement implémentés ; ne pas créer de palette parallèle dans les widgets.

### Thème sombre

| Token | Hex | Usage |
|---|---|---|
| `background` | #0B0B0F | Fond principal |
| `backgroundDark` | #08080A | Fond profond |
| `surface` | #15151C | Cartes et surfaces |
| `surfaceElevated` | #1E1E28 | Surfaces élevées |
| `surfaceVariant` | #252530 | Surfaces secondaires |
| `accent` | #6C5CE7 | Accent principal violet |
| `accentLight` | #8B7EF0 | Variante claire du violet |
| `secondaryAccent` | #00D1FF | Accent secondaire cyan |
| `tertiaryAccent` | #00F5C4 | Accent tertiaire turquoise |
| `success` | #00C897 | Succès |
| `warning` | #FFB800 | Avertissement |
| `error` | #FF4757 | Erreur |
| `info` | #00D1FF | Information |
| `onBackground` | #FFFFFF | Texte sur fond |
| `onSurface` | #E8E8ED | Texte principal sur surface |
| `onSurfaceVariant` | #B4B4BE | Texte secondaire |
| `onSurfaceMuted` | #8A8A96 | Texte atténué |
| `outline` | #3A3A48 | Bordure |
| `outlineVariant` | #2A2A36 | Bordure secondaire |

### Thème clair

| Token | Hex |
|---|---|
| `lightBackground` | #F5F5FA |
| `lightBackgroundDark` | #ECECF4 |
| `lightSurface` | #FFFFFF |
| `lightSurfaceElevated` | #F0F0F8 |
| `lightSurfaceVariant` | #E8E8F0 |
| `lightOnBackground` | #0B0B1A |
| `lightOnSurface` | #1A1A2E |
| `lightOnSurfaceVariant` | #4A4A6A |
| `lightOnSurfaceMuted` | #7A7A9A |
| `lightOutline` | #D0D0E0 |
| `lightOutlineVariant` | #E0E0EE |

### Dégradés canoniques

- `accentGradient` : `accent` vers #8B5CF6.
- `surfaceGradient` : `surface` vers `background`.
- `backgroundGradient` : `backgroundDark`, `background`, #0F0F18.
- `secondaryGradient` : `secondaryAccent` vers `tertiaryAccent`.

Les couleurs d'ambiance (Énergie, Focus, Chill, Sport, Soirée) restent des couleurs sémantiques locales ; elles ne remplacent pas les tokens de marque.

## 3. Typography

**Source de vérité :** `_buildTextTheme()` dans `lib/ui/theme/app_theme.dart`. Les tailles sont exprimées en logical pixels Flutter (sp à l'affichage Android), et non en pixels physiques.

| Style | Taille | Poids | Letter spacing |
|---|---:|---:|---:|
| `displayLarge` | 57 | 400 | -0.25 |
| `displayMedium` | 45 | 400 | 0 |
| `displaySmall` | 36 | 400 | 0 |
| `headlineLarge` | 32 | 700 | -0.5 |
| `headlineMedium` | 28 | 700 | 0 |
| `headlineSmall` | 24 | 700 | 0 |
| `titleLarge` | 22 | 600 | 0 |
| `titleMedium` | 16 | 600 | 0.15 |
| `titleSmall` | 14 | 600 | 0.1 |
| `bodyLarge` | 16 | 400 | 0.5 |
| `bodyMedium` | 14 | 400 | 0.25 |
| `bodySmall` | 12 | 400 | 0.4 |
| `labelLarge` | 14 | 600 | 0.1 |
| `labelMedium` | 12 | 500 | 0.5 |
| `labelSmall` | 11 | 500 | 0.5 |

Les écrans peuvent ajuster localement un style pour une hiérarchie spécifique, mais les composants partagés doivent privilégier ces styles plutôt que multiplier les tailles arbitraires.

## 4. Spacing & Dimensions

### Border Radius

| Token | Valeur | Usage |
|---|---:|---|
| `radiusXs` | 6 | Petits éléments |
| `radiusSm` | 10 | Boutons et inputs |
| `radiusMd` | 14 | Cartes et contrôles |
| `radiusLg` | 18 | Surfaces principales |
| `radiusXl` | 24 | Modals et grandes surfaces |
| `radiusFull` | 9999 | Pills et badges |

### Spacing Scale

La grille de base utilise des incréments de 4 dp, avec une progression principale en 8 dp.

| Token | Valeur |
|---|---:|
| `spaceXs` | 4 |
| `spaceSm` | 8 |
| `spaceMd` | 16 |
| `spaceLg` | 24 |
| `spaceXl` | 32 |
| `space2xl` | 48 |

Les composants doivent réutiliser ces tokens. Toute nouvelle valeur hors échelle doit répondre à une contrainte de layout documentée.

## 5. Shadows & Effects

### Ombres

| Token | Opacité | Blur | Offset |
|---|---:|---:|---|
| `shadowSm` | 0.30 | 6 | (0, 2) |
| `shadowMd` | 0.40 | 12 | (0, 4) |
| `shadowLg` | 0.50 | 24 | (0, 8) |

### Glow Néon

Les glows sont réservés aux actions ou états qui doivent ressortir ; ils ne doivent pas être appliqués à toutes les cartes simultanément.

| Token | Couleur | Opacité | Blur | Spread |
|---|---|---:|---:|---:|
| `glowAccent` | `accent` | 0.40 | 20 | 2 |
| `glowSecondary` | `secondaryAccent` | 0.40 | 20 | 2 |
| `glowTertiary` | `tertiaryAccent` | 0.40 | 20 | 2 |
| `glowSuccess` | `success` | 0.40 | 20 | 2 |
| `glowError` | `error` | 0.40 | 20 | 2 |

## 6. Components

### 6.1 NeonButton

**Variants:**
- `primary` (neonBlue) - Actions principales
- `secondary` (neonPurple) - Actions secondaires
- `tertiary` (neonTurquoise) - Actions tertiaires
- `outline` - Bordure avec fond transparent
- `ghost` - Texte seul

**Sizes:**
- `small` : Padding 16x8, Font 12px
- `medium` : Padding 24x12, Font 14px (default)
- `large` : Padding 32x16, Font 16px

**Usage:**
```dart
NeonButton(
  label: 'Écouter',
  icon: Icons.play_arrow_rounded,
  variant: NeonButtonVariant.primary,
  size: NeonButtonSize.medium,
  onPressed: () => playMusic(),
)
```

### 6.2 MusicCard

**Props:**
- `coverUrl` : String? - URL de l'image
- `title` : String - Titre de la musique
- `artist` : String - Nom de l'artiste
- `album` : String? - Nom de l'album
- `playCount` : int? - Nombre de lectures
- `isFavorite` : bool - État favori
- `isPlaying` : bool - État lecture
- `progress` : double? - Progression (0-1)

**Callbacks:**
- `onTap` : () → void
- `onPlay` : () → void
- `onFavorite` : () → void
- `onShare` : () → void

### 6.3 NeonProgressBar

**Props:**
- `progress` : double (0-1) - Progression actuelle
- `buffered` : double? (0-1) - Progression bufferisée
- `currentTime` : String? - Temps actuel (ex: "1:24")
- `totalTime` : String? - Temps total (ex: "3:45")
- `onSeek` : ValueChanged<double>? - Callback seek

### 6.4 NeonChip

**Styles:**
- `filled` - Fond coloré
- `outlined` - Bordure uniquement

**States:**
- `isSelected` : bool - État actif avec glow

### 6.5 SectionTitle

**Props:**
- `title` : String - Titre principal
- `actionLabel` : String? - Label de l'action
- `onAction` : VoidCallback? - Callback action
- `icon` : IconData? - Icône de section

### 6.6 NeonBottomNav

**Navigation Items:**
```dart
const items = [
  NeonNavItem(
    label: 'Accueil',
    icon: Icons.home_outlined,
    selectedIcon: Icons.home_rounded,
  ),
  // ...
];
```

---

## 7. Écrans

### 7.1 HomeScreen

**Sections:**
1. **Header** - Logo, notifications, profil, switch langue
2. **Greeting** - Salutation personnalisée avec l'heure
3. **Genre Filters** - Filtres horizontaux (Compas, Zouk, etc.)
4. **Recent Music** - Liste horizontale des dernières écoutes
5. **Top 10** - Classement avec badges de popularité
6. **AI Recommendations** - Suggestions basées sur l'humeur
7. **Favorites** - Grille des morceaux favoris

### 7.2 PlayerScreen

**Zones:**
1. **Header** - Flèche retour, titre section, menu
2. **Cover Art** - Grande cover avec visualizer animé
3. **Song Info** - Titre, artiste, album, bouton favori
4. **Progress Bar** - Barre néon avec temps
5. **Controls** - Shuffle, Previous, Play/Pause, Next, Repeat
6. **Secondary Actions** - Lyrics, Edit Metadata, Share

**Animations:**
- Cover pulse au play
- Visualizer bars animées
- Glow intensifié pendant lecture
- Transition smooth Play/Pause

### 7.3 LibraryScreen

**Features:**
1. **Search Bar** - Recherche avec filtres
2. **Quick Stats** - Nombre de morceaux, albums, artistes
3. **Filters** - Genres et langues
4. **Tabs** - Morceaux / Albums / Artistes
5. **View Toggle** - Grille ↔ Liste
6. **List Items** - Avec badges de popularité

### 7.4 ProfileScreen

**Sections:**
1. **Profile Header** - Avatar, nom, badge membre
2. **Main Stats** - Heures, morceaux, badges
3. **Stats Tab** - Graphique d'écoute, genres, badges
4. **History Tab** - Historique des lectures
5. **Settings Tab** - Apparence, langue, notifications, compte

**Gamification:**
- Badges avec descriptions
- Graphiques de statistiques
- Progress bars colorés

---

## 8. Animations

### Durées
```dart
fast = 150ms     // Micro-interactions (hover, press)
normal = 200ms   // Transitions standards
slow = 400ms     // Changements de page
```

### Courbes
```dart
standard = Curves.easeOut
emphasized = Curves.easeInOut
bouncy = Curves.elasticOut
```

### Patterns
1. **Hover Effects** : Scale 0.95 + glow
2. **Page Transitions** : Fade + slide
3. **List Items** : Staggered fade-in
4. **Progress** : Smooth easing
5. **Playing State** : Pulse + visualizer

---

## 9. Responsive Design

### Breakpoints
```dart
mobile = < 600px      // 2 colonnes grille
tablet = 600-900px    // 3-4 colonnes grille
desktop = > 900px     // 4-6 colonnes grille
```

### Adaptations
- **Mobile** : Navigation bottom, full-width cards
- **Tablet** : Grille plus dense, side navigation option
- **Desktop** : Multi-colonnes, navigation latérale

---

## 10. Accessibilité

### Contraste
- Texte principal : Ratio 7:1 minimum
- Texte secondaire : Ratio 4.5:1 minimum

### Tailles Tactiles
- Minimum touch target : 44x44dp
- Boutons principaux : 48x48dp minimum

### Focus
- Bordure néon visible au focus clavier
- Indicateurs de sélection clairs

---

## 11. Fichiers Flutter

### Structure
```
lib/
├── core/
│   └── mudoo_theme.dart          # Design system complet
├── widgets/
│   └── mudoo_widgets.dart        # Composants réutilisables
└── screens/
    ├── main_screen.dart          # Navigation principale
    ├── home_screen.dart          # Écran d'accueil
    ├── player_screen.dart        # Lecteur audio
    ├── library_screen.dart       # Bibliothèque
    └── profile_screen.dart       # Profil & paramètres
```

### Dépendances
```yaml
dependencies:
  flutter:
    sdk: flutter
  cupertino_icons: ^1.0.2
```

### Utilisation
```dart
import 'package:flutter/material.dart';
import 'core/mudoo_theme.dart';
import 'widgets/mudoo_widgets.dart';
import 'screens/main_screen.dart';

void main() {
  runApp(
    MaterialApp(
      title: 'Mudoo',
      theme: MudooTheme.darkTheme,
      home: const MainScreen(),
    ),
  );
}
```

---

## 12. Livrables

✅ **Theme System** (`core/mudoo_theme.dart`)
- Palette complète
- Typography scale
- Component themes
- Shadows & effects

✅ **Widgets** (`widgets/mudoo_widgets.dart`)
- NeonButton (5 variants, 3 sizes)
- MusicCard (avec overlays)
- NeonProgressBar
- NeonChip
- NeonHeader
- NeonBottomNav
- PopularityIndicator
- ListeningStatsChart
- SectionTitle
- HorizontalFilter

✅ **Écrans**
- HomeScreen (5 sections)
- PlayerScreen (immersif)
- LibraryScreen (filtres + recherche)
- ProfileScreen (stats + paramètres)
- MainScreen (navigation)

✅ **Features**
- Thème sombre/clair
- Switch FR/EN
- Recommandations IA (mock)
- Statistiques écoute
- Badges gamification
- Filtres genre/langue

---

## 13. Prochaines Étapes

1. **Intégration Audio** : Connecter avec `audio_service`
2. **État Global** : Provider/Bloc pour la gestion d'état
3. **Données Réelles** : Remplacer les mocks par l'API
4. **Animations Avancées** : Hero transitions, page curls
5. **Tests** : Widget tests pour les composants critiques

---

*Document créé pour Mudoo - Lecteur Musical Intelligent*
*Style: Semi-futuriste, Néon, Moderne*
