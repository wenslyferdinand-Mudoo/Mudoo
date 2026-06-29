# MUDOO_GEMMA_AI_VISION.md

# MUDOO — GEMMA 4 AI VISION

## OBJECTIF

Utiliser Gemma 4 pour améliorer l'expérience musicale dans Mudoo sans alourdir l'application.

L'IA doit enrichir l'expérience utilisateur tout en restant légère, locale, optimisée et respectueuse de la vie privée.

---

## PRINCIPES PRODUIT

- IA légère et invisible.
- Amélioration de l'expérience musicale.
- Aucune surcharge de l'interface utilisateur.
- Fonctionnement offline-first.
- Aucun serveur obligatoire.
- Respect strict de la vie privée.
- Aucun abonnement IA requis.
- Expérience fluide sur un maximum d'appareils compatibles.

---

## CONTRAINTES GLOBALES

### MODE D'EXÉCUTION

```text
LOCAL_ONLY=true
NO_BACKEND=true
PRIVACY_MODE=strict
```

### RÈGLES FONDAMENTALES

- Ne jamais supprimer une fonctionnalité existante.
- Ne jamais créer de doublons.
- Ajouter uniquement ce qui manque réellement.
- Conserver l'architecture actuelle si elle est saine.
- Produire uniquement du code prêt pour la production.
- Optimiser les performances, la mémoire et la batterie.
- Respecter le fonctionnement hors ligne.
- Ne jamais envoyer de données utilisateur vers des serveurs externes.

---

## FONCTIONNALITÉS EXISTANTES À PRÉSERVER

Mudoo possède déjà :

- Scan automatique des fichiers audio.
- Organisation par artistes.
- Organisation par albums.
- Organisation par genres.
- Organisation par langues.
- Statistiques d'écoute.
- Historique.
- Favoris.
- Modification des métadonnées.
- Interface multilingue.
- Lecture en arrière-plan.
- Égaliseur.
- Playlists.
- Thèmes.
- Minuteur de sommeil.
- Recherche classique.

Aucune de ces fonctionnalités ne doit être supprimée ou dupliquée.

---

## FONCTIONNALITÉS IA À AJOUTER

### 1. Recommandations musicales personnalisées

Gemma analyse :

- les chansons les plus écoutées ;
- les artistes favoris ;
- les heures d'écoute ;
- les playlists ;
- les sauts de morceaux.

Résultat attendu :

> "Vous écoutez souvent du Kompa le soir. Essayez ces morceaux oubliés de votre bibliothèque."

Données utilisées :

- historique local ;
- favoris ;
- fréquence d'écoute.

Traitement :

- 100 % local ;
- Gemma 4 E2B ou E4B.

---

### 2. Assistant musical intelligent

L'utilisateur peut demander :

- "Mets une musique relaxante."
- "Joue mes chansons haïtiennes préférées."
- "Crée une playlist pour le sport."

Gemma transforme le langage naturel en action.

Exemple :

Utilisateur :

```text
Joue mes musiques de motivation
```

Gemma :

```json
{
  "intent": "play_playlist",
  "genre": "motivation"
}
```

Mudoo exécute automatiquement l'action.

---

### 3. Recherche sémantique

Aujourd'hui :

Recherche classique :

```text
Joe Dwet Filé
```

Demain :

```text
la chanson qui parle d'amour que j'écoute souvent
```

ou

```text
la musique haïtienne que j'écoutais le mois dernier
```

Gemma comprend l'intention et le contexte.

---

### 4. Playlists automatiques intelligentes

Gemma génère automatiquement :

- Mix du matin ;
- Mix du soir ;
- Mix sport ;
- Redécouvertes ;
- Nouveautés ;
- Favoris oubliés.

Les playlists sont mises à jour automatiquement selon les habitudes d'écoute.

---

### 5. Descriptions enrichies

Pour les morceaux dont les métadonnées sont incomplètes, Gemma peut générer :

- l'humeur ;
- le niveau d'énergie ;
- le contexte d'écoute.

Exemple :

> "Musique énergique idéale pour l'entraînement."

Les métadonnées originales ne doivent jamais être modifiées automatiquement.

---

### 6. Agent d'automatisation Mudoo

Gemma agit comme orchestrateur des fonctionnalités internes.

Exemples :

- "Télécharge ma playlist hors ligne."
- "Nettoie les doublons."
- "Classe automatiquement mes chansons créoles."
- "Corrige les métadonnées manquantes."

