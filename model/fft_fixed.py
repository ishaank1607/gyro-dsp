import numpy as np
from fixed import to_q15
from fft_float import bit_reverse

def make_twiddles(N):
    angle = 2 * np.pi * np.arange(N // 2) / N
    return to_q15(np.cos(angle)), to_q15(-np.sin(angle))

def butterfly_q(ar, ai, br, bi, wr, wi):
    # t = W * b (complex multiply):
    #     tr = br*wr - bi*wi
    #     ti = br*wi + bi*wr
    #     round each and shift right 15, like q15_mult
    # four outputs: ar+tr, ai+ti, ar-tr, ai-ti
    #     halve each (add 1, shift right 1) and saturate with np.clip

if __name__ == "__main__":
    wr, wi = make_twiddles(256)
    print(wr[0], wi[0], wr[64], wi[64])
    print(butterfly_q(10000, 0, 10000, 0, wr[64], wi[64]))