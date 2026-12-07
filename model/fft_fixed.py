import numpy as np
from fixed import to_q15
from fft_float import bit_reverse

G=2
LIMIT = 1 << (15 + G)

def make_twiddles(N):
    angle = 2 * np.pi * np.arange(N // 2) / N
    return to_q15(np.cos(angle)), to_q15(-np.sin(angle))

def butterfly_q(ar, ai, br, bi, wr, wi):
    tr = br*wr - bi*wi
    ti = br*wi + bi*wr
    tr = (tr + (1 << 14)) >> 15
    ti = (ti + (1 << 14)) >> 15
    return np.clip(ar + tr + 1 >> 1, -LIMIT, LIMIT-1), np.clip(ai + ti + 1 >> 1, -LIMIT, LIMIT-1), np.clip(ar - tr + 1 >> 1, -LIMIT, LIMIT-1), np.clip(ai - ti + 1 >> 1, -LIMIT, LIMIT-1)

def fft_q(x):
    N = len(x)
    bits = int(np.log2(N))
    wr, wi = make_twiddles(N)
    Ar = np.zeros(N, dtype=np.int64)    # real parts
    Ai = np.zeros(N, dtype=np.int64)    # imaginary parts

    for i in range(N):
        Ar[bit_reverse(i, bits)] = x[i] << G
 
    for stage in range(bits):
        half = 1 << stage
        size = half << 1
        for start in range(0, N, size):
            for j in range(half):
                top = start + j
                bottom = top + half
                k = j << (bits - 1 - stage)
                Ar[top], Ai[top], Ar[bottom], Ai[bottom] = butterfly_q(Ar[top], Ai[top], Ar[bottom], Ai[bottom], wr[k], wi[k])

    return Ar, Ai

if __name__ == "__main__":
    x = np.round(12000 * np.random.default_rng(1).uniform(-1, 1, 256)).astype(np.int64)
    Xr, Xi = fft_q(x)
    ref = (np.fft.fft(x) / 256) * (1 << G)           # the ideal answer, with the same scaling
    error = (Xr + 1j * Xi) - ref
    print(np.max(np.abs(error)))
    signal = np.sum(np.abs(ref) ** 2)
    noise = np.sum(np.abs(error) ** 2)
    sqnr = 10 * np.log10(signal / noise)
    print(sqnr)