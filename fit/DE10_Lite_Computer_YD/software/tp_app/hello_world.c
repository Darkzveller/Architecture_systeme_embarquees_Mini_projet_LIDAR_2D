#include <stdio.h>
#include <stdint.h>

#include "system.h"
#include "io.h"
#include "altera_avalon_pio_regs.h"
#include "sys/alt_alarm.h"

#define DIST_MIN_CM       2
#define DIST_MAX_CM       400
#define DISTANCE_INVALIDE 1023
#define NB_MESURES        4
#define ANGLE_MAX         180
#define PAS_AUTO          1

// INTERVAL_TIMER : 1 tick = 1 ms (configuration du BSP)
#define PERIODE_LECTURE_MS 75u
#define NB_ABSENCES_MAX    3u

// En automatique, attendre apres une nouvelle consigne : une mesure complete
// (60 ms) doit commencer une fois le servo arrive. A ajuster selon le servo.
#define STABILISATION_MS   150u
#define STABILISATION_PAR_DEG_MS 3u // supplement pour les grands deplacements

// NeoPixel : 12 registres RGB + registre commande/statut
#define NB_LED              12
#define NB_SECTEURS          12
#define PAS_SECTEUR_DEG     (ANGLE_MAX / NB_SECTEURS)
#define LED_DEBUT            0

#if LED_DEBUT < 0 || LED_DEBUT + NB_SECTEURS > NB_LED
#error "Selection des LED hors limites"
#endif
// Duree du flash
#define DUREE_LED_MS        300u
// Attente apres la lecture avant le prochain angle en automatique
#define PAUSE_APRES_LECTURE_MS 150u
#define REG_COMMANDE_LED    15
#define LED_ETEINTE         0x00000000u
#define LED_ROUGE           0x00100000u
#define LED_ORANGE          0x00100800u
#define LED_VERTE           0x00001000u

static uint32_t mesures[NB_MESURES];
static uint32_t indice = 0;
static uint32_t couleurs[NB_LED];
static int neopixel_a_actualiser = 1;
static int secteur_courant = -1;
static int led_deja_allumee = 0;
static int led_active = -1;
static uint32_t instant_led = 0;

// Verification de la validite d'une distance brute
int distance_valide(uint32_t distance)
{
    return (distance >= DIST_MIN_CM && distance <= DIST_MAX_CM);
}

// Reinitialisation du filtre
void reset_filtre(void)
{
    int i;

    for (i = 0; i < NB_MESURES; i++)
        mesures[i] = DISTANCE_INVALIDE;

    indice = 0;
}

// Filtre a moyenne glissante : uniquement les mesures valides
uint32_t filtrer_distance(uint32_t distance)
{
    uint32_t somme = 0;
    uint32_t compteur = 0;
    int i;

    if (!distance_valide(distance))
        return DISTANCE_INVALIDE;

    mesures[indice] = distance;
    indice = (indice + 1) % NB_MESURES;

    for (i = 0; i < NB_MESURES; i++)
    {
        if (distance_valide(mesures[i]))
        {
            somme += mesures[i];
            compteur++;
        }
    }

    if (compteur == 0)
        return DISTANCE_INVALIDE;

    return (somme + compteur / 2) / compteur;
}

// Affichage de la distance sur HEX2, HEX1 et HEX0
void afficher_distance(uint32_t distance)
{
    if (!distance_valide(distance))
        distance = DIST_MAX_CM;

    IOWR(SEVENSEG_CTRL_BASE, 0, distance % 10);
    IOWR(SEVENSEG_CTRL_BASE, 1, (distance / 10) % 10);
    IOWR(SEVENSEG_CTRL_BASE, 2, (distance / 100) % 10);
}

// Affichage de l'angle sur HEX5, HEX4 et HEX3
void afficher_angle(int angle)
{
    IOWR(SEVENSEG_CTRL_BASE, 3, angle % 10);
    IOWR(SEVENSEG_CTRL_BASE, 4, (angle / 10) % 10);
    IOWR(SEVENSEG_CTRL_BASE, 5, (angle / 100) % 10);
}

