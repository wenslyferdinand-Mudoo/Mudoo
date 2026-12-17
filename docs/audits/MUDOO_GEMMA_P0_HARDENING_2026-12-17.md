# MUDOO — Audit de durcissement Gemma P0
Date : 2026-12-17

## 1. CONTEXTE

Objectif : sécuriser le pont Flutter/Kotlin de Gemma, le cycle de vie du moteur natif et le téléchargement des modèles, sans remplacer l'inférence locale par un service cloud.

Branche de travail : `fix/gemma-download-integrity`  
Branche de fondation : `integration/p0-pr128-pr160-consolidation`  
SHA de la fondation au démarrage : `8074bf65d2b051b88250911fd757c91f78ab9ac5`  
PR de fondation : https://github.com/wenslyferdinand-Mudoo/Mudoo/pull/162

## 2. ÉTAT INITIAL

- `main` reste au SHA `844487ef8e9de981b1d03a7ab37f37fb329ec25a`.
- La PR #162 est une PR Draft non fusionnée.
- La branche de travail est empilée sur la branche de fondation ; elle ne modifie pas cette dernière.
- Les empreintes SHA-256 E2B/E4B dans `GemmaModelManager.kt` sont vides.
- Aucun artefact de modèle Gemma n'est présent dans l'arborescence Git inspectée.

## 3. DIAGNOSTIC

### P0 — Cycle de vie Flutter/Android

La branche de fondation utilise `AudioServiceFragmentActivity` pour partager le FlutterEngine avec `audio_service`. Une intégration Gemma attachée et détruite directement avec l'Activity risque de ne pas respecter la durée de vie de ce moteur partagé.

### P0 — Intégrité des modèles

L'ancien comportement acceptait une empreinte vide comme une vérification réussie. Un fichier existant pouvait donc être présenté comme vérifié sans contrôle cryptographique effectif.

### P0 — Transport et reprise

Le téléchargement suivait automatiquement les redirections et n'imposait pas de contrôle explicite du protocole à chaque saut. La reprise par HTTP Range n'assurait pas que le serveur avait réellement renvoyé le segment demandé ; une réponse HTTP 200 pouvait être ajoutée à un fichier partiel.

### P0 — Identité du modèle non établie

Les documents de vision désignent Gemma 4 E2B/E4B, alors que les noms des fichiers codés sont `gemma-2b-it-q4_k_m.task` et `gemma-4b-it-q4_k_m.task`. Cette correspondance n'est pas démontrée. Les artefacts, formats, versions, sources et licences exacts doivent être établis avant d'autoriser le téléchargement.

### P1 — Runtime à moyen terme

MediaPipe Tasks GenAI est indiqué par l'équipe Google comme étant en maintenance ; Google recommande LiteRT-LM pour les nouvelles évolutions. Cela appelle une étude d'architecture, pas une migration immédiate non testée.

### P1 — Diagnostic de compatibilité

Le benchmark natif actuel mesure une boucle arithmétique, pas une inférence Gemma réelle. Il ne doit pas être interprété comme une mesure fiable de la vitesse du modèle.

## 4. ACTIONS RÉALISÉES SUR LA BRANCHE EMPILÉE

| Fichier | Changement |
|---|---|
| `MainActivity.kt` | Conserve `AudioServiceFragmentActivity` et ajoute le plugin Gemma au FlutterEngine partagé |
| `GemmaFlutterPlugin.kt` | Nouveau plugin dont le cycle de vie est attaché/détaché du FlutterEngine |
| `GemmaChannel.kt` | Enregistrement des canaux via `BinaryMessenger`, vérification SHA-256 avant chargement, gestion d'erreur de reprise |
| `GemmaModelManager.kt` | Refus des SHA absents/invalides, HTTPS strict, redirections HTTPS validées, reprise Range vérifiée, contrôle de taille, vérification SHA avant installation et déplacement atomique |
| `GemmaDownloadProtocolTest.kt` | Tests JVM de politique HTTPS, redirections, Content-Range et format SHA-256 |
| `android/app/build.gradle.kts` | Ajout de JUnit 4.13.2 pour les tests JVM Android |
| `.github/workflows/qa_pipeline.yml` | Ajout des tests `:app:testDebugUnitTest` et déclenchement QA pour la branche/PR empilée |

Aucun SHA-256 de modèle n'a été inventé.

## 5. SÉCURITÉ ET RISQUES

- Les téléchargements et chargements de modèles restent bloqués tant que les empreintes de confiance ne sont pas configurées. C'est un verrou volontaire.
- Chaque redirection doit rester HTTPS ; les URLs contenant des identifiants intégrés sont refusées.
- Une reprise n'accepte HTTP 206 qu'avec un Content-Range commençant exactement à l'offset attendu.
- Si le serveur ignore Range et renvoie HTTP 200, le fichier partiel est supprimé et le téléchargement redémarre depuis zéro.
- Le fichier temporaire n'est installé qu'après validation de sa taille lorsqu'elle est connue et vérification SHA-256.
- La lecture musicale locale ne dépend pas de Gemma.
- Aucun changement de Firebase, base utilisateur, règles de sécurité, keystore, APK distribué ou release n'est effectué dans cette branche.

## 6. TESTS ET VALIDATION

- Inspection des fichiers GitHub après écriture : effectuée.
- Tests JVM Gemma : ajoutés, exécution CI en attente.
- Flutter Analyze et tests Flutter : exécution CI en attente.
- Build Android Release : exécution CI en attente.
- Test physique Galaxy S9+ Android 10 : non exécuté.
- Validation réelle d'inférence : non exécutée.
- Validation d'un vrai fichier modèle et de son SHA-256 : bloquée par l'absence d'artefact/provenance.

Ne pas déclarer le lot validé avant les résultats CI sur le SHA final et les essais sur appareil.

## 7. RÉSULTAT

**PARTIEL — durcissement de code préparé, validation d'exécution en attente.**

La branche est empilée sur la PR #162 afin de préserver la correction `AudioServiceFragmentActivity`. Elle ne doit pas être fusionnée séparément dans `main`.

## 8. RISQUES RÉSIDUELS

1. Modèle E2B/E4B exact, format, provenance, URL et SHA-256 inconnus.
2. Compatibilité MediaPipe 0.10.27 / LiteRT-LM à réévaluer.
3. Benchmark actuel non représentatif d'une inférence.
4. Seuil de stockage fixe de 2 Go à recalibrer après identification des modèles.
5. Cycle de vie du plugin à valider sur FlutterEngine partagé et en arrière-plan.
6. Les tests de protocole ne remplacent pas un test réseau d'intégration ni un test d'inférence réelle.

## 9. ACTIONS SUIVANTES

1. Laisser la CI terminer sur le SHA courant.
2. Corriger toute erreur de compilation/test avant d'ajouter d'autres changements.
3. Examiner le résultat du build Release CI (artefact CI non distribuable).
4. Obtenir le modèle réellement destiné à Mudoo et sa provenance officielle.
5. Calculer et valider son SHA-256 avant toute activation.
6. Étudier LiteRT-LM sur une branche de preuve de concept séparée, sans supprimer le moteur actuel.
7. Valider sur Galaxy S9+ Android 10 : démarrage, téléchargement, reprise, chargement, inférence, mémoire et retour arrière.

## 10. AUTORISATION

Aucune modification de `main`, aucune fusion, aucune migration, aucune suppression de données, aucune modification Firebase, aucune publication ou distribution APK n'a été effectuée.

Toute migration du runtime IA ou activation d'un modèle nécessite une validation technique et une approbation distincte.
