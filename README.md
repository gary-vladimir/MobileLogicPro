# MobileLogicPro

A private iPhone app for live gigs. It replaces a MacBook that runs Logic Pro. The app takes a microphone and a guitar from a USB audio interface, adds effects in real time, sends the mix to a speaker, and can record the mix.

## Hardware

1. Connect the microphone to input 1 of the Behringer UMC202HD interface. A condenser microphone needs the +48 V switch on.
2. Connect the guitar to input 2.
3. Connect the main output of the interface to the Alto TS410 speaker.
4. Connect the USB port of the interface to the USB-C port of the iPhone.
5. Turn off the DIRECT MONITOR button on the interface. When it is on, the speaker also plays the unprocessed inputs.

The interface takes its power from the iPhone. If the interface does not start, or stops when +48 V is on, connect it through a powered USB-C hub.

## Safety

The app sends only digital audio through USB, and iOS controls the power of the USB-C port. The app cannot put a harmful voltage on the iPhone or the interface. The risk is loud sound: feedback (the microphone hears the speaker, and the sound builds up to a loud tone) or a loud noise from a switch. Loud sound can damage the speaker and your hearing.

The app has three protections:

- Audio starts only when the input and the output are both a USB audio interface. With the built-in microphone, the built-in speaker, a headphone adapter to a car stereo, CarPlay, or a cable to a laptop, the app shows a message and stays silent.
- When the USB audio interface is not the Behringer UMC202HD, the app shows its name and asks before it starts. The app asks one time per app start.
- When the interface is disconnected while audio runs, audio stops.

The limiter keeps the output of the app below full level, but it does not stop feedback. Do these steps before each start:

1. Turn the speaker off, or turn its volume to the minimum.
2. Turn the OUTPUT knob and both GAIN knobs of the interface to the minimum.
3. Connect all cables. Then turn on +48 V and wait 10 seconds. The +48 V switch makes a loud noise when the speaker is on.
4. Keep the microphone behind the speaker and point it away from the speaker.
5. Turn on Airplane Mode. A phone call interrupts audio, and with the interface connected the speaker can also play the notification sounds of the iPhone.
6. Open the app and press the power button. Check that the header shows the name of the interface.
7. Turn on the speaker at a low volume. Raise the GAIN knobs until the meters in the app move, then raise the OUTPUT knob slowly.

To stop, turn the speaker down first, then press the power button, then turn off +48 V.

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

1. Do the steps in Safety. The header shows the input device, the output device, the sample rate and the input-to-output latency of the interface.
2. Set Level and Reverb for each channel strip and select a preset. Keep the meters out of the red zone.
3. For pitch correction and harmony, select the key and the scale of the song. The readout shows the target note and the distance of the sung note from it in cents (1 cent is 1/100 of a semitone). Pitch correction adds 2 ms plus up to one period of the sung note to the latency.
4. Press the name of an effect to turn it on or off. The slider next to the name sets its amount.
5. For a delay, select a delay preset and set the tempo of the song: press Tap on each beat for one bar, or use the - and + buttons. A new delay preset sets the delay slider to the level that fits the preset.
6. Press a song at the top of the screen to apply its settings. The song is green while the current settings are the settings of the song. Press + Song to save the current settings as a new song. Press and hold a song to save the current settings to it, or to delete it.
7. Press Record to record the mix. Press it again to stop. Recordings are AAC files in the Files app, under On My iPhone, in the MobileLogicPro folder.

For "Take It All", press the Take It All song. It turns on Delay on the Guitar channel strip with the Take It All delay preset, and sets the key to B major and the tempo to 152 BPM, the values of the original recording. The repeat comes 296 ms after each note. Pick the riff in eighth notes. If the band plays at another tempo, press Tap in time with the drummer. Add Drive for the sound of an electric guitar. The level and the number of repeats are usual values for a dotted eighth delay, not values measured from the recording. Change the level with the delay slider.

For "Welcome to the Jungle", press the Welcome to the Jungle song. It turns on Drive and Delay on the Guitar channel strip with the Jungle delay preset. The delay time of 318 ms, the five to six repeats and the repeat level equal to the picked notes are the settings of the original recording. The amount of Drive is an estimate. The original uses the delay in the intro only, so turn Delay off after the intro. The song sets the tempo to 122 BPM and the key to D# minor, because the guitars of the original are tuned one semitone down. With a guitar in standard tuning, select the key E.

The app saves all settings and songs and restores them at the next start. An update of the app keeps them. The screen stays on while audio runs, and audio continues when the screen is locked.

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

