"""
mock_fpga_test.py -- runs hw_verify.py against a software model of the FPGA,
so the host script can be tested without a board. It replaces pyserial's
Serial class with an object that answers each 5-byte command the way
uart_top.v does (same integer arithmetic as rtl/beam_ctrl.v).

    python host/mock_fpga_test.py          -> expect TOTAL: 2904 vectors, 0 mismatches
"""
import os
import sys
import types

F = 16


def beam_words(ix, iy, amp_mode, B):
    """Bit-exact model of beam_ctrl: returns (phase_bus, amp_bus) as integers."""
    ph = ap = 0
    for n in range(4):
        for m in range(4):
            k = n * 4 + m
            acc = (-(m * ix + n * iy)) % (1 << F)
            rnd = (acc + (1 << (F - B - 1))) % (1 << F)
            ph |= (rnd >> (F - B)) << (k * B)
            e = ((m in (0, 3)) + (n in (0, 3))) if amp_mode else 0
            ap |= e << (k * 2)
    return ph, ap


class FakeFPGA:
    def __init__(self, *a, **k):
        self.buf = b""

    def write(self, c):
        B, am = c[0] & 7, (c[0] >> 4) & 1
        ix, iy = c[1] << 8 | c[2], c[3] << 8 | c[4]
        p, a = beam_words(ix, iy, am, B)
        self.buf = ((p << 32) | a).to_bytes(16, "big")

    def read(self, n):
        r, self.buf = self.buf[:n], self.buf[n:]
        return r

    def reset_input_buffer(self):
        pass

    def close(self):
        pass


if __name__ == "__main__":
    sys.modules["serial"] = types.SimpleNamespace(Serial=FakeFPGA)
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    import hw_verify
    hw_verify.time.sleep = lambda s: None
    out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "build")
    os.makedirs(out, exist_ok=True)
    sys.exit(hw_verify.main(["MOCK", "--log", os.path.join(out, "mock_hw_log.txt")]))