// 12 secteurs de 15 degres sur le balayage 0..180.
// A 180 degres, conserver le dernier secteur.
int numero_led(int angle)
{
    int secteur;

    if (angle < 0)
        angle = 0;
    else if (angle > ANGLE_MAX)
        angle = ANGLE_MAX;

    secteur = angle / PAS_SECTEUR_DEG;
    if (secteur >= NB_SECTEURS)
        secteur = NB_SECTEURS - 1;

    return LED_DEBUT + secteur;
}

// Les couleurs representent les obstacles reellement mesures.
// Une absence d'echo n'est pas un obstacle a 400 cm.
uint32_t couleur_distance(uint32_t distance)
{
    if (!distance_valide(distance))
        return LED_ETEINTE;
    if (distance < 30u)
        return LED_ROUGE;
    if (distance < 60u)
        return LED_ORANGE;
    return LED_VERTE;
}

void eteindre_neopixel(void)
{
    int i;

    for (i = 0; i < NB_LED; i++)
    {
        if (couleurs[i] != LED_ETEINTE)
        {
            couleurs[i] = LED_ETEINTE;
            neopixel_a_actualiser = 1;
        }
    }

    led_active = -1;
}

void reset_neopixel(void)
{
    eteindre_neopixel();
    secteur_courant = -1;
    led_deja_allumee = 0;
    neopixel_a_actualiser = 1;
}

// Rearmer l'impulsion uniquement en entrant dans un autre secteur.
// Eteindre l'ancienne LED immediatement en changeant de secteur.
void surveiller_neopixel(int angle, uint32_t maintenant)
{
    int led = numero_led(angle);

    if (led != secteur_courant)
    {
        eteindre_neopixel();
        secteur_courant = led;
        led_deja_allumee = 0;
    }

    if (led_active >= 0 &&
        (uint32_t)(maintenant - instant_led) >= DUREE_LED_MS)
        eteindre_neopixel();
}

// Une seule impulsion par passage dans un secteur, si echo valide.
// Les lectures suivantes du meme secteur ne rallument pas la LED.
void memoriser_neopixel(int angle, uint32_t distance_brute,
                          uint32_t maintenant)
{
    int led = numero_led(angle);
    uint32_t couleur = couleur_distance(distance_brute);

    if (led != secteur_courant || led_deja_allumee ||
        couleur == LED_ETEINTE)
        return;

    eteindre_neopixel();
    couleurs[led] = couleur;
    led_active = led;
    led_deja_allumee = 1;
    instant_led = maintenant;
    neopixel_a_actualiser = 1;
}

// Envoyer les 12 couleurs lorsque l'IP est libre, sans attente bloquante.
// Les 12 LED representent virtuellement les 180 degres.
void actualiser_neopixel(void)
{
    int i;

    if (!neopixel_a_actualiser)
        return;

    if (IORD(EXTENSION_NEOPIXEL_AVALON_0_BASE, REG_COMMANDE_LED) & 1u)
        return;

    for (i = 0; i < NB_LED; i++)
        IOWR(EXTENSION_NEOPIXEL_AVALON_0_BASE, i, couleurs[i]);

    IOWR(EXTENSION_NEOPIXEL_AVALON_0_BASE, REG_COMMANDE_LED, 1u);
    neopixel_a_actualiser = 0;
}

void afficher_terminal(int angle, uint32_t distance_brute,
                       uint32_t distance_affichee, int filtre_actif)
{
    printf("%d deg -> %lu cm", angle, (unsigned long)distance_affichee);

    if (distance_valide(distance_brute))
        printf(" | Brute : %lu cm", (unsigned long)distance_brute);
    else
        printf(" | Brute : 400 cm (sans echo/hors plage)");

    printf(" | Filtre : %s\n", filtre_actif ? "ON" : "OFF");
}

