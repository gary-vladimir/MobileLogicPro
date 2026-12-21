# Architecture

MobileLogicPro is a SwiftUI app with one AVAudioEngine graph. All sound processing is in a Swift package, DSP, that has no Apple dependencies, so its tests run in Docker on Linux. The app around it handles the audio session, the screen, the settings, the pedal, the MIDI drum pad and the recordings.

## Terms

- AVAudioEngine: the Apple audio graph that connects the input, the processing and the output.
- Audio unit: an audio processing component that iOS runs on the real-time audio thread.
- Audio thread: the thread that iOS calls for each block of audio. It must finish in time, so it must not wait for a lock, allocate memory or read a file.
- Block: the group of samples that the audio thread processes in one call. The app asks for 128 samples at 48 kHz, 2.7 ms.
- DSP (digital signal processing): the code that changes the sound.
- Channel strip: the processing chain of one input of the interface.

## Signal path

```mermaid
flowchart LR
    subgraph Interface
        I1[input 1]
        I2[input 2]
        I3[input 3]
        I4[input 4]
        OUT[outputs 1 and 2]
    end
    I1 --> S1[channel strip 1]
    I2 --> S2[channel strip 2]
    I3 --> S3[channel strip 3]
    I4 --> S4[channel strip 4]
    S1 & S2 & S3 & S4 --> MIX((mix))
    S1 & S2 & S3 & S4 -. reverb send .-> REV[shared reverb]
    S1 & S2 & S3 & S4 -. inputs in the loop .-> LOOP[looper]
    LOOP --> MIX
    LOOP -. reverb send .-> REV
    PAD[MIDI drum pad] --> DRUMS[drums]
    DRUMS --> MIX
    DRUMS -. reverb send .-> REV
    DRUMS -. drums in the loop .-> LOOP
    DRUMS --> DREC[(recording of the drums)]
    REV --> MIX
    MIX --> LIM[limiter]
    LIM --> REC[(recording of the mix)]
    LIM --> VOL[volume]
    VOL --> OUT
```

One channel strip:

```
body -> Mic enhance -> pitch correction -> harmony -> EQ -> compressor -> drive -> speaker cabinet -> chorus -> tremolo -> delay -> level
```

Input 3 and input 4 exist only with an interface that has four inputs. The screen numbers the drums as the input after the inputs of the interface. The instrument of a channel strip decides which parts of the channel strip run. A channel strip runs only when its input exists and the strip is on, so a missing input needs no processing. The recording of each input is taken before the channel strip.

## Audio engine

`App/AudioEngine.swift` owns the audio session, the engine graph and the recorder.

1. It sets the audio session to play and record in measurement mode, which turns off the voice processing of the built-in microphone, and asks for 48 kHz and blocks of 128 samples.
2. It checks that the input and the output are both USB audio, and asks the user about an interface that is not a Behringer UMC.
3. It reads the number of input channels of the interface (1 to 4) and builds the graph: input -> mixer audio unit -> output.
4. It loads the drum kit and creates the `Mixer` of the DSP package with 300 seconds of loop memory.
5. It passes the latency of the interface to the looper, so an overdub stays in time.
6. It stops audio when the interface is disconnected, and starts again after an interruption such as a phone call.

`App/MixerAudioUnit.swift` is the audio unit that runs the `Mixer` inside AVAudioEngine. It takes up to four input channels and always gives stereo out. Its render block uses memory that it allocates before the start, and it does not capture the audio unit object, so it never allocates or counts references on the audio thread. It measures the load of each block with `mach_absolute_time`. The load is the highest value of the last blocks and falls to half in about 0.4 seconds. It also counts the gaps: the blocks that take longer than their duration, and the blocks whose sample time does not follow the block before, which means that iOS skipped audio.

## Threads

| Thread | Work |
|---|---|
| Main | the screen, the settings, the pedal (CoreBluetooth on the main queue), a 50 ms timer for the pedal lights and for freeing old drum kits |
| Audio | the `Mixer`: channel strips, looper, drums, reverb, limiter |
| CoreMIDI | `DrumPad.swift` puts each hit of the drum pad in a queue |
| Recorder | a tap on the engine writes the mix, each input and the drums to files |
| Background task | `DrumLibrary` loads and makes drum kits |

The main thread and the audio thread share values in two ways:

