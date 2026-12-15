"""Makes the drum sounds of the app (App/Drums/drum<note>.wav) from the Naked Drums library.

Each sound mixes several microphones of one hit, then sox tunes, filters and compresses it, adds reverb to the snare and the toms, and writes mono 16-bit WAV at 48 kHz.
The library is in samples/NakedDrums, which git ignores (see README, Drum sounds).
"""
import os
import re
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
KIT = os.path.join(ROOT, "samples/NakedDrums/Wilkinson Audio/Naked Drums")
OUT = os.path.join(ROOT, "App/Drums")
RR_NAMES = ["one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten"]

# Pad note: (articulation key of the kit, velocity layer from 1 (soft), {mic group: gain in dB}, sox effects, level in dB).
# The articulation keys come from "User/Naked Drums GM keymap.txt". Note 48 plays the sidestick, because a cross-stick is used more in worship than a third tom.
DOMINGO = {
    36: ("KEY_KICK", 4, {"kick_in": 0, "kick_sub": -3, "kick_oh": -6, "kick_cr": -6},
         "highpass 30 equalizer 60 1q +4 equalizer 350 1q -4 equalizer 4k 1q +2 compand 0.002,0.1 6:-70,-70,-20,-20,0,-12 2 reverb 20 50 30 100 0 -10 trim 0 1.0 fade t 0 1.0 0.2", -1),
    38: ("KEY_SNR1", 4, {"snare_top1": 0, "snare_bot": -9, "snare_oh": -4, "snare_cr": -4},
         "pitch -150 highpass 60 equalizer 180 1q +3 equalizer 900 1.5q -3 equalizer 5k 1q +2 compand 0.002,0.12 6:-70,-70,-20,-20,0,-15 4 reverb 80 40 100 100 20 -2 trim 0 2.5 fade t 0 2.5 0.8", -1),
    42: ("KEY_HH_TGH", 3, {"hats_di": -3, "hats_oh": 0, "hats_cr": -6},
         "highpass 300 trim 0 0.5 fade t 0 0.5 0.2", -10),
    43: ("KEY_TOM4", 3, {"tom4_di": 0, "tom4_oh": -4, "tom4_cr": -4},
         "pitch -170 equalizer 400 1q -4 equalizer 3k 1q +2 compand 0.002,0.15 6:-70,-70,-20,-20,0,-13 3 reverb 60 50 100 100 10 -8 trim 0 2.5 fade t 0 2.5 0.8", -2),
    45: ("KEY_TOM3", 3, {"tom3_di": 0, "tom3_oh": -4, "tom3_cr": -4},
         "pitch -300 equalizer 400 1q -4 equalizer 3k 1q +2 compand 0.002,0.15 6:-70,-70,-20,-20,0,-13 3 reverb 60 50 100 100 10 -8 trim 0 2.5 fade t 0 2.5 0.8", -2),
    48: ("KEY_SIDE", 1, {"snare_top1": 0, "snare_oh": -3, "snare_cr": -6},
         "highpass 100 reverb 40 50 60 100 10 -10 trim 0 1.0 fade t 0 1.0 0.3", -8),
    49: ("KEY_CRS1_EDG", 3, {"crash1_oh": 0, "crash1_cr": -6},
         "highpass 300 trim 0 4.5 fade t 0 4.5 2", -7),
    51: ("KEY_RD_BOW", 2, {"ride_di": -6, "ride_oh": 0, "ride_cr": -6},
         "highpass 300 trim 0 4 fade t 0 4 2", -11),
    57: ("KEY_CRS2_EDG", 3, {"crash2_oh": 0, "crash2_cr": -6},
         "highpass 300 trim 0 4.5 fade t 0 4.5 2", -7),
}


def read(path):
    with open(os.path.join(KIT, "Data", path)) as f:
        return f.read()


def files(group, key):
    """The sample files of one articulation and one mic group: {velocity layer: [file of each round robin]}."""
    for block in read(f"group/{group}.txt").split("<group>")[1:]:
        if f"key=${key}\n" not in block + "\n":
            continue
        code_file = re.search(r"file/(\w+)\.txt", block).group(1)
        layers = int(re.search(r"region/v(\d)\.txt", block).group(1))
        text = read(f"file/{code_file}.txt")
        mic = re.search(r"\$MIC (\S+)", text).group(1)
        art = re.search(r"\$ART (\S+)", text).group(1)
        vels = re.findall(r"\$VEL\d (\d+)", text)
        codes = re.findall(r"\$CODE_\d+ (\S+)", text)
        result = {}
        for layer in range(1, layers + 1):
            result[layer] = [
                os.path.join(KIT, "Samples", f"{mic}_{art}_{vels[layer - 1]}_{RR_NAMES[rr]}-{codes[rr * layers + layer - 1]}.flac")
                for rr in range(len(codes) // layers)
            ]
        return result
    raise SystemExit(f"{key} not in {group}")


def make(note, key, layer, mics, effects, level):
    inputs = []
    for group, gain in mics.items():
        path = files(group, key)[min(layer, len(files(group, key)))][0]
        # Some microphones are mono and some stereo, so each input becomes mono before the mix.
        inputs += ["-v", str(10 ** (gain / 20)), f"|sox \"{path}\" -p remix -"]
    out = os.path.join(OUT, f"drum{note}.wav")
    command = ["sox", "-m"] + inputs + ["-b", "16", "-r", "48000", out] + effects.split() + ["rate", "48k", "gain", "-n", str(level)]
    if len(mics) == 1:
        command.remove("-m")
    subprocess.run(command, check=True)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for note, (key, layer, mics, effects, level) in DOMINGO.items():
        make(note, key, layer, mics, effects, level)
        print(f"drum{note}.wav")
    sys.exit(0)
