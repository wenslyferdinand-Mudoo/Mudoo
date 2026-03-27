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

### Couleurs de Fond (Sombres)
| Token | Hex | Usage |
|-------|-----|-------|
| `backgroundDark` | #0A0A0F | Fond principal |
| `backgroundDarker` | #050508 | Fond profond |
| `backgroundCard` | #141419 | Cartes, containers |
| `backgroundElevated` | #1E1E26 | Éléments surélevés |

### Gris
| Token | Hex | Usage |
|-------|-----|-------|
| `grey900` | #1A1A23 | Cards secondaires |
| `grey800` | #252532 | Inputs, boutons |
| `grey700` | #323240 | Bordures, dividers |
| `grey600` | #4A4A5A | Éléments désactivés |
| `grey500` | #6B6B7B | Texte tertiaire |
| `grey400` | #8A8A9A | Texte secondaire |
| `grey300` | #B4B4C0 | Labels |

### Néons (Accents)
| Token | Hex | Usage |
|-------|-----|-------|
| `neonBlue` | #00D4FF | Primaire, actions |
| `neonPurple` | #9D4EDD | Secondaire, IA |
| `neonTurquoise` | #00F5D4 | Tertiaire, succès |
| `neonPink` | #FF006E | Favoris, alertes |

### Sémantique
| Token | Hex | Usage |
|-------|-----|-------|
| `success` | #00C897 | Succès, validation |
| `warning` | #FFB703 | Attention |
| `error` | #FF4757 | Erreur, danger |
| `info` | #00D4FF | Information |

---

## 3. Typography

### Police
- **Font Family** : Inter (système)
- **Fallback** : -apple-system, BlinkMacSystemFont, sans-serif

### Échelle Typographique

| Style | Taille | Poids | Lettrage | Usage |
|-------|--------|-------|----------|-------|
| `displayLarge` | 48px | 800 | -1.5 | Hero text |
| `displayMedium` | 36px | 700 | -1 | Grand titres |
| `displaySmall` | 28px | 700 | -0.5 | Titres section |
| `headlineLarge` | 24px | 700 | -0.5 | Headers |
| `headlineMedium` | 20px | 600 | -0.25 | Sous-titres |
| `headlineSmall` | 18px | 600 | 0 | Card titles |
| `titleLarge` | 16px | 600 | 0.15 | List items |
| `titleMedium` | 14px | 600 | 0.1 | Labels actifs |
| `titleSmall` | 12px | 600 | 0.1 | Badges |
| `bodyLarge` | 16px | 400 | 0.5 | Paragraphes |
| `bodyMedium` | 14px | 400 | 0.25 | Texte général |
| `bodySmall` | 12px | 400 | 0.4 | Captions |
| `labelLarge` | 14px | 500 | 0.1 | Boutons |
| `labelMedium` | 12px | 500 | 0.5 | Navigation |
| `labelSmall` | 10px | 500 | 0.5 | Micro labels |

---

## 4. Spacing & Dimensions

### Border Radius
```dart
radiusXs = 4   // Tags, chips
radiusSm = 8   // Boutons, inputs
radiusMd = 12  // Cards principales
radiusLg = 16  // Modals, sheets
radiusXl = 24  // Dialogs
radiusFull = 9999  // Pills, badges
```

### Spacing Scale
```dart
spacingXs = 4    // Micro espacements
spacingSm = 8    // Éléments rapprochés
spacingMd = 16   // Standard
spacingLg = 24   // Sections
spacingXl = 32   // Grands blocs
spacing2xl = 48  // Sections majeures
spacing3xl = 64  // Hero sections
```

---

## 5. Shadows & Effects

### Ombres
```dart
shadowSm: Blur 4, Offset 0:2, Opacity 0.2
shadowMd: Blur 8, Offset 0:4, Opacity 0.3
shadowLg: Blur 16, Offset 0:8, Opacity 0.4
```

### Glow Néon
```dart
shadowNeonBlue: Couleur #6600D4FF, Blur 20, Spread 2
shadowNeonPurple: Couleur #669D4EDD, Blur 20, Spread 2
shadowNeonTurquoise: Couleur #6600F5D4, Blur 20, Spread 2
```

---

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
