# Radar 2D : problèmes rencontrés et solutions

Système : DE10-Lite, Nios II à 100 MHz, télémètre HC-SR04, servomoteur, NeoPixel, VGA.

**Symptôme de départ :** beaucoup de mesures « hors plage » (1023 côté matériel,
400 cm à l'affichage), puis, après une première correction, des distances
autour de 362 cm là où il n'y avait aucun obstacle.

## 1. Division trop lente dans le télémètre

**Fichier :** `src/telemetre_us_hc_sr04.vhd`

**Problème.** La durée de l'écho était convertie en centimètres par une division
faite en un seul cycle :

```vhdl
DIST := (CPT_ECHO + NB_CM/2) / NB_CM;
```

Quartus en faisait un grand diviseur combinatoire. TimeQuest mesurait un slack
de **-28,4 ns** entre `CPT_ECHO` et `DISTANCE_BRUTE`, pour une période de 10 ns.
La valeur capturée pouvait être fausse, et donc sortir de la plage 2 à 400 cm.
La simulation fonctionnelle ne montre pas ce défaut.

**Solution.** Les centimètres sont comptés pendant l'écho : un compteur de cycles
`CPT_CM` repart à zéro tous les `NB_CM` cycles et ajoute 1 à `CPT_DIST`. Sa valeur
de départ reproduit l'arrondi au centimètre le plus proche de l'ancienne formule.

## 2. Fausses distances autour de 362 cm

**Fichier :** `src/telemetre_us_hc_sr04.vhd`

**Problème.** Le relevé montrait 355 à 363 cm à des angles très différents, ce
qu'un mur réel ne donnerait pas. Cause la plus probable : sans obstacle, le
capteur garde `ECHO` à 1 plus longtemps qu'une période de mesure (60 ms). La
machine à états testait le **niveau** de `ECHO` : à la période suivante, elle
mesurait la fin de l'ancienne impulsion comme un nouvel écho.

**Solution.** Le comptage ne démarre plus que sur un **front montant**
(`ECHO_SYNC = '1' and ECHO_PREC = '0'`). Une impulsion héritée de la période
précédente est ignorée et la mesure est déclarée hors plage.

## 3. Timing du servomoteur

**Fichier :** `src/servomoteur.vhd`

**Problème.** La largeur d'impulsion utilisait une multiplication et une division
combinatoires, avec un slack de **-40,6 ns**.

**Solution.** La largeur est construite en ajoutant un degré par cycle (quotient
et reste), en 181 cycles au plus, bien avant la fin de l'impulsion minimale. Les
181 angles donnent les mêmes largeurs que l'ancienne formule.

## 4. Mesure attribuée au mauvais angle en mode automatique

**Fichier :** `fit/DE10_Lite_Computer_YD/software/tp_app/hello_world.c`

**Problème.** La distance était lue juste après l'envoi de la consigne au servo :
elle correspondait à la position précédente.

**Solution.** La lecture attend `STABILISATION_MS` (150 ms) plus
`STABILISATION_PAR_DEG_MS` (3 ms) par degré de déplacement. La pause après la
lecture passe à 150 ms, pour garder une durée de balayage proche de l'ancienne.

## 5. Ancienne distance répétée sur d'autres angles

**Fichier :** `hello_world.c`

**Problème.** En cas de perte d'écho, la dernière distance valide restait
affichée même si l'angle avait changé (`363 cm | Brute : 400 cm`).

**Solution.** En mode automatique, une perte d'écho affiche 400 cm tout de suite.
En mode manuel, le comportement est inchangé.

## 6. Banc de test du télémètre en échec

**Fichier :** `simu/tb_telemetre_us_hc_sr04.vhd`

**Problème.** Le banc vérifie la distance brute, mais laissait le filtre moyenneur
activé (valeur par défaut) : il échouait dès le test à 50 cm.

**Solution.** `FILTRE_ACTIF => false`, et un nouveau test reproduit un `ECHO`
prolongé jusqu'à la période suivante.

## Vérifications

- Bancs de test du télémètre (seul et Avalon) et du servomoteur (seul et Avalon) :
  réussis sous ModelSim.
- Compilation Quartus 18.1 complète : aucun slack négatif. Les échecs de timing
  observés sur le Nios II et le VGA ont disparu avec la suppression des deux
  diviseurs.
- Le comportement sur la carte après correction reste à confirmer par un relevé.

## Points d'attention

- **Câblage.** `ECHO` est une sortie 5 V et `GPIO(3)` une entrée 3,3 V : prévoir un
  pont diviseur (par exemple 1 kΩ en série et 2 kΩ vers la masse). Le capteur
  s'alimente par la broche 5 V du connecteur, pas par une sortie GPIO.
- **Hors mesures normales.** Obstacle en biais, mou, petit et loin, ou à plus de
  4 m : aucun écho exploitable ne revient.
- **Réglage.** Si la carte semble décalée d'un angle, augmenter `STABILISATION_MS`.
