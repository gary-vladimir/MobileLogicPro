# MobileLogicPro

A live sound app for voice, guitar, loops and drums on an iPhone 18 Pro with a USB audio interface. A second app does the same on a Motorola Moto G72 with Android. The iPhone app replaces a MacBook that runs Logic Pro at gigs.

![MobileLogicPro on three iPhones: the channel strip of a guitar, the stage screen and the Drums card](docs/images/hero.png)

## Features

- [Channel strips](docs/channel-strip.md): up to four inputs, each with an instrument (voice, acoustic or electric guitar, piano, ukulele, track), EQ and compressor presets, pitch correction, harmony, drive, chorus, tremolo, delay and reverb.
- [Body](docs/body.md): a filter measured from a real guitar that makes the pickup sound like a microphone in front of the guitar.
- [Mic enhance](docs/mic-enhance.md): a button that gives a wireless karaoke microphone the tone of a Samson C01 studio microphone and makes its hiss 20 dB quieter, measured from both microphones on the same singing.
- [Looper](docs/looper.md): record, overdub, undo and redo. Each layer has its own length: a quarter, a half, or 1, 2, 3 or more times the loop. Snap to notes moves each press to the note that you meant.
- [Enya pedal](docs/enya-pedal.md): an Enya footswitch with new firmware that controls the looper over Bluetooth and shows its state on four lights.
- [Drums](docs/drums.md): four kits for a USB MIDI drum pad, from free multi-sampled libraries, with sounds that follow the key and the tempo of the song.
- [Recording](docs/recording.md): a video of the mix and of each input without effects, in the Photos app. Each video reports clipped inputs, gaps in the sound and the time that the limiter worked.
- Songs, English and Spanish, and a signal path that runs in 2.7 ms blocks with a limiter that protects the speaker.

![The five main views of the app](docs/images/screens.png)

## Hardware

An iPhone with USB-C and iOS 18 or later, a Behringer UMC202HD (two inputs) or UMC404HD (four inputs), and a powered speaker. The pedal and the drum pad are optional. See [Hardware](docs/hardware.md).

## Quick start

1. Install the app with Xcode and a free Apple Account: [Install on the iPhone](docs/install.md).
2. Connect the interface, the microphone, the guitar and the speaker: [Hardware](docs/hardware.md).
3. Follow the start procedure, speaker volume first: [Safety](docs/safety.md).
4. Press the power button of the app, select the instrument of each input, and play: [Using the app](docs/using-the-app.md).

## Documentation

| Document | Contents |
|---|---|
| [Using the app](docs/using-the-app.md) | screen, language, songs, settings, a gig step by step |
| [Hardware](docs/hardware.md) | interface, wiring, power, hub, UMC404HD |
| [Safety](docs/safety.md) | protections, start and stop procedure |
| [Channel strip](docs/channel-strip.md) | instruments, presets, pitch correction, harmony, effects, delay presets |
| [Body](docs/body.md) | the microphone sound filter and how to measure it for another guitar |
| [Mic enhance](docs/mic-enhance.md) | the karaoke microphone with the tone of the Samson C01 and without hiss, what the measurement found, how to measure another microphone |
| [Looper](docs/looper.md) | loop buttons, layers with their own length, states, memory, Snap to notes |
| [Enya pedal](docs/enya-pedal.md) | pedal use, hold actions, lights, Bluetooth protocol, firmware, board, reverse engineering |
| [Drums](docs/drums.md) | drum pad notes, kits, sounds, editor, sample libraries |
| [Recording](docs/recording.md) | videos of the mix and the inputs, live sound and recording |
| [Install on the iPhone](docs/install.md) | Xcode, Developer Mode, renewal every 7 days |
| [Android](docs/android.md) | the Android version: state, audio path, build, install over Wi-Fi, first test, measurements |
| [Architecture](docs/architecture.md) | signal path, threads, audio unit, DSP package, file map |
| [Development](docs/development.md) | tests, processing speed, simulator, app icon, pictures |
| [Background](docs/background.md) | the original Logic Pro setup, the goal and the choices |
| [Research](docs/research/README.md) | the reports on the MIDI drum pad and the drum samples, with source notes |

## Build and test

All code runs in Docker, except the iOS app, which builds with Xcode on the Mac.

```bash
docker run --rm -v "$PWD":/workspace -w /workspace/DSP swift:6.2 swift test
```

```bash
xcodebuild -project MobileLogicPro.xcodeproj -target MobileLogicPro -sdk iphonesimulator -configuration Debug SYMROOT=/tmp/MobileLogicPro-build build
```

## Repository

```
App/              iOS app (SwiftUI): audio engine, screen, pedal, MIDI, recording, drum sounds
DSP/              Swift package with all sound processing, tested in Docker, used by both apps
android/          Android app: audio engine in Swift, screen in Kotlin, Docker build
pedal/            firmware of the Enya footswitch (C, Docker build) and of a second pedal (CircuitPython)
tools/            Body filter, Mic enhance profile, drum kit builder, documentation pictures, Bluetooth capture
docs/             documentation, screenshots and rendered pictures
```

## Status

The app is finished and in use on an iPhone 18 Pro with the UMC202HD, a microphone, an acoustic guitar and the Enya pedal. Four inputs with the UMC404HD, the drum pad and Mic enhance on the iPhone are not verified yet. The Android version has the same features and runs on a Moto G72 with the UMC202HD, with a latency of 9.5 ms. The pedal, the drum pad and the UMC404HD are not verified with it yet. Each document ends with what is verified and how.

## Credits

The drum sounds are made from Naked Drums by Wilkinson Audio (CC BY 4.0, https://creativecommons.org/licenses/by/4.0/), the Versilian Community Sample Library (CC0) and the samples of Sonic Pi (CC0). The reverb is Freeverb by Jezar. Pitch detection uses the YIN algorithm (de Cheveigne and Kawahara, 2002).
