# butterfly module test script
from fft_fixed import butterfly_q, make_twiddles
import numpy as np


num_samples = 5000
N = 256 #fft size
wr, wi = make_twiddles(N)
rng = np.random.default_rng(1)
with open("tb/vectors/butterfly.txt", "w") as f:
    for i in range(num_samples):
        ar = rng.integers(-131072, 131072)
        ai = rng.integers(-131072, 131072)
        br = rng.integers(-131072, 131072)
        bi = rng.integers(-131072, 131072)
        k = rng.integers(0, N//2)
        wr_k = wr[k]
        wi_k = wi[k]
        top_r, top_i, bot_r, bot_i = butterfly_q(ar, ai, br, bi, wr_k, wi_k)
        f.write(f"{ar} {ai} {br} {bi} {wr_k} {wi_k} {top_r} {top_i} {bot_r} {bot_i}\n")