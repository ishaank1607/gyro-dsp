import numpy as np
from fixed import to_q15
from fft_float import bit_reverse

def make_twiddles(N):
    angle = 2 * np.pi * np.arange(N // 2) / N
    return to_q15(np.cos(angle)), to_q15(-np.sin(angle))

def butterfly_q(ar, ai, br, bi, wr, wi):
    tr = br*wr - bi*wi
    ti = br*wi + bi*wr
    tr = ((tr + (1 << 14)) >> 15, -32768, 32767)
    ti = ((ti + (1 << 14)) >> 15, -32768, 32767)
    return np.clip(ar + tr + 1 >> 1, -32768, 32767), np.clip(ai + ti + 1 >> 1, -32768, 32767), np.clip(ar - tr + 1 >> 1, -32768, 32767), np.clip(ai - ti + 1 >> 1, -32768, 32767)
    
if __name__ == "__main__":
    wr, wi = make_twiddles(256)
    print(wr[0], wi[0], wr[64], wi[64])
    print(butterfly_q(10000, 0, 10000, 0, wr[64], wi[64]))