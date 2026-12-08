puts "Simulation IP Servomoteur - partie 2.2"
if {![file isdirectory work]} {vlib work}
vcom -93 ../src/servomoteur.vhd
vcom -93 tb_servomoteur.vhd
vsim -t 1ps -voptargs=+acc work.TB_SERVOMOTEUR
add wave -radix binary sim:/TB_SERVOMOTEUR/CLK
add wave -radix binary sim:/TB_SERVOMOTEUR/RESET_N
add wave -radix unsigned sim:/TB_SERVOMOTEUR/POSITION
add wave -radix binary sim:/TB_SERVOMOTEUR/COMMANDE
add wave -radix unsigned sim:/TB_SERVOMOTEUR/UUT/POSITION_MEM
add wave -radix unsigned sim:/TB_SERVOMOTEUR/UUT/NB_IMPULSION
add wave -radix unsigned sim:/TB_SERVOMOTEUR/UUT/CPT_PERIODE
run -all
wave zoom full
