# Android

The Android version of MobileLogicPro is for a Motorola Moto G72. It is a second app in the folder `android`. The iPhone app does not change.

## Terms

- Interface: the USB audio device that connects the microphones, the instruments and the speaker to the phone.
- AAudio: the Android system library for sound with low latency.
- Latency: the time from the input to the output.
- APK: the file that installs an Android app.
- adb (Android Debug Bridge): the Google tool that installs an app from a computer.
- Channel strip: the processing chain of one input of the interface in the app.

## State

The app sends input 1 of the interface through the voice channel strip, the reverb and the limiter to outputs 1 and 2. The screen has the start button, the meter of input 1, the volume and the measurements: latency, block size, load and gaps.

Not written yet: input 2 to input 4, the settings of the channel strips, the looper, the pedal, the drums, the recording, the songs and Spanish.

## Structure

| Part | Contents |
|---|---|
| `DSP/` | all sound processing, the same Swift code as in the iPhone app |
| `android/native/` | the audio engine in Swift: AAudio streams, the audio thread and the functions that Kotlin calls |
| `android/app/` | the screen in Kotlin with Jetpack Compose (the Android screen library), and the search for the interface |
| `android/Dockerfile` | the build tools: Swift 6.4.4 with its Android SDK, Android SDK, NDK r30 (the Android tools for native code) and Gradle |

The output stream calls the audio engine for each block. The engine reads the input stream, runs the `Mixer` of the DSP package and writes the output.

## Protections

- Audio starts only when the input and the output are both a USB audio device. The app never uses the microphone or the speaker of the phone.
- The app asks before it starts with a device that is not a UMC202HD or UMC404HD.
- Audio stops when the interface is disconnected, and when the app leaves the screen.
- Volume is 0 when the app starts.

## Build

Build the image one time. This step accepts the [Android SDK License Agreement](https://developer.android.com/studio/terms).

```bash
docker build --platform linux/amd64 -t mlp-android android
```

Build the app. The APK is `android/app/build/outputs/apk/debug/app-debug.apk`.

```bash
docker run --rm --platform linux/amd64 -v "$PWD":/workspace -v mlp-android-gradle:/root/.gradle -v mlp-android-keys:/root/.android mlp-android /workspace/android/build.sh
```

The volume `mlp-android-keys` holds the key that signs the app and the key of adb. Without it, the phone refuses an update of the app and needs a new pairing.

## Prepare the phone

1. Connect the phone to the same Wi-Fi network as the Mac.
2. Open Settings, About phone. Press Build number 7 times.
3. Open Settings, System, Developer options. Turn on Wireless debugging.
4. Make sure that Disable USB audio routing is off in Developer options.
5. Press Wireless debugging, then Pair device with pairing code. The phone shows an address with a port, and a code.
6. Pair on the Mac with that address. adb asks for the code.

```bash
docker run --rm -it --platform linux/amd64 -v mlp-android-keys:/root/.android mlp-android adb pair ADDRESS:PORT
```

## Install

Use the address and port of the main Wireless debugging screen. This port is different from the port for the pairing, and it changes when Wireless debugging starts again.

```bash
docker run --rm --platform linux/amd64 -v "$PWD":/workspace -v mlp-android-keys:/root/.android mlp-android /workspace/android/install.sh ADDRESS:PORT
```

The install goes over Wi-Fi because the interface uses the only USB port of the phone.

## First test

1. Turn the speaker off. Turn the OUTPUT knob and the GAIN knobs of the interface to the minimum. Turn off DIRECT MONITOR on the interface.
2. Connect the microphone to input 1, and the interface to the phone. If the interface does not start, connect it through a powered USB-C hub.
3. Open the app, press Start audio and allow the microphone.
4. Raise GAIN 1 until the meter moves.
5. Set the volume of the phone to the maximum. Turn on the speaker at a low volume. Raise Volume in the app, then OUTPUT, slowly.
6. Read the status lines. A latency of 20 ms or less is good. More than 30 ms is too late for live singing and guitar.

The latency comes from the timestamps of Android. The converters of the interface can add time that Android does not know.

## Verified

- The DSP package compiles for Android without a change.
- The build in Docker makes a signed APK for 64-bit ARM and Android 12 or later.

- The app installs over Wi-Fi and opens on the Moto G72, which runs 64-bit Android 13.
- The Moto G72 allows the direct audio path of AAudio (MMAP, a memory buffer shared with the audio driver), but does not declare the Android low-latency audio feature. Only a measurement with the interface shows the latency.

Not verified: the sound, the latency, the UMC202HD and the UMC404HD with the Moto G72.
