# MUDOO — UI/UX, Android et architecture : audit forensique préliminaire

**Date de l'audit :** 2026-12-17  
**Dépôt :** https://github.com/wenslyferdinand-Mudoo/Mudoo  
**Branche d'audit :** `audit/ui-ux-s9plus-2026-12-17`  
**Branche de référence :** `main`  
**SHA de référence :** `844487ef8e9de981b1d03a7ab37f37fb329ec25a`  
**Périmètre :** inspection GitHub en lecture seule, sans modification du code applicatif, des données ou des règles de production.

> Ce document consigne des constats issus de l'inspection du code et des métadonnées GitHub. Aucun Flutter Analyze, test Flutter, build Android ou test physique n'a été exécuté pendant cette passe. Les conclusions nécessitant une exécution sont explicitement qualifiées de risques ou de points à confirmer.

## 1. Résumé exécutif

L'inspection confirme plusieurs défauts visibles sur les captures du Samsung Galaxy S9+ et révèle des risques transversaux plus importants :

- le mini-player est positionné en superposition sur le contenu dans le layout actuel ;
- deux boutons de menu sont construits dans Now Playing ;
- la statistique intitulée « durée d'écoute » additionne la durée totale des pistes de la bibliothèque ;
- plusieurs générations de mini-player et deux services audio coexistent ;
- l'historique d'écoute et les favoris sont persistés dans SharedPreferences, tandis que Hive et plusieurs bases SQLite coexistent ;
- le visualiseur produit des données synthétiques et des timers démarrent dès l'initialisation du service ;
- le service Bluetooth inspecté est un stub qui simule les appareils et les connexions ;
- l'intégration native Gemma présente un risque de canal non enregistré et une dépendance MediaPipe GenAI absente des dépendances Gradle explicitement déclarées ;
- les empreintes SHA-256 des modèles Gemma sont vides, ce qui désactive leur vérification ;
- le build Release est signé avec la configuration Debug et les contrôles Lint sont assouplis.

**Décision :** ne pas commencer les corrections applicatives avant la consolidation du diagnostic, la résolution des dépendances de PR et la définition des tests. La branche d'audit reste initialement identique à main ; le présent rapport est le seul changement documentaire prévu sur cette branche.

## 2. État Git initial

| Élément | État constaté |
|---|---|
| Dépôt | `wenslyferdinand-Mudoo/Mudoo` |
| HEAD main au début de l'audit | `844487ef8e9de981b1d03a7ab37f37fb329ec25a` |
| Branche d'audit | `audit/ui-ux-s9plus-2026-12-17` |
| SHA de départ | identique à main |
| Comparaison main...branche avant rapport | `identical`, 0 commit d'avance, 0 en retard |
| Fichiers applicatifs modifiés | aucun |
| PR créée par cet audit | aucune |
| Merge ou déploiement | aucun |

Liens :
- Branche : https://github.com/wenslyferdinand-Mudoo/Mudoo/tree/audit/ui-ux-s9plus-2026-12-17
- Main : https://github.com/wenslyferdinand-Mudoo/Mudoo/tree/main

## 3. Registre des anomalies confirmées et risques

### UI-001 — Mini-player superposé au contenu

**Priorité : P1 — confirmé dans le code**

Fichier : `lib/ui/screens/main_screen.dart`

Le layout actuel utilise un `Stack`, un `IndexedStack` et un mini-player placé dans un `Positioned` avec `bottom: 64`. Le mini-player flotte au-dessus du contenu et celui-ci ne réserve pas nécessairement l'espace correspondant. Cela correspond au masquage visible sur la capture d'accueil.

**Correction proposée :** intégrer le mini-player dans le flux vertical, entre le contenu extensible et la navigation inférieure, avec une gestion dynamique de sa hauteur et des Safe Areas. Le changement correspondant existe déjà dans la PR #137 et doit être évalué avant toute réimplémentation.

