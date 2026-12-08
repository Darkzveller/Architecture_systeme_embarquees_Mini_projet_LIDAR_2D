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

// TIMER_0 : 1 tick = 1 ms (configuration du BSP)
#define PERIODE_LECTURE_MS 65u
#define STABILISATION_MS   400u
#define PERIODE_AUTO_MS    70u

static uint32_t mesures[NB_MESURES];
static uint32_t indice = 0;

// Verification de la validite d'une distance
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

// Filtre a moyenne glissante
uint32_t filtrer_distance(uint32_t distance)
{
    uint32_t somme = 0;
    uint32_t compteur = 0;
    int i;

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
    {
        IOWR(SEVENSEG_CTRL_BASE, 0, 0xF);
        IOWR(SEVENSEG_CTRL_BASE, 1, 0xF);
        IOWR(SEVENSEG_CTRL_BASE, 2, 0xF);
    }
    else
    {
        IOWR(SEVENSEG_CTRL_BASE, 0, distance % 10);
        IOWR(SEVENSEG_CTRL_BASE, 1, (distance / 10) % 10);
        IOWR(SEVENSEG_CTRL_BASE, 2, (distance / 100) % 10);
    }
}

// Affichage de l'angle sur HEX5, HEX4 et HEX3
void afficher_angle(int angle)
{
    IOWR(SEVENSEG_CTRL_BASE, 3, angle % 10);
    IOWR(SEVENSEG_CTRL_BASE, 4, (angle / 10) % 10);
    IOWR(SEVENSEG_CTRL_BASE, 5, (angle / 100) % 10);
}

void afficher_terminal(int angle, uint32_t distance_brute,
                       uint32_t distance_affichee, int filtre_actif)
{
    printf("%d deg -> ", angle);

    if (distance_valide(distance_affichee))
        printf("%lu cm", (unsigned long)distance_affichee);
    else
        printf("Distance invalide");

    if (distance_valide(distance_brute))
        printf(" | Brute : %lu cm", (unsigned long)distance_brute);
    else
        printf(" | Brute : invalide");

    printf(" | Filtre : %s\n", filtre_actif ? "ON" : "OFF");
}

int main(void)
{
    uint32_t switchs;
    uint32_t distance_brute = DISTANCE_INVALIDE;
    uint32_t distance_affichee = DISTANCE_INVALIDE;
    uint32_t maintenant;
    uint32_t instant_angle = 0;
    uint32_t derniere_lecture = 0;

    int filtre_actif;
    int ancien_etat_filtre = -1;
    int mode_auto;
    int ancien_mode_auto = -1;
    int angle = 0;
    int ancien_angle = -1;
    int sens = 1;

    reset_filtre();

    printf("=== MINI PROJET RADAR 2D ===\n");
    printf("SW0 : filtre ; SW1 : automatique\n");
    printf("SW9..SW2 : angle manuel\n\n");

    if (alt_ticks_per_second() != 1000u)
    {
        printf("Erreur : TIMER_0 doit fournir 1000 ticks/s.\n");
        return 1;
    }

    while (1)
    {
        maintenant = alt_nticks();
        switchs = IORD_ALTERA_AVALON_PIO_DATA(SW_BASE);

        filtre_actif = switchs & 0x01u;
        mode_auto = (switchs >> 1) & 0x01u;

        // Changement de mode : repartir de la position actuelle
        if (mode_auto != ancien_mode_auto)
        {
            if (mode_auto)
                sens = (angle >= ANGLE_MAX) ? -1 : 1;

            ancien_mode_auto = mode_auto;
            ancien_angle = -1;
            reset_filtre();
            afficher_distance(DISTANCE_INVALIDE);
        }

        if (!mode_auto)
        {
            // Mode manuel : SW2 a SW9 donnent directement l'angle
            angle = (switchs >> 2) & 0xFFu;

            if (angle > ANGLE_MAX)
                angle = ANGLE_MAX;
        }
        else if (ancien_angle >= 0 &&
                 (uint32_t)(maintenant - instant_angle) >= PERIODE_AUTO_MS)
        {
            // Balayage continu, independant du telemetre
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

            // En manuel seulement, attendre une position stable.
            // En automatique, conserver la moyenne glissante pendant le balayage.
            if (!mode_auto)
            {
                reset_filtre();
                afficher_distance(DISTANCE_INVALIDE);
            }
        }

        if (filtre_actif != ancien_etat_filtre)
        {
            reset_filtre();
            ancien_etat_filtre = filtre_actif;
        }

        // Acquisition independante : une lecture environ toutes les 65 ms.
        // En manuel, conserver le delai de stabilisation de 400 ms.
        if ((mode_auto ||
             (uint32_t)(maintenant - instant_angle) >= STABILISATION_MS) &&
            (uint32_t)(maintenant - derniere_lecture) >= PERIODE_LECTURE_MS)
        {
            derniere_lecture = maintenant;
            distance_brute = IORD(TELEMETRE_US_AVALON_0_BASE, 0);

            if (filtre_actif)
                distance_affichee = filtrer_distance(distance_brute);
            else
                distance_affichee = distance_brute;

            afficher_distance(distance_affichee);

            // En automatique, l'angle affiche est la consigne actuelle,
            // et non l'angle physique exact au moment de la mesure.
            afficher_terminal(angle, distance_brute, distance_affichee,
                               filtre_actif);
        }
    }

    return 0;
}
