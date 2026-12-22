# Android

The Android version of MobileLogicPro is for a Motorola Moto G72. It is a second app in the folder `android`. The iPhone app does not change.

## Terms

- Interface: the USB audio device that connects the microphones, the instruments and the speaker to the phone.
- Sound driver: the part of Android that controls the interface for all apps.
- Real-time priority: the audio thread runs before all other work of the phone.
- Latency: the time from the input to the output.
- APK: the file that installs an Android app.
- adb (Android Debug Bridge): the Google tool that installs an app from a computer.
- Channel strip: the processing chain of one input of the interface in the app.

## State

The app sends the two inputs of the UMC202HD through their channel strips, the reverb and the limiter to outputs 1 and 2. At the first start, input 1 is a voice and input 2 is an acoustic guitar.

Each input has these settings. They stay after the app closes:

- the instrument, its presets, the level and the reverb
- Mute, and Off, which stops the processing of the input
- the effects of the instrument: Mic enhance, body, drive, chorus and tremolo

The start button and the volume stay in view. Below the volume are three measurements:

- load: the part of the time that the processing needs. At 100 % the sound has gaps.
- gaps: how often the audio thread came too late for the output.
- lost: packets that did not arrive from the interface.

Not written yet: the UMC404HD with input 3 and input 4, the delay and the pitch correction with the key and the tempo, the reset button, the clip light, the looper, the pedal, the drums, the recording, the songs and Spanish.

## Structure

| Part | Contents |
|---|---|
| `DSP/` | all sound processing, the same Swift code as in the iPhone app |
| `android/native/` | the audio engine in Swift: USB transfers, the audio thread and the functions that Kotlin calls |
| `android/app/` | the screen in Kotlin with Jetpack Compose (the Android screen library), and the search for the interface |
| `android/Dockerfile` | the build tools: Swift 6.4.4 with its Android SDK, Android SDK, NDK r30 (the Android tools for native code) and Gradle |

## Audio path

The app talks to the interface directly over USB, because the sound driver of the phone is not good enough (see Measurements). The app takes the interface from the sound driver at the start and gives it back at the stop.

The input and the output of the interface have the same clock. Each input transfer of 1 ms goes through the `Mixer` of the DSP package and starts one output transfer with the same number of frames. Four output transfers wait in the queue.

An app cannot ask for real-time priority, but Android gives it to the callback of a low-latency sound stream. The engine opens a silent stream to the speaker of the phone and runs in its callback, on the two fast cores.

## Protections

- Audio starts only with a UMC202HD. The app never uses the microphone of the phone, and it plays only silence on the speaker of the phone.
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
4. Press Wireless debugging, then Pair device with pairing code. The phone shows an address with a port, and a code.
5. Pair on the Mac with that address. adb asks for the code.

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
2. Connect the microphone to input 1, the guitar to input 2, and the interface to the phone. If the interface does not start, connect it through a powered USB-C hub.
3. Open the app, press Start audio and allow the microphone. Allow the app to use the UMC202HD, then press Start audio again. Android asks again after each new connection of the interface.
4. Raise GAIN 1 and GAIN 2 until the meters move.
5. Turn on the speaker at a low volume. Raise Volume in the app, then OUTPUT, slowly.
6. Read the measurements. Lost must stay at 0, and gaps must grow by 1 or less in 5 minutes.

## Measurements

Measured on the Moto G72 with the UMC202HD at 48 kHz.

Through the sound driver of the phone:

- With the output on, the input gives only 25 % to 82 % of its samples. The probable cause is that the driver sets one sample rate for the input and another for the output, but the interface has only one clock. Another order of the streams, 96 or 192 kHz, and streams without the low-latency mode did not help.
- The output alone adds about 30 ms.

Directly over USB, all samples arrive. The latency through a cable from output 1 to input 1, with the converters of the interface:

| Queue | Latency |
|---|---|
| 8 ms | 12.5 ms |
| 6 ms | 10.5 ms |
| 4 ms (in use) | 9.5 ms |
| 3 ms | 7.5 ms |
| 2 ms | 6.5 ms |

One input needs about 27 % of a fast core, and two inputs about 40 %. With Mic enhance and all effects on, the load is about 50 %.

## Verified

- The DSP package compiles for Android without a change.
- The app installs over Wi-Fi and runs on the Moto G72 with 64-bit Android 13.
- In a run of 5 minutes at volume 0, with real-time priority, no packet was lost and the audio thread came too late one time. With normal priority it came too late about 100 times in 5 minutes.
- In a run of 5 minutes with two inputs and no signal, no packet was lost and the audio thread never came too late.
- A voice on input 1 and a guitar on input 2 sound good through the speaker.
- With a test tone on both inputs, the meters follow mute, level, the presets and the effects. The reverb setting reaches the engine, and Off lowers the load.
- The settings stay after the app closes.
- Audio stops and starts again with the buttons.

Not verified: the sound of each effect, four inputs, the UMC404HD, and a long run with all effects on.