Critères d'acceptation : aucun contenu interactif masqué ; mini-player visible uniquement selon l'état de lecture ; navigation et position de scroll préservées ; layout vérifié avec différentes tailles d'écran et tailles de police.

### UI-002 — Double menu Now Playing

**Priorité : P1 — confirmé dans le code**

Fichier : `lib/ui/screens/futurist_now_playing_screen.dart`

Le header construit un bouton `more_vert` et `_buildSmartMenuButton()` ajoute un second bouton positionné dans le Stack. Les deux contrôles apparaissent sur la capture.

**Correction proposée :** déterminer la responsabilité du menu unique, supprimer le doublon après vérification des actions proposées et tester l'accessibilité du menu retenu.

### UI-003 — Mauvaise définition de la statistique de durée

**Priorité : P1 — confirmé dans le code**

Fichier : `lib/ui/screens/home_screen.dart`, méthode `_buildQuickStats()`.

Le code additionne `durationMs` de toutes les pistes et convertit ce total en heures, mais utilise le libellé de durée d'écoute. Cette valeur représente la durée cumulée du catalogue, pas le temps effectivement écouté par l'utilisateur.

**Correction proposée :** afficher « Durée de la bibliothèque » pour cette somme. Si MUDOO souhaite afficher le temps d'écoute, le calculer à partir d'événements de lecture persistés et d'une définition métier documentée (seuil de lecture, pause, seek, lecture répétée, reprise).

La PR #137 propose déjà le libellé `libraryDuration`. La correction doit être comparée au modèle de données avant réutilisation.

### UI-004 — Titres de fichiers et artistes inconnus

**Priorité : P1 — confirmé dans le code et sur les captures**

Fichiers :
- `lib/models/audio_track.dart`
- `lib/models/track_entity.dart`
- `lib/services/audio_library_manager.dart`
- `lib/ui/screens/futurist_now_playing_screen.dart`
- `lib/ui/screens/home_screen.dart`

Les deux modèles ont une logique distincte de `displayTitle`. La conversion AudioTrack → TrackEntity copie `track.displayTitle` dans `TrackEntity.title`, ce qui mélange potentiellement métadonnées et valeur de présentation.

La PR #137 ajoute une normalisation qui retire les extensions et remplace les underscores si le titre en contient au moins deux. Cette heuristique peut altérer des titres ID3 légitimes ; ses tests couvrent quelques exemples mais pas les cas ambigus.

**Correction proposée :** préserver strictement les champs bruts issus des tags et du chemin ; calculer une seule valeur de présentation partagée ; ne normaliser le nom de fichier que lorsqu'il est réellement utilisé comme fallback ; ne pas réécrire les métadonnées originales. Localiser le fallback artiste inconnu dans toutes les langues.

### UI-005 — Multiplication des mini-players et risque de listeners résiduels

**Priorité : P1 — confirmé dans les fichiers inspectés**

Fichiers :
- `lib/ui/widgets/common/mini_player_widget.dart`
- `lib/widgets/mini_player.dart`
- `lib/widgets/mini_player_complete.dart`
- `lib/widgets/mini_player_final.dart`

Quatre widgets autonomes sont présents. Le widget sous `ui/widgets/common` utilise `UnifiedAudioService`, tandis que les trois implémentations historiques utilisent `AudioService`. En plus, `MainScreen` construit son propre mini-player inline dans `_buildMiniPlayerContent()` : il s'agit du composant effectivement rendu par le conteneur principal inspecté. Le nombre de variantes est donc au moins cinq.

Dans la version actuelle de `main_screen.dart`, le mini-player inline affiche `currentTrack.title` et `currentTrack.artist` directement. La PR #137 remplace ces valeurs par `displayTitle` et `displayArtistOr()`, et ajoute une pochette partagée. Ce correctif est pertinent mais ne résout pas à lui seul la duplication de composants.

