# Mudoo — Audit de la persistance SQLite de la bibliothèque

**Date de l'audit :** 8 décembre 2026  
**Branche de référence :** `main`  
**Commit audité :** `844487ef8e9de981b1d03a7ab37f37fb329ec25a`  
**Portée :** chemin scan → modèle de piste → persistance → repository de playlists.  
**Nature :** audit documentaire, aucun changement de schéma ni de données.

## 1. Résumé exécutif

La persistance des pistes n'est pas simplement absente : le dépôt contient plusieurs implémentations SQLite qui ne partagent ni le même fichier, ni le même schéma, ni le même contrat de sérialisation.

Le chemin actuellement utilisé par la bibliothèque UI est :

`LibraryRepositoryImpl` → `MediaLibraryService` → `MusicScannerService.scanAllAudio()`

Dans `MediaLibraryService.getAllSongs(forceRefresh: true)`, le résultat du scanner est conservé dans `_cachedTracks` en mémoire. Aucun appel de persistance SQLite n'est effectué dans ce flux.

Le repository de playlists actuellement branché à `PlaylistNotifier` utilise un autre chemin :

`PlaylistNotifier` → `PlaylistService` → `PlaylistRepository` → `MudooDatabase`

Il lit les pistes de playlist par jointure entre `tracks` et `playlist_tracks`. Les pistes renvoyées par le scanner ne sont donc pas automatiquement disponibles pour ce repository.

## 2. Deux services SQLite et deux fichiers distincts

### 2.1 Service historique : `DatabaseService`

Fichier : `lib/services/database_service.dart`

- Déclaré avec l'annotation `@Deprecated`, qui recommande `MudooDatabase`.
- Ouvre le fichier `mudoo.db`.
- Déclare son propre schéma version 1, comprenant notamment `tracks`, `playlists`, `playlist_tracks`, `listening_stats` et `user_preferences`.
- Possède une méthode `insertOrUpdateTrack(AudioTrack)`.
- Cette méthode n'est pas appelée depuis le chemin inspecté du scanner / bibliothèque.

### 2.2 Service central : `MudooDatabase`

Fichier : `lib/core/database/database_service.dart`

- Ouvre `mudoo_library.db`.
- Utilise `MEDIA_LIBRARY_DB_VERSION = 2`, défini dans `lib/core/database/database_schema.dart`.
- Déclare les tables `tracks`, `playlists`, `playlist_tracks`, `listening_history`, etc.
- Le schéma `tracks` impose notamment `id`, `path`, `title`, `file_hash`, `date_added` et `date_modified`; `path` est unique.

Ces fichiers ne sont pas interchangeables. Une écriture dans `mudoo.db` ne rend pas les pistes disponibles dans les requêtes de `mudoo_library.db`.

## 3. Incompatibilité du TrackDao avec le schéma central

Fichier : `lib/data/local/db/dao/track_dao.dart`

Le DAO utilise bien `MudooDatabase`, donc `mudoo_library.db`, mais son mapping `_toRow(AudioTrack)` écrit notamment :

- `id`, `path`, `title`, `artist`, `album`
- `duration_ms`, `genre`, `album_art_path`, `last_modified`

Or, dans le schéma central version 2 :

- `file_hash` est `NOT NULL` sans valeur par défaut ;
- `date_added` est `NOT NULL` sans valeur par défaut ;
- `date_modified` est `NOT NULL` sans valeur par défaut ;
- `last_modified` n'est pas une colonne de la table `tracks`.

Le mapping du DAO ne respecte donc pas le contrat SQL de la table centrale. En outre, ses méthodes d'écriture interceptent les exceptions et les consignent sans les propager. Un appel peut ainsi échouer sans que le composant appelant puisse distinguer l'échec de la réussite.

**Conséquence :** brancher simplement `TrackDao.insertAll()` après le scan ne constitue pas un correctif sûr. Il faut d'abord définir un mapping complet et validé, une politique d'identifiant/hash stable, et une remontée explicite des erreurs.

## 4. Modèle de piste et sérialisation

Fichier : `lib/models/audio_track.dart`

- `AudioTrack.toMap()` produit des clés camelCase (ex. `durationMs`, `albumArtPath`).
- Le schéma SQL utilise des clés snake_case (ex. `duration_ms`, `cover_art_path`).
- `AudioTrack.fromMap()` consomme principalement les clés camelCase, alors que `PlaylistRepository.getTracks()` lui transmet directement les lignes SQLite snake_case.

Ce décalage constitue un second risque de mapping : les objets reconstruits depuis les résultats SQL peuvent perdre des champs ou retomber sur des valeurs par défaut. Il faut un mapper SQL dédié, distinct de la sérialisation JSON publique du modèle, ou une conversion explicite testée.

