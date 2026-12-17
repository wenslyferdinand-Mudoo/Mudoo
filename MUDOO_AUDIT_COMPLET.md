# MUDOO — AUDIT TECHNIQUE COMPLET

**Date de l’audit :** 10 novembre 2026  
**Dépôt :** https://github.com/wenslyferdinand-Mudoo/Mudoo  
**Branche examinée :** main  
**Commit de référence :** ba3fea1867c79481b88660445076c56ab28285bf (30 octobre 2026)  
**Nature :** audit statique du dépôt, de l’architecture, des workflows CI et de l’historique GitHub/Jules.

> **Limites de vérification.** Le code a été inspecté depuis GitHub. Aucun build Flutter, test sur appareil, test de migration de base de données, benchmark ou test d’intrusion n’a été exécuté pendant cet audit. Les résultats CI mentionnés sont ceux des notifications GitHub consultées. Les fonctionnalités décrites comme présentes ne sont donc pas déclarées opérationnelles en production sans validation d’exécution.

---

## 1. Verdict exécutif

**Maturité technique estimée : 51/100 — produit avancé, mais architecture et parcours critiques encore insuffisamment stabilisés.**

Mudoo possède déjà une base fonctionnelle conséquente : lecture audio locale, lecture en arrière-plan, bibliothèque SQLite, recherche FTS, paroles, pochettes, partage local, services de métadonnées, reconnaissance musicale expérimentale et couche IA locale annoncée.

Le problème principal n’est pas l’absence de fonctionnalités. C’est la coexistence de plusieurs implémentations concurrentes pour des responsabilités fondamentales : audio, stockage SQLite, enrichissement des métadonnées et reconnaissance musicale. Certaines couches sont déclarées obsolètes, mais restent initialisées ou utilisées par des services actifs.

Les risques les plus importants observés :

1. Plusieurs bases SQLite et Hive coexistent, avec des schémas et des chemins différents.
2. Le gestionnaire d’initialisation démarre encore le service SQLite historique, alors qu’une base canonique MudooDatabase existe.
3. Le mécanisme de récupération de l’ancienne base peut supprimer le fichier de base de données après une erreur d’ouverture.
4. La reconnaissance musicale repose sur plusieurs pipelines expérimentaux incompatibles entre eux ; le pipeline AcoustID utilise encore une requête GET avec clé et empreinte dans l’URL sur la branche main.
5. Le téléchargement de pochettes dans le service metadata ne fixe ni délai réseau, ni taille maximale, ni validation HTTPS dans le code actuellement présent sur main.
6. Plusieurs PR de sécurité et d’optimisation sont encore ouvertes et ne doivent pas être considérées comme intégrées.

**Conclusion :** ne pas lancer une refonte destructive. Il faut d’abord établir une source de vérité pour les données et l’audio, sécuriser les flux réseau, puis rendre les tests bloquants.

---

## 2. Présentation du projet et architecture observée

### 2.1 Stack et objectifs

- Flutter 3.41+ / Dart 3.11+.
- Lecture audio : just_audio et audio_service.
- État : Riverpod et Provider sont tous deux présents dans les dépendances.
- Stockage : sqflite, plusieurs implémentations SQLite et Hive.
- Métadonnées : extraction ID3, MusicBrainz, iTunes et connecteurs de reconnaissance.
- IA locale : intégration Gemma/MediaPipe documentée dans le README.
- Services complémentaires : paroles, playlists intelligentes, historique, partage local, transfert de session, classification et détection de doublons.
- Cibles documentées : Android en priorité, avec dépendances et configurations multiplateformes.

### 2.2 Chemin d’exécution principal

Le point d’entrée standard est **lib/main.dart**. Il initialise **InitializationManager**, démarre **MudooOrchestrator** et **StateEngine**, puis lance l’application sous **ProviderScope**. Le service audio utilisé par ce point d’entrée est **UnifiedAudioService**.

