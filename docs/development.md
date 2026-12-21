# Development

All code runs in Docker, except the iOS app, which builds and runs with Xcode on the Mac. The DSP package has no Apple dependencies, so its tests run in Docker on Linux.

## Terms

- DSP package: the Swift package `DSP/` with all sound processing code.
- Simulator: the iPhone simulator of Xcode. It uses the microphone and the speakers of the Mac.
- Release build: a build with compiler optimization, the build that the app uses.

## Development container

`.devcontainer/devcontainer.json` uses the Docker image `swift:6.2`. Open the repository in a development container, or run the commands below with `docker run` from the repository root.

## Test the DSP package

```bash
docker run --rm -v "$PWD":/workspace -w /workspace/DSP swift:6.2 swift test
```

Add `-c release` after `swift test` to test an optimized build.

The tests cover the EQ filters, the compressor, the limiter and its hold, the count of clipped input samples and of limited frames, the switch of pitch correction and harmony without a click, the reverb, pitch detection, pitch correction for one and for two voices, its strength, No key, the scales, Custom scales, the note names of each key, harmony, the Body filter, Mic enhance, drive, chorus, tremolo, delay, the presets of every instrument, Track without effects, the drums, the speaker cabinet filter, the swap of the inputs, inputs that are off, four inputs, mono and stereo output, processing speed with two and with four inputs, the loop, its layers with their own length, Snap to notes, the 27 ms delay of the karaoke microphone in the loop, and the drums in the loop and in their recording. When `measure/voice/karaoke.wav` exists, a test also runs Mic enhance on the recording that its profile is made from.

## Measure the processing speed

Docker on a Mac does not show the real processing speed: it runs the Body filter and the pitch detector about 10 times slower than the processor of the Mac runs them outside Docker. To measure the speed, run the DSP tests in a release build on a simulator, where `iPhone 17 Pro` is the name of an installed simulator:

```bash
cd DSP && xcodebuild test -scheme DSP -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -configuration Release ENABLE_TESTABILITY=YES -derivedDataPath /tmp/MobileLogicPro-dsptest | grep SPEED
```

Each line shows one part of the signal path: the processing time for one sample, and the share of one processor core that the part needs at 48 kHz.

## Build the app

Check that the app compiles, without a simulator or a device:

```bash
xcodebuild -project MobileLogicPro.xcodeproj -target MobileLogicPro -sdk iphonesimulator -configuration Debug SYMROOT=/tmp/MobileLogicPro-build build
```

## Run on a simulator

On a simulator the app uses the microphone and the speakers of the Mac. A simulator has no USB port, so the app does not require a USB audio interface there, and it asks before it starts with the devices of the Mac. Set Volume to 0 before you press the power button: the speakers feed back into the microphone.

At the first start, macOS asks for microphone access for the Simulator. Allow it and open the app again, because the app closes when the request waits longer than 9 seconds.

A simulator has one input, so the app shows two channel strips there. To see four channel strips, close the app, run this command, and open the app again. The app shows four channel strips until audio starts.

```bash
xcrun simctl spawn booted defaults write com.garynunez.MobileLogicPro strips -int 4
```

A simulator has no Bluetooth and does not see the MIDI devices of the Mac, so the pedal and the drum pad do not work there.

## App icon

`AppIcon.svg` is the source of the app icon. After a change, make the PNG file again:

```bash
docker run --rm -v "$PWD":/workspace -w /workspace debian:trixie-slim sh -c "apt-get update -qq && apt-get install -y -qq librsvg2-bin && rsvg-convert -w 1024 -h 1024 AppIcon.svg -o App/Assets.xcassets/AppIcon.appiconset/AppIcon.png"
```

## Pictures of the documentation

`docs/screens/` holds screenshots of a simulator at 603 x 1311 pixels, with the language button on EN. `tools/render_screens.py` puts them in an iPhone 18 Pro frame, replaces the status bar with 9:41, and writes `docs/images/`: `hero.png` and `screens.png` for the README, and one `phone-<name>.png` for each screen.

```bash
docker run --rm -v "$PWD":/workspace -w /workspace python:3.12-slim sh -c "apt-get update -qq && apt-get install -y -qq fonts-inter && pip install -q pillow numpy && python -I tools/render_screens.py"
```

To add a screen, save its screenshot in `docs/screens/` at the same size, and add its name and caption to the table `CAPTIONS` of the script.

## Other tools

- The Body filter: `tools/body_filter.py`, see the Body documentation.
- The profile of Mic enhance: `tools/mic_profile.py`, see the Mic enhance documentation.
- The drum sounds: `tools/make_kit.py`, see the Drums documentation.
- The pedal firmware: `pedal/firmware/`, see the Enya pedal documentation.

## Rules

`agents.md` holds the rules for LLM sessions on this repository: small steps, a test before a feature is complete, a commit for each step, and documentation that follows the writing rules (Simplified Technical English, one paragraph per line, no filler words).
