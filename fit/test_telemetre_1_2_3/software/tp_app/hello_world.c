#include <stdio.h>
#include <stdint.h>
#include <unistd.h>

#include "system.h"
#include "io.h"
#include "altera_avalon_pio_regs.h"

#define DIST_MIN_CM       2
#define DIST_MAX_CM       400
#define DISTANCE_INVALIDE 1023

#define NB_MESURES        4
#define PERIODE_US        60000

// Tableau contenant les dernieres mesures
static uint32_t mesures[NB_MESURES];
static uint32_t indice = 0;


// Verification de la validite d'une distance
int distance_valide(uint32_t distance)
{
    return (distance >= DIST_MIN_CM &&
            distance <= DIST_MAX_CM);
}


// Reinitialisation du filtre
void reset_filtre(void)
{
    int i;

    for (i = 0; i < NB_MESURES; i++)
    {
        mesures[i] = DISTANCE_INVALIDE;
    }

    indice = 0;
}


// Filtre a moyenne glissante
uint32_t filtrer_distance(uint32_t distance)
{
    uint32_t somme = 0;
    uint32_t compteur = 0;
    int i;

    // Enregistrement de la nouvelle mesure
    mesures[indice] = distance;

    indice = (indice + 1) % NB_MESURES;

    // Moyenne des mesures valides uniquement
    for (i = 0; i < NB_MESURES; i++)
    {
        if (distance_valide(mesures[i]))
        {
            somme += mesures[i];
            compteur++;
        }
    }

    if (compteur == 0)
    {
        return DISTANCE_INVALIDE;
    }

    // Moyenne avec arrondi
    return (somme + compteur / 2) / compteur;
}


// Affichage decimal de la distance
void afficher_distance(uint32_t distance)
{
    uint32_t unites;
    uint32_t dizaines;
    uint32_t centaines;

    if (!distance_valide(distance))
    {
        // Affichage FFF si mesure invalide
        IOWR(SEVENSEG_CTRL_BASE, 0, 0xF);
        IOWR(SEVENSEG_CTRL_BASE, 1, 0xF);
        IOWR(SEVENSEG_CTRL_BASE, 2, 0xF);
    }
    else
    {
        unites    = distance % 10;
        dizaines  = (distance / 10) % 10;
        centaines = (distance / 100) % 10;

        IOWR(SEVENSEG_CTRL_BASE, 0, unites);
        IOWR(SEVENSEG_CTRL_BASE, 1, dizaines);
        IOWR(SEVENSEG_CTRL_BASE, 2, centaines);
    }

    // Afficheurs non utilises
    IOWR(SEVENSEG_CTRL_BASE, 3, 0);
    IOWR(SEVENSEG_CTRL_BASE, 4, 0);
    IOWR(SEVENSEG_CTRL_BASE, 5, 0);
}


int main(void)
{
    uint32_t distance_brute;
    uint32_t distance_affichee;

    uint32_t filtre_actif;
    uint32_t ancien_etat_filtre = 0;

    uint32_t compteur_terminal = 0;

    reset_filtre();

    printf("=== MINI PROJET RADAR 2D ===\n");
    printf("SW0 = 0 : filtre desactive\n");
    printf("SW0 = 1 : filtre active\n\n");

    while (1)
    {
        // Lecture du switch SW0
        filtre_actif =
            IORD_ALTERA_AVALON_PIO_DATA(SW_BASE) & 0x01;

        // Detection d'un changement de mode
        if (filtre_actif != ancien_etat_filtre)
        {
            reset_filtre();

            if (filtre_actif)
            {
                printf("Filtre active\n");
            }
            else
            {
                printf("Filtre desactive\n");
            }

            ancien_etat_filtre = filtre_actif;
        }

        // Lecture de la distance via Avalon
        distance_brute =
            IORD(TELEMETRE_US_AVALON_0_BASE, 0);

        // Selection du mode de fonctionnement
        if (filtre_actif)
        {
            distance_affichee =
                filtrer_distance(distance_brute);
        }
        else
        {
            distance_affichee = distance_brute;
        }

        // Mise a jour des afficheurs
        afficher_distance(distance_affichee);

        // Affichage terminal toutes les 4 iterations
        compteur_terminal++;

        if (compteur_terminal >= 4)
        {
            printf("Brute : %lu cm | ",
                   (unsigned long)distance_brute);

            if (distance_valide(distance_affichee))
            {
                printf("Affichee : %lu cm | ",
                       (unsigned long)distance_affichee);
            }
            else
            {
                printf("Mesure invalide | ");
            }

            printf("Filtre : %s\n",
                   filtre_actif ? "ON" : "OFF");

            compteur_terminal = 0;
        }

        usleep(PERIODE_US);
    }

    return 0;
}