Un second point d’entrée, **lib/futurist_main.dart**, existe et utilise **AudioPlayerService** via **lib/services/audio_service.dart**, qui exporte **audio_service_final.dart**. Ce second chemin ne repose donc pas sur la même implémentation audio que le démarrage standard.

### 2.3 Persistance réellement présente

L’inspection confirme au minimum les stockages suivants :

| Implémentation | Fichier / classe | Emplacement ou usage |
|---|---|---|
| Base principale récente | lib/core/database/database_service.dart — MudooDatabase | mudoo_library.db |
| Base historique | lib/services/database_service.dart — DatabaseService | mudoo.db dans le dossier documents |
| Helper SQLite historique | lib/core_engine/storage/sqlite_helper.dart — SQLiteHelper | mudoo.db via getDatabasesPath() |
| Stockage clé-valeur | lib/services/hive_database_service.dart | boxes Hive |
| Préférences | SharedPreferences | préférences et historique selon les services |

Ces composants ne sont pas de simples fichiers archivés : **InitializationManager** initialise Hive et l’ancien DatabaseService. Le service **CoverArtFetchService** de l’enrichissement importe encore l’ancien DatabaseService. **MetadataEnrichmentService** et **FingerprintRepository** utilisent SQLiteHelper. **ArtworkRepository** utilise MudooDatabase.

La source de vérité de la bibliothèque n’est donc pas uniformément appliquée.

---

## 3. Inventaire fonctionnel et statut

Les statuts ci-dessous indiquent le niveau d’implémentation visible dans le dépôt, pas une certification de fonctionnement sur appareil.

| Domaine | État constaté | Commentaire |
|---|---|---|
| Lecture de fichiers locaux | Implémentée | UnifiedAudioService et just_audio sont présents. Test de lecture réelle non exécuté. |
| Lecture en arrière-plan / MediaSession | Implémentée | audio_service et BaseAudioHandler sont utilisés dans le service principal. |
| Scan et indexation de bibliothèque | Présents | Services et providers dédiés présents ; performances sur grandes bibliothèques non mesurées ici. |
| Recherche locale / FTS5 | Présente | Correctifs de durcissement FTS déjà fusionnés dans l’historique. |
| Playlists et recommandations | Présentes, à consolider | Plusieurs générations de services de recommandation coexistent. |
| Paroles synchronisées | Présentes | Plusieurs couches et modèles existent ; optimisations binary search #118/#119 encore ouvertes. |
| Pochettes et artwork | Partiellement implémentés | Plusieurs services et repositories ; protection réseau incomplète sur main. |
| Édition de métadonnées | Partiellement implémentée | Extraction MP3 visible ; la couverture des autres formats et la priorité aux modifications utilisateur doivent être testées. |
| Reconnaissance musicale | Prototype / intégration incomplète | Empreintes, moteur spectral, AcoustID et MusicBrainz ne forment pas encore un pipeline unique démontré. |
| IA locale Gemma | Présente dans la documentation et l’architecture | Chargement du modèle, compatibilité appareil, latence et mode hors ligne non vérifiés pendant cet audit. |
| Partage local chiffré | Présent | Plusieurs PR historiques AES-GCM existent ; vérifier la version fusionnée et la gestion des clés sur appareil. |
| Suppression des données / confidentialité | À valider | Des PR Guardian récentes sont encore ouvertes ; ne pas supposer que chaque commande de l’interface purge toutes les sources. |
| Localisation | Présente | Le README annonce ht, fr, en et es. Validation de toutes les chaînes non exécutée. |

---

## 4. Constats techniques détaillés

### MUD-01 — Fragmentation des bases de données
**Priorité : P0 — intégrité des données**

Les classes MudooDatabase, DatabaseService et SQLiteHelper ouvrent des bases et schémas différents. Hive est également initialisé. Des services actifs utilisent encore les composants historiques, alors que d’autres utilisent la base récente.

**Impact :** données réparties, migrations divergentes, doublons de lecture/écriture, résultats incohérents entre écran et service, risque de perdre une fonctionnalité lors d’une migration.

