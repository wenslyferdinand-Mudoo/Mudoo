# Mudoo — Lot B : plan de refonte UI plate

Branche : `feat/ui-flat-polish`
Base : `main` à `844487ef8e9de981b1d03a7ab37f37fb329ec25a`

## Décisions du propriétaire

- Conserver la palette actuelle : bleu nuit, violet primaire, cyan d'accent.
- Supprimer les dégradés décoratifs, glows et ombres lumineuses.
- Conserver l'orbe du lecteur en aplat avec un anneau fin.
- Générer les pochettes avec un fond uni et les initiales.
- Maintenir un seul système de tokens.

## Ordre d'implémentation

1. B1 — inventorier les deux thèmes, définir les tokens canoniques, migrer les consommateurs progressivement, puis retirer les tokens redondants après vérification.
2. B2 — stabiliser la disposition du lecteur, ancrer les commandes, corriger le bouton de menu, l'orbe, les favoris, les temps et les badges fondés sur les métadonnées réelles.
3. B3 — nettoyer les titres, extraire artiste/titre quand les tags manquent, localiser les chaînes.
4. B4 — pochettes unies, recherche à bordure unique, SliverAppBar, rangées horizontales, Smart Mix réellement opérationnel ou masqué, mini-lecteur opaque et marges.
5. B5 — traductions complètes FR/HT/EN/ES, Semantics, cibles tactiles de 48 dp et contraste WCAG AA.

## Garde-fous

- Ne pas changer les données utilisateur ni les identifiants de pistes dans le lot B.
- Ne pas supprimer une fonctionnalité existante sans vérifier ses consommateurs.
- Ne pas inventer de classification d'humeur ou de qualité audio.
- Ne pas conserver un Smart Mix factice : le masquer tant que son comportement réel n'est pas défini.
- Signaler chaque fichier également modifié par la PR #162 et minimiser les diffs.
- Aucun merge ni push sur main.

## Validation obligatoire

- `flutter analyze` et `flutter test` avec sorties réelles.
- Tests widget et golden des écrans modifiés.
- Captures avant/après sur émulateur 1080 × 2220.
- Vérification du texte agrandi, des cibles tactiles et des contrastes.

Ce document est un plan de travail, pas une validation d'implémentation.