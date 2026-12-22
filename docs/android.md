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

Two more buttons measure the UMC202HD directly over USB, without the sound driver of the phone (see USB test). Start audio still uses the sound driver, so its sound has gaps.

Not written yet: audio over direct USB, input 2 to input 4, the settings of the channel strips, the looper, the pedal, the drums, the recording, the songs and Spanish.

## Structure

| Part | Contents |
|---|---|
| `DSP/` | all sound processing, the same Swift code as in the iPhone app |
| `android/native/` | the audio engine in Swift: AAudio streams, the audio thread, the direct USB test and the functions that Kotlin calls |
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

## USB test

The interface has one clock, so each input transfer of 1 ms starts one output transfer with the same number of frames. The test runs with 8, 6, 4, 3 and 2 output transfers in the queue, 6 seconds each. The voice channel strip runs during the test.

1. Press USB test, silent, and allow the app to use the UMC202HD. This test finds lost samples.
2. For the latency, turn the speaker off and disconnect it. Connect a cable from output 1 to input 1. Turn off DIRECT MONITOR. Set OUTPUT and GAIN 1 to the middle.
3. Press USB delay test. The app plays clicks and measures when they come back.
4. Remove the cable and turn OUTPUT and GAIN 1 to the minimum before you connect the speaker.

## Verified

- The DSP package compiles for Android without a change.
- The build in Docker makes a signed APK for 64-bit ARM and Android 12 or later.
- The app installs over Wi-Fi and opens on the Moto G72, which runs 64-bit Android 13.
- The Moto G72 finds the UMC202HD, and the input and the output start.

## Problems measured on the Moto G72 with the UMC202HD

- The sound has gaps all the time. With the output on, the input gives only 25 % to 82 % of its samples, depending on how the streams open. Without the output, the input gives all samples at 48 kHz. The probable cause is that the sound driver of the phone sets one sample rate for the input and another for the output, but the interface has only one clock.
- The streams were opened in a different order, at 48, 96 and 192 kHz, and with and without the low-latency mode. No combination gave a complete input and a low latency.
- The output alone adds about 30 ms. The input adds more. This is too late for live singing and guitar.
- The processing of one input needs about 40 % of a slow core of the phone and about 13 % of a fast core. Android puts the audio thread on a slow core.

## Results of the USB test on the Moto G72 with the UMC202HD

- All samples arrive at 48 kHz. No packet was lost and the output had no gap, in ten runs of 6 seconds.
- The latency through a cable, with the converters of the interface:

| Queue | Latency |
|---|---|
| 8 ms | 12.5 ms |
| 6 ms | 10.5 ms |
| 4 ms | 9.5 ms |
| 3 ms | 7.5 ms |
| 2 ms | 6.5 ms |

- One input needs about 24 % of a fast core. Single blocks needed up to 100 % of their time, so a queue of 2 ms has little margin.

Not verified: runs longer than 6 seconds, live sound over direct USB, four inputs, and the UMC404HD.
