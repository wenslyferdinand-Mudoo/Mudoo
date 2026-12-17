# Plan d’audit et de sécurisation — Mudoo

**Portée :** application Android Flutter de lecture musicale locale, SQLite, services audio, Gemma/MediaPipe local, Firebase Analytics opt-in et intégrations de paroles LRCLIB.  
**Mode d’intervention :** audit d’abord, corrections ensuite dans des PR séparées. Ce document est un mandat de travail, pas une preuve que les contrôles sont déjà implémentés.

## Priorités spécifiques

### P0 — Données locales et intégrité SQLite
- Auditer le schéma canonique SQLite, les migrations et tous les chemins d’accès DB.
- Respecter l’issue #13 : migration non destructive, sauvegarde vérifiée, rollback et intégrité avant/après.
- Ne jamais supprimer, réinitialiser ou écraser la bibliothèque, les playlists, les métadonnées ou les pochettes utilisateur.
- Tester DB neuve, DB existante, doublons, interruption, rollback, reprise et cohérence FTS5.
- Vérifier les chemins de fichiers, imports, partages Android et permissions de stockage.

### P1 — Android et confidentialité
- Examiner AndroidManifest, permissions, exported components, intents/deep links, FileProvider, sauvegarde Android et stockage sécurisé.
- Vérifier que l’analyse Gemma reste locale et que les données audio/métadonnées ne sont pas envoyées sans consentement explicite.
- Auditer Firebase Analytics opt-in, LRCLIB, TLS, validation des réponses réseau et minimisation des données.
- Ne jamais embarquer de clé privée ou de secret serveur dans l’APK. Distinguer les identifiants publics des secrets.

### P1 — Release et chaîne d’approvisionnement
- Vérifier la signature release : aucune signature de production avec debug keystore.
- Protéger keystore, key.properties, secrets CI et artefacts de release.
- Scanner dépendances Flutter/Gradle, permissions excessives, fichiers exposés et historique Git.
- Vérifier les workflows GitHub Actions, permissions minimales, pinning des actions et exposition des logs.

## Tests exigés
Tests de migration et d’intégrité des données; tests unitaires/intégration; analyse statique; audit des permissions Android; scan dépendances et secrets; vérification APK release et signature; tests réseau/TLS; tests de confidentialité et consentement.

## Garde-fous non négociables
Lire le code et les tests avant modification. Une seule priorité roadmap à la fois. Aucun changement destructif de données. Ne pas supprimer de fonctionnalité. Ne pas fusionner/valider une PR ni modifier la roadmap sans autorisation distincte. Ne pas déclarer une protection validée sans preuve reproductible.

## Livrables
1. Inventaire des surfaces d’attaque et flux de données.
2. Tableau de constats avec sévérité CVSS lorsque calculable, preuve, impact et remédiation.
3. Corrections isolées dans une branche/PR, tests et résultats CI.
4. Liste des actions manuelles requises (rotation de secrets, Play/Firebase, keystore).
5. Rapport final distinguant **corrigé**, **testé**, **non vérifié** et **risque accepté**.
