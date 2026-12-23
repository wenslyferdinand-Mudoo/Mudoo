# MUDOO — Recette physique utilisateur du 23 décembre 2026

> Source : rapport fourni par le propriétaire dans la conversation. Les observations sont attribuées à l'utilisateur et ne sont pas une télémétrie indépendante.
> Statut : **PARTIEL / BLOQUÉ pour l'APK Diagnostic**.
> Application réellement testée : **MUDOO normale**. L'APK Diagnostic a affiché « Application non installée ».

## 1. Résultat global

- 62 vérifications déclarées validées sur 76.
- 14 vérifications déclarées en échec.
- L'APK `com.mudoo.player.diag` n'a pas été installé ; aucune recette applicative de cette variante n'a donc été exécutée.
- Les résultats fonctionnels ci-dessous concernent `com.mudoo.player` (MUDOO normale) uniquement.
- La recette ne valide pas le scanner modifié de PR #166 ni les compteurs de diagnostic.

## 2. Valeurs rapportées

| Mesure | Valeur |
|---|---:|
| Nombre réel de morceaux annoncé sur le téléphone | 952 |
| Compteur de la bibliothèque MUDOO normale | 952 |
| Fichiers trouvés (diagnostic) | Non noté / non vérifié |
| Alias ignorés (diagnostic) | Non noté / non vérifié |
| Chemins résolus différents (diagnostic) | Non noté / non vérifié |
| Durée du scan | 1 seconde (déclarée, méthode de mesure non documentée) |
| Valeur « d'écoute » de l'accueil | 0 |

La correspondance 952/952 est une observation positive de MUDOO normale. Elle ne valide pas les compteurs internes de la variante Diagnostic. La durée d'une seconde devra être reproduite avec une méthode de mesure documentée.

## 3. Échecs déclarés (14)

1. Acceptation de l'avertissement Play Protect (« Installer quand même ») non validée.
2. Installation terminée sans erreur : échec ; Android affiche « Application non installée ».
3. Deux icônes distinctes « Mudoo » et « Mudoo Diagnostic » non obtenues.
4. Compteurs du diagnostic affichés : non validé.
5. Capture d'écran de l'écran diagnostic : non obtenue.
6. Vérification « chemins résolus différents des chemins bruts = 0 » : non exécutée / non prouvée.
7. Création d'une playlist et ajout d'un morceau : échec.
8. Conservation de la playlist après fermeture/réouverture : échec.
9. Compteur « Écoutes » augmente après lecture : échec.
10. Valeur d'écoute de l'accueil : 0 ; comportement attendu non validé.
11. Commandes du lecteur visibles sans défilement : échec.
12. Barre de recherche avec un seul contour : échec.
13. Rotation de l'écran sans problème : échec (si rotation activée).
14. Conservation finale des favoris, playlists et historique de MUDOO normale : échec / non confirmée.

## 4. Fonctionnalités déclarées OK sur MUDOO normale

- Scan sans plantage ; 952 morceaux affichés, égal au nombre réel annoncé.
- Titres recherchés présents une seule fois ; second scan et réouverture avec compteur stable.
- Aucun bouton de suppression de doublons visible.
- Lecture, pause/reprise, précédent/suivant, seek, mini-lecteur, lecture écran verrouillé, notification, casque/Bluetooth, interruptions audio, shuffle et repeat déclarés fonctionnels.
- Ajout/retrait de favoris et conservation après réouverture déclarés fonctionnels dans la section Favoris, mais le contrôle final de conservation des favoris/playlists/historique est contradictoirement déclaré en échec. L'intégrité finale des données de la version normale reste donc **non confirmée**.
- Durées affichées ; aucun plantage pendant 15 minutes ; retour arrière-plan et relance déclarés stables.
- Aucun fichier audio disparu ; aucune action « Supprimer de l'appareil » effectuée.

## 5. Observation produit — playlists

Le rapport indique que le menu Playlists n'est pas encore implanté dans l'application. Dans Now Playing > Add to playlists, une fenêtre affiche des playlists, mais elles ne sont pas accessibles et le titre ajouté n'apparaît pas. À traiter comme défaut fonctionnel P1, à confirmer par inspection du code et du parcours UI.

## 6. Interprétation technique et limites

- L'installation .diag a échoué ; la cause racine n'est pas établie. Ne pas supposer que l'échec vient de la signature, du package, du target SDK ou de Play Protect sans message exact et logs Package Manager.
- Les trois compteurs du scanner restent inconnus ; ne pas les remplacer par 952 ou par zéro.
- La recette MUDOO normale ne prouve pas le comportement du code de diagnostic ajouté à #166.
- Le rapport déclare une durée de scan de 1 seconde, mais ne précise pas le chronométrage ni le cache ; ce résultat doit être reproduit.
- Le contrôle final de conservation des données de MUDOO normale est en échec, même si l'application s'ouvrait et affichait des données au contrôle initial. Ne pas conclure à une perte effective sans comparaison avant/après, mais garder le contrôle en échec/non confirmé.

## 7. Actions de suivi

### P0 — Blocage recette Diagnostic
- [ ] Obtenir le message Android exact d'installation et une capture.
- [ ] Relever modèle exact, version Android/API, espace disponible et provenance/nom du fichier APK.
- [ ] Collecter les événements Package Manager / `adb install -r` en lecture diagnostique si possible.
- [ ] Inspecter package, version, minSdk, targetSdk, signature et attributs manifest de l'APK téléchargé, sans modifier l'application normale.
- [ ] Installer l'APK Diagnostic uniquement après diagnostic ; ne jamais désinstaller MUDOO normale.
- [ ] Relever les trois compteurs et joindre une capture après scan complet.

### P1 — Bibliothèque, playlists et statistiques
- [ ] Inspecter le parcours Now Playing > Add to playlists et l'implémentation du menu Playlists.
- [ ] Définir et tester création, ajout, accès, affichage du titre et persistance SQLite.
- [ ] Diagnostiquer l'incrément du compteur d'écoutes et la valeur de l'accueil.
- [ ] Refaire un contrôle avant/après des favoris, playlists et historique de MUDOO normale.

### P2 — UI et cycle de vie
- [ ] Corriger/valider l'accessibilité des commandes du lecteur sans défilement.
- [ ] Examiner le contour supplémentaire de la barre de recherche.
- [ ] Reproduire le défaut de rotation si l'option est activée.

## 8. Gouvernance

Aucune fusion, rebase, désinstallation, migration, suppression, réinitialisation, publication ou distribution n'est autorisée par ce rapport. Les tests non exécutés restent non vérifiés. Toute modification ultérieure doit suivre la priorité projet courante et être validée sur le SHA exact.

## 9. Références de suivi

- PR #166 — scanner et intégrité des données : https://github.com/wenslyferdinand-Mudoo/Mudoo/pull/166
- PR #168 — workflow QA et APK diagnostic : https://github.com/wenslyferdinand-Mudoo/Mudoo/pull/168
- PR #151 — mémoire technique et journal : https://github.com/wenslyferdinand-Mudoo/Mudoo/pull/151
- Issue maîtresse #121 : https://github.com/wenslyferdinand-Mudoo/Mudoo/issues/121
- Notion — registre central : https://app.notion.com/439a1bc67ab3817facffed5e27ea34b9
- Notion — suivi PR #168 : https://app.notion.com/43ba1bc67ab381fa888cd2c7103e886a
