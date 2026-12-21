# MUDOO Android — Plan directeur de parité avec MUDOO Web

**Date de référence :** 20 décembre 2026  
**Dépôt cible :** `wenslyferdinand-Mudoo/Mudoo`  
**Dépôt de référence :** `wenslyferdinand-Mudoo/Mudoo-Web`  
**Branche de travail :** `feature/android-web-parity`  
**Commit parent :** `d35f2468e95c34e2d525a0fcd229e70697b80ca3`  
**Statut :** plan initial — aucune fonctionnalité déclarée terminée par ce document.

## 1. Décision produit non négociable

MUDOO Web est la référence fonctionnelle et visuelle actuelle. Le travail consiste à enrichir et perfectionner **MUDOO Android**, jamais à réduire MUDOO Web pour aligner les deux produits.

La parité attendue signifie :
- mêmes capacités produit, mêmes règles métier, mêmes contenus et mêmes parcours lorsque cela est pertinent ;
- identité visuelle, hiérarchie, navigation, états, libellés et interactions cohérents avec la référence Web ;
- implémentations natives Android lorsque le système d'exploitation l'exige ;
- préservation des avantages Android : lecture hors ligne autonome, service audio en arrière-plan, MediaSession, audio focus, Bluetooth, widgets, permissions et intégration système.

Il ne s'agit pas de porter React dans Flutter ni de partager les implémentations audio ou de persistance.

## 2. Références techniques vérifiées

### MUDOO Web
- React `^18.3.1`, React DOM `^18.3.1`, TypeScript, Vite, Tailwind CSS v4.
- Écrans : Home, Library, Playlists, Profile, Settings, Duplicate Review et Now Playing.
- Composants : MiniPlayer, Equalizer, Queue, TrackRow, TrackArtwork, Badges et Modals.
- Services/utilitaires : moteur audio Web, catégorisation audio, playlists intelligentes, détection de doublons, analyse des paroles LRC, sauvegarde/restauration, notifications, Wrapped et badges.
- État local décrit dans `src/context/MudooContext.tsx`, persistance `localStorage` (`mudoo_web_state_v1`).
- Limites explicitement documentées : Blob URLs non persistantes au rechargement, pas d'intégration native Android, pas d'authentification distante ni de synchronisation cloud.
- Le document de maturité annonce React 19, mais le `package.json` consulté déclare React 18.3.1. Le manifeste est la référence de dépendances tant que cette divergence n'est pas résolue.

### MUDOO Android
- Flutter/Dart, Kotlin, `just_audio`, `audio_service`, `sqflite`, Firebase et intégration Gemma locale.
- Écrans Flutter déjà présents dans `lib/ui/screens/` : Home, Library, Playlists, Profile, Settings, Now Playing, Equalizer, Statistics, Search, Duplicate Review, détails et édition des morceaux, paramètres des widgets.
- Modules existants sous `lib/features/` : enrichment, fingerprint, lyrics, media_library, metadata, playlist, smart_playlist, wrapped.
- Le dépôt contient plusieurs générations de persistance et des composants audio historiques. Leur présence ne prouve pas qu'ils sont tous actifs ou fiables. Aucun nettoyage ni migration ne doit être déduit de ce plan.
- PR #170 porte l'enregistrement du pont Gemma sur le FlutterEngine partagé. Son HEAD initial observé est `d35f2468e95c34e2d525a0fcd229e70697b80ca3`; CI exacte encore en cours/non concluante lors de l'audit.

## 3. Matrice de parité à compléter par inspection et tests

Les statuts doivent être établis fonctionnalité par fonctionnalité à partir du code actif, des appels réels, des tests et de l'exécution. « Fichier présent » ne signifie pas « fonction opérationnelle ».

