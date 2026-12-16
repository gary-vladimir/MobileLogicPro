"""Makes the drum sounds of the app from the sample libraries in samples/ (see README, Drum sounds).

Each sound has velocity layers (recordings at one playing strength, soft first) and round robins (several recordings of one strength). For each file the script mixes the sources of one hit, and sox tunes, filters and compresses it, adds reverb where the sound needs it, and writes mono 16-bit WAV at 48 kHz: App/Drums/<sound>_<layer>_<round robin>.wav.
All files of one sound get the same gain, so the soft layers stay softer than the loud ones.
"""
import glob
import math
import os
import re
import shutil
import subprocess

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SAMPLES = os.path.join(ROOT, "samples")
NAKED = os.path.join(SAMPLES, "NakedDrums/Wilkinson Audio/Naked Drums")
OUT = os.path.join(ROOT, "App/Drums")
IDIO = "VCSL/Idiophones/Struck Idiophones"
MEMB = "VCSL/Membranophones/Struck Membranophones"
TEMP = os.path.join(ROOT, ".build/drums")
RR_NAMES = ["one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten"]

SHELL_RR = 4
CYMBAL_RR = 2


def naked(key, mics, round_robins):
    """Layers of a Naked Drums articulation. Each file is a list of (path, gain in dB), one for each microphone."""
    per_mic = {group: naked_files(group, key) for group in mics}
    layer_count = min(len(f) for f in per_mic.values())
    layers = []
    for layer in range(1, layer_count + 1):
        count = min(round_robins, min(len(f[layer]) for f in per_mic.values()))
        layers.append([[(per_mic[g][layer][rr], gain) for g, gain in mics.items()] for rr in range(count)])
    return layers