**Correction :**
- Désigner MudooDatabase comme seule source de vérité pour les données métier.
- Cartographier chaque table, chaque service et chaque appelant avant toute migration.
- Écrire une migration non destructive depuis les deux anciens emplacements SQLite et Hive.
- Ajouter sauvegarde, journal de migration, contrôle de comptage et procédure de rollback.
- Migrer les consommateurs un par un ; ne supprimer aucun fichier avant preuve d’absence d’utilisation.

**Validation :** une bibliothèque créée avant migration conserve exactement ses pistes, playlists, favoris, historiques, paroles, pochettes et empreintes après migration ; aucun service actif n’ouvre une autre base.

### MUD-02 — Récupération SQLite susceptible d’effacer les données
**Priorité : P0 — risque de perte de données**

Dans **lib/services/database_service.dart**, initialize() tente une récupération en cas d’échec d’ouverture. Le chemin de récupération appelle _resetDatabase(), qui ferme la base puis supprime le fichier mudoo.db avant de le recréer.

Ce service est obsolète selon son annotation, mais **InitializationManager** l’initialise encore.

**Impact :** une erreur d’ouverture, une migration défectueuse ou une corruption partielle peut entraîner la suppression de données utilisateur sans export préalable.

**Correction :**
- Remplacer la suppression automatique par une procédure de sauvegarde et diagnostic.
- Copier le fichier original vers un emplacement de quarantaine avant toute réparation.
- Ne jamais effacer automatiquement une base utilisateur en production.
- Distinguer corruption confirmée, erreur de permission, verrouillage, incompatibilité de schéma et manque d’espace.

**Validation :** tests simulant une base verrouillée, corrompue et une migration interrompue ; dans chaque cas, le fichier original reste récupérable.

### MUD-03 — Reconnaissance musicale : plusieurs algorithmes concurrents
**Priorité : P1 — fonctionnalité cœur**

Trois approches différentes sont présentes :

- **lib/features/fingerprint/audio_fingerprint.dart** : empreinte par landmarks spectraux et DFT simplifiée.
- **lib/features/fingerprint/services/fingerprint_service.dart** : lit le fichier complet avec readAsBytes(), convertit les octets en échantillons puis crée une empreinte.
- **lib/features/enrichment/music_recognition_service.dart** : calcule un SHA-256 sur un échantillon initial de 512 KB, puis utilise ACRCloud ou une recherche textuelle MusicBrainz.
- **lib/services/music_recognition_api.dart** : connecteur AcoustID qui attend un format de fingerprint compatible Chromaprint.

Le code du moteur spectral indique explicitement qu’il s’agit d’une DFT simplifiée et non d’un FFT complet. Le service SHA-256 sur le début du fichier n’est pas une empreinte acoustique robuste : une même chanson réencodée ou modifiée peut produire un hash différent. Le hash FNV-1a 32 bits utilisé dans computeFileHash est également un identifiant rapide, pas un hash cryptographique robuste.

L’adaptateur AcoustID documente lui-même que les signatures doivent être des fingerprints Chromaprint. Le dépôt ne démontre pas que le pipeline local produit ce format.

**Impact :** faux négatifs, collisions possibles sur l’identifiant rapide, incompatibilité de format avec AcoustID et consommation mémoire excessive pour les fichiers audio volumineux.

**Correction :**
- Choisir un seul format de fingerprint et un seul pipeline de référence.
- Implémenter Chromaprint ou documenter et valider un algorithme alternatif avec un corpus de référence.
- Traiter les fichiers en flux ou par segments, sans charger systématiquement tout le fichier en RAM.
- Séparer l’identifiant de fichier de l’empreinte acoustique.
- Définir un seuil de confiance, une confirmation utilisateur et un mécanisme de correction manuelle.
- Vérifier explicitement la connexion entre la file de reconnaissance, le connecteur AcoustID et l’application des métadonnées.

