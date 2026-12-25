# PowahDashboard

**Noystequee — 1.1.0**

Tableau de bord énergétique en français pour Powah! et CC:Tweaked (CraftOS 1.9). Ce projet est indépendant de ComputerCraftMiners.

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

La version 1.1.0 propose un tableau de bord sombre, des chiffres de réserve en grand format sur les grands écrans, des cartes de cellules avec jauges individuelles et un historique de charge sur les 90 dernières secondes. La disposition s’adapte à la taille du moniteur ; sur les petits écrans, la priorité est donnée aux informations essentielles.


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

Le script `test.lua` simule un réseau de six cellules, l'ajout d'une septième, la suppression, le remplacement, une erreur périphérique et le retrait du moniteur, sur plusieurs tailles d'écran. Le script `test-install.lua` vérifie également l’installation, la mise à jour et la restauration en cas d’erreur.

Projet de Noystequee.