def naked_files(group, key):
    """{velocity layer: [file of each round robin]} for one microphone group of Naked Drums."""
    def read(path):
        with open(os.path.join(NAKED, "Data", path)) as f:
            return f.read()
    for block in read(f"group/{group}.txt").split("<group>")[1:]:
        if f"key=${key}\n" not in block + "\n":
            continue
        text = read(f"file/{re.search(r'file/(\w+)\.txt', block).group(1)}.txt")
        layers = int(re.search(r"region/v(\d)\.txt", block).group(1))
        mic = re.search(r"\$MIC (\S+)", text).group(1)
        art = re.search(r"\$ART (\S+)", text).group(1)
        vels = re.findall(r"\$VEL\d (\d+)", text)
        codes = re.findall(r"\$CODE_\d+ (\S+)", text)
        return {
            layer: [os.path.join(NAKED, "Samples", f"{mic}_{art}_{vels[layer - 1]}_{RR_NAMES[rr]}-{codes[rr * layers + layer - 1]}.flac")
                    for rr in range(len(codes) // layers)]
            for layer in range(1, layers + 1)
        }
    raise SystemExit(f"{key} not in {group}")


def files(*layers):
    """Layers from glob patterns: one list of patterns for each layer, soft first. Each match is a round robin."""
    result = []
    for patterns in layers:
        paths = sorted(p for pattern in patterns for p in glob.glob(os.path.join(SAMPLES, pattern)))
        if not paths:
            raise SystemExit(f"no file for {patterns}")
        result.append([[(p, 0)] for p in paths])
    return result


def layered(a, b, gain_b):
    """Plays sound b with sound a: each file of a gets a round robin of b."""
    b = b + [b[-1]] * (len(a) - len(b))
    return [[f + [(b_layer[i % len(b_layer)][0][0], gain_b)] for i, f in enumerate(layer)] for layer, b_layer in zip(a, b)]


KICK = {"kick_in": 0, "kick_sub": -3, "kick_oh": -6, "kick_cr": -6}
SNARE = {"snare_top1": 0, "snare_bot": -9, "snare_oh": -4, "snare_cr": -4}
SIDE = {"snare_top1": 0, "snare_oh": -3, "snare_cr": -6}
HATS = {"hats_di": -3, "hats_oh": 0, "hats_cr": -6}


def tom(n):
    return {f"tom{n}_di": 0, f"tom{n}_oh": -4, f"tom{n}_cr": -4}


def cymbal(name, close=None):
    mics = {f"{name}_oh": 0, f"{name}_cr": -6}
    if close:
        mics[close] = -6
    return mics


COMPRESS = "compand 0.002,0.15 6:-70,-70,-20,-20,0,-13 3"
TOM_FX = f"equalizer 400 1q -4 equalizer 3k 1q +2 {COMPRESS} reverb 60 50 100 100 10 -8 trim 0 2.5 fade t 0 2.5 0.8"
CYMBAL_FX = "highpass 300 trim 0 4.5 fade t 0 4.5 2"
PERC_FX = "highpass 80 reverb 30 50 40 100 0 -10"

# Sound: (layers, sox effects, peak level in dB of the loudest file).
SOUNDS = {
    "kick": (naked("KEY_KICK", KICK, SHELL_RR),
             "highpass 30 equalizer 60 1q +4 equalizer 350 1q -4 equalizer 4k 1q +2 compand 0.002,0.1 6:-70,-70,-20,-20,0,-12 2 reverb 20 50 30 100 0 -10 trim 0 1.0 fade t 0 1.0 0.2", -1),
    "kick_tight": (naked("KEY_KICK", {"kick_in": 0, "kick_oh": -8}, SHELL_RR),
                   "highpass 45 equalizer 70 1q +2 equalizer 350 1q -5 equalizer 3k 1q +4 compand 0.002,0.08 6:-70,-70,-20,-20,0,-12 2 trim 0 0.45 fade t 0 0.45 0.15", -1),
    "snare": (naked("KEY_SNR1", SNARE, SHELL_RR),
              "pitch -150 highpass 60 equalizer 180 1q +3 equalizer 900 1.5q -3 equalizer 5k 1q +2 compand 0.002,0.12 6:-70,-70,-20,-20,0,-15 4 reverb 80 40 100 100 20 -2 trim 0 2.5 fade t 0 2.5 0.8", -1),
    "snare_dry": (naked("KEY_SNR1", SNARE, SHELL_RR),
                  "highpass 80 equalizer 200 1q +2 equalizer 5k 1q +3 compand 0.002,0.1 6:-70,-70,-20,-20,0,-14 3 reverb 25 50 40 100 0 -10 trim 0 0.8 fade t 0 0.8 0.3", -1),
    "crossstick": (naked("KEY_SIDE", SIDE, SHELL_RR),
                   "highpass 100 reverb 40 50 60 100 10 -10 trim 0 1.0 fade t 0 1.0 0.3", -6),
    "clap_snare": (layered(naked("KEY_SNR1", SNARE, SHELL_RR), files([f"{IDIO}/Claps/Clap_rr*.wav"]), -2),
                   "highpass 80 equalizer 200 1q +2 equalizer 1k 1q -3 compand 0.002,0.12 6:-70,-70,-20,-20,0,-15 3 reverb 70 40 100 100 20 -4 trim 0 2.0 fade t 0 2.0 0.8", -1),
    "hat": (naked("KEY_HH_TGH", HATS, SHELL_RR), "highpass 300 trim 0 0.5 fade t 0 0.5 0.2", -8),
    "hat_half": (naked("KEY_HH_HLF", HATS, CYMBAL_RR), "highpass 300 trim 0 1.5 fade t 0 1.5 0.8", -8),
    "hat_open": (naked("KEY_HH_OPN", HATS, CYMBAL_RR), "highpass 300 trim 0 3 fade t 0 3 1.5", -8),
    "hat_pedal": (naked("KEY_HH_PDL", HATS, SHELL_RR), "highpass 300 trim 0 0.5 fade t 0 0.5 0.2", -8),
    "tom_high": (naked("KEY_TOM1", tom(1), SHELL_RR), f"pitch -100 {TOM_FX}", -2),
    "tom_mid": (naked("KEY_TOM3", tom(3), SHELL_RR), f"pitch -300 {TOM_FX}", -2),
    "tom_low": (naked("KEY_TOM4", tom(4), SHELL_RR), f"pitch -170 {TOM_FX}", -2),
    "tom_floor": (naked("KEY_TOM5", tom(5), SHELL_RR), f"pitch -100 {TOM_FX}", -2),
    "crash": (naked("KEY_CRS1_EDG", cymbal("crash1"), CYMBAL_RR), CYMBAL_FX, -6),
    "crash2": (naked("KEY_CRS2_EDG", cymbal("crash2"), CYMBAL_RR), CYMBAL_FX, -6),
    "ride": (naked("KEY_RD_BOW", cymbal("ride", "ride_di"), CYMBAL_RR), "highpass 300 trim 0 4 fade t 0 4 2", -9),
    "ride_bell": (naked("KEY_RD_BEL", cymbal("ride", "ride_di"), CYMBAL_RR), "highpass 300 trim 0 4 fade t 0 4 2", -9),
    "splash": (naked("KEY_SPL1", cymbal("splash1"), CYMBAL_RR), "highpass 300 trim 0 2.5 fade t 0 2.5 1.2", -7),
    "china": (naked("KEY_CHN1", cymbal("china1"), CYMBAL_RR), CYMBAL_FX, -8),
    "tambourine": (files([f"{IDIO}/Tambourine 1/Tamb1_Hit_v1_*.wav", f"{IDIO}/Tambourine 2/Tamb2_Hit_v1_*.wav"],
                         [f"{IDIO}/Tambourine 1/Tamb1_Hit_v2_*.wav", f"{IDIO}/Tambourine 2/Tamb2_Hit_v2_*.wav"]),
                   "highpass 400 compand 0.002,0.1 6:-70,-70,-20,-20,0,-10 2 reverb 80 30 100 100 10 -4 trim 0 2.5 fade t 0 2.5 1", -6),
    "shaker": (files([f"{IDIO}/Shaker, Small/Mid_ShakerHighFaster_*_rr*.wav"]), "highpass 300 trim 0 0.6 fade t 0 0.6 0.2", -8),
    "clap": (files([f"{IDIO}/Claps/Clap_rr*.wav"]), "highpass 150 reverb 60 40 80 100 10 -6 trim 0 1.5 fade t 0 1.5 0.6", -4),
    "snap": (files(["SonicPi/perc_snap*.flac"]), "highpass 300 reverb 60 40 80 100 10 -6 trim 0 1.2 fade t 0 1.2 0.6", -6),
    "impact": (files(["SonicPi/perc_impact1.flac"]), "reverb 70 40 100 100 0 -4", -2),
    "conga_high": (files(*[[f"{MEMB}/Conga/Quinto_HitN_v{v}_*.wav"] for v in (1, 2, 3)]), PERC_FX, -3),
    "conga_low": (files(*[[f"{MEMB}/Conga/Conga_HitN_v{v}_*.wav"] for v in (1, 2, 3)]), PERC_FX, -3),
    "tumba": (files(*[[f"{MEMB}/Conga/Tumba_HitN_v{v}_*.wav"] for v in (1, 2, 3, 4)]), PERC_FX, -3),
    "bongo_high": (files(*[[f"{MEMB}/Bongos/BongoH_Hit1_v{v}_*.wav"] for v in (1, 2, 3)]), PERC_FX, -4),
    "bongo_low": (files(*[[f"{MEMB}/Bongos/BongoL_Hit1_v{v}_*.wav"] for v in (1, 2, 3)]), PERC_FX, -4),
    "cowbell": (files(*[[f"{IDIO}/Cowbells/Cowbell1_Hit_v{v}_*.wav"] for v in (2, 3, 4)]), "highpass 300 trim 0 1.2 fade t 0 1.2 0.5", -8),
    "guiro": (files([f"{IDIO}/Guiro/Guiro_Hit_*.wav"]), "highpass 200 trim 0 1.0 fade t 0 1.0 0.3", -8),
    "claves": (files(*[[f"{IDIO}/Claves/Claves*_Hit_v{v}_*.wav"] for v in (1, 2, 3)]), "highpass 300 trim 0 0.8 fade t 0 0.8 0.3", -8),
    "cajon_bass": (files(*[[f"{IDIO}/Cajon/Cajon_hit3_{v}_*.wav"] for v in ("p", "mp", "f")]), "highpass 40 reverb 25 50 40 100 0 -10", -2),
    "cajon_slap": (files(*[[f"{IDIO}/Cajon/Cajon_hit1_{v}_*.wav"] for v in ("mp", "f", "fff")]), "highpass 100 reverb 25 50 40 100 0 -10", -3),
}


def sox(*args):
    subprocess.run(["sox", "-V1", *args], check=True)


def peak(path):
    out = subprocess.run(["sox", path, "-n", "stat"], capture_output=True, text=True).stderr
    return float(re.search(r"Maximum amplitude:\s+([\d.]+)", out).group(1))


def render(name, layers, effects, level):
    temps = []
    for li, layer in enumerate(layers, 1):
        for ri, sources in enumerate(layer, 1):
            temp = os.path.join(TEMP, f"{name}_{li}_{ri}.wav")
            # Each input becomes mono before the mix, because some sources are mono and some stereo.
            inputs = [x for path, gain in sources for x in ("-v", str(10 ** (gain / 20)), f'|sox "{path}" -p remix - rate 48k')]
            sox(*(["-m"] if len(sources) > 1 else []), *inputs, "-e", "floating-point", "-b", "32", "-r", "48000", temp, *effects.split(), "rate", "48k")
            temps.append(temp)
    gain = level - 20 * math.log10(max(peak(t) for t in temps))
    for temp in temps:
        sox(temp, "-b", "16", os.path.join(OUT, os.path.basename(temp)), "gain", f"{gain:.2f}")


if __name__ == "__main__":
    shutil.rmtree(OUT, ignore_errors=True)
    os.makedirs(OUT)
    os.makedirs(TEMP, exist_ok=True)
    for name, (layers, effects, level) in SOUNDS.items():
        render(name, layers, effects, level)
        print(name, len(layers), "layers", [len(l) for l in layers], "round robins")
