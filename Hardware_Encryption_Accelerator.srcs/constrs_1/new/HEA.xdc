# Push Buttons

# BTN0 - Unused
set_property -dict {PACKAGE_PIN K18 IOSTANDARD LVCMOS33} [get_ports {buttons_tri_i[0]}]

# BTN1 - Unused
set_property -dict {PACKAGE_PIN P16 IOSTANDARD LVCMOS33} [get_ports {buttons_tri_i[1]}]

# BTN2 - Decrypt
set_property -dict {PACKAGE_PIN K19 IOSTANDARD LVCMOS33} [get_ports {buttons_tri_i[2]}]

# BTN3 - Encrypt
set_property -dict {PACKAGE_PIN Y16 IOSTANDARD LVCMOS33} [get_ports {buttons_tri_i[3]}]


# PRNG Ring Oscillators

set_property ALLOW_COMBINATORIAL_LOOPS TRUE [get_nets -hierarchical -filter {NAME =~ */Nonce_Generator/ring3*}]

set_property ALLOW_COMBINATORIAL_LOOPS TRUE [get_nets -hierarchical -filter {NAME =~ */Nonce_Generator/ring5*}]

set_property ALLOW_COMBINATORIAL_LOOPS TRUE [get_nets -hierarchical -filter {NAME =~ */Nonce_Generator/ring7*}]