// VGA : framebuffer 160 x 120, RGB565, adressage X-Y.
// La sortie VGA du professeur agrandit chaque pixel en 4 x 4.
#define VGA_LARGEUR 160
#define VGA_HAUTEUR 120
#define VGA_PAS_LIGNE 512u
#define TXT_LARGEUR 80
#define TXT_HAUTEUR 60
#define TXT_PAS_LIGNE 128u
#define RADAR_X 80
#define RADAR_Y 91
#define RADAR_R 74
#define VGA_NOIR 0x0000u
#define VGA_GRILLE 0x0260u
#define VGA_BALAYAGE 0x07E0u
#define VGA_ROUGE 0xF800u
#define VGA_ORANGE 0xFD20u
#define VGA_VERT 0x07E0u

// Deux tableaux en SDRAM : le fond fixe et l'image a transferer.
static uint16_t fond[VGA_HAUTEUR][VGA_LARGEUR];
static uint16_t image[VGA_HAUTEUR][VGA_LARGEUR];
static uint16_t obstacles[ANGLE_MAX + 1];
// cos(angle) * 1024, de 0 a 180 degres : pas de calcul flottant.
static const int16_t cosinus[181] = {
    1024, 1024, 1023, 1023, 1022, 1020, 1018, 1016, 1014, 1011, 1008, 1005, 1002,
    998, 994, 989, 984, 979, 974, 968, 962, 956, 949, 943, 935, 928,
    920, 912, 904, 896, 887, 878, 868, 859, 849, 839, 828, 818, 807,
    796, 784, 773, 761, 749, 737, 724, 711, 698, 685, 672, 658, 644,
    630, 616, 602, 587, 573, 558, 543, 527, 512, 496, 481, 465, 449,
    433, 416, 400, 384, 367, 350, 333, 316, 299, 282, 265, 248, 230,
    213, 195, 178, 160, 143, 125, 107, 89, 71, 54, 36, 18, 0,
    -18, -36, -54, -71, -89, -107, -125, -143, -160, -178, -195, -213, -230,
    -248, -265, -282, -299, -316, -333, -350, -367, -384, -400, -416, -433, -449,
    -465, -481, -496, -512, -527, -543, -558, -573, -587, -602, -616, -630, -644,
    -658, -672, -685, -698, -711, -724, -737, -749, -761, -773, -784, -796, -807,
    -818, -828, -839, -849, -859, -868, -878, -887, -896, -904, -912, -920, -928,
    -935, -943, -949, -956, -962, -968, -974, -979, -984, -989, -994, -998, -1002,
    -1005, -1008, -1011, -1014, -1016, -1018, -1020, -1022, -1023, -1023, -1024, -1024
};

static int sinus_angle(int a)
{
    return cosinus[a <= 90 ? 90 - a : a - 90];
}

static int coord_x(int a, int r)
{
    return RADAR_X + r * cosinus[a] / 1024;
}

static int coord_y(int a, int r)
{
    return RADAR_Y - r * sinus_angle(a) / 1024;
}

static void pixel(int x, int y, uint16_t couleur)
{
    if (x >= 0 && x < VGA_LARGEUR && y >= 0 && y < VGA_HAUTEUR)
        image[y][x] = couleur;
}

// Bresenham : tracer une droite sans flottants.
static void ligne(int x0, int y0, int x1, int y1, uint16_t couleur)
{
    int dx = x1 >= x0 ? x1 - x0 : x0 - x1;
    int dy = y1 >= y0 ? y0 - y1 : y1 - y0;
    int sx = x0 < x1 ? 1 : -1;
    int sy = y0 < y1 ? 1 : -1;
    int err = dx + dy;
    int e;
    while (1)
    {
        pixel(x0, y0, couleur);
        if (x0 == x1 && y0 == y1) break;
        e = 2 * err;
        if (e >= dy) { err += dy; x0 += sx; }
        if (e <= dx) { err += dx; y0 += sy; }
    }
}

static void texte(int x, int y, const char *s)
{
    if (y < 0 || y >= TXT_HAUTEUR || x < 0) return;
    while (*s && x < TXT_LARGEUR)
    {
        IOWR_8DIRECT(VGA_SUBSYSTEM_CHAR_BUF_SUBSYSTEM_ONCHIP_SRAM_BASE,
                     (unsigned)y * TXT_PAS_LIGNE + (unsigned)x,
                     (uint8_t)*s);
        ++s;
        ++x;
    }
}

