# MobileLogicPro

A private iPhone app for live gigs. It replaces a MacBook that runs Logic Pro. The app takes a microphone and a guitar from a USB audio interface, adds effects in real time, sends the mix to a speaker, and can record the mix.

## Hardware

1. Connect the microphone to input 1 of the Behringer UMC202HD interface. A condenser microphone needs the +48 V switch on.
2. Connect the guitar to input 2.
3. Connect the main output of the interface to the Alto TS410 speaker.
4. Connect the USB port of the interface to the USB-C port of the iPhone.
5. Turn off the DIRECT MONITOR button on the interface. When it is on, the speaker also plays the unprocessed inputs.

The interface takes its power from the iPhone. If the interface does not start, or stops when +48 V is on, connect it through a powered USB-C hub.

## Signal path

```
input 1 (voice)  -> pitch correction -> harmony -> EQ -> compressor -> chorus -> echo -> level --+--> limiter -> volume -> output
input 2 (guitar) -> EQ -> compressor -> drive -> chorus -> tremolo -> delay -> level ------------+
each level output -> reverb send -> shared reverb -----------------------------------------------+
```

The app records the signal after the limiter and before the volume control, so the volume slider does not change the recording level.

## Glossary

- Interface: the USB audio device that connects the microphone, the guitar and the speaker to the iPhone.
- Channel strip: the processing chain of one input. The app has two: Voice and Guitar.
- Preset: the EQ and compressor settings of a channel strip. Each channel strip has Natural, Warm, Bright and Flat. Flat applies no EQ and no compression.
- Pitch correction: moves each sung note to the nearest note of the selected key and scale.
- Retune speed: the time pitch correction takes to reach the target note. 0 ms gives the hard robotic effect, 30 ms sounds natural, higher values keep vibrato.
- Harmony: adds a second voice a third above, a third below or a fifth above the sung note. The second voice uses only notes of the selected key and scale. With the Chromatic scale it uses the major scale. The second voice is silent on sounds without pitch, such as "s" and "t".
- Drive: overdrive. It clips the signal softly, like an amplifier that is turned up too far.
- Chorus: adds a copy of the signal with a slowly moving pitch, so one voice or guitar sounds like two.
- Tremolo: moves the volume down and up 5 times per second.
- Delay: repeats the signal after a set time. The Voice channel strip calls it Echo. When you turn the delay off, the last repeats fade out.
- Tempo: the speed of the song in beats per minute (BPM).
- Delay preset: the time, the number and the tone of the repeats. Slapback gives one repeat after 110 ms. Quarter repeats on every beat with a dark tone. Dotted 8th repeats after 3/4 of a beat, so picked eighth notes turn into a stream of sixteenth notes. Ambient gives many soft repeats. Take It All is the dotted eighth delay for the song "Take It All" by Hillsong United. Jungle is the delay of the intro of "Welcome to the Jungle" by Guns N' Roses: one repeat every 318 ms. All presets except Slapback and Jungle follow the tempo.
- Reverb send: how much of a channel strip goes to the shared reverb.
- Limiter: lowers the gain when the mix is too loud, to protect the speaker. The LIMIT label turns red when it works.
- Mono: both outputs of the interface carry the same signal. Use Mono with one speaker. Stereo sends a different reverb signal to each output.
- Song: a named copy of all settings except Volume. A new installation has two songs: Take It All and Welcome to the Jungle.
- Audio unit: an audio processing component that iOS runs on the real-time audio thread.

## Use

1. Open the app and press the power button. The header shows the input device, the output device, the sample rate and the input-to-output latency of the interface.
2. Set Level and Reverb for each channel strip and select a preset. Keep the meters out of the red zone.
3. For pitch correction and harmony, select the key and the scale of the song. The readout shows the target note and the distance of the sung note from it in cents (1 cent is 1/100 of a semitone). Pitch correction adds 2 ms plus up to one period of the sung note to the latency.
4. Press the name of an effect to turn it on or off. The slider next to the name sets its amount.
5. For a delay, select a delay preset and set the tempo of the song: press Tap on each beat for one bar, or use the - and + buttons. A new delay preset sets the delay slider to the level that fits the preset.
6. Press a song at the top of the screen to apply its settings. The song is green while the current settings are the settings of the song. Press + Song to save the current settings as a new song. Press and hold a song to save the current settings to it, or to delete it.
7. Press Record to record the mix. Press it again to stop. Recordings are AAC files in the Files app, under On My iPhone, in the MobileLogicPro folder.