| Domaine Web de référence | Cible Android | Statut initial |
|---|---|---|
| Navigation et écrans Home/Library/Playlists/Profile/Settings | Adapter l'architecture de navigation Flutter et reproduire les parcours Web | À auditer |
| Thème clair/sombre, composants, typographie, espacements, icônes | Harmoniser les tokens et widgets Flutter avec les valeurs Web | À auditer |
| MiniPlayer persistant et Now Playing immersif | Relier un état de lecture unique à tous les écrans et au service audio natif | À auditer |
| Queue et réorganisation | Persistance et synchronisation avec le moteur audio | À auditer |
| Égaliseur 5 bandes, presets, bass boost, virtualizer, reverb, volume | Déterminer les effets réellement disponibles sur l'appareil ; aucun contrôle simulé | À auditer |
| Bibliothèque, filtres, recherche, tri, albums/artistes | Source de données locale canonique et requêtes performantes | À auditer |
| Couvertures et fallback logo MUDOO | Cache sûr, décodage borné, respect des suppressions manuelles | À auditer |
| Playlists système, mixes intelligents et playlists personnalisées | Calcul déterministe, règles documentées et persistance | À auditer |
| Détection et revue des doublons | Prévisualisation, critères explicites, aucune suppression automatique | À auditer |
| Profil, statistiques, historique, Wrapped | Calcul depuis événements de lecture réels, pas de données de démonstration | À auditer |
| 25 badges, XP, niveaux et progression | Règles métier versionnées, événements idempotents, traduction | À auditer |
| Détection des notes vocales WhatsApp | Classification dédiée, séparation de la bibliothèque musicale, noms de fichiers fiables | À auditer |
| Classification langue/genre/style/humeur | Détection pondérée avec confiance, inconnu et multilingue | À auditer |
| Paroles LRC synchronisées et édition | Synchronisation précise, cache, source/provenance et aucune parole inventée | À auditer |
| Notifications catégorisées et centre de notifications | Notifications in-app + Android uniquement selon les capacités réelles | À auditer |
| Sauvegarde et restauration | Export chiffrable/validé, aperçu, compatibilité de version et restauration transactionnelle | À auditer |
| Réduction des animations et préférences | Respect des paramètres Android d'accessibilité et préférence MUDOO | À auditer |
| Widgets Android et MediaSession | Fonctions natives, état partagé avec le moteur audio | À auditer |
| Reconnaissance musicale | Pipeline de fingerprint techniquement compatible, consentement réseau et score de confiance | À auditer |
| Recommandations IA | Gemma locale, opt-in, fonctionnement hors ligne et fallback sans IA | À auditer |

## 4. Ordre d'exécution et portes de validation

### Lot 0 — Baseline et protection P0
- [ ] Relever les SHA, branches, statuts de toutes les PR ouvertes et leurs dépendances.
- [ ] Contrôler CI exacte de #170 et revue de son diff.
- [ ] Établir la cartographie réelle des bases, tables, migrations, lecteurs et écrivains.
- [ ] Établir le moteur audio réellement utilisé par chaque point d'entrée.
- [ ] Vérifier la configuration Release, la signature, les workflows et les protections de publication.
- [ ] Définir les tests de non-régression avant chaque changement.

**Gate :** aucune migration, suppression, fusion ou publication. Les bases et moteurs existants sont préservés tant que les graphes d'utilisation ne sont pas prouvés.

### Lot 1 — Fondations de persistance, audio et sécurité
- [ ] Source de vérité locale unique pour les données métier, après inventaire complet.
- [ ] Migration éventuelle non destructive, sauvegarde vérifiée, journal, contrôle d'intégrité et rollback.
- [ ] Un seul état de lecture observable par UI, service audio, notification et widget.
- [ ] Audio focus : notification ordinaire non assimilée à un appel ; appels et interruptions traités selon les callbacks système.
- [ ] Sécurité des téléchargements, secrets, permissions, modèles et journaux.
- [ ] Lecture locale et hors ligne indépendante du réseau et de Gemma.