Dans `mini_player_widget.dart`, un listener anonyme est ajouté à `isPlaying` sans référence conservée pour son retrait dans `dispose()`. Les anciens widgets souscrivent à `stateStream`; leurs souscriptions doivent être inspectées et annulées proprement. La cartographie exhaustive des références des trois widgets historiques reste à terminer.

**Correction proposée :** conserver un seul composant de production, idéalement partagé et piloté par `UnifiedAudioService`, après cartographie des usages ; retirer les anciens uniquement après preuve d'absence d'usage et tests de non-régression. Gérer systématiquement les listeners et StreamSubscriptions.

### UI-006 — Visualiseur synthétique et timers permanents

**Priorité : P1/P2 — confirmé dans le code, impact appareil à mesurer**

Fichier : `lib/services/unified_audio_service.dart` et `lib/ui/screens/futurist_now_playing_screen.dart`.

Le service initialise une simulation de waveform à environ 60 Hz et un timer de battement à 40 Hz. Les valeurs sont générées par fonctions sinusoïdales, nombres aléatoires, progression et BPM estimé par genre. Il ne s'agit pas d'une FFT réelle du signal audio.

Les timers sont démarrés durant l'initialisation du service, indépendamment de l'état de lecture. La simulation de waveform continue à effectuer une décroissance même en pause.

**Correction proposée :** étiqueter la visualisation comme animation synthétique tant qu'aucune analyse audio réelle n'existe ; démarrer/arrêter ou suspendre les timers selon visibilité et lecture ; mesurer CPU, mémoire et batterie ; déplacer les mises à jour hors des méthodes de build UI ; ne pas introduire une dépendance FFT avant validation de la nécessité.

### DATA-001 — Historique et favoris dans SharedPreferences

**Priorité : P1 — confirmé dans le code**

Fichier : `lib/core/services/play_history_service.dart`.

Le service persiste les compteurs de lecture, dates de dernière écoute, favoris et 50 derniers morceaux dans SharedPreferences. Il est initialisé explicitement par `InitializationManager`.

Cette persistance n'est pas alignée sur la décision d'architecture selon laquelle SQLite est la source de vérité locale.

**Correction proposée :** cartographier tous les lecteurs/écrivains de ces données et les consommateurs UI ; choisir une source unique ; préparer une migration additive et réversible uniquement après sauvegarde, tests de compatibilité, plan de rollback et autorisation. Aucune migration ne doit être exécutée pendant l'audit.

### DATA-002 — Plusieurs stockages et services de base de données

**Priorité : P0/P1 — confirmé dans le code, usages à cartographier**

Fichiers :
- `lib/core/services/initialization_manager.dart`
- `lib/services/hive_database_service.dart`
- `lib/services/database_service.dart` (service legacy déprécié)
- `lib/core/database/database_service.dart` (`MudooDatabase`)
- `lib/core/services/play_history_service.dart`

L'initialisation ouvre Hive, initialise le service SQLite legacy et initialise les services de bibliothèque. Le projet contient aussi une nouvelle base `MudooDatabase`, ouverte à la demande. Hive expose lui-même favoris, historique, préférences et statistiques ; SharedPreferences persiste également une partie de ces données.

**Correction proposée :** produire une matrice entité → stockage → lecture → écriture → propriétaire ; identifier les bases réellement actives ; définir la source de vérité par type de donnée ; ne supprimer aucun stockage avant preuve d'absence d'usage et plan de migration validé.

### AND-001 — Bluetooth en mode simulation

**Priorité : P1 — confirmé dans le code**

Fichier : `lib/core/services/bluetooth_audio_service.dart`.

Le service déclare explicitement un mode stub. Il simule l'état Bluetooth, injecte trois appareils fictifs, simule la connexion et journalise les métadonnées AVRCP sans transmission réelle.

