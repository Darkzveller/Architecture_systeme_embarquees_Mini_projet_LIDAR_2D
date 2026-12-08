# A lancer depuis le dossier simu (ModelSim / Quartus 18.1).
onerror {abort}
if {![file isdirectory work]} {vlib work}
vcom -93 ../src/servomoteur.vhd
vcom -93 ../src/extension_servo_avalon.vhd
vcom -93 tb_extension_servo_avalon.vhd
vsim -t 1ps -voptargs=+acc work.TB_EXTENSION_SERVO_AVALON
add wave -divider "Bus Avalon"
add wave -radix binary sim:/TB_EXTENSION_SERVO_AVALON/CLK
add wave -radix binary sim:/TB_EXTENSION_SERVO_AVALON/RESET_N
add wave -radix binary sim:/TB_EXTENSION_SERVO_AVALON/CHIPSELECT
add wave -radix binary sim:/TB_EXTENSION_SERVO_AVALON/WRITE_N
add wave -radix unsigned sim:/TB_EXTENSION_SERVO_AVALON/WRITEDATA
add wave -radix unsigned sim:/TB_EXTENSION_SERVO_AVALON/UUT/POSITION_REG
add wave -divider "Generation PWM"
add wave -radix unsigned sim:/TB_EXTENSION_SERVO_AVALON/UUT/U_SERVO/POSITION_MEM
add wave -radix unsigned sim:/TB_EXTENSION_SERVO_AVALON/UUT/U_SERVO/NB_IMPULSION
add wave -radix unsigned sim:/TB_EXTENSION_SERVO_AVALON/UUT/U_SERVO/CPT_PERIODE
add wave -radix binary sim:/TB_EXTENSION_SERVO_AVALON/COMMANDE
configure wave -timelineunits ms
run -all
wave zoom full
