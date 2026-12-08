create_clock -name CLK50 -period 20.000 [get_ports {MAX10_CLK1_50}]
# Entrees asynchrones vers les premiers etages de synchronisation.
set_false_path -from [get_ports {SW[*] KEY[0]}]
# Sorties sans horloge externe associee.
set_false_path -to [get_ports {LEDR[*] GPIO[2]}]