For "Take It All", press the Take It All song. It turns on Delay on the Guitar channel strip with the Take It All delay preset, and sets the key to B major and the tempo to 152 BPM, the values of the original recording. The repeat comes 296 ms after each note. Pick the riff in eighth notes. If the band plays at another tempo, press Tap in time with the drummer. Add Drive for the sound of an electric guitar. The level and the number of repeats are usual values for a dotted eighth delay, not values measured from the recording. Change the level with the delay slider.

For "Welcome to the Jungle", press the Welcome to the Jungle song. It turns on Drive and Delay on the Guitar channel strip with the Jungle delay preset. The delay time of 318 ms, the five to six repeats and the repeat level equal to the picked notes are the settings of the original recording. The amount of Drive is an estimate. The original uses the delay in the intro only, so turn Delay off after the intro. The song sets the tempo to 122 BPM and the key to D# minor, because the guitars of the original are tuned one semitone down. With a guitar in standard tuning, select the key E.

The app saves all settings and songs and restores them at the next start. An update of the app keeps them. The screen stays on while audio runs, and audio continues when the screen is locked. Turn on Airplane Mode at a gig: a phone call interrupts audio.

## Layout

- `App/`: the iOS app (SwiftUI). `AudioEngine.swift` configures the audio session and the AVAudioEngine graph. `MixerAudioUnit.swift` is the audio unit that runs the DSP code. `ContentView.swift` is the screen. `Settings.swift` stores the settings. `Song.swift` stores the songs.
- `DSP/`: Swift package with the audio processing code. It has no Apple dependencies, so its tests run in Docker.
- `MobileLogicPro.xcodeproj` and `Info.plist`: the Xcode project.
- `.devcontainer/`: Docker development container (image `swift:6.2`).
- `about.md`: the original goal and hardware description.
- `agents.md`: rules for LLM sessions.

## Test

Run the DSP tests in Docker from the repository root:

```bash
docker run --rm -v "$PWD":/workspace -w /workspace/DSP swift:6.2 swift test
```

The tests cover the EQ filters, the compressor, the limiter, the reverb, pitch detection, pitch correction, harmony, drive, chorus, tremolo, delay, the presets, mono and stereo output, and processing speed. Add `-c release` after `swift test` to measure the processing speed of an optimized build, which is the build that the app uses.

Check that the app compiles, without a simulator or a device:

```bash
xcodebuild -project MobileLogicPro.xcodeproj -target MobileLogicPro -sdk iphonesimulator -configuration Debug SYMROOT=/tmp/MobileLogicPro-build build
```

On a simulator the app uses the microphone and the speakers of the Mac. Set Volume to 0 before you press the power button: the speakers feed back into the microphone. At the first start, macOS asks for microphone access for the Simulator. Allow it and open the app again, because the app closes when the request waits longer than 9 seconds.

## Install on the iPhone

Xcode on the Mac installs the app. No paid developer account is needed.

1. In Xcode, open Settings > Components and make sure the iOS platform is installed.
2. Open `MobileLogicPro.xcodeproj`.
3. Select the MobileLogicPro target, open Signing & Capabilities, and select your team (a free Apple ID works). If Xcode reports that the bundle identifier is not available, change it to a unique value.
4. Connect the iPhone. On the iPhone, turn on Settings > Privacy & Security > Developer Mode.
5. Select the iPhone as the run destination and press Run. The scheme runs the Release configuration, which the real-time audio code needs for speed.
6. At the first start, trust the developer certificate on the iPhone in Settings > General > VPN & Device Management.

With a free Apple ID the app stops opening after 7 days. Repeat step 5 to renew it. Settings and recordings stay on the iPhone.

## Status

The DSP tests pass in Docker. The app compiles for the simulator and for the iPhone. On a simulator the app starts and stops audio, shows the input level of the Mac microphone, changes presets and the output mode while audio runs, records an AAC file, runs with harmony and every effect on, and saves, applies and deletes songs. The app is not yet tested on the iPhone with the interface: the guitar input, the sound of the effects and the latency are not verified.
