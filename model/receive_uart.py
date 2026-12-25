# uart receiver and live plot

import sys
import numpy as np

NBINS = 129
FS = 1000
N = 256

def decode(payload):
    vals = []
    for i in range(NBINS):
        vals.append(int.from_bytes(payload[i * 5:(i + 1) * 5], "big"))
    return np.array(vals, dtype=np.float64)

def read_packet(ser):
    while True:
        b = ser.read(1)
        if len(b) == 0 or b[0] != 0xA5:
            continue
        b = ser.read(1)
        if len(b) == 1 and b[0] == 0x5A:
            break
    seq = ser.read(1)
    payload = ser.read(NBINS * 5)
    if len(seq) != 1 or len(payload) != NBINS * 5:
        return None
    return seq[0], decode(payload)

if __name__ == "__main__":
    import serial
    import matplotlib.pyplot as plt

    port = sys.argv[1] if len(sys.argv) > 1 else "COM3"
    ser = serial.Serial(port, 115200, timeout=1)

    freqs = np.arange(NBINS) * FS / N
    plt.ion()
    fig, ax = plt.subplots()
    line, = ax.semilogy(freqs, np.ones(NBINS))
    ax.set_xlabel("frequency (Hz)")
    ax.set_ylabel("power (averaged over 16 frames)")

    last = None
    while True:
        pkt = read_packet(ser)
        if pkt is None:
            continue
        seq, power = pkt
        if last is not None and seq != (last + 1) % 256:
            print("dropped packet, expected", (last + 1) % 256, "got", seq)
        last = seq
        line.set_ydata(np.maximum(power, 1))
        ax.relim()
        ax.autoscale_view()
        fig.canvas.draw()
        fig.canvas.flush_events()