**Validation :** tests sur mêmes morceaux en MP3/AAC/FLAC, différents bitrates, silence, bruit, extraits courts et versions live ; mesurer précision, rappel, mémoire et latence.

### MUD-04 — Clé AcoustID envoyée dans l’URL sur main
**Priorité : P1 — sécurité**

Dans **lib/services/music_recognition_api.dart**, AcoustIdApi construit une URL contenant client, fingerprint, duration et autres paramètres, puis exécute un GET. La clé et l’empreinte peuvent ainsi apparaître dans les journaux d’accès, proxies et traces réseau.

La PR **#117** propose de passer à POST form-urlencoded et d’utiliser une configuration de build. Elle était encore ouverte lors de la vérification. Une PR **#107** annonce un correctif très similaire et était également ouverte.

**Correction :** fusionner une seule implémentation validée, utiliser POST, ne jamais placer la clé dans l’URL, éviter les logs de payload et documenter la gestion du secret. Une clé intégrée dans un binaire mobile reste extractible ; un proxy backend est préférable si la clé doit réellement rester confidentielle.

**Validation :** test HTTP vérifiant méthode POST, absence de secret dans l’URL, contenu du body, absence de log sensible et gestion des réponses d’erreur.

### MUD-05 — Téléchargement de pochettes sans garde-fous suffisants sur main
**Priorité : P1 — sécurité et stabilité**

**lib/features/metadata/services/cover_art_fetch_service.dart** télécharge une URL avec http.get(Uri.parse(url)) sans timeout explicite, sans limite de taille de réponse et sans validation du schéma HTTPS dans le code consulté.

La PR **#115** décrit précisément l’ajout de HTTPS, de délais réseau et d’une limite de 10 MB dans plusieurs services de téléchargement de pochettes. Elle était ouverte et non intégrée à main à la date de référence.

**Correction :**
- Exiger HTTPS et valider les redirections.
- Fixer timeout de connexion et de réception.
- Limiter les octets avant décodage et stockage.
- Vérifier Content-Type, dimensions et décodage réel de l’image.
- Empêcher les URL locales ou privées et les schémas non HTTP.
- Centraliser le téléchargement dans un seul service.

**Validation :** tests sur HTTP, FTP, URL invalide, redirection, image trop lourde, MIME falsifié, timeout et réponse vide.

### MUD-06 — Multiplication des services audio et des points d’entrée
**Priorité : P1**

Le dépôt contient UnifiedAudioService, AudioPlayerService, audio_service_final.dart, audio_service_new.dart et d’autres services audio historiques. audio_service_new.dart est indiqué comme archivé, mais le point d’entrée futuriste utilise encore l’export audio_service.dart vers audio_service_final.dart, alors que main.dart utilise UnifiedAudioService.

**Impact :** état de lecture non partagé si le mauvais point d’entrée est utilisé, logique dupliquée, maintenance et tests plus complexes.

**Correction :** définir un seul moteur audio, une seule interface de lecture et un seul point d’entrée de production. Garder les anciens fichiers tant que leur graphe d’imports n’a pas été vérifié.

**Validation :** tests d’intégration lecture/pause/reprise/seek/queue/notification/casque/Bluetooth/navigation et retour arrière-plan sur le seul service canonique.

### MUD-07 — Enrichissement des métadonnées non unifié
**Priorité : P1**

MetadataEnrichmentService utilise SQLiteHelper ; ArtworkRepository utilise MudooDatabase ; d’autres services utilisent DatabaseService. Les services de couverture existent sous plusieurs chemins, notamment features/metadata et features/enrichment.

**Correction :** unifier file d’enrichissement, repository, cache et application des résultats autour de MudooDatabase. Protéger explicitement les champs modifiés par l’utilisateur et tracer la provenance/confiance de chaque champ.

**Validation :** un champ modifié manuellement ne doit jamais être remplacé par une réponse réseau ; les reprises après coupure réseau ne doivent créer ni doublon ni perte.

