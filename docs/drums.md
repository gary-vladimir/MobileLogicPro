# Drums

MobileLogicPro plays its own drum sounds for a MIDI drum pad. The pad sends a note for each hit, and the app plays a recorded drum sound for that note through the same speaker as the voice and the guitar. MIDI (Musical Instrument Digital Interface) is the standard protocol for notes between instruments.

![The Drums card with the Domingo kit](images/phone-drums.png)

## Terms

- Drum pad: the electronic drum with 9 rubber pads and two pedal jacks that sends MIDI notes over USB.
- Pad: one of the 9 rubber pads. In the app, a pad is also the tile that plays the sound of a note.
- Note: the MIDI number of a pad, for example 38 for the snare (General MIDI drum map).
- Velocity: the strength of a hit, 1 to 127 in MIDI.
- Velocity layer: a recording of one sound at one playing strength.
- Round robin: one of several recordings of the same sound at the same strength. They play in turn, so repeated hits do not sound the same.
- Drum kit: the sounds of the 9 pads, the open hi-hat and the hi-hat pedal, with a level and a tuning for each pad. The app has four kits.
- Key and tempo: the key of the song (C to B) and its speed in beats per minute (BPM). The app has one key and one tempo, which the voice, the delay and some drum sounds share.
- Song: a named copy of the key, the tempo, the effects and the kit.

## Hardware

The drum pad is a class compliant USB MIDI device: iOS and macOS use it without a driver. It reports the name "USB MIDI" (vendor `0x2485`, product `0x4330`). It has no audio interface, and its knobs and buttons send no MIDI.

The iPhone has one USB-C port, so the pad and the audio interface connect through a powered USB-C hub:

1. Connect the hub to the USB-C port of the iPhone.
2. Connect the audio interface to a USB-A port of the hub.
3. Connect the drum pad to a second data port of the hub.
4. Connect a USB-C charger of 30 W or more to the PD input (power delivery) of the hub. The charger then powers the hub, the interface and the pad, and charges the iPhone.
5. Turn the volume of the pad fully down, so the speaker plays only the drums of the app.

The hub in use is the Ugreen Uno 6-in-1: USB-C to the iPhone, a PD input, two USB-A and two USB-C data ports. The app listens to every MIDI device that is connected, also one that is connected while audio runs.

## Notes of the drum pad

The pad sends only note on and note off on MIDI channel 10. The notes are General MIDI drum notes.

```
+-----------+-----------+-----------+
| Crash  49 | Crash2 57 | Ride   51 |   cymbals
+-----------+-----------+-----------+
| Tom    48 | Tom    45 | Tom    43 |   toms
+-----------+-----------+-----------+
| Snare  38 | Hi-hat 46 | Kick   36 |   snare, hi-hat (pedal up), kick
+-----------+-----------+-----------+
  Kick 36     Hi-hat 42   Pedal 44      kick pedal, hi-hat pad with the pedal down, hi-hat pedal
```

The Drums card shows the pads in this layout, in the places of the pads of the drum. The kick pedal tile and the kick tile play the same note, so they light up together.

Measured behaviour of the pad, on the Mac with CoreMIDI:

- Velocity goes from 11 to 104. The pad never sends 127.
- Note off always comes 66.6 ms after note on, so a held pad means nothing. The app ignores note off.
- A hard hit sometimes sends a second, weaker note on the same pad 20 to 40 ms later. The app ignores a second hit of the same pad within 50 ms.

The pad has two jacks for foot pedals: KICK and HI-HAT. Both pedals are switches: each press sends velocity 100, and a held pedal sends nothing more.

- The kick pedal sends note 36, so it plays the sound of the kick pad.
- The hi-hat pedal sends note 44 (pedal hi-hat).
- With the hi-hat pedal connected, the hi-hat pad sends note 46 (open hi-hat) while the pedal is up and note 42 (closed hi-hat) while it is down.

A hit of note 42 or note 44 stops an open hi-hat that still sounds, as on a real hi-hat.

## Kits