## 5. Playlist et intégrité référentielle

Fichiers :
- `lib/features/playlist/repositories/playlist_repository.dart`
- `lib/features/playlist/services/playlist_service.dart`
- `lib/providers/playlist_provider.dart`
- `lib/models/playlist_model.dart`

Constats :

1. `PlaylistNotifier` utilise `PlaylistService`, qui utilise `PlaylistRepository`.
2. `PlaylistRepository.getTracks()` joint `tracks` à `playlist_tracks`.
3. `PlaylistService.addTrack()` transmet un identifiant de piste au repository sans garantir dans ce service que la piste existe déjà dans `tracks`.
4. Le schéma central impose une clé étrangère `playlist_tracks.track_id → tracks.id`.
5. Le type `PlaylistType` et le CHECK SQL ne prévoient pas actuellement de type `whatsapp_audio`.

Une playlist WhatsApp ne peut donc être fiable qu'après établissement d'un chemin d'upsert des pistes, puis d'une opération transactionnelle et idempotente de création/liaison de playlist.

## 6. Décisions techniques recommandées

### Étape 1 — Définir une source d'autorité

Conserver `MudooDatabase` / `mudoo_library.db` comme cible du nouveau flux, sous réserve d'une vérification exhaustive des consommateurs et des données historiques. Ne pas effectuer de fusion automatique avec `mudoo.db`.

### Étape 2 — Définir un contrat de persistance explicite

Créer un mapper SQL dédié pour `AudioTrack` qui renseigne toutes les colonnes obligatoires et uniquement les colonnes présentes. Définir comment sont calculés `file_hash`, `date_added`, `date_modified`, `file_size`, `format` et les autres métadonnées facultatives. Préserver les champs édités par l'utilisateur et les statistiques existantes lors d'un re-scan.

### Étape 3 — Ajouter un upsert transactionnel

Introduire une API de repository qui :
- insère ou met à jour un lot de pistes dans une transaction ;
- utilise un identifiant stable et une politique de conflit documentée ;
- ne remplace pas aveuglément les données utilisateur ;
- retourne un résultat structuré (insérées, mises à jour, ignorées, erreurs) ;
- propage ou expose les erreurs, au lieu de les masquer ;
- ne supprime pas les pistes absentes d'un scan partiel ou interrompu.

### Étape 4 — Relier le scanner à la persistance

Après extraction réussie, persister les pistes par lots avant d'annoncer la bibliothèque comme durablement indexée. Le cache mémoire devient un cache de lecture, non la seule source des résultats du scan.

### Étape 5 — Traiter séparément les migrations

Toute évolution du type de playlist ou des colonnes doit faire l'objet d'une migration SQLite additive, versionnée et testée sur base de test/copie. Ne pas exécuter de migration sur les données de l'utilisateur pendant cette phase.

## 7. Tests d'acceptation requis avant activation

- Mapper SQL : toutes les colonnes requises, nullabilité, champs facultatifs, valeurs temporelles.
- Aller-retour : `AudioTrack` → ligne SQLite → `AudioTrack`, sans perte de champs supportés.
- Upsert répété : aucune duplication et préservation des champs édités/statistiques.
- Échec transactionnel : rollback du lot et erreur visible.
- Scan interrompu : aucune suppression des pistes préexistantes.
- Redémarrage : pistes disponibles depuis SQLite sans rescanner.
- Playlist : création et liaison seulement après persistance des pistes, respect des clés étrangères et idempotence.
- Compatibilité : base v1/v2, données existantes, migration additive éventuelle.
- Tests Android : permissions, chemins de stockage, gros volume et reprise après arrêt.

## 8. Hors périmètre et garde-fous

- Aucun fichier de base utilisateur n'a été lu, modifié ou migré.
- Aucune migration n'a été exécutée.
- Aucune table ou colonne n'a été modifiée.
- Aucune suppression de pistes, playlists ou historiques.
- Aucune modification de `main`.
- Aucune fusion, release APK ou publication.
- Cet audit statique ne remplace pas l'exécution des tests Flutter et des tests sur appareil.

## 9. Fichiers examinés

- `lib/services/media_library_service.dart`
- `lib/services/music_scanner_service.dart`
- `lib/services/database_service.dart` (service historique déprécié)
- `lib/core/database/database_service.dart` (`MudooDatabase`)
- `lib/core/database/database_schema.dart`
- `lib/data/local/db/dao/track_dao.dart`
- `lib/features/playlist/repositories/playlist_repository.dart`
- `lib/features/playlist/services/playlist_service.dart`
- `lib/providers/playlist_provider.dart`
- `lib/models/audio_track.dart`
- `lib/models/playlist_model.dart`
- `lib/data/repositories/library_repository_impl.dart`

