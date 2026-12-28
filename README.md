# Mini-projet : Radar 2D sur DE10-Lite

![Montage réel et vue 3D](Rapport/Photo_radar/radar-reel-et-3d.jpg)

Projet d'Architecture des Systèmes Embarqués (Polytech Sorbonne). Un télémètre à
ultrasons HC-SR04, monté sur un servomoteur, balaye 180° pour cartographier une
scène. La distance est affichée sur les 7 segments, sur un écran VGA, dans le
terminal et sur un ring NeoPixel.

Le compte rendu complet est dans [Rapport/Rapport_Radar2D.pdf](Rapport/Rapport_Radar2D.pdf),
et le sujet dans [MiniProjet_DE10_Lite_Radar2D_2026_EI4.pdf](MiniProjet_DE10_Lite_Radar2D_2026_EI4.pdf).

## Architecture

Un processeur Nios II à 100 MHz pilote trois périphériques écrits en VHDL, à travers
le bus Avalon. Chaque périphérique est séparé en deux fichiers : un qui fait le
travail, et un qui fait le lien avec le bus. On peut ainsi modifier le premier sans
toucher à l'interface.

| IP | Fichier qui fait le travail | Interface Avalon |
| --- | --- | --- |
| Télémètre | `src/telemetre_us_hc_sr04.vhd` | `src/telemetre_us_avalon.vhd` |
| Servomoteur | `src/servomoteur.vhd` | `src/extension_servo_avalon.vhd` |
| NeoPixel | `src/neopixel.vhd` | `src/extension_neopixel_avalon.vhd` |

## Câblage

| Signal | Broche FPGA | Rôle |
| --- | --- | --- |
| GPIO 0 | PIN_V10 | Commande du servomoteur |
| GPIO 1 | PIN_W10 | TRIG du télémètre |
| GPIO 2 | PIN_V9 | Données NeoPixel |
| GPIO 3 | PIN_W9 | ECHO du télémètre |

> **Attention :** le HC-SR04 alimenté en 5 V sort 5 V sur ECHO, alors que le FPGA
> n'accepte que 3,3 V. Il faut un pont diviseur (par exemple 1 kΩ en série et 2 kΩ
> vers la masse).

## Utilisation

| Interrupteur | Rôle |
| --- | --- |
| SW0 | Filtre à moyenne glissante |
| SW1 | Mode automatique (balayage) |
| SW2 à SW9 | Angle en mode manuel |

## Compilation

Il faut Quartus Prime 18.1 avec Nios II EDS. À part Platform Designer, tout se fait
avec `make`, depuis `fit/DE10_Lite_Computer_YD` :

```powershell
make hardware   # Generate HDL + compilation Quartus
make bsp        # crée ou actualise le BSP
make build      # compile le programme C
make program    # charge le .sof sur la carte
make download   # télécharge le .elf
make terminal   # ouvre le terminal JTAG
make full       # tout, du matériel jusqu'au terminal
```

Les simulations ModelSim sont dans `simu/` (un script `.do` par banc de test).

## Organisation du dépôt

| Dossier | Contenu |
| --- | --- |
| `src/` | Sources VHDL |
| `simu/` | Bancs de test et scripts de simulation |
| `fit/` | Projets Quartus ; le système complet est `DE10_Lite_Computer_YD` |
| `3D/` | Modèles et supports mécaniques |
| `Docs/` | Documentations des composants |
| `Rapport/` | Compte rendu, photos et liste des problèmes |

## Problèmes rencontrés et modifications apportées

| Problème | Fichier | Solution |
| --- | --- | --- |
| Hors mesures : division trop lente pour 100 MHz (slack -28,4 ns) | `src/telemetre_us_hc_sr04.vhd` | Les centimètres sont comptés pendant l'écho |
| Fausses distances vers 362 cm | `src/telemetre_us_hc_sr04.vhd` | Comptage sur front montant d'ECHO |
| Timing du servo (slack -40,6 ns) | `src/servomoteur.vhd` | Largeur calculée degré par degré |
| Mesure attribuée au mauvais angle | `hello_world.c` | Attente de la stabilisation du servo |
| Ancienne distance répétée sur d'autres angles | `hello_world.c` | 400 cm dès la perte d'écho en mode automatique |
| Banc de test du télémètre en échec | `simu/tb_telemetre_us_hc_sr04.vhd` | Filtre désactivé, test d'ECHO prolongé ajouté |
| Eclipse instable | `Makefile` | Compilation et chargement avec `make` |

Le détail est dans [Rapport/problemes_et_solutions.md](Rapport/problemes_et_solutions.md).
