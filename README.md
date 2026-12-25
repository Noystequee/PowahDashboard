# PowahDashboard

**Noystequee — 2.0.0**

Tableau de bord énergétique en français pour Powah! et CC:Tweaked (CraftOS 1.9). Ce projet est indépendant de ComputerCraftMiners.

![Aperçu de la centrale énergétique](docs/apercu.png)

*Aperçu simulé du rendu CC:Tweaked (96 × 39 caractères, données d'exemple). Les glyphes texte du simulateur sont approximatifs.*

## Installation

Sur un ordinateur Minecraft relié au réseau filaire des cellules :

```sh
wget run https://raw.githubusercontent.com/Noystequee/PowahDashboard/main/install.lua
```

Le programme démarre immédiatement et détecte automatiquement le moniteur avancé (en priorité au-dessus du PC) et les cellules Powah. Il fonctionne également sur le terminal du PC. Quitter avec Ctrl+T, relancer avec `powah`, mettre à jour avec `powah-update`.

L'API HTTP doit être activée dans votre environnement CC:Tweaked.

## Branchement

1. Connecter un modem câblé à chaque Energy Cell Powah, puis activer le modem par clic droit.
2. Relier les modems au PC par des câbles réseau et un modem câblé.
3. Placer un moniteur avancé contre le PC, ou le relier au même réseau. Un écran 3 × 2 blocs ou plus est recommandé.
4. Lancer le programme. Une cellule détectée peut se nommer par exemple `powah:energy_cell_0`.

Pour afficher sur un moniteur spécifique, lancer `powah <nom_du_moniteur>`.

## Fonctionnement

La version 2.0.0 utilise **Pixelbox Lite** et des composants graphiques dédiés : résolution graphique de 2 × 3 sous-pixels par caractère, cadran circulaire, chiffres dessinés, historique avec aire et courbe, cartes de batteries et palette de charge réactive. L'interface graphique est activée sur les moniteurs couleur d'au moins 64 × 26 caractères ; le mode texte adaptatif reste disponible sur les écrans plus petits. La galerie verticale des batteries s'affiche lorsqu'il y a assez de place ; sinon les cellules passent en cartes horizontales et en pages.

![Aperçu à pleine charge](docs/apercu-plein.png)

L'installation et les mises à jour restent autonomes : la bibliothèque et les composants sont intégrés à `powah.lua`. Il suffit d'arrêter le programme (Ctrl+T) puis de lancer `powah-update`, y compris depuis la version 1.x. Aucun mod ni téléchargement supplémentaire n'est nécessaire pour le rendu.


- Détection dynamique de toutes les Energy Cells Powah, même après ajout, remplacement ou retrait, sans redémarrage.
- Actualisation toutes les secondes et lors des événements de connexion ou déconnexion.
- Somme de l'énergie stockée et des capacités des cellules lisibles, jauge totale et détail individuel. Si une cellule détectée ne répond pas, le total est marqué comme partiel.
- Variation nette en FE/s, calculée sur les dix dernières secondes, et estimation du temps avant remplissage ou épuisement. Ces valeurs sont automatiquement réinitialisées lors d'un changement du réseau.
- Interface adaptative, grille de cellules et pages automatiques si le moniteur est trop petit ; toucher l'écran ou appuyer sur N pour changer de page.
- Historique réel de charge, réinitialisé lorsqu’une cellule rejoint ou quitte le réseau ou quand les données sont incomplètes.
- Lecture seule : le programme ne modifie aucun bloc, périphérique ni réseau énergétique.

Le programme additionne uniquement les Energy Cells physiques identifiables, pas les générateurs, les Ender Cells ou les autres équipements. Il utilise `getEnergy()` et `getEnergyCapacity()` (API CC:Tweaked), ou `getMaxEnergy()` si disponible. Si un mod expose une valeur plafonnée à 2 147 483 647 FE, un avertissement est affiché.

Sur Fabric (notamment Powah! ReFabric), une intégration compatible doit exposer les méthodes de lecture d’énergie aux périphériques CC:Tweaked. Ce tableau de bord ne fournit ni n’installe de mod supplémentaire.

Le débit affiché est une **variation nette estimée**, pas une mesure séparée de la production et de la consommation. Les estimations supposent que le rythme des dix dernières secondes reste constant.

## Test

Le script `test.lua` simule un réseau de six cellules, l'ajout d'une septième, la suppression, le remplacement, une erreur périphérique et le retrait du moniteur, sur sept tailles d'écran, et vérifie que le rendu graphique est utilisé sur les moniteurs compatibles. `test-ui.lua` teste le toucher, la pagination et le passage de 13 à 7 puis 0 cellules. Le script `test-install.lua` vérifie également l’installation, la mise à jour et la restauration en cas d’erreur.

## Sources et bibliothèque

- `src/core.lua` : lecture, découverte et mode texte.
- `src/graphics.lua` : primitives, sous-pixels et typographie.
- `src/dashboard.lua` : disposition et composants graphiques.
- `vendor/pixelbox_lite.lua` : [Pixelbox Lite](https://github.com/9551-Dev/pixelbox_lite/tree/82098c8dca939b7689f119d0a577c311d4a09281), de 9551, version figée sous licence MIT (voir `vendor/PIXELBOX-LICENSE.txt`).
- `python build.py` assemble le programme autonome et recalcule le manifeste. Aucun besoin d'exécuter cette commande dans Minecraft.
- `preview.lua` et `preview.py` permettent de générer un aperçu hors du jeu (Lua 5.3 et Python/Pillow).

Projet de Noystequee.