**Correction proposée :** ne pas présenter une simulation comme une connexion réelle. Distinguer l'état Bluetooth système, la route audio active et l'appareil de sortie. Évaluer les API Android appropriées et les permissions runtime par version. Tester casque et enceinte physiques.

### GEMMA-001 — Enregistrement du canal natif non visible dans le point d'entrée Android

**Priorité : P0 — blocage runtime potentiel, à confirmer par build et test instrumenté**

Fichiers :
- `android/app/src/main/kotlin/com/mudoo/player/MainActivity.kt`
- `android/app/src/main/kotlin/com/mudoo/player/GemmaChannel.kt`
- `lib/core/services/gemma_inference_service.dart`
- `lib/core/services/gemma_model_manager.dart`

`GemmaChannel` définit `register(flutterEngine)`, mais le `MainActivity.kt` inspecté ne surcharge pas `configureFlutterEngine` et ne crée ni n'enregistre ce canal. Les services Dart invoquent pourtant les MethodChannel et EventChannel correspondants.

**Correction proposée :** vérifier toutes les voies d'enregistrement natives, puis enregistrer le canal une seule fois selon le cycle de vie FlutterEngine. Ajouter un test d'intégration Android qui vérifie la disponibilité des méthodes. Ne pas remplacer Gemma par un service cloud.

### GEMMA-002 — Dépendance MediaPipe GenAI absente des déclarations Gradle visibles

**Priorité : P0 — risque de compilation élevé**

Fichiers :
- `android/app/src/main/kotlin/com/mudoo/player/GemmaInferenceService.kt`
- `android/app/build.gradle.kts`
- `android/build.gradle.kts`
- `android/settings.gradle.kts`
- `pubspec.yaml`

Le code Kotlin importe `com.google.mediapipe.tasks.genai.llminference.LlmInference`. Les dépendances de l'app Gradle inspectées contiennent Multidex, desugaring et Firebase, sans déclaration MediaPipe GenAI visible. Aucun package Flutter Gemma n'est déclaré dans les dépendances pubspec inspectées.

**Correction proposée :** confirmer l'arbre de dépendances Gradle et le cache de résolution ; identifier la version MediaPipe officiellement compatible avec AGP/Kotlin/Android du projet ; déclarer la dépendance native appropriée seulement après vérification de compatibilité et validation sur appareil. Ne pas modifier arbitrairement la version Kotlin ni remplacer Gemma.

### GEMMA-003 — Vérification SHA-256 désactivée

**Priorité : P1 — sécurité et intégrité du modèle**

Fichier : `android/app/src/main/kotlin/com/mudoo/player/GemmaModelManager.kt`.

Les empreintes `expectedSha256` des modèles E2B et E4B sont vides. `verifyChecksum()` retourne alors `true` sans calcul ni comparaison.

**Correction proposée :** obtenir les empreintes officielles des artefacts exacts ; rendre la vérification obligatoire avant chargement ; refuser les empreintes absentes ou invalides ; valider l'URL HTTPS et l'origine de téléchargement ; vérifier le résultat de l'opération de renommage du fichier temporaire. Ne pas supprimer les modèles existants pendant l'audit.

### AND-002 — Signature Release avec la clé Debug

**Priorité : P0 — distribution**

Fichier : `android/app/build.gradle.kts`.

Le bloc `release` utilise `signingConfigs.getByName("debug")`. Cette configuration ne convient pas à une distribution Play Store de production.

**Correction proposée :** définir une configuration Release dédiée, stocker les secrets hors dépôt, vérifier la signature et la reproductibilité du build. Aucune clé ne doit être créée, remplacée ou publiée pendant l'audit.

### AND-003 — Contrôles Lint assouplis et configuration SDK à valider

**Priorité : P1 — qualité de build**

Fichier : `android/app/build.gradle.kts`.

Le bloc Lint contient `abortOnError = false` et `checkReleaseBuilds = false`. Le projet cible et compile avec SDK 36.

