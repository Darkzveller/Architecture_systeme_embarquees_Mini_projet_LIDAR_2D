# Lancer depuis le dossier simu dans ModelSim.
onerror {abort}
if {![file isdirectory work]} {vlib work}
vcom -93 ../src/neopixel.vhd
vcom -93 ../src/extension_neopixel_avalon.vhd
vcom -93 tb_extension_neopixel_avalon.vhd
vsim -t 1ps -voptargs=+acc work.TB_EXTENSION_NEOPIXEL_AVALON
add wave -r sim:/TB_EXTENSION_NEOPIXEL_AVALON/*
configure wave -timelineunits us
run -all
wave zoom full
