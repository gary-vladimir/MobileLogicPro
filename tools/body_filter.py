"""Makes the Body filter of the app from two recordings of the same performance: the cable of the guitar and a microphone in front of the guitar.

Usage: python tools/body_filter.py cable.wav mic.wav
Both files are mono, 48 kHz, and start at the same moment. The result is DSP/Sources/DSP/BodyFilter.swift.
"""
import sys
import warnings
import numpy as np
from scipy import signal as sg
from scipy.io import wavfile
from scipy.linalg import solve_toeplitz

RATE = 48000
TAPS = 2048
NFFT = 16384
# Seconds of the recording that the filter does not learn from. They give the score of the filter.
HELD_OUT = [(60, 90), (260, 290)]
OUTPUT = "DSP/Sources/DSP/BodyFilter.swift"


def read(path):
    with warnings.catch_warnings():
        warnings.simplefilter("ignore")
        rate, data = wavfile.read(path)
    if rate != RATE or data.ndim != 1:
        sys.exit(f"{path}: the file must be mono at 48 kHz.")
    return data.astype(np.float64) / 32768


def third_octave_average(power):
    total = np.concatenate([[0], np.cumsum(power)])
    low = np.searchsorted(frequency, frequency / 2 ** (1 / 6))
    high = np.maximum(np.searchsorted(frequency, frequency * 2 ** (1 / 6)), low + 1)
    return (total[high] - total[low]) / (high - low)


def spectrum(signal):
    """Long-term spectrum of the parts that the filter learns from."""
    return third_octave_average(sum(sg.welch(signal[a:b], RATE, nperseg=NFFT)[1] for a, b in learn))


def fade_end(taps):
    taps[-TAPS // 8:] *= np.hanning(TAPS // 4)[TAPS // 8:]
    return taps


cable, mic = read(sys.argv[1]), read(sys.argv[2])
count = min(len(cable), len(mic))
cable, mic = cable[:count], mic[:count]
frequency = np.fft.rfftfreq(NFFT, 1 / RATE)

# The sound needs time to reach the mic. The mic signal moves earlier by this time, so the filter starts when the sound arrives and adds no latency.
cross_spectrum = sg.csd(cable, mic, RATE, nperseg=NFFT)[1]
phase = np.where((frequency > 150) & (frequency < 6000), cross_spectrum / np.maximum(np.abs(cross_spectrum), 1e-20), 0)
lag = int(np.abs(np.fft.irfft(phase)[:960]).argmax())
mic = np.concatenate([mic[lag:], np.zeros(lag)])
print(f"The mic is {lag / RATE * 1000:.2f} ms later than the cable.")

held_out = [(a * RATE, b * RATE) for a, b in HELD_OUT if b * RATE < count]
edges = [0] + [edge for part in held_out for edge in part] + [count - RATE]
learn = list(zip(edges[::2], edges[1::2]))

# Least-squares filter: the taps that make the filtered cable signal as close to the mic signal as possible.
auto, cross = np.zeros(TAPS), np.zeros(TAPS)
for a, b in learn:
    size = 1 << int(np.ceil(np.log2(b - a + TAPS)))
    transform = np.fft.rfft(cable[a:b], size)
    auto += np.fft.irfft(np.abs(transform) ** 2)[:TAPS]
    cross += np.fft.irfft(np.conj(transform) * np.fft.rfft(mic[a:b], size))[:TAPS]
auto[0] *= 1.001
exact = fade_end(solve_toeplitz(auto, cross))
estimate = sg.fftconvolve(cable, exact)[:count]
if held_out:
    error = sum(np.sum((mic[a:b] - estimate[a:b]) ** 2) for a, b in held_out)
    print(f"On the held-out parts the filter explains {1 - error / sum(np.sum(mic[a:b] ** 2) for a, b in held_out):.0%} of the mic signal.")

# The least-squares filter is too quiet in the ranges where it cannot predict the mic, mainly the treble. This gain gives the output the long-term spectrum of the mic. It is limited to 12 dB and has minimum phase, so it adds no latency.
gain_db = np.clip(10 * np.log10(spectrum(mic) / spectrum(estimate)), 0, 12)
safe = np.maximum(frequency, 1)
gain_db *= np.clip(np.log2(safe / 60), 0, 1) * np.clip(2 * np.log2(16000 / safe), 0, 1)
cepstrum = np.fft.irfft(gain_db / 20 * np.log(10), NFFT)
cepstrum[1:NFFT // 2] *= 2
cepstrum[NFFT // 2 + 1:] = 0
taps = fade_end(sg.fftconvolve(exact, np.fft.irfft(np.exp(np.fft.rfft(cepstrum)), NFFT))[:TAPS])

# Same loudness as the cable, so the Body slider does not change the level. The polarity that fits the cable loses the least level at 50 %.
body = sg.fftconvolve(cable, taps)[:count]
taps *= np.sqrt(np.sum(cable ** 2) / np.sum(body ** 2)) * (1 if np.sum(cable * body) >= 0 else -1)
body = sg.fftconvolve(cable, taps)[:count]
print(f"Level at 50 %: {10 * np.log10(np.sum((0.5 * cable + 0.5 * body) ** 2) / np.sum(cable ** 2)):+.1f} dB relative to the cable.")
response = 20 * np.log10(np.abs(np.fft.rfft(taps, NFFT)))
print(f"Largest gain: {response.max():+.1f} dB at {frequency[response.argmax()]:.0f} Hz.")

rows = [", ".join(f"{value:.8g}" for value in taps[i:i + 8]) for i in range(0, TAPS, 8)]
with open(OUTPUT, "w") as file:
    file.write("/// Made by tools/body_filter.py from a recording of the guitar. Do not edit.\n")
    file.write("enum BodyFilter {\n")
    file.write("    /// Impulse response at 48 kHz from the cable of the guitar to a microphone in front of the guitar.\n")
    file.write("    static let taps: [Float] = [\n")
    file.write("".join(f"        {row},\n" for row in rows))
    file.write("    ]\n}\n")
print(f"Wrote {TAPS} taps to {OUTPUT}.")