**Correction proposée :** revoir les suppressions de règles et rétablir des contrôles adaptés à la Release ; vérifier les exigences Android associées au target SDK et les permissions sur Android 10/API 29 et versions récentes.

### AND-004 — Récepteur de démarrage déclaré en code mais absent du Manifest inspecté

**Priorité : P2 — fonctionnalité de démarrage**

Fichiers :
- `android/app/src/main/AndroidManifest.xml`
- `android/app/src/main/kotlin/com/mudoo/player/MudooBootReceiver.kt`

La permission `RECEIVE_BOOT_COMPLETED` est déclarée et la classe `MudooBootReceiver` existe, mais aucun élément receiver correspondant n'apparaît dans le Manifest inspecté.

**Correction proposée :** confirmer si la reprise de scan au démarrage est encore une exigence ; si oui, vérifier l'enregistrement et les restrictions Android ; sinon, retirer la permission et le code devenu inutile après décision validée.

## 4. PR #137 — analyse de réutilisation

PR : https://github.com/wenslyferdinand-Mudoo/Mudoo/pull/137

État consulté :
- ouverte et Draft ;
- base `main` au SHA `844487ef8e9de981b1d03a7ab37f37fb329ec25a` ;
- tête `feat/frontend-ux-premium` au SHA `c8d9e27ee9cd25f948d2c53372aa561c3d216cb4` ;
- 31 commits d'avance sur main ;
- 11 fichiers modifiés ;
- GitHub indique `mergeable_state = blocked`.

Changements utiles à évaluer :
- mini-player replacé dans une Column avec contenu Expanded ;
- correction du libellé de durée de bibliothèque ;
- suppression du menu Now Playing supplémentaire ;
- fallback artiste localisé ;
- composant TrackArtwork partagé ;
- tests unitaires de displayTitle.

Réserves :
- la normalisation par seuil d'underscores peut altérer un titre ID3 légitime ;
- les tests ajoutés couvrent les modèles, pas les layouts Home/Now Playing/mini-player ;
- le check `Repository Structure Guard` échoue sur le SHA de tête ;
- le statut Devin Review indique « Full review skipped: trial expired and no credits remaining » : ce statut ne constitue pas une revue de code réussie ;
- aucun test Flutter ou build Android validé sur ce SHA n'a été établi dans les résultats consultés.

**Décision :** ne pas fusionner et ne pas recopier aveuglément la PR. Comparer chaque modification utile, vérifier les tests, traiter le Guard et actualiser les checks sur le SHA courant avant toute décision.

## 5. CI et couverture de tests observées

- Le workflow `.github/workflows/qa_pipeline.yml` sur main, run https://github.com/wenslyferdinand-Mudoo/Mudoo/actions/runs/50169711491, est en échec sur le SHA `844487ef8e9de981b1d03a7ab37f37fb329ec25a`.
- L'endpoint jobs consulté pour ce run n'a exposé aucun job ; les logs n'ont pas pu être récupérés par l'accès disponible. La cause exacte reste donc inconnue.
- Le workflow Repository Guard de la PR #137 échoue : https://github.com/wenslyferdinand-Mudoo/Mudoo/actions/runs/47953441387/job/147097220516.
- Le statut Devin Review est « success » mais son texte précise que la revue complète a été ignorée.
- Les tests présents incluent notamment `test/widget_test.dart`, `test/services/database_service_recovery_test.dart`, `test/audio_language_test.dart` et des tests de services. Aucun test dédié HomeScreen, NowPlayingScreen ou MiniPlayer n'a été identifié dans l'arborescence test consultée.

Aucun résultat de test n'est déclaré réussi dans ce rapport.

## 6. Plan de correction proposé — ordre d'exécution

### Lot 0 — Bloqueurs de compilation, intégrité et distribution
1. Confirmer la dépendance MediaPipe GenAI et le wiring de Gemma.
2. Vérifier les versions Gradle/AGP/Kotlin/MediaPipe et le build natif.
3. Définir les SHA-256 vérifiables des modèles et la validation HTTPS.
4. Préparer la signature Release sécurisée.
5. Réactiver des contrôles qualité Lint pertinents.

