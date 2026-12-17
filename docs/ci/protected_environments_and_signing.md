# GitHub Environments — contrôles de distribution et de publication MUDOO

Ce document décrit la configuration GitHub requise par les workflows. Le YAML référence les environnements et échoue en mode fermé si le secret sentinelle manque ; il ne peut pas, à lui seul, configurer les réviseurs obligatoires dans les paramètres du dépôt.

## Environnements obligatoires

### `firebase-app-distribution`

Configuration à effectuer dans GitHub → Settings → Environments :

- Ajouter au moins un réviseur obligatoire (propriétaire/mainteneur autorisé).
- Restreindre les branches de déploiement à `main`.
- Activer la protection contre l'auto-approbation si l'option est disponible.
- Ajouter uniquement les secrets nécessaires à la distribution Firebase et à la signature.

Secrets de l'environnement :

- `MUDOO_FIREBASE_DISTRIBUTION_ENABLED` = `enabled` (sentinelle fail-closed).
- `ANDROID_KEYSTORE_BASE64`
- `ANDROID_KEYSTORE_PASSWORD`
- `ANDROID_KEY_ALIAS`
- `ANDROID_KEY_PASSWORD`
- `ANDROID_RELEASE_CERT_SHA256` (empreinte SHA-256 du certificat de signature attendu).
- `FIREBASE_TOKEN`
- `FIREBASE_APP_ID`

### `mudoo-production-release`

Configuration dans GitHub → Settings → Environments :

- Ajouter au moins un réviseur obligatoire distinct de l'auteur du déclenchement lorsque possible.
- Restreindre les branches de déploiement à `main`.
- Activer la protection contre l'auto-approbation si disponible.

Secrets de l'environnement :

- `MUDOO_RELEASE_ENABLED` = `enabled` (sentinelle fail-closed).
- `ANDROID_KEYSTORE_BASE64`
- `ANDROID_KEYSTORE_PASSWORD`
- `ANDROID_KEY_ALIAS`
- `ANDROID_KEY_PASSWORD`
- `ANDROID_RELEASE_CERT_SHA256`.

Le workflow Release utilise le `GITHUB_TOKEN` natif avec la permission `contents: write` uniquement dans le job de publication. Il ne reçoit aucun secret landing page ni Firebase Hosting.

## Gestion du keystore

- Le keystore de production doit déjà exister et être contrôlé par le propriétaire.
- Le workflow ne génère, ne renouvelle et ne modifie aucun keystore.
- Un build Release sans secrets de signature échoue par défaut. Seuls les jobs de validation CI non publiants définissent explicitement `MUDOO_ALLOW_DEBUG_RELEASE_SIGNING=true` pour construire un artefact de test non distribuable.
- Le keystore est transmis uniquement par le secret `ANDROID_KEYSTORE_BASE64`, écrit dans le répertoire temporaire du runner et supprimé à la fin du job.
- Aucun `.jks`, `.keystore`, `key.properties` ou mot de passe ne doit être commité.
- L'empreinte `ANDROID_RELEASE_CERT_SHA256` doit correspondre exactement au certificat autorisé. Une signature debug ou un autre certificat fait échouer la gate `apksigner`.

## Limite de configuration

La configuration des réviseurs et des restrictions de branches est une propriété GitHub côté dépôt. Elle n'a pas été modifiée par cette branche et doit être vérifiée manuellement avant d'autoriser l'exécution de ces jobs. Tant que les environnements ne sont pas protégés et leurs secrets renseignés, les jobs échouent sur l'absence de sentinelle/secrets et aucune distribution/publication ne peut aboutir.
