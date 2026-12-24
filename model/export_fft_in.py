# Export the FFT input memory preload for bank A.
#
# Output: tb/vectors/fft_in.mem, 256 lines, one 36-bit word per line (9 hex digits).
#   word = {re[17:0], im[17:0]}
#   line number = BIT-REVERSED sample index (the FFT is decimation-in-time)
#   re = cond sample << G (G = 2), im = 0
#
# Run from the repo root:  python model/export_fft_in.py

from fft_float import bit_reverse

N = 256
bits = 8
G = 2


# Same as write_mem in export.py (copied so we do not import export.py,
# which reruns all of its exports at import time).
def write_mem(path, values, width):
    mask = (1 << width) - 1
    digits = (width + 3) // 4
    with open(path, "w") as f:
        for v in values:
            f.write(f"{int(v) & mask:0{digits}x}\n")


# 1) Read tb/vectors/cond.mem: 256 lines of 4 hex digits, 16-bit two's complement.
cond = []
with open("tb/vectors/cond.mem") as f:
    for line in f:
        line = line.strip()
        if not line:
            continue
        v = int(line, 16)
        if v >= 0x8000:          # sign bit set -> negative
            v -= 0x10000
        cond.append(v)
assert len(cond) == N, f"expected {N} samples, got {len(cond)}"

# 2) Place sample i at bit_reverse(i, bits); real part = sample << G, imag = 0.
#    18-bit fields, packed as {re, im}.
MASK18 = (1 << 18) - 1
words = [0] * N
for i in range(N):
    re = (cond[i] << G) & MASK18
    im = 0
    words[bit_reverse(i, bits)] = (re << 18) | im

# 3) Write it out.
write_mem("tb/vectors/fft_in.mem", words, 36)

# 4) Sanity checks.
print("lines written:", len(words))
print("words[0]   =", f"{words[0]:09x}", " (sample 0:", cond[0], ")")
print("words[128] =", f"{words[128]:09x}", " (sample 1:", cond[1], ")")
neg = [i for i in range(N) if cond[i] < 0]
if neg:
    i = neg[0]
    print(f"first negative sample {i} = {cond[i]} -> word at {bit_reverse(i, bits)}:",
          f"{words[bit_reverse(i, bits)]:09x}")
# Every im field must be zero (low 18 bits of each word).
assert all((w & MASK18) == 0 for w in words)
print("all imaginary fields are zero: OK")