| Pad | Note | Domingo | Híbrido | Alabanza | Acústico |
|---|---|---|---|---|---|
| Kick | 36 | Kick | 808 | Tight kick | Cajón bass |
| Snare | 38 | Worship snare | Clap snare | Dry snare | Cajón slap |
| Hi-hat | 42 | Closed hi-hat | Closed hi-hat | Cowbell | Shaker |
| Tom | 43 | Low tom | Boom | Conga | Tumba |
| Tom | 45 | Mid tom | Snaps | Quinto | Conga |
| Tom | 48 | Cross-stick | Sub drop | Bongo high | Cross-stick |
| Crash | 49 | Crash | Crash | Crash | Splash |
| Ride | 51 | Ride | Reverse cymbal | Güiro | Ride bell |
| Crash 2 | 57 | Tambourine | Tambourine | Shaker | Tambourine |
| Hi-hat pedal | 44 | Pedal hi-hat | Pedal hi-hat | Pedal hi-hat | Shaker |
| Open hi-hat | 46 | Open hi-hat | Open hi-hat | Cowbell | Shaker |

- Domingo: an acoustic worship kit for Sunday songs and ballads.
- Híbrido: an 808, claps, snaps, a boom, a sub drop and a reverse cymbal for modern worship.
- Alabanza: Latin percussion for fast songs of praise.
- Acústico: cajón and hand percussion for acoustic sets.

Alabanza and Acústico play the same sound for the hi-hat pad with the pedal up and down, so the hi-hat pad sounds the same in both positions.

A song selects a kit. The changes that you make to a kit stay with that kit.

## Sounds

The app has 39 sounds in 8 categories: Kick, Snare, Hi-hat, Tom, Cymbal, Percussion, Latin and Electronic. Each pad can play any sound.

A harder hit plays a louder recording: each recorded sound has up to 5 velocity layers. The pad sends a velocity of 104 at most, so the app plays velocity 104 at full strength. Each layer has up to 6 round robins.

A pad plays two sounds at most. A new hit fades out the oldest sound of its pad in 5 ms, so a fast ride pattern does not click.

Four sounds of the Electronic category follow the song:

- The 808 and the sub drop are made by the app at the note of the key of the song, from C1 to B1 (33 Hz to 62 Hz). So they do not clash with the bass notes of the song.
- The boom is the floor tom with a sine wave at the same note.
- The reverse cymbal is the crash played backwards, one bar of the tempo long. A hit on beat 1 rises into the next bar.

A change of the key or the tempo makes these sounds again. With No key, they use the last key.

## Use the Drums card

- Status: the top of the card shows the input number of the drums, the number after the inputs of the interface (input 3 with two inputs). It also shows the names of the connected USB and Bluetooth MIDI devices, or "No drum pad". It does not show the network MIDI session of iOS or the MIDI sources of other apps.
- Guide: the question mark next to the status opens the drum guide (see Drum guide).
- Kits: press a kit name to play that kit.
- Pads: a tap on a pad plays it and opens it in the editor. A hit of the drum also opens its pad, so the drum shows which pad is which. Each pad lights up at a hit, brighter for a harder hit.
- Editor: select a category, then a sound. The pad plays the new sound. Level and Tune (6 semitones up or down) belong to the pad. Tune also makes the sound shorter or longer.
- Drum level, Drum reverb and Sensitivity belong to all pads. A song sets the drum reverb. Sensitivity multiplies the strength of each hit: above x 1.0, a softer hit plays the loud recordings.
- Reset sets the sounds, the levels and the tuning of the kit back to the start values.

![The editor of the snare pad](images/phone-drum-editor.png)

## Drum guide

The drum guide is for a drummer who plays an acoustic kit and has not used the app. It has these parts: a quick start, the layout of the pads, what to expect, how to change the kit, a tutorial for the first setup, songs, tips for worship, limits and solutions to problems. It is in English and in Spanish, as the rest of the app.

## Signal path of the drums

```
drum pad -> USB MIDI -> DrumPad.swift -> hit queue -> Drums (audio thread) -> drum level --+--> limiter -> volume -> output
                                                                                          +--> drum reverb --> shared reverb
screen tap ------------------------------> tap queue -/                                   +--> loop, while Drums is in the loop
                                                                                          +--> sample queue --> recording of the drums
```

- `App/DrumPad.swift` reads the notes from CoreMIDI and puts each hit in a queue.
- `DSP/Sources/DSP/Drums.swift` takes the hits on the audio thread and plays the sounds. The queue needs no lock and no memory allocation, because the audio thread must not wait.
- `App/DrumLibrary.swift` lists the sounds and the kits, and loads only the sounds of the kit in use. It makes a new kit off the main thread and gives it to the audio thread. The audio thread never frees a kit: the main thread frees the old kit later.
- `DSP/Sources/DSP/DrumSynth.swift` makes the 808, the sub drop, the boom and the reverse cymbal.

The drums go to the mix, to the recording of the mix and to their own recording. They go to the loop while Drums is selected under Inputs in the loop of the Loop card. A recording without a hit of a pad keeps no recording of the drums.

