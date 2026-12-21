"""Makes the Mic enhance profile of the app from two recordings of the same singing: a studio microphone and a karaoke microphone, at the same time.

Usage: python tools/mic_profile.py studio.wav karaoke.wav
Both files are mono at 48 kHz and start at the same moment. The result is DSP/Sources/DSP/MicProfile.swift.
"""
import sys
import warnings
import numpy as np
from scipy import signal as sg
from scipy.io import wavfile

RATE = 48000
OUTPUT = "DSP/Sources/DSP/MicProfile.swift"
# The bands of the equalizer and of the noise reduction: third octaves from 125 Hz to 12.7 kHz.
FREQUENCIES = 1000 * 2 ** (np.arange(-9, 12) / 3)
Q = 1 / (2 ** (1 / 6) - 2 ** (-1 / 6))
# The karaoke microphone has no voice below 100 Hz and above 12 kHz, only hiss and hum.
HIGH_PASS = 100
LOW_PASS = 12000
# Above this frequency the karaoke microphone gives hiss alone, also while the singer sings. Its level gives the level of the hiss in every band.
HISS_FREQUENCY = 15000
HISS_TIME = 1.0
# Each band measures its level over this time, and at least over 2 periods of its bandwidth, so the level of the hiss is steady.
ENVELOPE_TIME = 0.005
# Noise reduction: a band whose level is less than THRESHOLD dB above its hiss gets SLOPE dB quieter for each dB below, to at most FLOOR dB.
THRESHOLD = 8.3
SLOPE = 4.0
FLOOR = -24.0
ATTACK = 0.002
RELEASE = 0.08
# Above 2 kHz the karaoke microphone has more hiss than voice in many moments. There the equalizer gives the band the level of the studio microphone, but at most BRIGHTER dB more than the filter that fits the hiss and the voice together.
BRIGHTER = 6.0
FRAME = 960


def read(path):
    with warnings.catch_warnings():
        warnings.simplefilter("ignore")
        rate, data = wavfile.read(path)
    if rate != RATE or data.ndim != 1:
        sys.exit(f"{path}: the file must be mono at 48 kHz.")
    return data.astype(np.float64) / (32768 if data.dtype == np.int16 else 1)


def biquad(kind, frequency, q, gain_db=0.0):
    """Coefficients b0, b1, b2, a1, a2 as DSP/Sources/DSP/Biquad.swift makes them."""
    a = 10 ** (gain_db / 40)
    w = 2 * np.pi * frequency / RATE
    cos_w, alpha = np.cos(w), np.sin(w) / (2 * q)
    n, d = {
        "highPass": ([(1 + cos_w) / 2, -(1 + cos_w), (1 + cos_w) / 2], [1 + alpha, -2 * cos_w, 1 - alpha]),
        "lowPass": ([(1 - cos_w) / 2, 1 - cos_w, (1 - cos_w) / 2], [1 + alpha, -2 * cos_w, 1 - alpha]),
        "bandPass": ([alpha, 0, -alpha], [1 + alpha, -2 * cos_w, 1 - alpha]),
        "peak": ([1 + alpha * a, -2 * cos_w, 1 - alpha * a], [1 + alpha / a, -2 * cos_w, 1 - alpha / a]),
    }[kind]
    return np.array(n) / d[0], np.array(d) / d[0]


def cascade(filters, x):
    for b, a in filters:
        x = sg.lfilter(b, a, x)
    return x


def frames(x):
    count = len(x) // FRAME
    return 10 * np.log10(np.mean(x[:count * FRAME].reshape(count, FRAME) ** 2, axis=1) + 1e-20)


# Butterworth filters of order 4 and 8, as MicEnhance.swift makes them.
FIXED = [biquad("highPass", HIGH_PASS, q) for q in (0.5412, 1.3066)] + [biquad("lowPass", LOW_PASS, q) for q in (0.5098, 0.6013, 0.9000, 2.5629)]
HISS_FILTER = [biquad("highPass", HISS_FREQUENCY, q) for q in (0.5412, 1.3066)]

studio, karaoke = read(sys.argv[1]), read(sys.argv[2])

