# Lancer depuis le dossier simu dans ModelSim.
onerror {abort}
if {![file isdirectory work]} {vlib work}
vcom -93 ../src/neopixel.vhd
vcom -93 tb_neopixel.vhd
vsim -t 1ps -voptargs=+acc work.TB_NEOPIXEL
add wave -r sim:/TB_NEOPIXEL/*
configure wave -timelineunits us
run -all
wave zoom full
