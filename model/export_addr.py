#reference address exporting

G = 2

N = 256
bits = 8

with open("tb/vectors/addr.txt", "w") as f:
    for stage in range(bits):
        half = 1 << stage
        size = half << 1
        for start in range(0, N, size):
            for j in range(half):
                top = start + j
                bottom = top + half
                k = j << (bits - 1 - stage)
                f.write(f"{stage} {top} {bottom} {k}\n")