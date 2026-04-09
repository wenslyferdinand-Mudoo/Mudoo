---
description: Mudoo i18n Gate — MANDATORY rules for ALL localization changes. Prevents hardcoded strings, broken Creole support, delegate crashes, and key inconsistencies.
---

# 🌍 MUDOO i18n GATE

**OBLIGATOIRE** — À consulter AVANT toute modification liée au texte UI, aux traductions, aux locales, aux delegates, ou aux fichiers de localisation.

---

## ⛔ RÈGLES ABSOLUES — NON NÉGOCIABLES

| # | Règle | Conséquence si violée |
|---|-------|-----------------------|
| 1 | JAMAIS de texte hardcodé dans les écrans Dart | UI cassée en Kreyòl |
| 2 | TOUJOURS ajouter une clé dans les 4 maps (en/fr/ht/es) | Fallback silencieux ou crash |
| 3 | JAMAIS utiliser `GlobalMaterialLocalizations.delegate` directement | Crash `No MaterialLocalizations found` sur ht |
| 4 | JAMAIS utiliser `Localizations.override()` dans main.dart | Architecture cassée + crash ht |
| 5 | JAMAIS supprimer une clé existante sans scanner tous les écrans | Crash runtime |
| 6 | TOUJOURS ajouter le getter public après la clé dans `_tr` | Compilation error |
| 7 | TOUJOURS exécuter `flutter analyze` après toute modification | 0 issues obligatoire |

---

## 📁 FICHIERS CLÉS — Architecture i18n

### Source Unique de Vérité
```
lib/localization/app_localizations.dart
```
- Map `_tr` avec 4 langues : `en` / `fr` / `ht` / `es`
- Getters publics pour chaque clé
- NE PAS créer un second fichier maître

### Delegates (lib/core/localization/material_locale_fallback.dart)
```dart
MudooMaterialLocalizationsDelegate()   // remplace GlobalMaterialLocalizations
MuduoCupertinoLocalizationsDelegate()  // remplace GlobalCupertinoLocalizations
```
Ces delegates interceptent `ht` et chargent les strings Material en `fr`.
**JAMAIS les remplacer par les delegates Global* standards.**

### Configuration MaterialApp (lib/main.dart)
```dart
locale: locale,  // vraie locale ht passée directement
localizationsDelegates: AppLocalizations.localizationsDelegates,
supportedLocales: AppLocalizations.supportedLocales,
// PAS de builder avec Localizations.override
// PAS de materialLocale
```

---

## ✅ PROCÉDURE — Ajouter une nouvelle clé de traduction

### Étape 1 — Vérifier l'existence
```
grep -r 'maNouvelleCle' lib/localization/app_localizations.dart
```
Si elle existe → utiliser le getter existant, ne pas dupliquer.

### Étape 2 — Ajouter dans les 4 maps
```dart
// Dans 'en':
'maNouvelleCle': 'My new string',
// Dans 'fr':
'maNouvelleCle': 'Ma nouvelle chaîne',
// Dans 'ht':
'maNouvelleCle': 'Nouvo string mwen',
// Dans 'es':
'maNouvelleCle': 'Mi nueva cadena',
```

### Étape 3 — Ajouter le getter
```dart
String get maNouvelleCle => _t('maNouvelleCle');
```

### Étape 4 — Utiliser dans le screen
```dart
Text(AppLocalizations.of(context).maNouvelleCle)
// OU avec variable locale:
final l10n = AppLocalizations.of(context);
Text(l10n.maNouvelleCle)
```

### Étape 5 — Vérifier
```bash
flutter analyze
# DOIT retourner: No issues found!
```

---

## 🔍 CHECKLIST — Scan anti-hardcode

Avant de valider toute PR ou modification d'écran, scanner :

```bash
# Détecter les Text() avec strings hardcodées
grep -rn "Text('" lib/ui/ | grep -v "AppLocalizations\|l10n\." | grep -v "//\|debug"
```

**Strings autorisées hardcodées** (ne pas localiser) :
- Noms propres de l'app : `'Mudoo'`
- Labels techniques fixes : `'Smart Mix'`, `'EQ'`, `'Bass'`, `'Virtualizer'`
- Valeurs numériques : `'1.0'`, `'0'`
- Codes : `'ht'`, `'fr'`, `'en'`, `'es'`

**TOUT AUTRE TEXTE VISIBLE PAR L'UTILISATEUR → obligatoirement localisé.**

---

## 📊 ÉTAT DES CLÉS — Versioning

### v1.0 (base)
Clés fondamentales : home, library, player, settings, scanMusic, etc.

### v2.1 (2026-04-09) — enrichissement UI
17 nouvelles clés : quickPlaylists, recommended, listen, musicTrack, musicListening,
libraryStyle, genre, keepAll, weeklyActivity, seeAll, yourMusicUniverse,
basedOnYourTaste, bluetoothDevices, discovering, tracks, listenCount, smartMix

### v2.2 (2026-04-09) — paramètres audio
11 nouvelles clés : crossfade, normalization, autoStop, notificationsControls,
byDefault, cacheFiles, widgetSettings, clearCache, newFeatures, level, compactMode

### Corrections ht appliquées (v2.1/v2.2)
| Getter | Avant | Après |
|--------|-------|-------|
| topPlayed | Pi koute | Pi plis koute |
| yourMusicUniverse | Linivè mizik ou | Linivè mizikal ou |
| languageFrench | Franse | Fransè |
| languageSpanish | Espayòl | Espanyòl |
| listeningHistory | Istwa koute | Istorik koute |
| deleteHistory | Efase istwa a | Efase istorik la |

---

## 🚨 DIAGNOSTIC — No MaterialLocalizations found

Si cette erreur apparaît :

**Cause 1** : `GlobalMaterialLocalizations.delegate` utilisé directement.
→ Fix : remplacer par `MudooMaterialLocalizationsDelegate()` dans `localizationsDelegates`

**Cause 2** : `Localizations.override()` ajouté quelque part.
→ Fix : supprimer le wrapper — les delegates Mudoo gèrent le fallback automatiquement

**Cause 3** : Widget utilisé hors du contexte `MaterialApp`.
→ Fix : vérifier la hiérarchie — tout widget doit être descendant de `MaterialApp`

**Cause 4** : Delegate ajouté après `GlobalMaterialLocalizations` (écrasé).
→ Fix : `MudooMaterialLocalizationsDelegate()` doit être AVANT dans la liste

---

## 📋 Rapport type (après modification i18n)

```markdown
# i18n Gate Report — [DATE]

## Clés ajoutées
| Getter | en | fr | ht | es |
|--------|----|----|----|-----|
| key    | x  | x  | x  | x  |

## Corrections ht
| Getter | Avant | Après |
|--------|-------|-------|

## Hardcoded strings remplacées
| Fichier | String | Getter utilisé |
|---------|--------|----------------|

## Vérification delegates
- [ ] MudooMaterialLocalizationsDelegate présent
- [ ] MuduoCupertinoLocalizationsDelegate présent
- [ ] Pas de GlobalMaterialLocalizations.delegate
- [ ] Pas de Localizations.override()

## flutter analyze
- Résultat : No issues found ✅
```
