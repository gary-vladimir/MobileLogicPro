# Background

MobileLogicPro replaces a MacBook that runs Logic Pro at live gigs. This document records the original setup, the goal and the choices that shaped the app.

## The original setup

- A Behringer UMC202HD audio interface.
- A C01 condenser microphone on input 1.
- An electro-acoustic guitar on input 2.
- The interface connected by USB to a MacBook Pro, and by cable to an Alto TS410 speaker.

Logic Pro on the MacBook did this work:

- Pitch correction of the voice to a key and a scale that were entered by hand, with reverb and a voice preset such as Clean Natural.
- Reverb and a guitar preset on the acoustic guitar.
- EQ presets of Logic Pro for the guitar and the voice.
- The right mono or stereo output for one speaker.
- Recording of the live playing.

## The goal

Do the same work with an iPhone 18 Pro instead of the MacBook, so no laptop is needed at a gig. The interface connects to the USB-C port of the iPhone. Mobile apps for this exist, such as AUM, vocal tuning apps and reverb apps, but each one covers only a part of the work, or covers other work. The goal was one app for the whole setup.

The app is private: it is not in the App Store, and it costs nothing to run. Xcode installs it with a free Apple Account (see the installation documentation).

## Choices

- A native Swift app, not a web app in the browser, because latency is the main risk for live sound.
- AVAudioEngine with one custom audio unit, so one real-time callback runs the whole signal path.
- Own DSP code in a Swift package without Apple dependencies, so its tests run in Docker.
- 48 kHz and blocks of 128 samples, for a low latency.
- Docker for all code except the iOS build, so every tool has a fixed version.

## What grew from it

The first version did the work of the original setup: two inputs, EQ and compressor presets, pitch correction, reverb, mono output and recording. Later work added, step by step:

1. Harmony, and drive, chorus, tremolo and delay, with delay presets for two songs.
2. Songs that store the key, the tempo and the effects.
3. Electric guitar and piano instruments, amplifier presets and Swap inputs.
4. A video of each input in the Photos app.
5. Body, a filter measured from the guitar, so the cable signal sounds like a microphone.
6. More keys and scales, and Custom scales.
7. The looper, and four inputs for the UMC404HD.
8. A Bluetooth loop pedal: first a test pedal with a XIAO nRF52840 board, then the Enya footswitch with new firmware and lights.
9. Snap to notes, and hold actions on the pedal.
10. Ukulele and Track instruments, and Off for unused inputs.
11. Drums for a MIDI drum pad, with four kits from free sample libraries, and a guide for drummers.
12. English and Spanish.
