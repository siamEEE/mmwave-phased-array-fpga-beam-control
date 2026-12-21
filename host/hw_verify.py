"""
hw_verify.py -- replay golden_B3..B6.hex through the Tang Nano 9K over UART
and check that the FPGA returns exactly the expected phase and amplitude words.

Usage (from the repository root):
    python host/hw_verify.py COM5              (Windows, all four B -> uart_top build)
    python host/hw_verify.py COM5 4            (only B = 4 -> uart_top1 build with B = 4)
    python host/hw_verify.py /dev/ttyUSB1      (Linux)
    python host/hw_verify.py COM5 --vectors path/to/folder

Protocol (must match rtl/uart_top.v):
    PC -> FPGA  5 bytes : {amp_mode<<4 | B}, inc_x hi, inc_x lo, inc_y hi, inc_y lo
    FPGA -> PC 16 bytes : phase_bus (zero-extended to 96 bits) then amp_bus (32 bits),
                          most significant byte first
"""
import argparse
import os
import sys
import time

BAUD      = 115200     # must match DIV = 234 in uart_top.v (27 MHz / 115200)
REPLY_LEN = 16         # bytes returned per vector
HERE      = os.path.dirname(os.path.abspath(__file__))


def load_vectors(folder, B):
    with open(os.path.join(folder, f"golden_B{B}.hex")) as f:
        return [ln.split() for ln in f if ln.strip()]


def run_file(ser, folder, B, log):
    errors = 0
    rows = load_vectors(folder, B)
    for i, t in enumerate(rows):
        ix, iy, am = int(t[0], 16), int(t[1], 16), int(t[2])
        exp_p, exp_a = int(t[3], 16), int(t[4], 16)

        ser.write(bytes([((am & 1) << 4) | B, ix >> 8, ix & 0xFF, iy >> 8, iy & 0xFF]))
        reply = ser.read(REPLY_LEN)
        if len(reply) != REPLY_LEN:
            print(f"B={B} vec {i}: timeout, got {len(reply)} of {REPLY_LEN} bytes")
            print("  -> wrong COM port, board not programmed, or tx/rx pins swapped")
            sys.exit(1)

        got = int.from_bytes(reply, "big")
        got_p, got_a = got >> 32, got & 0xFFFFFFFF
        if got_p != exp_p or got_a != exp_a:
            errors += 1
            msg = f"MISMATCH B={B} vec {i}: got {got_p:X} {got_a:08X}  exp {exp_p:X} {exp_a:08X}"
            log.write(msg + "\n")
            if errors <= 5:
                print(msg)
    return len(rows), errors


def main(argv=None):
    ap = argparse.ArgumentParser(description="Bit-exact board check of beam_ctrl over UART")
    ap.add_argument("port", help="serial port, e.g. COM5 or /dev/ttyUSB1")
    ap.add_argument("B", nargs="?", type=int, choices=[3, 4, 5, 6],
                    help="test one resolution only (uart_top1 build)")
    ap.add_argument("--vectors", default=os.path.join(HERE, "..", "vectors"),
                    help="folder with golden_B*.hex (default: ../vectors)")
    ap.add_argument("--log", default=None, help="log file (default: hw_log[_B<B>].txt)")
    a = ap.parse_args(argv)

    import serial                      # pip install pyserial
    b_list = [a.B] if a.B else [3, 4, 5, 6]
    log_name = a.log or ("hw_log.txt" if len(b_list) > 1 else f"hw_log_B{b_list[0]}.txt")

    ser = serial.Serial(a.port, BAUD, timeout=1.0)
    time.sleep(0.2)                # let the USB bridge settle
    ser.reset_input_buffer()       # discard any junk from power-up
    time.sleep(0.02)               # > 10 ms: FPGA drops any half-received command

    total = bad = 0
    t0 = time.time()
    with open(log_name, "w") as log:
        for B in b_list:
            n, e = run_file(ser, a.vectors, B, log)
            print(f"B={B}: {n} vectors, {e} mismatches")
            log.write(f"B={B}: {n} vectors, {e} mismatches\n")
            total += n
            bad += e
        verdict = "PASS (bit-exact on hardware)" if bad == 0 else "FAIL"
        summary = f"TOTAL: {total} vectors, {bad} mismatches -> {verdict}  [{time.time()-t0:.1f} s]"
        print(summary)
        log.write(summary + "\n")
    ser.close()
    return 0 if bad == 0 else 1


if __name__ == "__main__":
    sys.exit(main())