# The karaoke microphone is wireless and sends its sound later. The studio signal moves later by this time, so the two signals match.
window = slice(0, min(len(studio), len(karaoke), 60 * RATE))
correlation = sg.correlate(karaoke[window], studio[window], mode="full", method="fft")
middle = len(studio[window]) - 1
lag = int(np.argmax(np.abs(correlation[middle:middle + RATE // 5])))
count = (min(len(studio), len(karaoke) - lag) // FRAME) * FRAME
studio, aligned = studio[:count], karaoke[lag:lag + count]
print(f"The karaoke microphone is {lag / RATE * 1000:.1f} ms later than the studio microphone.")

# Parts where an input clips teach nothing about the microphones.
clipped = (np.abs(studio) >= 0.99) | (np.abs(aligned) >= 0.99)
clipped = np.convolve(clipped, np.ones(RATE // 10 + 1), "same") > 0
studio_used, karaoke_used = np.where(clipped, 0, studio), np.where(clipped, 0, aligned)

level = frames(aligned)
floor = np.percentile(level, 10)
# Digital silence at the start of a recording is not hiss.
quiet = (level < floor + 3) & (level > floor - 10)
# Long pauses: quiet frames with 200 ms of quiet frames before and 60 ms after. They hold no end and no start of a word.
pause = quiet.copy()
for d in range(1, 11):
    pause[d:] &= quiet[:-d]
for d in range(1, 4):
    pause[:-d] &= quiet[d:]
singing = level > floor + 25
mask = np.repeat(singing, FRAME)
print(f"The karaoke microphone is {10 * np.log10(np.mean(studio[mask] ** 2) / np.mean(aligned[mask] ** 2)):.1f} dB quieter than the studio microphone.")
print(f"{pause.sum() * FRAME / RATE:.1f} seconds of long pauses, {singing.sum() * FRAME / RATE:.1f} seconds of singing.")

# Tone: the filter that makes the karaoke signal most like the studio signal (least squares), and the ratio of the two spectra.
frequency, karaoke_power = sg.welch(karaoke_used, RATE, nperseg=8192)
studio_power = sg.welch(studio_used, RATE, nperseg=8192)[1]
cross = sg.csd(karaoke_used, studio_used, RATE, nperseg=8192)[1]


def third_octaves(power):
    return np.array([power[(frequency >= f * 2 ** (-1 / 6)) & (frequency < f * 2 ** (1 / 6))].mean() for f in FREQUENCIES])


fit = 10 * np.log10(third_octaves(np.abs(cross / karaoke_power) ** 2))
ratio = 10 * np.log10(third_octaves(studio_power) / third_octaves(karaoke_power))
target = np.where(FREQUENCIES < 2000, fit, np.minimum(ratio, fit + BRIGHTER))
target -= np.median(target)


def response(gains):
    filters = [biquad("peak", f, Q, g) for f, g in zip(FREQUENCIES, gains)] + FIXED
    h = np.prod([sg.freqz(b, a, FREQUENCIES, fs=RATE)[1] for b, a in filters], axis=0)
    return 20 * np.log10(np.abs(h))


# The bands overlap, so each band gain moves the level at the next centers. A few corrections give the target at every center.
gains = target.copy()
for _ in range(8):
    gains += target - response(gains)

# Hiss: the level of each band in the long pauses, relative to the level above 15 kHz. The quietest half of the pauses leaves out the sounds of the room, which the studio microphone also hears.
steps = 1 - np.exp(-1 / (RATE * np.maximum(ENVELOPE_TIME, 2 * Q / FREQUENCIES)))
hiss_power = cascade(HISS_FILTER, karaoke) ** 2
moments = np.concatenate([np.arange(i * FRAME, (i + 1) * FRAME, 32) for i in np.where(pause)[0]]) + lag
hiss = []
for f, step in zip(FREQUENCIES, steps):
    band = cascade([biquad("bandPass", f, Q)] * 2, karaoke)
    levels = np.sort(sg.lfilter([step], [1, step - 1], band ** 2)[moments])
    hiss.append(np.mean(levels[:len(levels) // 2]) / np.mean(hiss_power[moments]))

# The same loudness as without Mic enhance (K-weighting of ITU-R BS.1770), so the button does not change the level.
weighting = [(np.array([1.53512486, -2.69169619, 1.19839281]), np.array([1, -1.69065929, 0.73248077])), (np.array([1.0, -2.0, 1.0]), np.array([1, -1.99004745, 0.99007225]))]
enhanced = cascade([biquad("peak", f, Q, g) for f, g in zip(FREQUENCIES, gains)] + FIXED, aligned)
output_gain = np.sqrt(np.mean(cascade(weighting, aligned)[mask] ** 2) / np.mean(cascade(weighting, enhanced)[mask] ** 2))

print("Band     Equalizer  Hiss")
for f, g, h in zip(FREQUENCIES, gains, hiss):
    print(f"{f:7.0f} Hz {g:+6.1f} dB {10 * np.log10(h):+6.1f} dB")
print(f"Output gain: {20 * np.log10(output_gain):+.1f} dB.")


def floats(values):
    return ", ".join(f"{v:.6g}" for v in values)


with open(OUTPUT, "w") as file:
    file.write(f"""/// Made by tools/mic_profile.py from two recordings of the same singing: a studio microphone and a karaoke microphone. Do not edit.
enum MicProfile {{
    /// Center frequency of each band in Hz: third octaves from 125 Hz to 12.7 kHz.
    static let frequencies: [Float] = [{floats(FREQUENCIES)}]
    /// Q of the filters of the bands: a third octave.
    static let q: Float = {Q:.6g}
    /// Gain of each band in dB that gives the karaoke microphone the tone of the studio microphone.
    static let gains: [Float] = [{floats(gains)}]
    /// Power of the hiss in each band, relative to the power of the hiss above `hissFrequency`.
    static let hiss: [Float] = [{floats(hiss)}]
    /// Seconds over which each band measures its level.
    static let envelopeTimes: [Float] = [{floats(np.maximum(ENVELOPE_TIME, 2 * Q / FREQUENCIES))}]
    /// The karaoke microphone has no voice below `highPass` and above `lowPass`, in Hz.
    static let highPass: Float = {HIGH_PASS}
    static let lowPass: Float = {LOW_PASS}
    /// Above this frequency in Hz the karaoke microphone gives hiss alone. Its level, measured over `hissTime` seconds, gives the level of the hiss in each band.
    static let hissFrequency: Float = {HISS_FREQUENCY}
    static let hissTime: Float = {HISS_TIME}
    /// A band whose level is less than `threshold` dB above its hiss gets `slope` dB quieter for each dB below, to at most `floor` dB.
    static let threshold: Float = {THRESHOLD}
    static let slope: Float = {SLOPE}
    static let floor: Float = {FLOOR}
    /// Seconds for a band to open and to close.
    static let attack: Float = {ATTACK}
    static let release: Float = {RELEASE}
    /// Linear gain that keeps the loudness of the voice.
    static let outputGain: Float = {output_gain:.6g}
    /// Seconds that the karaoke microphone comes later than the studio microphone: the time of its wireless link.
    static let delay: Float = {lag / RATE:.6g}
}}
""")
print(f"Wrote {OUTPUT}.")