### MUD-08 — Tests et CI
**Priorité : P1**

L’inventaire du dossier test révèle 13 fichiers de tests Dart. Le workflow **.github/workflows/qa_pipeline.yml** effectue l’analyse, le build APK et les tests Maestro conditionnels, mais ne lance pas explicitement flutter test.

**Correction :**
- Ajouter flutter test --coverage au pipeline de pull request.
- Rendre les contrôles de formatage bloquants.
- Ajouter tests de migration SQLite, reconnaissance, téléchargement de pochettes et suppression des données.
- Publier les rapports de couverture et imposer un seuil minimum pertinent.

**Validation :** une régression dans un test unitaire ou d’intégration doit faire échouer la PR avant merge.

### MUD-09 — Documentation d’architecture à actualiser
**Priorité : P2**

**ARCHITECTURE_AUDIT_REPORT.md** signale déjà duplication, fichiers orphelins et fuite de logique UI. Le code actuel confirme encore plusieurs duplications, mais les états des fichiers et les consommateurs doivent être recalculés. Ce document historique ne doit pas servir de preuve de l’état exact actuel.

**Correction :** générer un graphe d’imports, une carte des services actifs, une carte des bases de données et une matrice des points d’entrée. Distinguer fichiers archivés, obsolètes mais utilisés et réellement inutilisés.

---

## 5. Sécurité et confidentialité — synthèse

| Sujet | Constat | Niveau |
|---|---|---|
| Clé AcoustID | Paramètre client envoyé dans une URL GET sur main | Élevé |
| Téléchargement artwork | Pas de timeout/taille/HTTPS uniforme dans le service metadata consulté | Élevé |
| Base SQLite historique | Récupération pouvant supprimer mudoo.db | Critique |
| Stockage multiple | Plusieurs bases et Hive coexistent | Critique pour l’intégrité |
| Empreinte audio | Chargement complet du fichier dans FingerprintService | Élevé pour mémoire |
| Données audio externes | ACRCloud/AcoustID impliquent une transmission réseau ; consentement et transparence à vérifier | Élevé pour confidentialité |
| Partage local | Des implémentations AES-GCM existent ; vérifier clé, nonce, dérivation et cycle de vie dans le code fusionné | À vérifier |
| Logs | Des PR Guardian de sanitisation existent ; leur statut doit être vérifié avant de déclarer le système entièrement assaini | À vérifier |

---

## 6. Historique Jules, emails supprimés et état des PR

### 6.1 Emails Gmail

Recherche effectuée dans toutes les catégories Gmail, avec inclusion de la corbeille, sur le marqueur **google-labs-jules[bot]**.

- 72 conversations/messages ont été retournés par l’outil de recherche.
- Les 72 éléments retournés portaient le label Gmail TRASH.
- Le contenu récupéré est un accusé de prise en charge standard : « Jules, reporting for duty », annonce d’une future revue et promesse de commit après instruction.
- Ces messages ne constituent pas une preuve de réalisation, de validation ou de merge.
- L’estimateur Gmail affichait 201+ résultats, alors que l’API n’a exposé que 72 éléments et aucun jeton de page suivant. L’exhaustivité des 201 résultats estimés ne peut donc pas être certifiée à partir de cette interface.

Les sujets retrouvés renvoient à des PR d’architecture, d’optimisation, de sécurité et de confidentialité. L’état réel a été vérifié sur GitHub plutôt que déduit des emails.

### 6.2 PR Mudoo repérées

Les PR suivantes étaient ouvertes sur la base des données GitHub consultées :

- **#117** — transfert sécurisé de la clé AcoustID via POST.
- **#107** — correctif AcoustID similaire à #117.
- **#115** — sécurisation du téléchargement des pochettes.
- **#114** et **#112** — travaux similaires autour de la suppression des données utilisateur.
- **#119** et **#118** — optimisation similaire de la recherche de ligne de paroles.
- **#120** — optimisation SmartPlaylistEngine.
- **#116** — optimisation du constructeur AudioTrack.
- **#113** — optimisation du moteur de recommandations.