Critère de sortie : build Debug/Release reproductible, canal Gemma accessible, modèle vérifié avant chargement, aucune clé Debug utilisée pour Release. La lecture locale doit fonctionner même si Gemma est absente.

### Lot 1 — Stabilité des données et audio
1. Cartographier SQLite/Hive/SharedPreferences et les bases legacy.
2. Définir les propriétaires de données et la source de vérité.
3. Cartographier les événements de lecture et les statistiques.
4. Auditer les souscriptions et listeners du mini-player.
5. Vérifier audio focus, interruptions, notification, lock screen, Bluetooth système et restauration de file.
6. Distinguer service Bluetooth simulé et route audio réelle.

Critère de sortie : aucune perte de données, source de vérité documentée, lecture locale autonome, cycle de vie audio testé.

### Lot 2 — Correctifs UI/UX
1. Mini-player dans le flux de layout.
2. Suppression du menu dupliqué.
3. Normalisation de présentation sans mutation des métadonnées brutes.
4. Correction des libellés statistiques.
5. Fallbacks localisés.
6. Contrôles Now Playing et progression accessibles.
7. Responsive, Safe Areas, clavier et tailles de police.

Critère de sortie : aucun chevauchement, aucun titre technique affiché lorsque le fallback est disponible, actions accessibles et état UI synchronisé au lecteur.

### Lot 3 — Design System, performance et accessibilité
1. Tokens partagés et typographie cohérente.
2. Contrastes mesurés.
3. Zones tactiles et TalkBack.
4. Timers et animations conditionnés à la visibilité/lecture.
5. Benchmark bibliothèque 1 000 / 5 000 / 20 000 pistes.
6. Mesures CPU, mémoire, scroll et batterie.

Critère de sortie : tests de widgets, accessibilité et performances reproductibles.

## 7. Fichiers prioritaires à traiter

| Fichier | Motif | Lot |
|---|---|---|
| `android/app/build.gradle.kts` | MediaPipe absent des dépendances visibles, signature Debug, Lint | 0 |
| `MainActivity.kt` | Enregistrement Gemma non visible | 0 |
| `GemmaChannel.kt` | Cycle de vie du canal | 0 |
| `GemmaInferenceService.kt` | Dépendance native GenAI | 0 |
| `GemmaModelManager.kt` | SHA-256 vide, téléchargement | 0 |
| `initialization_manager.dart` | Initialisation de plusieurs stockages/services | 1 |
| `hive_database_service.dart` | Favoris/historique/stats redondants | 1 |
| `play_history_service.dart` | Persistance SharedPreferences | 1 |
| `core/database/database_service.dart` | SQLite centrale à cartographier | 1 |
| `services/database_service.dart` | Service SQLite legacy déprécié | 1 |
| `unified_audio_service.dart` | Timers, visualiseur, focus, subscriptions | 1 |
| `bluetooth_audio_service.dart` | Implémentation stub | 1 |
| `main_screen.dart` | Layout mini-player | 2 |
| `futurist_now_playing_screen.dart` | Double menu, visualiseur, contrôles | 2 |
| `home_screen.dart` | Statistiques et présentation | 2 |
| `mini_player_widget.dart` | Listener non retiré | 2 |
| `audio_track.dart` et `track_entity.dart` | Logique de titre dupliquée | 2 |
| `audio_library_manager.dart` | Conversion modèle / présentation | 2 |
| `app_theme.dart`, `theme_extensions.dart` | Tokens et contraste | 3 |

## 8. Campagne de validation requise

À exécuter seulement après autorisation d'implémentation, sur la branche de travail et avec les outils/environnements appropriés :

```bash
flutter pub get
flutter analyze
flutter test
flutter test test/widget_test.dart
flutter build apk --debug
flutter build apk --release
```