## Make the drum sounds

The recorded sounds come from three free libraries:

- Naked Drums by Wilkinson Audio, licensed under CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/): the kicks, the snares, the cross-stick, the hi-hats, the toms and the cymbals. The kit is a Yamaha Recording Custom with Sabian and Zildjian cymbals, recorded with several microphones.
- VCSL (Versilian Community Sample Library), CC0 (no conditions): tambourine, shaker, claps, congas, bongos, cowbell, güiro, claves and cajón.
- The samples of Sonic Pi, CC0: the finger snaps and the impact.

`tools/make_kit.py` mixes the microphones of each hit and processes it with sox (a command line audio tool): lower tuning for the snare and the toms, EQ, compression, and reverb where the sound needs it. All files of one sound get the same gain, so a soft layer stays softer than a loud one. The result is one mono 16-bit file at 48 kHz for each velocity layer and round robin, `App/Drums/<sound>_<layer>_<round robin>.wav`: 282 files, 47 MB.

The shared reverb of the app is a room for the voice and the guitar. So the long drum reverb is in the files, and the drum reverb send of the app is low by default.

The libraries are about 1.4 GB and stay out of git. Download them into `samples/`:

```bash
git clone --depth 1 https://github.com/sfzinstruments/WilkinsonAudio.NakedDrums.git samples/NakedDrums
```

```bash
git clone --depth 1 --filter=blob:none --sparse https://github.com/sgossner/VCSL.git samples/VCSL
```

```bash
git -C samples/VCSL sparse-checkout set "Idiophones/Struck Idiophones/Cajon" "Idiophones/Struck Idiophones/Claps" "Idiophones/Struck Idiophones/Claves" "Idiophones/Struck Idiophones/Cowbells" "Idiophones/Struck Idiophones/Guiro" "Idiophones/Struck Idiophones/Shaker, Small" "Idiophones/Struck Idiophones/Tambourine 1" "Idiophones/Struck Idiophones/Tambourine 2" "Membranophones/Struck Membranophones/Bongos" "Membranophones/Struck Membranophones/Conga"
```

```bash
mkdir -p samples/SonicPi && for f in perc_snap perc_snap2 perc_impact1; do curl -sL -o samples/SonicPi/$f.flac https://raw.githubusercontent.com/sonic-pi-net/sonic-pi/main/etc/samples/$f.flac; done
```

Make the drum sounds in Docker. The `ls` makes Docker read the folders of `samples/` first: without it, Docker can miss files in a folder that is new.

```bash
docker run --rm -v "$PWD":/workspace -w /workspace python:3.12-slim sh -c "ls -R samples > /dev/null && apt-get update -qq && apt-get install -y -qq sox libsox-fmt-all && python -I tools/make_kit.py"
```

The settings of each sound are in the table `SOUNDS` of the script. Each run changes all files a little, because sox adds random dither noise. So commit only the files of a new sound.

## Limits

- A change of the kit, of a sound or of a tuning stops the drum sounds that play.
- The kits have no timbales and no conga slap: the free libraries that allow this use have none.
- The time from a hit to the sound is not measured. The audio block adds about 3 ms to the latency of the interface.
- A charger on the hub can cause a hum in the speaker. Then try another wall socket or another charger.

## Verification

- The drums pass their tests in Docker: velocity layers, round robins, the two sounds of a pad, pad levels, sensitivity, the hi-hat pedal, the stop of the open hi-hat, a change of kit while audio runs, tuning, the 808 in the key and the reverse cymbal.
- The drums in the loop and the queue of the recording of the drums pass their tests in Docker.
- On a simulator the tiles are in the order of the pads of the drum, the card shows Input 3, a tap on a pad starts a loop that waits for its first note, and a recording with taps saves a video of the drums.
- On a simulator the Drums card shows the four kits, a tap on a pad selects it and opens it in the editor, a new kit plays, the 808 shows the key of the song, and a recording of the mix while pads are tapped has the drums in it. A kit that an older version of the app saved with 9 or 10 pads gets the open hi-hat and the hi-hat pedal.
- On the Mac the pad shows as a class compliant USB MIDI device and sends the notes of Notes of the drum pad, including the kick pedal, the hi-hat pedal and the hi-hat pad with the pedal up and down.
- Only the Domingo kit is checked by ear, in a demo made from the files.
- Not verified on the iPhone: the drums, and the hub with the iPhone, the interface and the pad together. A simulator does not see the MIDI devices of the Mac.
