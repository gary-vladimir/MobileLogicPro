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
- Looper: the part of the app that records a phrase and repeats it.
- Drum pad: a USB MIDI instrument with pads that plays the drum sounds of the app.
- Pedal: the footswitch that controls the looper over Bluetooth.

## State

The app has every feature of the iPhone app, with the same screen and the same default settings:

- one channel strip for each input of the interface, up to four: instrument, presets, level, reverb, Mute, Off, level meter and CLIP light
- Mic enhance, body, drive, chorus, tremolo, delay presets, pitch correction and harmony
- key, scale, tempo and Tap
- the looper, the pedal with its lights and its two hold actions
- the drums: four kits, the pad editor, the drum guide and the drum pad
- Swap inputs, mono or stereo output, Volume, the limiter and the LIMIT light
- songs, Reset all settings, English and Spanish
- recording: one video of the mix, one of each input and one of the drums

These parts are different from the iPhone app:

- The videos are in the folder `Movies/MobileLogicPro` of the phone. When a video fails, its sound is in `Music/MobileLogicPro`.
- When a recording loses sound, the last line of its picture shows "Lost" with the number of seconds, and starts with an orange warning sign.
- The top bar shows three measurements. Load is the part of the time that the processing needs: at 100 % the sound can have gaps. Gaps is how often the audio thread came too late for the output. Lost is the number of packets that did not arrive from the interface. The top bar shows gaps and lost only after the first one.
- The volume buttons of the phone do not change the sound of the app. The notification sounds of the phone do not reach the interface while audio runs.

## Structure

| Part | Contents |
|---|---|
| `DSP/` | all sound processing, the same Swift code as in the iPhone app |
| `android/native/` | the audio engine in Swift: USB transfers, the audio thread and the functions that Kotlin calls |
| `android/app/` | the Kotlin part: the screen with Jetpack Compose (the Android screen library), the settings and songs, the search for the interface, the pedal, the drum pad and the recording |
| `App/Drums/` | the drum recordings, the same files as in the iPhone app |
| `android/Dockerfile` | the build tools: Swift 6.4.4 with its Android SDK, Android SDK, NDK r30 (the Android tools for native code) and Gradle |

## Audio path

The app talks to the interface directly over USB, because the sound driver of the phone is not good enough (see Measurements). The app takes the interface from the sound driver at the start and gives it back at the stop.

The app reads the streams of the interface from its USB descriptors (the list of its functions). It needs an interface of the class USB Audio 2.0 with 1 to 4 inputs and samples of 24 or 32 bits.

The input and the output of the interface have the same clock. Each input transfer of 1 ms goes through the `Mixer` of the DSP package and starts one output transfer with the same number of frames. Four output transfers wait in the queue.

An app cannot ask for real-time priority, but Android gives it to the callback of a low-latency sound stream. The engine opens a silent stream to the speaker of the phone and runs in its callback, on the two fast cores. Android moves the thread to a slow core each time the app goes to the background or comes back, so the thread checks its core in each block and moves back.

Audio continues when the screen is off or another app is in front. A foreground service (a part of the app that Android does not stop) shows a notification while audio runs.

## Recording

One thread copies the sound of all tracks from the audio engine to a raw file. It does nothing slow, and a memory of 2 seconds holds the sound when the thread has to wait. A second thread reads the raw file and encodes one AAC file (compressed audio) for each track. When the phone is slow, the second thread falls behind and Saving takes longer, but the recording is complete.

The raw file needs 40 MB per minute. The app deletes it when the encoding ends.

## Protections

- Audio starts only with a USB audio interface. The app never uses the microphone of the phone, and it plays only silence on the speaker of the phone.
- When the interface is not a Behringer UMC, the app shows its name and asks before it starts.
- Audio stops when the interface is disconnected, and when you remove the app from the list of open apps.
- Volume is 0 in a new installation and after Reset all settings. The app keeps the last Volume, so do the steps of First test before each start.
- Input 3 and input 4 are muted in a new installation and after a reset.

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
2. Connect the microphone to input 1, the guitar to input 2, and the interface to the phone. If the interface does not start, connect it through a powered USB-C hub. The drum pad needs the hub too.
3. Open the app and allow the nearby devices. The pedal needs this permission.
4. Press the power button. Allow the microphone, and allow the app to use the interface. Android asks again after each new connection of the interface.
5. Raise GAIN 1 and GAIN 2 until the meters move.
6. Turn on the speaker at a low volume. Raise Volume in the app, then OUTPUT, slowly.
7. Turn on the pedal. The dot next to Loop turns green.
8. Read the top bar. Lost must stay at 0, and gaps must grow by 1 or less in 5 minutes.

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

One input needs about 27 % of a fast core, and two inputs about 40 %. With pitch correction, harmony, Mic enhance, all effects of both inputs and a loop of four layers, the load is 50 % to 62 %.

## Verified

On the Moto G72 with 64-bit Android 13 and the UMC202HD:

- At a gig, a voice with pitch correction on input 1 and a guitar with Body on input 2 sound right through the speaker.
- In a run of 5 minutes at volume 0 with two inputs, no packet was lost and the audio thread never came too late.
- With all effects on, no gap occurred in 1 minute with the app in front, in 4 minutes with the screen off, during 12 changes of the drum kit, during 8 changes of the tuning of a pad, and while the app saved a recording. In about 30 minutes of other tests, two single gaps occurred, one of them seconds after an installation. The cause is not known.
- Each loop button does its action, with Snap to notes on and off.
- A recording of the mix, both inputs and the drums has the right length, the sound of each pad hit and the right picture. When a video fails, the sound is saved.
- A recording of 5 min 45 s has the length of the clock, no lost sound, and equal left and right sides in mono mode. The app was in front and in the background, and for 90 seconds other programs kept all cores busy. The encoder was up to 18 seconds behind in that time. The live sound had one gap. In a shorter recording with a time with busy cores and a time with the screen off, no sound was lost.
- In a temporary build that stopped the recording thread for 6 seconds, the picture showed the lost 4 seconds and the warning sign. The tracks stayed in time with each other.
- Songs, the pedal menu, the key, the scale, Tap, the delay presets, Swap inputs, the pad editor, the drum guide, Spanish and Reset all settings work. The settings stay after the app closes.
- Audio stops when the app is removed from the list of open apps.
- A temporary build sent the bytes of the pedal and of the drum pad to the app. Each press, each hold and each hit did its action.

Not verified:

- the sound of harmony, delay, looper and drums through the speaker
- the Bluetooth connection and the lights of the pedal
- the drum pad through USB
- the UMC404HD and four inputs
- the question for an unknown interface
- a phone call while audio runs
- a run of more than 10 minutes with all effects on
