# 5 · FPGA build and board test (Tang Nano 9K)

**Hardware:** Sipeed Tang Nano 9K (GW1NR-LV9QN88PC6/I5, 27 MHz crystal, on-board BL702 USB-JTAG/UART) and a USB-C cable. Nothing else is needed: no RF parts are connected.

**Software:** Gowin EDA (the free Education edition supports the GW1NR-9), Python 3 with `pyserial`.

There are three builds. Use the right one for each purpose:

| Build | Top module | Files | Purpose |
|---|---|---|---|
| Verification | `uart_top` | `beam_ctrl.v uart_rx.v uart_tx.v uart_top.v` + `uart_top.cst` + `tangnano9k.sdc` | replay all 2904 golden vectors on the board |
| Resource table | `uart_top1` (B = 3, 4, 5, 6) | `beam_ctrl.v uart_rx.v uart_tx.v uart_top1.v` + `uart_top.cst` + `tangnano9k.sdc` | LUT / ALU / register / f<sub>max</sub> per resolution |
| Demo | `beam_top` | `beam_ctrl.v beam_top.v` + `beam_top.cst` + `tangnano9k.sdc` + `vectors/beams.hex` | button-stepped beams, serial frame on three pins |

## 5.1 Create the project

1. **File → New → FPGA Design Project.** Choose series **GW1NR**, device **GW1NR-9C**, package **QFN88P**, speed **C6/I5**. The part number is `GW1NR-LV9QN88PC6/I5`.
2. **Add Files.** Add the files from the table above. Do *not* add anything from `sim/`.
3. **Set the top module.** In the *Hierarchy* tab, right-click the top module and choose **Set As Top Module**. Alternatively, use *Process → Synthesize → Configuration → Top Module/Entity*. Gowin menus vary by version.
4. *(only if P&R reports a dual-purpose pin)* Go to **Project → Configuration → Place & Route → Dual-Purpose Pin** and tick the matching "use as regular IO" box.

## 5.2 Build

Run **Synthesize**, then **Place & Route**, from the *Process* tab. There should be no errors and timing should be met at 27 MHz (37.037 ns).

## 5.3 Program

1. Open **Programmer**, choose **SRAM Program**, and select `impl/pnr/<project>.fs`.
2. Click **Program/Configure**. All six LEDs go off while the board waits for the PC.
3. **Close Programmer** so that it releases the USB port.

## 5.4 Run the board test (verification build)

Find the port. On Windows, open *Device Manager → Ports (COM & LPT)*; the board shows two ports, so note both. On Linux, look for `/dev/ttyUSB0` and `/dev/ttyUSB1`.

```bash
pip install -r host/requirements.txt
python host/hw_verify.py COM5              # or /dev/ttyUSB1; if it times out, try the other port
```

The LEDs flicker as vectors are answered. Expected ending (about 9 s):

```
B=3: 726 vectors, 0 mismatches
B=4: 726 vectors, 0 mismatches
B=5: 726 vectors, 0 mismatches
B=6: 726 vectors, 0 mismatches
TOTAL: 2904 vectors, 0 mismatches -> PASS (bit-exact on hardware)
```

A log is written to `hw_log.txt`. Copy it into `results/hardware/` to keep it with the repository.

| Symptom | Cause |
|---|---|
| `timeout, got 0 of 16 bytes` | wrong COM port, board not programmed, Programmer still open, or `uart_rx`/`uart_tx` swapped in the `.cst` |
| runs but reports MISMATCH | the build does not match the vector files: check B and the top module |

To test the host script without a board, run `make mock` (or `python host/mock_fpga_test.py`). It replaces the serial port with a software model of `uart_top`.

## 5.5 Resource table (Table III)

For each B in 3, 4, 5, 6:

1. In `uart_top1.v`, set `parameter integer B = <B>,`.
2. Run Synthesize and Place & Route.
3. In the **Place & Route Report**, open *Resource Usage Summary* and record Logic (LUT and ALU split), Register, BSRAM and DSP. In the hierarchy view, read the row for `u_ctrl` to get the core alone.
4. In the **Timing Analysis Report**, open *Max Frequency Summary* and record f<sub>max</sub> for `clk`.
5. *(optional)* Program the build and run `python host/hw_verify.py COM5 <B>`. This tests that exact build and writes `hw_log_B<B>.txt`.

Reference values are in [guide 3, §3.6](03_rtl_walkthrough.md#36-measured-cost-gowin-eda-gw1nr-lv9qn88pc6i5) and in `results/hardware/README.md`.

## 5.6 Demo build

Put `vectors/beams.hex` in the Gowin project folder, because `$readmemh` reads it at synthesis. After programming, the LEDs show beam index 0. Each press of S1 moves to the next beam (0°, +30°, −30°, +45°, −45°, +60°, −60°) and sends a 128-bit frame (B = 6) on `sclk`/`sdo`/`le`. These three pins are unconstrained in `beam_top.cst`. Assign them to header pins before connecting a logic analyser.

## 5.7 Pin summary

| Signal | Pin | Bank voltage |
|---|---:|---|
| `clk` (27 MHz) | 52 | 3.3 V |
| `uart_tx` (FPGA → PC) | 17 | 3.3 V |
| `uart_rx` (PC → FPGA) | 18 | 3.3 V |
| `btn_n` (S1) | 3 | 1.8 V |
| `led_n[0..5]` | 10, 11, 13, 14, 15, 16 | 1.8 V |