Gemma choisit la fonction appropriée et Mudoo exécute l'action.

---

## FONCTIONNALITÉS À NE PAS AJOUTER

Ne jamais transformer Mudoo en assistant généraliste.

Exclusions :

- Chat généraliste.
- Génération d'images.
- Assistant universel.
- Réseau social.
- Streaming musical externe.
- Fonctionnalités nécessitant des GPU coûteux.
- API IA cloud obligatoires.

---

## ARCHITECTURE DE PRODUCTION

### Phase 1 — MVP Production

```text
Flutter
↓
Bibliothèque audio locale
↓
Gemma 4 E2B embarqué
↓
Function Calling
↓
Fonctions Mudoo
```

Caractéristiques :

- aucun serveur ;
- aucun cloud obligatoire ;
- aucune API payante ;
- confidentialité maximale.

---

### Phase 2 — Extension optionnelle

Possibilité future :

```text
Flutter
↓
Gemma local
↓
Backend optionnel
↓
Gemma 26B
```

Cas d'usage :

- recommandations plus puissantes ;
- synchronisation multi-appareils ;
- sauvegarde cloud optionnelle.

Cette phase ne doit pas impacter le fonctionnement local.

---

## AI COMPATIBILITY SYSTEM

### OBJECTIF

Ajouter un système intelligent capable de déterminer automatiquement si l'appareil peut exécuter Gemma localement.

---

### DIAGNOSTICS APPAREIL

Vérifier :

- RAM totale ;
- RAM disponible ;
- stockage total ;
- stockage libre ;
- architecture CPU ;
- nombre de cœurs ;
- version Android.

---

### NIVEAUX DE COMPATIBILITÉ IA

#### NONE

Appareil non compatible.

#### LIGHT

Mode IA léger.

#### GEMMA_E2B

Compatibilité recommandée.

#### GEMMA_E4B

Compatibilité avancée.

---

### LOGIQUE DE DÉCISION

```text
IF RAM < threshold
→ disable AI

IF STORAGE < required
→ block model download

IF CPU weak
→ recommend lightweight model
```

---

## BENCHMARK IA

Effectuer automatiquement :

- mesure du temps d'inférence ;
- consommation mémoire ;
- détection des risques de crash ;
- évaluation des performances.

Résultats possibles :

- FAST ;
- OK ;
- SLOW ;
- UNSUPPORTED.

---

## MODEL MANAGER

Fonctionnalités :

- téléchargement des modèles ;
- suppression ;
- réinstallation ;
- reprise après interruption ;
- vérification d'intégrité SHA-256 ;
- affichage de la taille ;
- gestion de l'espace utilisé.

---

## INTÉGRATION TECHNIQUE

Architecture :

```text
Flutter
↓
MethodChannel
↓
Kotlin
↓
Gemma Runtime (AI Edge / LiteRT)
↓
Function Calling
↓
Actions Mudoo
```

---

## MODULES

```text
modules/
├── ai_checker
├── model_manager
├── benchmark
└── gemma_bridge
```

---

## INTERFACE UTILISATEUR IA

Créer un écran dédié comprenant :

- état de compatibilité ;
- diagnostic appareil ;
- benchmark ;
- modèles installés ;
- recommandation IA ;
- progression des téléchargements ;
- suppression des modèles ;
- relance du diagnostic.

États de l'interface :

- loading ;
- success ;
- error ;
- unsupported ;
- downloading ;
- installed.

---

## TESTS OBLIGATOIRES

### Tests unitaires

- compatibilité ;
- stockage ;
- RAM ;
- checksum ;
- gestion des modèles.

### Tests d'intégration

- Flutter vers Kotlin ;
- téléchargement ;
- installation ;
- suppression.

### Tests de performance

- benchmark IA ;
- utilisation mémoire ;
- stabilité ;
- temps d'exécution.

---

## LIVRABLE ATTENDU

Le résultat final doit fournir :

- le code complet prêt pour la production ;
- une implémentation réelle ;
- aucun pseudo-code lorsque le code peut être généré ;
- une documentation des modifications ;
- un rapport des éléments ajoutés ;
- un rapport des éléments conservés ;
- une checklist de déploiement ;
- des recommandations futures.

Le système final doit permettre à Mudoo d'offrir une expérience musicale intelligente, privée, légère et prête pour un déploiement en production.