puts "Simulation script for ModelSim "

vlib work
vcom -93 ../src/telemetre_us_hc_sr04.vhd
vcom -93 tb_telemetre_us_hc_sr04.vhd

vsim -t 1ps -voptargs=+acc TB_TELEMETRE_US_HC_SR04

add wave -radix binary CLK
add wave -radix binary RST_N
add wave -radix binary TRIG
add wave -radix binary ECHO
add wave -radix unsigned DIST_CM

add wave UUT/ETAT
add wave -radix unsigned UUT/CPT_PERIODE
add wave -radix unsigned UUT/CPT_ECHO

run -a
wave zoom full
