# Support de servo DS-S006L pour DE10-Lite

Les quatre pieds se vissent dans les quatre trous de fixation de la carte. L’axe de sortie du servo est à la verticale du centre du PCB, à 48,75 mm des bords gauche et droit et à 40 mm des bords avant et arrière. Le servo s’insère par le haut. Ses pattes reposent sur la platine et deux nervures le maintiennent par serrage. Un dégagement au pied arrière droit laisse la place à la bride du VGA.

| Fichier | Usage |
| --- | --- |
| `support_ds-s006l.stl` | Pièce à imprimer, déjà orientée avec la face plane sur le plateau |
| `support_ds-s006l.step` | Support seul, dans la même orientation que le STL |
| `carte_de10-lite.step` | Carte 3D seule, avec les quatre perçages et les principaux composants |
| `assemblage_de10-lite_ds-s006l.step` | Carte, support, servo et visserie en position de montage |
| `apercu_montage.png` | Vue de l’assemblage et vue de dessus de la carte |
| `modeles.py` | Source paramétrique. Générer les exports avec `python -m pip install cadquery` puis `python 3D/modeles.py` depuis la racine du dépôt. |

## Montage

1. Imprimer le support à 100 %, en PETG par exemple, avec une couche de 0,20 mm et au moins quatre parois. La face supérieure de la platine repose sur le plateau.
2. Faire passer le câble par l’ouverture et presser le servo à la main dans le support posé sur l’établi, jusqu’à ce que ses pattes portent sur la platine.
3. Positionner les quatre pieds sur les perçages existants. Orienter le pied avec dégagement vers le VGA. Passer une vis M3 avec rondelle à chaque pied. Les entraxes sont de 91 mm à l’arrière et de 68,6 mm à l’avant. La platine est à 22 mm au-dessus du PCB. Avec le PCB et une rondelle de 0,5 mm, une vis M3 × 28 laisse environ 4 mm sous la carte. Adapter sa longueur au filetage des entretoises utilisées.
4. Faire ressortir le câble entre deux bras, puis monter le palonnier.

Le plan DFRobot donne un corps de 23 × 12 mm. Le passage est de 23,4 × 12,4 mm entre les parois, puis de 11,8 mm entre les deux nervures. Contrôler le boîtier réel et l’emboîtement sur la première impression. En cas de serrage excessif, retoucher légèrement les nervures ou diminuer `RIB_INTERFERENCE` dans le modèle.

## Dimensions de la DE10-Lite

- **PCB.** Le contour du STEP mesure 97,5 × 80,0 mm, conformément à la cote publiée. L’épaisseur de 1,6 mm est une valeur nominale retenue pour le modèle. [Fiche Altera de la DE10-Lite](https://www.altera.com/partners/offering/po-2853/max-10-device-family-de10-lite-board)
- **Fixations.** Les positions et les entraxes du modèle (91,0 mm à l’arrière et 68,6 mm à l’avant) viennent du STL du boîtier. Leur disposition a été recoupée avec la photo Terasic remise à l’échelle. Le diamètre Ø3,2 mm est celui du modèle.
- **GPIO JP1.** Les 40 broches sont disposées en deux rangées de 20 au pas de 2,54 mm. Leur position est relevée sur la vue de dessous. L’enveloppe du boîtier est estimée à 58,6 × 8,25 × 9 mm et son flanc arrière reste à 0,15 mm du bord dans le STEP. Les connecteurs Arduino sont représentés par quatre barrettes distinctes. [Vues Terasic du dessus](https://www.terasic.com.tw/attachment/archive/1021/image/DE10-Lite_layout_top.jpg) et [du dessous](https://www.terasic.com.tw/attachment/archive/1021/image/DE10-Lite_layout_bot.jpg)

Les autres enveloppes de composants et les hauteurs sont des approximations destinées à l’assemblage. Pour une pièce qui s’appuie directement sur un connecteur, relever ses cotes sur la carte utilisée.

[Ressources Terasic et manuel de la DE10-Lite](https://www.terasic.com.tw/cgi-bin/page/archive.pl?Language=English&No=1021&PartNo=4) · [Plan mécanique DFRobot](https://www.dfrobot.com/product-2118.html)
