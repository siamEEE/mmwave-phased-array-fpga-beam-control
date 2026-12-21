// 27 MHz board oscillator (period 37.037 ns). Used for every build.
create_clock -name clk -period 37.037 -waveform {0 18.518} [get_ports {clk}]
