/*
 * "Hello World" example.
 *
 * This example prints 'Hello from Nios II' to the STDOUT stream. It runs on
 * the Nios II 'standard', 'full_featured', 'fast', and 'low_cost' example
 * designs. It runs with or without the MicroC/OS-II RTOS and requires a STDOUT
 * device in your system's hardware.
 * The memory footprint of this hosted application is ~69 kbytes by default
 * using the standard reference design.
 *
 * For a reduced footprint version of this template, and an explanation of how
 * to reduce the memory footprint for a given application, see the
 * "small_hello_world" template.
 *
 */

// #include <stdio.h>

// int main()
// {
//   printf("pipi!\n");

//   return 0;
// }
//************************************** PARTIE 1.4   **************************************
// #include <stdio.h>
// #include <stdlib.h>
// #include "avalon_pwm_regs.h"
// #include "system.h"
// int main()
// {
//   int rx_char;
//   printf("Application - PWM\n");
//   printf("\nEnter intensity LED between 1 and 4 (0 to exit)\n");
//   pwm_write_period(PWM0_BASE, 0xFF);
//   pwm_write_duty(PWM0_BASE, 0xFF);
//   while (1)
//   {
//     rx_char = getc(stdin);
//     switch (rx_char)
//     {
//     case '4':
//       pwm_write_duty(PWM0_BASE, 0xFF);
//       printf("Intensity level 4\n");
//       break;
//     case '3':
//       pwm_write_duty(PWM0_BASE, 0x80);
//       printf("Intensity level 3\n");
//       break;
//     case '2':
//       pwm_write_duty(PWM0_BASE, 0x30);
//       printf("Intensity level 2\n");
//       break;
//     case '1':
//       pwm_write_duty(PWM0_BASE, 0x10);
//       printf("Intensity level 1\n");
//       break;
//     case '0':
//       printf("\nBye bye ...\n");
//       return 0;
//       break;
//     default:
//       printf("Enter intensity LED between 1 and 4\n");
//       break;
//     }
//   }
//   return 0;
// }

//************************************** PARTIE 1.5   **************************************

// #include <stdio.h>
// #include <stdint.h>
// #include <unistd.h>
// #include "avalon_pwm_regs.h"
// #include "system.h"

// #define PERIOD 249999
// #define STEP   2500
// #define TEMPO  5000

// int main(void)
// {
//     printf("Application - HeartBeat\n");

//     // Configuration de la frequence PWM a 200 Hz
//     pwm_write_period(PWM0_BASE, PERIOD);

//     while (1)
//     {
//         // Augmentation progressive de l'intensite
//         for (int duty = 0; duty < PERIOD + 1; duty += STEP)
//         {
//             pwm_write_duty(PWM0_BASE, duty);
//             usleep(TEMPO);
//         }

//         // Diminution progressive de l'intensite
//         for (int duty = PERIOD + 1; duty > 0; duty -= STEP)
//         {
//             pwm_write_duty(PWM0_BASE, duty);
//             usleep(TEMPO);
//         }
//     }

//     return 0;
// }

//************************************** PARTIE 2   **************************************

#include <stdint.h>
#include "system.h"
static inline void mmio_write32(uint32_t addr, uint32_t data)
{
  *(volatile uint32_t *)addr = data;
}
static inline void hex6_write_digit(int idx, uint8_t nibble)
{
  /* idx = 0..5 ; nibble = 0..15 */
  mmio_write32(SEVENSEG_CTRL_BASE + (uint32_t)(idx * 4u), (uint32_t)(nibble &
                                                                     0x0Fu));
}
int main(void)
{
  /* Afficher "CAFE01" sur HEX5..HEX0 */
  hex6_write_digit(5, 0xC); /* C */
  hex6_write_digit(4, 0xA); /* A */
  hex6_write_digit(3, 0xF); /* F */
  hex6_write_digit(2, 0xE); /* E */
  hex6_write_digit(1, 0x0); /* 0 */
  hex6_write_digit(0, 0x1); /* 1 */
  while (1)
  { /* boucle infinie */
  }
  return 0;
}