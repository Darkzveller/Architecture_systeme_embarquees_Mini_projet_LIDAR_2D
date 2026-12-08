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
#define PAS_AUTO          15

// TIMER_0 : 1 tick = 1 ms (configuration du BSP)
#define PERIODE_LECTURE_MS 65u
#define STABILISATION_MS   400u
#define PERIODE_AUTO_MS    550u
#define NB_ABSENCES_MAX    3u

// NeoPixel : 12 registres RGB + registre commande/statut
#define NB_LED              12
#define NB_SECTEURS          12
#define PAS_SECTEUR_DEG     (ANGLE_MAX / NB_SECTEURS)
#define LED_DEBUT            0
#define STABILISATION_AUTO_MS 250u

#if LED_DEBUT < 0 || LED_DEBUT + NB_SECTEURS > NB_LED
#error "Selection des LED hors limites"
#endif
#define DUREE_LED_MS        300u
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

int main(void)
{
    uint32_t switchs;
    uint32_t distance_brute = DISTANCE_INVALIDE;
    uint32_t distance_affichee = DIST_MAX_CM;
    uint32_t nb_absences = 0;
    uint32_t maintenant;
    uint32_t instant_angle = 0;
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
    int premiere_mesure_auto = 1;

    reset_filtre();
    reset_neopixel();
    afficher_distance(distance_affichee);

    printf("=== MINI PROJET RADAR 2D ===\n");
    printf("SW0 : filtre ; SW1 : automatique\n");
    printf("SW9..SW2 : angle manuel\n");
    printf("AUTO : mesures obligatoires a 0, 15, ..., 180 degres\n\n");

    if (alt_ticks_per_second() != 1000u)
    {
        printf("Erreur : TIMER_0 doit fournir 1000 ticks/s.\n");
        return 1;
    }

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
            printf("Diagnostic : TIMER_0 ne progresse pas. Verifier le BSP et les interruptions.\n");
            timer_signale = 1;
        }

        switchs = IORD_ALTERA_AVALON_PIO_DATA(SW_BASE);

        filtre_actif = switchs & 0x01u;
        mode_auto = (switchs >> 1) & 0x01u;

        // En entrant en automatique, commencer obligatoirement a 0 degre.
        if (mode_auto != ancien_mode_auto)
        {
            if (mode_auto)
            {
                angle = 0;
                sens = 1;
                premiere_mesure_auto = 1;
            }

            ancien_mode_auto = mode_auto;
            ancien_angle = -1;
            mesure_auto_faite = 0;
            reset_filtre();
            reset_neopixel();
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
                 (uint32_t)(maintenant - instant_angle) >= PERIODE_AUTO_MS &&
                 (uint32_t)(maintenant - derniere_lecture) >= DUREE_LED_MS)
        {
            // Avancer uniquement apres la lecture, meme sans echo.
            // Le NeoPixel ne peut pas bloquer le balayage.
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
            afficher_angle(angle);
            ancien_angle = angle;
            instant_angle = maintenant;
            mesure_auto_faite = 0;

            // En manuel, attendre une position stable.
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
        }

        // En automatique : une seule lecture par position de mesure.
        // En manuel : lectures regulieres apres stabilisation.
        if (((mode_auto && !mesure_auto_faite &&
              (uint32_t)(maintenant - instant_angle) >=
                  (premiere_mesure_auto ? STABILISATION_MS : STABILISATION_AUTO_MS)) ||
             (!mode_auto &&
              (uint32_t)(maintenant - instant_angle) >= STABILISATION_MS)) &&
            (uint32_t)(maintenant - derniere_lecture) >= PERIODE_LECTURE_MS)
        {
            derniere_lecture = maintenant;
            distance_brute = IORD(TELEMETRE_US_AVALON_0_BASE, 0);
            if (mode_auto)
            {
                mesure_auto_faite = 1;
                premiere_mesure_auto = 0;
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
            }

            afficher_distance(distance_affichee);

            // Le NeoPixel utilise la mesure brute du secteur actuel :
            // pas de faux obstacle issu d'une ancienne mesure conservee.
            memoriser_neopixel(angle, distance_brute, maintenant);

            // L'angle est une consigne, pas une position physique mesuree.
            afficher_terminal(angle, distance_brute, distance_affichee,
                               filtre_actif);
        }

        // Transmission independante du servo et du telemetre.
        actualiser_neopixel();
    }

    return 0;
}
