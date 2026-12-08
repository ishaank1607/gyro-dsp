import os
import numpy as np
from fixed import q15_mult, remove_dc
from fft_fixed import fft_q, make_twiddles
from pipeline import w_q

def write_mem(path, values, width):
    mask = (1 << width) - 1
    digits = (width + 3) // 4          # hex characters needed
    with open(path, "w") as f:
        for v in values:
            v = int(v) & mask  # keep only the low `width` bits of int(v), using & and mask
            f.write(f"{v:0{digits}x}\n")  # f.write that as hex, padded to `digits`, followed by "\n"

os.makedirs("rtl/mem", exist_ok=True)
os.makedirs("tb/vectors", exist_ok=True)

N = 256
SCALE = 8000
fs = 1000
a_weak = 0.03
dc = 2.0
t = np.arange(N) / fs
rng = np.random.default_rng(1)
noise = 0.1 * rng.standard_normal(N)
x = np.sin(2 * np.pi * 50 * t) + a_weak * np.sin(2 * np.pi * 120 * t) + dc + noise
x_int = np.round(x * SCALE).astype(np.int64)
cond = q15_mult(remove_dc(x_int), w_q)
Xr, Xi = fft_q(cond)
power = (Xr**2 + Xi**2)[:129]
wr, wi = make_twiddles(N)
write_mem("rtl/mem/window.mem", w_q, 16)
write_mem("rtl/mem/tw_re.mem", wr, 16)
write_mem("rtl/mem/tw_im.mem", wi, 16)
write_mem("tb/vectors/fft_re.mem", Xr, 18)
write_mem("tb/vectors/fft_im.mem", Xi, 18)
write_mem("tb/vectors/power.mem", power, 36)
write_mem("tb/vectors/input.mem", x_int, 16)
write_mem("tb/vectors/cond.mem", cond, 16)