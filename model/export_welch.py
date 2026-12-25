# welch accumulator test vectors

import numpy as np
from pipeline import frame_power, N

M = 16
fs = 1000
SCALE = 8000
a_weak = 0.03
dc = 2.0

def write_mem(path, values, width):
    mask = (1 << width) - 1
    digits = (width + 3) // 4
    with open(path, "w") as f:
        for v in values:
            f.write(f"{int(v) & mask:0{digits}x}\n")

t = np.arange(N * M) / fs
rng = np.random.default_rng(1)
noise = 0.1 * rng.standard_normal(N * M)
x = np.sin(2 * np.pi * 50 * t) + a_weak * np.sin(2 * np.pi * 120 * t) + dc + noise
x_int = np.round(x * SCALE).astype(np.int64)

frames = [frame_power(x_int[i * N:(i + 1) * N]) for i in range(M)]
total = np.zeros(129, dtype=np.int64)
for p in frames:
    total += p
average = (total + 8) >> 4

write_mem("tb/vectors/input16.mem", x_int, 16)
write_mem("tb/vectors/welch_in.mem", np.concatenate(frames), 36)
write_mem("tb/vectors/welch_out.mem", average, 36)

print("welch_in lines :", 16 * 129)
print("welch_out lines:", len(average))
print("max frame power:", max(int(p.max()) for p in frames), "(must be < 2**36 =", 2**36, ")")
print("max total      :", int(total.max()), "(must be < 2**40 =", 2**40, ")")
print("bin 0 average  :", int(average[0]))
