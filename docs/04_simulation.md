# 4 · Simulation (Icarus Verilog)

## 4.1 Install

| OS | Command |
|---|---|
| Ubuntu / Debian / WSL | `sudo apt-get install iverilog` |
| macOS | `brew install icarus-verilog` |
| Windows (native) | installer from bleyer.org/icarus, or use WSL |

Tested with Icarus Verilog 12.0. Every testbench needs `-g2012`.

## 4.2 Everything at once

```bash
make sim
```

The Makefile copies `vectors/*.hex` into `build/` and runs each simulation there, because the testbenches open `golden_B<B>.hex` from the working folder. Expected output (about 20 s):

```
B=3: 726 vectors, 0 mismatches -> PASS (bit-exact)
B=4: 726 vectors, 0 mismatches -> PASS (bit-exact)
B=5: 726 vectors, 0 mismatches -> PASS (bit-exact)
B=6: 726 vectors, 0 mismatches -> PASS (bit-exact)
frame 0 (beam idx 0, 128 bits): 80404080400000404000004080404080
frame 1 (beam idx 1, 128 bits): 93627180532231405322314093627180
2904 vectors over UART, 0 mismatches -> PASS
uart_top1 B=3: 726 vectors over UART, 0 mismatches -> PASS
uart_top1 B=4: 726 vectors over UART, 0 mismatches -> PASS
uart_top1 B=5: 726 vectors over UART, 0 mismatches -> PASS
uart_top1 B=6: 726 vectors over UART, 0 mismatches -> PASS
```

## 4.3 One step at a time

```bash
mkdir -p build && cp vectors/*.hex build/

# (a) the core, 726 vectors per resolution
for B in 3 4 5 6; do
  iverilog -g2012 -P tb_beam_ctrl.B=$B -o build/sim_B$B sim/tb_beam_ctrl.v rtl/beam_ctrl.v
  (cd build && vvp -n sim_B$B)
done

# (b) the demo wrapper: power-on beam (0 deg), then one button press (+30 deg)
iverilog -g2012 -o build/sim_top sim/tb_top.v rtl/beam_top.v rtl/beam_ctrl.v
(cd build && vvp -n sim_top)

# (c) the UART harness exactly as it runs on the board (4 cores, all 2904 vectors)
iverilog -g2012 -o build/sim_uart sim/tb_uart_top.v rtl/uart_top.v rtl/uart_rx.v rtl/uart_tx.v rtl/beam_ctrl.v
(cd build && vvp -n sim_uart)

# (d) the same at the real 115 200-baud divider (DIV = 234), 10 vectors per file to keep it short
iverilog -g2012 -P tb_uart_top.DIV=234 -P tb_uart_top.NV=10 -o build/sim_uart_234 \
  sim/tb_uart_top.v rtl/uart_top.v rtl/uart_rx.v rtl/uart_tx.v rtl/beam_ctrl.v
(cd build && vvp -n sim_uart_234)

# (e) the single-core resource-table build, one resolution at a time
iverilog -g2012 -P tb_uart_top1.BT=4 -o build/sim_uart1 sim/tb_uart_top1.v rtl/uart_top1.v rtl/uart_rx.v rtl/uart_tx.v rtl/beam_ctrl.v
(cd build && vvp -n sim_uart1)
```

## 4.4 Prove that a PASS means something

A testbench that cannot fail proves nothing. `make negtest` corrupts one expected word in a copy of `golden_B5.hex` and checks that the testbench reports it:

```bash
make negtest
# B=5: 726 vectors, 1 mismatches -> FAIL      <- expected
# negative test OK: the corrupted vector was caught
```

## 4.5 Waveforms

Add these lines inside any testbench's `initial` block, then open `build/wave.vcd` in GTKWave:

```verilog
$dumpfile("wave.vcd");
$dumpvars(0, tb_beam_ctrl);
```

The signals to watch in `tb_beam_ctrl` are `load`, `inc_x`, `valid`, and `phase_bus`, which changes one clock after `load`.