Les tests Android doivent inclure :
- Android 10 sur Samsung Galaxy S9+ ;
- lecture locale en mode avion ;
- écran verrouillé et arrière-plan ;
- appels, interruptions, casque et Bluetooth ;
- navigation entre Home, Bibliothèque et Profil ;
- mini-player et Now Playing ;
- Gemma absente, modèle présent, empreinte invalide et mémoire insuffisante ;
- persistance après fermeture et redémarrage.

Les builds, tests et vérifications doivent être liés au SHA exact du commit testé. Les tests physiques doivent indiquer modèle, version Android, date, scénario, résultat et preuves.

## 9. Limites et éléments non vérifiés

- Aucun clone local du dépôt n'a été utilisé pendant cette passe.
- Aucun Flutter Analyze, test automatisé ou build n'a été exécuté.
- Aucun APK n'a été installé ou testé.
- Le Samsung Galaxy S9+ n'a pas été inspecté en direct ; Android 10 est la référence de test du projet à confirmer sur l'appareil.
- La cause exacte de l'échec du QA pipeline main n'a pas été récupérée.
- La résolution Gradle MediaPipe doit être confirmée par un build, même si aucune dépendance explicite n'est visible dans les fichiers examinés.
- Le câblage Gemma doit être confirmé par un test d'intégration Android après inspection de tous les points d'entrée.
- La cartographie complète des appels aux mini-players et des écritures/lectures de stockage reste à terminer.
- Les performances du visualiseur et du scan ne sont pas mesurées.

## 10. Gouvernance et autorisations

Pendant l'audit :
- aucune modification de `main` ;
- aucune fusion de PR ;
- aucune migration ou suppression de données ;
- aucune modification Firebase ;
- aucun changement de secrets ou de signature ;
- aucun APK distribué ;
- aucune release publiée.

**Prochaine autorisation requise :** après validation de ce rapport, autoriser séparément l'implémentation du Lot 0 ou demander des investigations supplémentaires. Les migrations de données, modifications de sécurité Firebase, publications et fusions nécessiteront toujours une approbation explicite dédiée.


---

## 11. Suivi d'implémentation — Lot 0 (branche de travail)

**Branche :** `fix/lot0-gemma-android-stability`  
**Base :** `audit/ui-ux-s9plus-2026-12-17`, elle-même issue de `main` au SHA `844487ef8e9de981b1d03a7ab37f37fb329ec25a`.

### Modifications réalisées

| Fichier | Modification | État |
|---|---|---|
| `android/app/build.gradle.kts` | Ajout de `com.google.mediapipe:tasks-genai:0.10.35`, version explicitement épinglée | Code modifié, build non exécuté |
| `MainActivity.kt` | Enregistrement des MethodChannel/EventChannel Gemma dans `configureFlutterEngine`, nettoyage du gestionnaire dans `cleanUpFlutterEngine` | Code modifié, test Android non exécuté |
| `GemmaModelManager.kt` | Refus des téléchargements si URL HTTPS invalide ou SHA-256 attendu absent/invalide ; vérification du fichier temporaire avant installation ; échec fermé si empreinte incorrecte | Code modifié, tests non exécutés |
| `GemmaChannel.kt` | Vérification SHA-256 obligatoire avant chargement ; gestion d'erreur lors de la reprise de téléchargement | Code modifié, test Android non exécuté |
| `lib/core/services/gemma_model_manager.dart` | Documentation alignée sur le comportement fail-closed | Code modifié, analyse Dart non exécutée |

### Décisions de sécurité

