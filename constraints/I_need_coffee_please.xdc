# ============================================================
# Pin constraints for coffee_board (top module)
# All I/O are LVCMOS33. LEDs, segments and digit enables are active-high.
# ============================================================

# ============================================================
# 1. Clock and reset
# ============================================================
set_property -dict {PACKAGE_PIN P17 IOSTANDARD LVCMOS33} [get_ports {clk}]
set_property -dict {PACKAGE_PIN P15 IOSTANDARD LVCMOS33} [get_ports {reset}]

# 100 MHz: period 10 ns
create_clock -name sys_clk -period 10.000 [get_ports {clk}]


# ============================================================
# 2. Ingredient refill DIP switches
# dip[0]: DIP7, water
# dip[1]: DIP6, coffee
# dip[2]: DIP5, milk
# ============================================================
set_property -dict {PACKAGE_PIN T5 IOSTANDARD LVCMOS33} [get_ports {dip[0]}]
set_property -dict {PACKAGE_PIN T3 IOSTANDARD LVCMOS33} [get_ports {dip[1]}]
set_property -dict {PACKAGE_PIN R3 IOSTANDARD LVCMOS33} [get_ports {dip[2]}]


# ============================================================
# 3. Machine select and ice switches
# switch[0]: SW0, Machine 1
# switch[1]: SW1, Machine 2
# switch[2]: SW2, Machine 3
# switch[3]: SW7, ice fill
# ============================================================
set_property -dict {PACKAGE_PIN P5 IOSTANDARD LVCMOS33} [get_ports {switch[0]}]
set_property -dict {PACKAGE_PIN P4 IOSTANDARD LVCMOS33} [get_ports {switch[1]}]
set_property -dict {PACKAGE_PIN P3 IOSTANDARD LVCMOS33} [get_ports {switch[2]}]
set_property -dict {PACKAGE_PIN R1 IOSTANDARD LVCMOS33} [get_ports {switch[3]}]


# ============================================================
# 4. Five-way push buttons (raw inputs, debounced in coffee_btn)
# press_btn[0]: S0, right
# press_btn[1]: S1, down
# press_btn[2]: S2, center
# press_btn[3]: S3, left
# press_btn[4]: S4, up
# ============================================================
set_property -dict {PACKAGE_PIN R11 IOSTANDARD LVCMOS33} [get_ports {press_btn[0]}]
set_property -dict {PACKAGE_PIN R17 IOSTANDARD LVCMOS33} [get_ports {press_btn[1]}]
set_property -dict {PACKAGE_PIN R15 IOSTANDARD LVCMOS33} [get_ports {press_btn[2]}]
set_property -dict {PACKAGE_PIN V1  IOSTANDARD LVCMOS33} [get_ports {press_btn[3]}]
set_property -dict {PACKAGE_PIN U4  IOSTANDARD LVCMOS33} [get_ports {press_btn[4]}]


# ============================================================
# 5. LEDs (1 = on)
# led[0] = LED1 ... led[15] = LED16
# led[9:0]  : brewing progress bar
# led[15:10]: ice dispenser track
# ============================================================
set_property -dict {PACKAGE_PIN F6 IOSTANDARD LVCMOS33} [get_ports {led[0]}]
set_property -dict {PACKAGE_PIN G4 IOSTANDARD LVCMOS33} [get_ports {led[1]}]
set_property -dict {PACKAGE_PIN G3 IOSTANDARD LVCMOS33} [get_ports {led[2]}]
set_property -dict {PACKAGE_PIN J4 IOSTANDARD LVCMOS33} [get_ports {led[3]}]
set_property -dict {PACKAGE_PIN H4 IOSTANDARD LVCMOS33} [get_ports {led[4]}]
set_property -dict {PACKAGE_PIN J3 IOSTANDARD LVCMOS33} [get_ports {led[5]}]
set_property -dict {PACKAGE_PIN J2 IOSTANDARD LVCMOS33} [get_ports {led[6]}]
set_property -dict {PACKAGE_PIN K2 IOSTANDARD LVCMOS33} [get_ports {led[7]}]
set_property -dict {PACKAGE_PIN K1 IOSTANDARD LVCMOS33} [get_ports {led[8]}]
set_property -dict {PACKAGE_PIN H6 IOSTANDARD LVCMOS33} [get_ports {led[9]}]
set_property -dict {PACKAGE_PIN H5 IOSTANDARD LVCMOS33} [get_ports {led[10]}]
set_property -dict {PACKAGE_PIN J5 IOSTANDARD LVCMOS33} [get_ports {led[11]}]
set_property -dict {PACKAGE_PIN K6 IOSTANDARD LVCMOS33} [get_ports {led[12]}]
set_property -dict {PACKAGE_PIN L1 IOSTANDARD LVCMOS33} [get_ports {led[13]}]
set_property -dict {PACKAGE_PIN M1 IOSTANDARD LVCMOS33} [get_ports {led[14]}]
set_property -dict {PACKAGE_PIN K3 IOSTANDARD LVCMOS33} [get_ports {led[15]}]


