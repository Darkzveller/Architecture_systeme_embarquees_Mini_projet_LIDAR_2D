puts "Simulation script for ModelSim "

vlib work
vcom -93 ../src/telemetre_us_hc_sr04.vhd
vcom -93 ../src/telemetre_us_avalon.vhd
vcom -93 tb_telemetre_us_avalon.vhd

vsim -t 1ps -voptargs=+acc TB_TELEMETRE_US_AVALON

add wave -radix binary CLK
add wave -radix binary RST_N
add wave -radix binary TRIG
add wave -radix binary ECHO
add wave -radix unsigned DIST_CM

add wave -radix binary CHIPSELECT
add wave -radix binary READ_N
add wave -radix unsigned READDATA

add wave UUT/U_TELEMETRE/ETAT
add wave -radix unsigned UUT/U_TELEMETRE/CPT_PERIODE
add wave -radix unsigned UUT/U_TELEMETRE/CPT_ECHO
add wave -radix unsigned UUT/U_TELEMETRE/DISTANCE_BRUTE

run -a
wave zoom full
