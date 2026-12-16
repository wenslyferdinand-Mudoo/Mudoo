# Analyse duplications Milestone 1 — Database Consolidation

> Lecture seule. Aucun fichier modifié. Analyse basée sur les imports/instanciations réels (grep exhaustif), pas des suppositions.

---

## Artwork

### Implémentations trouvées
| Fichier | Backend | Responsabilité réelle |
|---|---|---|
| `lib/data/repositories/artwork_repository.dart` | `SQLiteHelper` (table `artwork_covers`) | **Résolveur/cache réactif de cover à afficher** : priorité cover perso persistée SQLite → cache mémoire `UserEditableMetadata` → artwork embarqué/fetché → placeholder. `ValueNotifier` par piste (rebuild ciblé), `warmUp()` batch, `invalidate()`. |
| `lib/features/metadata/repositories/artwork_repository.dart` | `MudooDatabase` | **Stockage disque des fichiers artwork** : `saveArtwork()` avec déduplication par hash MD5, gestion du dossier `mudoo_art/`. Ne gère PAS l'affichage/cache réactif. |

### Imports actifs (grep exhaustif)
- `data/repositories/artwork_repository.dart` → importé par **4 fichiers** : `ui/widgets/common/track_artwork_widget.dart` (widget UI affiché partout dans l'app), `features/enrichment/enrichment_applier_service.dart`, `core/services/cover_prefetch_service.dart`, `features/metadata/services/cover_art_fetch_service.dart`.
- `features/metadata/repositories/artwork_repository.dart` → importé par **1 fichier** : `core/services/media_cache_manager.dart` (nettoyage de cache disque uniquement).

### Différences
Ce ne sont **pas 2 implémentations concurrentes du même concept** (contrairement à l'hypothèse initiale) : elles couvrent 2 responsabilités distinctes et complémentaires — l'une résout *quelle cover afficher* (réactif, UI-critique), l'autre gère *le fichier physique sur disque* (déduplication, cleanup).

### Implémentation recommandée
**Garder les deux rôles, mais unifier le backend SQLite** :
- `data/repositories/artwork_repository.dart` (résolveur UI) → **version active dominante**, migrer sa table `artwork_covers` de `SQLiteHelper` vers `MudooDatabase`.
- `features/metadata/repositories/artwork_repository.dart` (stockage disque) → migrer de `MudooDatabase` (déjà bon) — aucun changement de backend nécessaire, seulement vérifier qu'il ne duplique pas de logique.
- **Renommer** l'un des deux pour lever l'ambiguïté (même nom de classe `ArtworkRepository` dans 2 fichiers différents — risque de confusion d'import élevé) : proposition → `ArtworkFileStore` pour la version stockage disque.

### Raisons
Le widget UI critique (`track_artwork_widget.dart`) dépend exclusivement de la version SQLiteHelper — la migrer en premier, avec le moins de risque de régression visuelle, en gardant l'API identique (`ValueNotifier`, `warmUp`, `invalidate`).

---

## Lyrics

### Implémentations trouvées
| Fichier | Backend | Statut |
|---|---|---|
| `lib/features/lyrics/lyrics_repository.dart` | `SQLiteHelper` (tables `lyrics`, `lyric_lines`) | **ACTIF** |
| `lib/core/services/lyrics_service.dart` | `MudooDatabase` (table `lyrics` + FTS5) | **ORPHELIN — 0 consommateur trouvé** |

### Imports actifs (grep exhaustif)
- `features/lyrics/lyrics_repository.dart` → importé par `providers/audio_provider.dart` (provider Riverpod actif, alimente l'UI paroles).
- `core/services/lyrics_service.dart` (classe `LyricsService`) → **aucune instanciation `LyricsService()` trouvée nulle part dans `lib/`** en dehors de sa propre définition.

### Différences
`lyrics_service.dart` (MudooDatabase) est objectivement plus riche (FTS5 recherche plein texte, cache mémoire TTL 7 jours) mais n'est **branché à rien**. `lyrics_repository.dart` (SQLiteHelper) est plus simple mais c'est la seule version réellement utilisée par l'UI.

### Implémentation recommandée
**Migrer `features/lyrics/lyrics_repository.dart` vers `MudooDatabase`**, en réutilisant si possible les méthodes de recherche FTS5 déjà écrites dans `core/services/lyrics_service.dart` (ne pas les jeter — les fusionner dans la version active). Une fois la fusion faite, **archiver/supprimer `core/services/lyrics_service.dart`** (code mort, aucune perte fonctionnelle puisque 0 consommateur).

### Raisons
Faible risque : un seul consommateur (`audio_provider.dart`) à valider après migration. Le FTS5 déjà écrit dans la version orpheline peut être récupéré sans réécriture complète.

---

## Playlists

### Implémentations trouvées
| Fichier | Backend | Statut |
|---|---|---|
| `lib/features/playlist/repositories/playlist_repository.dart` | `MudooDatabase` | **ACTIF (chaîne principale)** |
| `lib/features/playlist/services/playlist_service.dart` | wrap `PlaylistRepository` + `SmartPlaylistEngine` (SQLiteHelper) | **ACTIF** — utilisé par `providers/playlist_provider.dart` |
| `lib/core/services/playlist_service.dart` | `MudooDatabase` + clés SharedPreferences (`mudoo_playlists`, mixte) | **ACTIF secondaire** — utilisé par `providers/search_provider.dart` |
| `lib/data/repositories/playlist_repository_impl.dart` + `domain/repositories_interfaces/i_playlist_repository.dart` + `domain/usecases/playlist/*` (4 use-cases) | wrap `core/services/playlist_service.dart` | **MORT — 0 instanciation de `PlaylistRepositoryImpl()` ni des use-cases trouvée dans tout `lib/`** |

### Imports actifs (grep exhaustif)
- `playlists_screen.dart` et `playlist_detail_screen.dart` (écrans UI réels) → `providers/playlist_provider.dart` → `features/playlist/services/playlist_service.dart` → `PlaylistRepository` (MudooDatabase) + `SmartPlaylistEngine` (SQLiteHelper, pour les playlists intelligentes).
- `providers/search_provider.dart` → `core/services/playlist_service.dart` directement (résultats de recherche incluant playlists).
- `domain/usecases/playlist/*` (Clean Architecture use-cases) → **jamais instanciés, jamais injectés dans un provider** → couche entière orpheline.

### Différences
Chaîne UI réelle = `features/playlist/*` (déjà majoritairement `MudooDatabase`, propre). `core/services/playlist_service.dart` sert uniquement la recherche globale et mélange SharedPreferences + SQLite (dette technique). La couche `domain/usecases` + `PlaylistRepositoryImpl` est une architecture Clean Architecture jamais terminée/branchée.

### Implémentation recommandée
1. **Garder `features/playlist/repositories/playlist_repository.dart` (MudooDatabase) comme SSOT.**
2. Migrer la dépendance résiduelle de `SmartPlaylistEngine` (dans `features/playlist/services/playlist_service.dart`) de `SQLiteHelper` vers `MudooDatabase`.
3. Réécrire `core/services/playlist_service.dart` pour qu'il délègue à `PlaylistRepository` au lieu d'avoir sa propre logique SharedPreferences+SQLite — ou le supprimer et faire pointer `search_provider.dart` directement sur `PlaylistRepository`.
4. **Supprimer la couche morte** : `data/repositories/playlist_repository_impl.dart`, `domain/repositories_interfaces/i_playlist_repository.dart`, `domain/usecases/playlist/*` (4 fichiers) — 0 régression possible puisque jamais exécutée. À confirmer avec l'utilisateur avant suppression effective (règle anti-suppression).

### Raisons
Éviter de perpétuer une couche Clean Architecture qui n'a jamais été branchée ; concentrer l'effort sur la chaîne réellement active (`features/playlist/*`) qui est déjà majoritairement sur la cible.

---

## Conclusion

### Architecture cible proposée
- **`MudooDatabase`** = unique backend SQLite pour tracks, albums, artistes, genres, playlists, playlist_tracks, listening_history/analytics, lyrics (+ FTS5), metadata_cache, audio_fingerprints, scan_jobs, settings, **et** artwork_covers (à ajouter au schéma).
- Toute logique SharedPreferences actuellement mêlée à des "DatabaseService" (profil utilisateur, préférences `db_pref_*`, favoris) doit devenir des tables SQLite dédiées dans `MudooDatabase` (`user_profile`, `app_preferences`, ou réutiliser `settings` existante) — pas de migration vers SharedPreferences pur.
- `SQLiteHelper` et `core_engine/storage` : à vider progressivement puis supprimer une fois tous ses 10 consommateurs migrés.

### Ordre de migration recommandé (risque croissant)
1. **Lyrics** — 1 seul consommateur actif (`audio_provider.dart`), version orpheline déjà écrite avec FTS5 à récupérer. *Risque : faible.*
2. **Playlists — nettoyage couche morte** — supprimer `domain/usecases/playlist/*` + `PlaylistRepositoryImpl` + `IPlaylistRepository` (0 exécution, 0 risque) puis migrer `SmartPlaylistEngine` et `core/services/playlist_service.dart` vers `PlaylistRepository`/`MudooDatabase`. *Risque : faible à moyen.*
3. **Artwork** — renommer pour lever l'ambiguïté, puis migrer `data/repositories/artwork_repository.dart` (résolveur UI, 4 consommateurs dont un widget critique) vers `MudooDatabase`. *Risque : moyen (chemin UI critique, à tester visuellement).*
4. Poursuivre avec les 10 autres consommateurs de `SQLiteHelper` (2.3.2) puis les 10 consommateurs de `DatabaseService` legacy (2.3.3), comme prévu dans `MUDOO_MASTER_PLAN.md`.

**En attente de validation avant toute modification.**