# ============================================================
# 6. Left seven-segment display: digit enables (1 = on)
# enable_left[0] = leftmost digit, matching coffee_display
# ============================================================
set_property -dict {PACKAGE_PIN G2 IOSTANDARD LVCMOS33} [get_ports {enable_left[0]}]
set_property -dict {PACKAGE_PIN C2 IOSTANDARD LVCMOS33} [get_ports {enable_left[1]}]
set_property -dict {PACKAGE_PIN C1 IOSTANDARD LVCMOS33} [get_ports {enable_left[2]}]
set_property -dict {PACKAGE_PIN H1 IOSTANDARD LVCMOS33} [get_ports {enable_left[3]}]


# ============================================================
# 7. Right seven-segment display: digit enables (1 = on)
# ============================================================
set_property -dict {PACKAGE_PIN G1 IOSTANDARD LVCMOS33} [get_ports {enable_right[0]}]
set_property -dict {PACKAGE_PIN F1 IOSTANDARD LVCMOS33} [get_ports {enable_right[1]}]
set_property -dict {PACKAGE_PIN E1 IOSTANDARD LVCMOS33} [get_ports {enable_right[2]}]
set_property -dict {PACKAGE_PIN G6 IOSTANDARD LVCMOS33} [get_ports {enable_right[3]}]


# ============================================================
# 8. Left seven-segment display: segments (1 = on)
# [0]=a, [1]=b, [2]=c, [3]=d, [4]=e, [5]=f, [6]=g
# ============================================================
set_property -dict {PACKAGE_PIN B4 IOSTANDARD LVCMOS33} [get_ports {sevenseg_left[0]}]
set_property -dict {PACKAGE_PIN A4 IOSTANDARD LVCMOS33} [get_ports {sevenseg_left[1]}]
set_property -dict {PACKAGE_PIN A3 IOSTANDARD LVCMOS33} [get_ports {sevenseg_left[2]}]
set_property -dict {PACKAGE_PIN B1 IOSTANDARD LVCMOS33} [get_ports {sevenseg_left[3]}]
set_property -dict {PACKAGE_PIN A1 IOSTANDARD LVCMOS33} [get_ports {sevenseg_left[4]}]
set_property -dict {PACKAGE_PIN B3 IOSTANDARD LVCMOS33} [get_ports {sevenseg_left[5]}]
set_property -dict {PACKAGE_PIN B2 IOSTANDARD LVCMOS33} [get_ports {sevenseg_left[6]}]


# ============================================================
# 9. Right seven-segment display: segments (1 = on)
# [0]=a, [1]=b, [2]=c, [3]=d, [4]=e, [5]=f, [6]=g
# ============================================================
set_property -dict {PACKAGE_PIN D4 IOSTANDARD LVCMOS33} [get_ports {sevenseg_right[0]}]
set_property -dict {PACKAGE_PIN E3 IOSTANDARD LVCMOS33} [get_ports {sevenseg_right[1]}]
set_property -dict {PACKAGE_PIN D3 IOSTANDARD LVCMOS33} [get_ports {sevenseg_right[2]}]
set_property -dict {PACKAGE_PIN F4 IOSTANDARD LVCMOS33} [get_ports {sevenseg_right[3]}]
set_property -dict {PACKAGE_PIN F3 IOSTANDARD LVCMOS33} [get_ports {sevenseg_right[4]}]
set_property -dict {PACKAGE_PIN E2 IOSTANDARD LVCMOS33} [get_ports {sevenseg_right[5]}]
set_property -dict {PACKAGE_PIN D2 IOSTANDARD LVCMOS33} [get_ports {sevenseg_right[6]}]