Ces PR ne sont pas intégrées à main simplement parce qu’un email Jules existe. Le commit main examiné reste le commit du 30 octobre 2026.

---

## 7. Feuille de route priorisée

### P0 — À traiter avant toute refonte ou release majeure

1. **Définir une base SQLite canonique.**  
   Livrable : cartographie des tables, migrations non destructives, plan de sauvegarde et matrice des services consommateurs.  
   Critère : aucun accès métier actif aux bases historiques après migration ; données identiques avant/après.

2. **Supprimer la récupération destructive de l’ancienne base.**  
   Livrable : mécanisme de quarantaine et restauration.  
   Critère : aucun échec d’ouverture ne supprime la seule copie des données utilisateur.

3. **Établir le statut exact des PR de sécurité avant de les remplacer.**  
   Livrable : tableau PR ouverte/fusionnée/fermée, commits intégrés, tests et éventuels doublons.  
   Critère : une seule PR retenue par correctif, aucune correction de sécurité perdue.

### P1 — Sécurité, fiabilité et fonctions cœur

4. Unifier le pipeline de reconnaissance musicale et le format de fingerprint.
5. Passer AcoustID en POST et retirer les secrets des URL.
6. Sécuriser tous les téléchargements de pochettes : HTTPS, timeout, taille, MIME et redirections.
7. Unifier l’enrichissement des métadonnées sur MudooDatabase.
8. Consolider UnifiedAudioService comme moteur unique.
9. Ajouter les tests unitaires Flutter au workflow de PR.

### P2 — Qualité et performance

10. Établir une seule stratégie d’état (Riverpod ou Provider) pour les fonctionnalités actives.
11. Réduire les services historiques après preuve d’absence d’import et tests de non-régression.
12. Mesurer les performances de scan, recherche, paroles et playlists sur des bibliothèques de 1 000, 5 000 et 20 000 pistes.
13. Ajouter des tests de compatibilité sur Android 9, 10, 12 et versions récentes.

### P3 — Évolutions futures

14. Reconnaissance musicale robuste sur corpus réel, avec score de confiance.
15. Enrichissement automatique multi-source avec arbitrage des métadonnées.
16. Recommandations locales explicables et respectueuses de la vie privée.
17. Observabilité locale et diagnostic exportable sans données personnelles.

---

## 8. Note de maturité — méthode

| Dimension | Note |
|---|---:|
| Architecture et intégrité des données | 7/20 |
| Complétude fonctionnelle | 13/20 |
| Sécurité et confidentialité | 8/20 |
| Tests et CI | 6/15 |
| Performance et ressources | 10/15 |
| Documentation et maintenabilité | 7/10 |
| **Total** | **51/100** |

Cette note mesure la maturité visible du dépôt, pas la qualité graphique ou la valeur produit. Les fonctions présentes sont nombreuses, mais la duplication des couches fondamentales et l’absence de validation d’exécution empêchent une note supérieure.

---

## 9. Conditions de sortie vers une version stable

Une release majeure devrait être bloquée tant que les critères suivants ne sont pas tous satisfaits :

- Une seule base de données canonique, avec migration testée et rollback.
- Aucun reset destructif automatique des données utilisateur.
- Un seul moteur audio de production.
- Reconnaissance musicale testée sur un corpus de référence et format compatible avec le fournisseur.
- Téléchargements réseau limités et validés.
- Secrets absents des URL, logs et ressources publiques du binaire.
- Tests unitaires et intégration exécutés et bloquants en CI.
- Suppression d’historique, cache et données vérifiée sur le stockage réel.
- Tests sur appareils Android réels, y compris appareils à mémoire limitée.

**Périmètre de changement de cet audit :** création du rapport uniquement. Aucun fichier de code, aucune configuration, aucune branche et aucune PR existante n’ont été modifiés par cet audit.