On a simulator the app uses the microphone and the speakers of the Mac. A simulator has no USB port, so the app does not require a USB audio interface there, and it asks before it starts with the devices of the Mac. Set Volume to 0 before you press the power button: the speakers feed back into the microphone. At the first start, macOS asks for microphone access for the Simulator. Allow it and open the app again, because the app closes when the request waits longer than 9 seconds.

## Install on the iPhone

Xcode on the Mac installs the app through a USB-C cable. You need an Apple Account (the account that you use for iCloud and the App Store). No paid developer account is needed. The iPhone needs iOS 18 or later, and both devices need an internet connection during the installation. Each step starts with the device on which you do it.

### Prepare the Mac

Do these steps one time.

1. Mac: open Xcode. In the menu bar, select Xcode > Settings, then the Components tab. If the iOS row shows a Get button, press it and wait until the download ends. The download is several gigabytes.
2. Mac: in the same Settings window, select the Apple Accounts tab. Press the + button at the bottom left, select Apple Account, and sign in. Close the window.
3. Mac: in the menu bar of Xcode, select File > Open, select `MobileLogicPro.xcodeproj` in the project folder, and press Open.
4. Mac: in the left sidebar, press the folder icon at the top, then press the first row, MobileLogicPro, with the blue icon. In the middle of the window, under TARGETS, press MobileLogicPro. Press the Signing & Capabilities tab.
5. Mac: make sure that Automatically manage signing is checked. In the Team menu, select your name followed by (Personal Team). Xcode then shows the warnings "Your team has no devices" and "No profiles were found". They are expected, because Apple makes the signing profile for a specific iPhone. They go away in Install the app, when the iPhone is connected and selected.
6. Mac: if a red error under the Team menu reports that the bundle identifier is not available, change the Bundle Identifier field to a value that nobody else uses, for example `com.yourname.MobileLogicPro`. The error then goes away.

### Prepare the iPhone

Do these steps one time.

1. iPhone: disconnect the interface. The iPhone has one USB-C port, so it connects to the Mac or to the interface, not to both.
2. iPhone and Mac: connect the iPhone to the Mac with a USB-C cable.
3. iPhone: unlock it. When it asks "Trust This Computer?", press Trust and enter the passcode of the iPhone.
4. Mac: if macOS asks to allow the accessory to connect, press Allow.
5. iPhone: open Settings > Privacy & Security and scroll to the bottom. Press Developer Mode and turn it on. Press Restart. The Developer Mode row exists only after the iPhone was connected to the Mac while Xcode was open.
6. iPhone: after the restart, unlock it. When it asks to turn on Developer Mode, press Turn On and enter the passcode.

### Install the app

1. Mac: at the top center of the Xcode window, press the device name next to MobileLogicPro and select your iPhone from the list. The first time, Xcode prepares the iPhone for a few minutes. Wait until the message at the top no longer shows progress.
2. iPhone: keep it unlocked.
3. Mac: press the Run button (the triangle at the top left), or press Command-R. The build runs in the Release configuration, which the real-time audio code needs for speed.
4. Mac: if macOS asks for a password so that codesign can use a key, enter the login password of the Mac and press Always Allow.
5. Mac: wait until the top of the window shows "Build Succeeded". The app icon is now on the home screen of the iPhone. The first time, Xcode then reports that it cannot open the app because the developer is not trusted. That is expected. Press OK.
6. iPhone: open Settings > General > VPN & Device Management. Under Developer App, press the row with your Apple Account. Press Trust, then Trust again.
7. Mac: press Run again. The app opens on the iPhone.

### Start the app the first time

1. iPhone: disconnect the cable from the Mac. The app stays on the iPhone.
2. iPhone: connect the interface, as in Hardware.
3. iPhone: open MobileLogicPro and press the power button. When the iPhone asks for microphone access, press Allow. Without it, the app receives silence. To change the answer later, open Settings > Privacy & Security > Microphone.

### Renew the app

With a free Apple Account the app stops opening after 7 days. To renew it, connect the iPhone to the Mac, open the project in Xcode, and press Run. Settings, songs and recordings stay on the iPhone. Renew the app on the day before a gig.

## Status

The DSP tests pass in Docker. The app compiles for the simulator and for the iPhone. On a simulator the app starts and stops audio, shows the input level of the Mac microphone, changes presets and the output mode while audio runs, records an AAC file, runs with harmony and every effect on, and saves, applies and deletes songs. The device checks work on a simulator: the app refuses to start without a USB audio interface, and asks before it uses a device that is not the UMC202HD. The name that iOS reports for the UMC202HD is not verified. If the name does not contain "UMC", the app asks at each app start. The app is not yet tested on the iPhone with the interface: the guitar input, the sound of the effects and the latency are not verified.