static void reset_carte(void)
{
    int a;
    for (a = 0; a <= ANGLE_MAX; ++a) obstacles[a] = DISTANCE_INVALIDE;
}

static void initialiser_vga(void)
{
    int x, y, a, d, r;
    for (y = 0; y < VGA_HAUTEUR; ++y)
        for (x = 0; x < VGA_LARGEUR; ++x) image[y][x] = VGA_NOIR;

    for (a = 0; a <= ANGLE_MAX; a += 15)
        ligne(RADAR_X, RADAR_Y, coord_x(a, RADAR_R),
              coord_y(a, RADAR_R), VGA_GRILLE);

    for (d = 100; d <= 400; d += 100)
    {
        r = RADAR_R * d / DIST_MAX_CM;
        for (a = 0; a < ANGLE_MAX; ++a)
            ligne(coord_x(a, r), coord_y(a, r), coord_x(a+1, r),
                  coord_y(a+1, r), VGA_GRILLE);
    }
    for (y = 0; y < VGA_HAUTEUR; ++y)
        for (x = 0; x < VGA_LARGEUR; ++x) fond[y][x] = image[y][x];

    for (y = 0; y < TXT_HAUTEUR; ++y)
        for (x = 0; x < TXT_LARGEUR; ++x)
            IOWR_8DIRECT(VGA_SUBSYSTEM_CHAR_BUF_SUBSYSTEM_ONCHIP_SRAM_BASE,
                         (unsigned)y * TXT_PAS_LIGNE + (unsigned)x, ' ');
    texte(27, 2, "RADAR 2D - DE10 LITE");
    texte(10, 4, "HC-SR04 / NIOS II / VGA - PORTEE 400 CM");
    texte(38, 6, "90");
    texte(10, 11, "135");
    texte(66, 11, "45");
    texte(1, 47, "180");
    texte(75, 47, "0");
    texte(46, 46, "100      200      300      400");
    texte(4, 56, "SW0: filtre   SW1: auto   SW2..SW9: angle manuel");
    texte(4, 58, "Rouge <30 cm | Orange <60 cm | Vert >=60 cm");
    reset_carte();
}

static void afficher_vga(int angle, uint32_t brute, uint32_t distance,
                         int mode_auto, int filtre)
{
    int x, y, a, r, px, py;
    uint16_t couleur;
    char info[80];

    // Reconstituer l'image, sans effacer la grille a l'ecran.
    for (y = 0; y < VGA_HAUTEUR; ++y)
        for (x = 0; x < VGA_LARGEUR; ++x) image[y][x] = fond[y][x];
    ligne(RADAR_X, RADAR_Y, coord_x(angle, RADAR_R),
          coord_y(angle, RADAR_R), VGA_BALAYAGE);
    for (a = 0; a <= ANGLE_MAX; ++a)
    {
        if (!distance_valide(obstacles[a])) continue;
        r = (RADAR_R * obstacles[a] + DIST_MAX_CM/2) / DIST_MAX_CM;
        px = coord_x(a, r);
        py = coord_y(a, r);
        couleur = obstacles[a] < 30u ? VGA_ROUGE :
                  obstacles[a] < 60u ? VGA_ORANGE : VGA_VERT;
        for (y = -1; y <= 1; ++y)
            for (x = -1; x <= 1; ++x) pixel(px+x, py+y, couleur);
    }
    // La SRAM video fait 64 Kio. Dernier pixel : offset 61246.
    // La carte utilise le meme buffer en lecture et ecriture.
    for (y = 0; y < VGA_HAUTEUR; ++y)
        for (x = 0; x < VGA_LARGEUR; ++x)
            IOWR_16DIRECT(ONCHIP_SRAM_BASE,
                          (unsigned)y * VGA_PAS_LIGNE + 2u * (unsigned)x,
                          image[y][x]);

    snprintf(info, sizeof(info), "ANGLE: %3d deg   DISTANCE: %3lu cm   MODE: %-6s   FILTRE: %-3s",
             angle, (unsigned long)distance, mode_auto ? "AUTO" : "MANUEL",
             filtre ? "ON" : "OFF");
    texte(4, 51, info);
    texte(4, 53, distance_valide(brute) ?
          "ECHO: VALIDE                           " :
          "ECHO: ABSENT / HORS PLAGE              ");
}

