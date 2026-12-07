import numpy as np
from fixed import to_q15, q15_mult, remove_dc
from fft_fixed import fft_q, G

N = 256
w_q = to_q15(0.5 - 0.5 * np.cos(2 * np.pi * np.arange(N) / N))

def frame_power(frame):
    frame = remove_dc(frame)
    frame = q15_mult(frame, w_q)
    Xr, Xi = fft_q(frame)
    return (Xr**2 + Xi**2)[:129]

if __name__ == "__main__":
    import matplotlib.pyplot as plt

    fs = 1000
    M = 16
    SCALE = 8000     # turns your float signal into sensor-like integers

    a_weak = 0.03
    dc = 2.0
    t = np.arange(N * M) / fs
    rng = np.random.default_rng(1)
    noise = 0.1 * rng.standard_normal(N * M)
    x = np.sin(2 * np.pi * 50 * t) + a_weak * np.sin(2 * np.pi * 120 * t) + dc + noise
    x_int = np.round(x * SCALE).astype(np.int64)

    total = np.zeros(129, dtype=np.int64)
    for i in range(M):  # loop over M frames and add each frame_power into total, like exp_noise.py
        total += frame_power(x_int[i * N : (i + 1) * N])
    average = (total + 8) >> 4  # average = total plus 8, shifted right by 4

    # float version for comparison
    w = 0.5 - 0.5 * np.cos(2 * np.pi * np.arange(N) / N)
    ref = np.zeros(129)
    for k in range(M):
        f = x[k * N : (k + 1) * N]
        ref += np.abs(np.fft.rfft((f - np.mean(f)) * w))**2
    ref = ref / M

    gain = SCALE * (1 << G) / N          # how much the integer chain scales the FFT
    freqs = np.fft.rfftfreq(N, 1 / fs)
    plt.semilogy(freqs, ref, label="float")
    plt.semilogy(freqs, average / gain**2, label="fixed point")
    plt.legend()
    plt.xlabel("frequency (Hz)")
    plt.ylabel("power")
    plt.title("Fixed point (G=2) vs. floating point")
    plt.tight_layout()
    plt.savefig("docs/figures/fixed_vs_float.png", dpi=150)
    plt.show()