1. **Aucune empreinte SHA-256 n'a été inventée.** Les valeurs E2B/E4B du dépôt sont toujours vides. Le code refuse désormais de télécharger ou charger un modèle tant qu'une empreinte valide de 64 caractères hexadécimaux n'est pas configurée.
2. Conséquence fonctionnelle : l'IA locale Gemma peut rester indisponible jusqu'à l'identification des fichiers modèles exacts et à la validation de leurs empreintes. La lecture musicale locale reste indépendante de Gemma.
3. La dépendance MediaPipe est épinglée à `0.10.35`, disponible sur Google Maven. La compatibilité avec l'API Kotlin réellement utilisée par MUDOO doit être confirmée par compilation et tests d'inférence. La version n'est pas déclarée compatible sur la seule base de sa disponibilité.
4. La signature Release utilise encore la configuration Debug. Elle n'a pas été modifiée car le pipeline QA et le workflow de release ne montrent pas de configuration de keystore Release alimentée par secrets. Il faut d'abord définir la stratégie de signature et les secrets CI autorisés.
5. Les contrôles Lint restent assouplis (`abortOnError=false`, `checkReleaseBuilds=false`) en attendant un état de référence et une analyse des erreurs qui seraient révélées par leur réactivation.

### Validation à ce stade

- Inspection des fichiers modifiés après écriture : effectuée.
- Vérification du diff GitHub : à effectuer après création de la PR Draft.
- `flutter pub get`, `flutter analyze`, `flutter test`, Gradle Debug/Release : non exécutés depuis cet environnement.
- Test physique Galaxy S9+ Android 10 : non exécuté.
- Aucun APK distribué, aucune release et aucune fusion.

### Bloqueurs à lever avant clôture du Lot 0

- Identifier les artefacts Gemma exacts E2B/E4B (source, format, version, licence, taille) et obtenir des SHA-256 de confiance. Si les fichiers sont déjà disponibles localement, leurs empreintes devront être calculées puis rattachées à une provenance vérifiable.
- Exécuter une compilation Android et vérifier que MediaPipe 0.10.35 expose les signatures utilisées dans `GemmaInferenceService.kt`.
- Valider le cycle de vie FlutterEngine et les canaux Gemma sur appareil.
- Définir et configurer une signature Release sécurisée sans réutiliser la clé Debug.
- Corriger le workflow QA pour que l'artefact Release de CI soit signé uniquement avec une clé de test dédiée ou reste non distribuable ; la distribution Firebase ne doit accepter qu'un artefact explicitement signé selon la politique de release.
- Réactiver Lint de façon contrôlée, corriger les erreurs réelles et documenter les suppressions nécessaires.



### État CI après ouverture de la PR Draft #161

PR : https://github.com/wenslyferdinand-Mudoo/Mudoo/pull/161

- La PR #161 est ouverte en Draft, base `main`. La tête évolue au fil des commits de correction ; vérifier le SHA courant dans GitHub avant validation.
- Le Repository Structure Guard a terminé avec succès : https://github.com/wenslyferdinand-Mudoo/Mudoo/actions/runs/50172077325
- Le workflow QA Pipeline possède une exécution signalée en échec mais l'API GitHub retourne zéro job pour ce run. Il ne s'agit donc pas d'un échec Flutter/Gradle diagnostiqué ; aucune commande de validation n'a été exécutée dans ce run : https://github.com/wenslyferdinand-Mudoo/Mudoo/actions/runs/50172053087
- PR Intelligence apparaît également avec des exécutions push sans job exploitable.
- La PR est indiquée mergeable par GitHub au dernier contrôle, mais elle reste Draft et ne doit pas être fusionnée.

La validation applicative reste **NON VÉRIFIÉE** jusqu'à ce qu'un environnement Flutter/Android exécute effectivement les commandes de test et de build sur le SHA courant.


Note de licence : Google publie Gemma 4 sous Apache 2.0 ; les générations Gemma antérieures relèvent de conditions différentes. Références officielles : https://blog.google/innovation-and-ai/technology/developers-tools/gemma-4/ et https://developers.googleblog.com/bring-state-of-the-art-agentic-skills-to-the-edge-with-gemma-4/.
