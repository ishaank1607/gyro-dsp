# Export test vectors for the Welch accumulator.
#   tb/vectors/welch_in.mem  : 16 frames x 129 bins of per-frame power, 36-bit hex, frame by frame
#   tb/vectors/welch_out.mem : the 129 averaged bins, (total + 8) >> 4, 36-bit hex
#
# Uses the same 16-frame signal as model/pipeline.py.
# Run from the repo root:  python model/export_welch.py

import numpy as np
from pipeline import frame_power, N

M = 16
fs = 1000
SCALE = 8000
a_weak = 0.03
dc = 2.0


# Same as write_mem in export.py (copied so we do not import export.py, which reruns all exports).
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

frames = [frame_power(x_int[i * N:(i + 1) * N]) for i in range(M)]   # 16 arrays of 129
total = np.zeros(129, dtype=np.int64)
for p in frames:
    total += p
average = (total + 8) >> 4

write_mem("tb/vectors/welch_in.mem", np.concatenate(frames), 36)
write_mem("tb/vectors/welch_out.mem", average, 36)

print("welch_in lines :", 16 * 129)
print("welch_out lines:", len(average))
print("max frame power:", max(int(p.max()) for p in frames), "(must be < 2**36 =", 2**36, ")")
print("max total      :", int(total.max()), "(must be < 2**40 =", 2**40, ")")
print("bin 0 average  :", int(average[0]))