int main(void)
{
    uint32_t switchs;
    uint32_t distance_brute = DISTANCE_INVALIDE;
    uint32_t distance_affichee = DIST_MAX_CM;
    uint32_t nb_absences = 0;
    uint32_t maintenant;
    uint32_t derniere_lecture = 0;
    uint32_t dernier_tick = 0;
    unsigned long boucles_sans_tick = 0;
    int timer_signale = 0;

    int filtre_actif;
    int ancien_etat_filtre = -1;
    int mode_auto;
    int ancien_mode_auto = -1;
    int angle = 0;
    int ancien_angle = -1;
    int sens = 1;
    int mesure_auto_faite = 0;
    uint32_t instant_consigne = 0;
    uint32_t attente_servo = 0;
    int consigne_servo = -1; // derniere consigne envoyee (-1 : aucune)
    int vga_a_actualiser = 1;

    reset_filtre();
    reset_neopixel();
    afficher_distance(distance_affichee);

    printf("=== MINI PROJET RADAR 2D ===\n");
    printf("SW0 : filtre ; SW1 : automatique\n");
    printf("SW9..SW2 : angle manuel\n");
    printf("AUTO : mesures de 0 a 180 degres, pas de %d degres\n", PAS_AUTO);
    printf("Duree LED : %lu ms ; intervalle lecture : %lu ms\n\n",
           (unsigned long)DUREE_LED_MS, (unsigned long)PERIODE_LECTURE_MS);

    if (alt_ticks_per_second() != 1000u)
    {
        printf("Erreur : INTERVAL_TIMER doit fournir 1000 ticks/s.\n");
        return 1;
    }

    initialiser_vga();

    while (1)
    {
        maintenant = alt_nticks();

        // Diagnostic : un timer bloque empecherait les acquisitions.
        if (maintenant != dernier_tick)
        {
            dernier_tick = maintenant;
            boucles_sans_tick = 0;
            timer_signale = 0;
        }
        else if (!timer_signale && ++boucles_sans_tick >= 1000000ul)
        {
            printf("Diagnostic : INTERVAL_TIMER ne progresse pas. Verifier le BSP et les interruptions.\n");
            timer_signale = 1;
        }

        switchs = IORD_ALTERA_AVALON_PIO_DATA(SLIDER_SWITCHES_BASE);

        filtre_actif = switchs & 0x01u;
        mode_auto = (switchs >> 1) & 0x01u;

        // En entrant en automatique, commencer obligatoirement a 0 degre.
        if (mode_auto != ancien_mode_auto)
        {
            if (mode_auto)
            {
                angle = 0;
                sens = 1;
            }

            ancien_mode_auto = mode_auto;
            ancien_angle = -1;
            mesure_auto_faite = 0;
            reset_filtre();
            reset_neopixel();
            reset_carte();
            vga_a_actualiser = 1;
            // Conserver la distance affichee pendant le changement de mode.
        }

        if (!mode_auto)
        {
            // Mode manuel : SW2 a SW9 donnent directement l'angle
            angle = (switchs >> 2) & 0xFFu;

            if (angle > ANGLE_MAX)
                angle = ANGLE_MAX;
        }
        else if (ancien_angle >= 0 &&
                 mesure_auto_faite &&
                 (uint32_t)(maintenant - derniere_lecture) >= PAUSE_APRES_LECTURE_MS)
        {
            // Avancer uniquement apres la lecture, meme sans echo.
            // Attendre PAUSE_APRES_LECTURE_MS, sans attendre le registre BUSY.
            if (angle >= ANGLE_MAX)
                sens = -1;
            else if (angle <= 0)
                sens = 1;

            angle += sens * PAS_AUTO;

            if (angle > ANGLE_MAX)
                angle = ANGLE_MAX;
            else if (angle < 0)
                angle = 0;
        }

        // Nouvelle consigne : ecriture Avalon uniquement si necessaire
        if (angle != ancien_angle)
        {
            IOWR(EXTENSION_SERVO_AVALON_0_BASE, 0, angle);

            // Temps de deplacement ; position inconnue au demarrage : 180 degres.
            {
                int ecart = consigne_servo < 0 ? ANGLE_MAX : angle - consigne_servo;
                if (ecart < 0)
                    ecart = -ecart;
                attente_servo = STABILISATION_MS +
                                STABILISATION_PAR_DEG_MS * (uint32_t)ecart;
            }
            consigne_servo = angle;
            instant_consigne = maintenant;
            afficher_angle(angle);
            vga_a_actualiser = 1;
            ancien_angle = angle;
            mesure_auto_faite = 0;

            // Conserver la derniere distance au lieu d'afficher FFF.
            if (!mode_auto)
                reset_filtre();
        }

        // Extinction independante des lectures du telemetre.
        surveiller_neopixel(angle, maintenant);

        if (filtre_actif != ancien_etat_filtre)
        {
            reset_filtre();
            ancien_etat_filtre = filtre_actif;
            vga_a_actualiser = 1;
        }

        // En automatique : une seule lecture par position, servo stabilise.
        // En manuel : lectures regulieres, sans stabilisation.
        // Respecter uniquement l'intervalle minimal entre lectures.
        if ((!mode_auto || (!mesure_auto_faite &&
             (uint32_t)(maintenant - instant_consigne) >= attente_servo)) &&
            (uint32_t)(maintenant - derniere_lecture) >= PERIODE_LECTURE_MS)
        {
            derniere_lecture = maintenant;
            distance_brute = IORD(TELEMETRE_US_AVALON_0_BASE, 0);
            if (mode_auto)
            {
                mesure_auto_faite = 1;
                // Rearmer a chaque position, y compris 165 et 180 degres
                // qui utilisent la meme LED.
                led_deja_allumee = 0;
            }

            if (distance_valide(distance_brute))
            {
                nb_absences = 0;

                if (filtre_actif)
                    distance_affichee = filtrer_distance(distance_brute);
                else
                    distance_affichee = distance_brute;
            }
            else
            {
                // Conserver la precedente valeur lors d'une perte breve.
                if (nb_absences < NB_ABSENCES_MAX)
                    nb_absences++;

                // Apres plusieurs lectures sans mesure valide, afficher 400.
                if (nb_absences >= NB_ABSENCES_MAX)
                {
                    distance_affichee = DIST_MAX_CM;
                    reset_filtre();
                }

                // En automatique l'angle a change : ne pas repeter la distance
                // d'une autre direction.
                if (mode_auto)
                    distance_affichee = DIST_MAX_CM;
            }

            afficher_distance(distance_affichee);

            // Cartographie avec echo reel : pas de faux obstacle a 400 cm.
            // Le filtre glissant reste reserve a la distance affichee.
            obstacles[angle] = distance_valide(distance_brute) ?
                              (uint16_t)distance_brute : DISTANCE_INVALIDE;
            vga_a_actualiser = 1;

            // Le NeoPixel utilise la mesure brute du secteur actuel :
            // pas de faux obstacle issu d'une ancienne mesure conservee.
            memoriser_neopixel(angle, distance_brute, maintenant);

            // L'angle est une consigne, pas une position physique mesuree.
            afficher_terminal(angle, distance_brute, distance_affichee,
                               filtre_actif);
        }

        // Transmission independante du servo et du telemetre.
        actualiser_neopixel();
        if (vga_a_actualiser)
        {
            afficher_vga(angle, distance_brute, distance_affichee,
                         mode_auto, filtre_actif);
            vga_a_actualiser = 0;
        }
    }

    return 0;
}