- Parameters such as a level or an effect amount are one machine word each. The main thread writes them, the audio thread reads them, and a read never sees a partial write. Each amount moves to its new value over a few milliseconds, so a change makes no click.
- Drum hits go through queues with fixed memory that need no lock: one thread adds, one thread takes. A full queue drops a hit.
- The drums go to their recording through a queue of the same kind that holds 2 seconds. The tap of the recording of the mix empties it. A full queue drops samples, so the recording empties it at its start.

A drum kit is a reference that the audio thread only reads. When the main thread loads a new kit, the audio thread takes it at the start of its next block, and puts the old one aside. The main thread frees the old kit later, so the audio thread never frees memory.

## DSP package

`DSP/` is a Swift package for iOS 18 and macOS 15. It has no dependency, so `swift test` runs in the Docker image `swift:6.2`.

| File | Contents |
|---|---|
| `Mixer.swift` | the complete signal path: four channel strips, drums, looper, reverb, limiter, mono or stereo output |
| `ChannelStrip.swift` | the processing chain of one input |
| `Preset.swift` | the instruments and the EQ and compressor values of each preset |
| `Biquad.swift` | the EQ filters |
| `Compressor.swift`, `Limiter.swift` | dynamics |
| `Body.swift`, `BodyFilter.swift` | the Body filter and its 2048 taps |
| `MicEnhance.swift`, `MicProfile.swift` | Mic enhance and the values measured from the karaoke microphone |
| `PitchDetector.swift`, `PitchShifter.swift`, `PitchCorrector.swift`, `Tuning.swift` | pitch correction, harmony, keys and scales |
| `Drive.swift`, `Modulation.swift`, `Delay.swift`, `Reverb.swift` | effects |
| `Looper.swift`, `NoteDetector.swift` | the loop and Snap to notes |
| `Drums.swift`, `DrumSynth.swift` | the drum sampler and the sounds that follow the key and the tempo |
| `SampleQueue.swift` | the queue without a lock that takes the drums from the audio thread to their recording |

## App files

| File | Contents |
|---|---|
| `MobileLogicProApp.swift` | the app entry point |
| `ContentView.swift` | the screen and the order of its cards: the top bar, the bottom bar, the songs, Output and Reset all settings |
| `LoopCard.swift`, `StripCard.swift`, `KeyTempoCard.swift`, `PedalCard.swift` | the Loop card, a channel strip, Key and tempo, and Pedal |
| `Controls.swift` | the colors and the controls that the cards share |
| `AudioEngine.swift` | audio session, engine graph, recorder, songs, tap tempo |
| `MixerAudioUnit.swift` | the audio unit that runs the DSP mixer |
| `Settings.swift` | every value the user can change, stored as JSON in UserDefaults |
| `Song.swift` | the songs |
| `RecordingVideo.swift` | the videos of a recording, with a still picture of the instruments and the waveform |
| `InstrumentIcon.swift` | the drawings of the instruments on the videos |
| `Pedal.swift` | the Bluetooth pedal: connection, press and hold, lights |
| `DrumPad.swift` | the MIDI drum pad |
| `DrumLibrary.swift` | the drum sounds and the kits |
| `DrumsCard.swift`, `DrumGuide.swift` | the Drums card and its guide |
| `Language.swift` | the English and Spanish text |
| `Drums/` | 282 drum sound files |

## Other folders

| Folder | Contents |
|---|---|
| `pedal/firmware/` | the firmware of the pedal, its test programs and its Docker build |
| `pedal/code.py` | the firmware of the second pedal (CircuitPython) |
| `tools/body_filter.py` | makes the Body filter from two recordings |
| `tools/mic_profile.py` | makes the profile of Mic enhance from two recordings |
| `tools/make_kit.py` | makes the drum sound files from the sample libraries |
| `tools/render_screens.py` | makes the pictures of the documentation |
| `tools/pedal_capture.swift` | prints what a Bluetooth device sends |
| `.devcontainer/` | the Docker development container (image `swift:6.2`) |
| `AppIcon.svg` | the source of the app icon |

## Processing speed

On a Mac with an M1 Max processor, a voice with Mic enhance and every effect needs 1.5 % of one processor core, and an acoustic guitar with every effect 1.4 %. So four inputs need about 6 %. Mic enhance, the Body filter and the pitch detector need the most. The Body filter and the pitch detector use four or two partial sums that the processor adds at the same time, which makes an acoustic guitar with every effect 1.4 times faster than with one sum. The speed is not measured on the iPhone, but the top bar shows the load there. On a simulator with a release build and a silent input, the load is 0 % to 8 %.