### Lot 2 — Parité visuelle et navigation
- [ ] Capturer les écrans Web de référence et dresser les spécifications par écran.
- [ ] Comparer chaque écran Flutter existant à sa référence Web.
- [ ] Harmoniser couleurs, typographie, rayons, espacements, composants, icônes et états.
- [ ] Aligner les parcours Home, Library, Playlists, Now Playing, Profile, Settings, Equalizer et Duplicate Review.
- [ ] Vérifier accessibilité, tailles tactiles, contraste, thèmes et réduction des animations.

### Lot 3 — Parité fonctionnelle
- [ ] Bibliothèque, recherche, filtres, albums, artistes, pochettes et métadonnées.
- [ ] Playlists, mixes, queue, favoris, historique et statistiques.
- [ ] Doublons avec revue et confirmation explicite avant toute suppression.
- [ ] WhatsApp Audio, langues, genres, styles et humeur.
- [ ] Paroles LRC, notifications, badges, XP et Wrapped.
- [ ] Sauvegarde/restauration locale avec validation et compatibilité.

### Lot 4 — Intégrations Android natives et IA locale
- [ ] Widgets synchronisés avec la lecture réelle.
- [ ] MediaSession, contrôles Bluetooth, audio focus, reprise après appel selon l'état antérieur.
- [ ] Égaliseur : confirmer les effets matériels réellement appliqués ; distinguer contrôles disponibles et indisponibles.
- [ ] Gemma locale intégrée au moteur partagé, contrôles d'intégrité fail-closed, limites mémoire et compatibilité appareil.
- [ ] Fallback déterministe sans IA, sans réseau et sans blocage de la lecture.

### Lot 5 — Validation de sortie
- [ ] `dart format` et `flutter analyze`.
- [ ] Tests unitaires, widgets, intégration et SQLite FFI.
- [ ] Tests JVM Kotlin et vérification Gradle/R8.
- [ ] Builds Debug et Release sur SHA exact.
- [ ] Tests de persistance après redémarrage, mise à niveau et interruption.
- [ ] Tests API 24+ et appareils réels, notamment Samsung Galaxy S9+ / Android 10.
- [ ] Comparaison visuelle documentée avec les écrans Web.
- [ ] Checklist PR mise à jour après chaque commit avec SHA, runs CI, tests, appareil et risques.

## 5. Principes d'implémentation

1. Examiner les fichiers, appels, dépendances et tests avant modification.
2. Faire des changements petits, ciblés, réversibles et séparés par PR.
3. Ne jamais importer la logique React, `localStorage`, Blob URLs ou Web Audio comme substituts de services Android.
4. Ne jamais afficher comme réelles des fonctions simulées, des données seed ou des effets audio non appliqués.
5. Préserver les modifications manuelles de métadonnées et les données utilisateur.
6. Les fonctions réseau/IA sont optionnelles ; la lecture locale reste disponible sans elles.
7. Ne jamais inventer de paroles, de résultats de reconnaissance, de statistiques ou de couvertures.
8. Ne pas fusionner les PR, modifier `main`, publier APK, distribuer ou déployer sans autorisation distincte.

## 6. Format de suivi par fonctionnalité

Pour chaque ligne de la matrice, consigner :
- Référence Web (fichier, composant, comportement, captures et tests).
- Implémentation Android active (fichiers, classes, dépendances et chemin d'exécution).
- Écart fonctionnel et visuel observé.
- Risque et priorité P0–P3.
- Modifications minimales proposées et fichiers concernés.
- Tests avant/après, commandes, SHA et liens CI.
- Validation appareil et résultats.
- Statut : NON AUDITÉ, À FAIRE, EN COURS, BLOQUÉ, VALIDÉ ou NON APPLICABLE.

**Règle :** aucun statut VALIDÉ sans preuve reproductible sur le SHA concerné. Le présent document établit le plan ; il ne certifie aucune fonctionnalité.
