# Mic enhance

Mic enhance gives the karaoke microphone the tone of the Samson C01 studio microphone and removes most of its hiss. It is a button on the channel strip of a voice. Its values are measured from one karaoke microphone and one Samson C01, so it fits only this karaoke microphone.

## Terms

- Hiss: the steady noise of the karaoke microphone. It sounds like static.
- Samson C01: the studio condenser microphone that is the reference for the tone.
- Karaoke microphone: the wireless microphone that the values are measured from.
- Band: a range of frequencies one third of an octave wide. Mic enhance has 21 bands, from 125 Hz to 12.7 kHz.
- Profile: the measured values in `DSP/Sources/DSP/MicProfile.swift`.
- Long pause: a moment without singing, with at least 200 ms of silence before it. It contains only hiss and the sounds of the room.
- ITU-R 468: a standard weighting of the frequencies that follows how loud the ear hears hiss. It counts 6 kHz 12 dB more than 1 kHz.
- Latency: the time from the sound at the microphone to the sound from the speaker.

## Use Mic enhance

1. Connect the receiver of the karaoke microphone to an input of the interface.
2. On the channel strip of the input, select the instrument Voice.
3. Press Mic enhance under Microphone.

Mic enhance keeps the loudness of the voice, so the button does not change the level. It adds no latency. While the loop records the channel strip, the loop also makes up for the 27 ms delay of the karaoke microphone: it delays the other inputs of the loop by 27 ms and plays 27 ms ahead of its input. So a voice layer is in time with the loop and with the other inputs. A song does not change Mic enhance. The line under the instrument name shows "Mic enhance" while it is on, and the picture of the mix video lists it.

Use Mic enhance only with the karaoke microphone. With another microphone it removes soft parts of the voice and the treble.

The video of the mix contains the sound with Mic enhance. The video of the input contains the signal before the channel strip, without Mic enhance (see the Recording documentation).

## What the measurement found

Both microphones recorded the same 72 seconds of singing at the same time, the Samson C01 on input 1 and the karaoke microphone on input 2:

- The karaoke microphone is wireless and sends its sound 27 ms later than the Samson C01. The delay is in the microphone, so the app cannot remove it from the sound of the speaker. With the latency of the interface, the singer hears the voice from the speaker more than 30 ms late.
- The hiss is steady: it has the same level in the pauses and while the singer sings. It has the same level at every frequency from 2 kHz to 20 kHz (white noise). It has no clicks and almost no hum.
- The karaoke microphone gives no voice below 100 Hz and above about 12.5 kHz, only hiss. Above 15 kHz it has 27 dB more hiss than the Samson C01 at the same voice level.
- At the same voice level, the karaoke microphone has 5 to 8 dB more at 125 to 160 Hz, because the singer holds it near the mouth. It has 2 dB more at 1.6 kHz and 4 to 8 dB more at 4 to 6.3 kHz, which sounds harsh. Above 8 kHz it has less voice than hiss.
- With the GAIN knobs of the recording, the karaoke microphone is 8.7 dB quieter than the Samson C01.

## How Mic enhance works

```
input -> high-pass 100 Hz -> low-pass 12 kHz -> 21 band filters -> output gain -> rest of the channel strip
  |                                                   ^
  +-> 21 level meters, hiss meter above 15 kHz -------+
```

1. A high-pass filter at 100 Hz and a low-pass filter at 12 kHz remove the ranges without voice. The low-pass filter removes the hiss above 12 kHz, which the Samson C01 does not have.
2. Each band has a fixed gain that gives the karaoke microphone the tone of the Samson C01. Below 2 kHz the gains make the filtered karaoke signal as close as possible to the Samson C01 signal (a least-squares fit). Above 2 kHz the karaoke signal is mostly hiss, so the gains give the band the long-term level of the Samson C01, at most 6 dB above the least-squares fit.
3. Each band measures its level and compares it with the level of the hiss in the band. A band that is less than 8.3 dB above its hiss gets 4 dB quieter for each dB below, to at most 24 dB quieter. A band opens in 2 ms and closes in 80 ms, so the ends of words fade out naturally.
4. Above 15 kHz the karaoke microphone gives hiss alone, also while the singer sings. The app measures the level there over 1 second, and the profile gives the level of the hiss in each band relative to it. So the noise reduction follows the GAIN knob and the volume of the receiver.
5. The output gain keeps the loudness of the voice (K-weighting of ITU-R BS.1770, the standard measure of loudness).

The band filters are peak filters in series, so Mic enhance adds no latency. When a band changes its gain, its filter moves to the new values over about 1 ms. A sudden change of a filter makes a crackle when a loud voice goes through it.

Mic enhance comes before pitch correction in the channel strip, so pitch detection gets the signal without hiss. The channel strip documentation shows the full signal path.

## Measured result

Mic enhance in the app, on the recording of the profile. All signals have the level of the Samson C01 while the singer sings.

| Signal | Hiss in long pauses (ITU-R 468) | Tone difference to the Samson C01 |
|---|---|---|
| Karaoke microphone | -48.9 dB | 3.6 dB |
| Karaoke microphone with Mic enhance | -68.8 dB | 1.5 dB |
| Samson C01 | -61.2 dB | 0 dB |

- Mic enhance makes the hiss 20 dB quieter. In the long pauses the karaoke microphone is then quieter than the Samson C01 below 10 kHz, and at most 1 dB louder above 10 kHz. The Samson C01 also hears steady sounds of the room at 180 Hz and 1.7 kHz.
- The tone difference is the difference of the average level of each band while the singer sings, as an RMS value over the bands from 125 Hz to 8 kHz.
- The level of the singing changes by less than 0.1 dB.
- A band cannot separate the voice from the hiss in the same band. While the voice sings in a band, the hiss in that band stays, below the voice.
- Above 8 kHz the karaoke microphone has more hiss than voice, so the voice there stays 4 to 8 dB below the Samson C01.

## Make the profile for another microphone

1. Turn the speaker off. Connect the studio microphone to input 1 and the karaoke microphone to input 2. Put both microphones in front of the singer.
2. Record about 1 minute of singing with pauses, soft and loud. The CLIP lights of the interface must stay off. Record saves one video of each input, and the videos start at the same moment.
3. Copy the video of input 1 to `measure/voice/c01.mp4` and the video of input 2 to `measure/voice/karaoke.mp4`. Git ignores the `measure` folder.
4. Save the sound of each video as a mono WAV file at 48 kHz:

```bash
for name in c01 karaoke; do docker run --rm -v "$PWD/measure/voice":/v linuxserver/ffmpeg -y -i /v/$name.mp4 -vn -c:a pcm_f32le -ar 48000 -ac 1 /v/$name.wav; done
```

5. Run the tool in Docker from the repository root. It prints what it measures and writes a new `MicProfile.swift`.

```bash
docker run --rm -v "$PWD":/workspace -w /workspace python:3.12-slim sh -c "pip install -q numpy scipy && python -I tools/mic_profile.py measure/voice/c01.wav measure/voice/karaoke.wav"
```

6. Run the DSP tests. The test `micEnhanceRemovesTheHissOfTheRecording` runs only when `measure/voice/karaoke.wav` exists. It checks the hiss and the level of the singing, and writes `measure/voice/enhanced.wav` to listen to.
7. Install the app again.

The tool needs a karaoke microphone without voice above 15 kHz. For a microphone with voice above 15 kHz, the hiss meter must change.

## Processing

`DSP/Sources/DSP/MicEnhance.swift` runs on the audio thread. Each band has two band-pass filters that measure its level and one peak filter that sets its gain. The gains change every 32 samples. In a release build on a simulator on a Mac with an M1 Max processor, Mic enhance needs 1.6 % of one processor core.

## Limits

- The profile fits one karaoke microphone and one Samson C01. Another karaoke microphone needs its own profile.
- The recordings of the profile are compressed (AAC). On the iPhone, the hiss above 15 kHz can be a little different from the hiss in the recordings.
- When Mic enhance switches on or off during a loop recording, the other inputs of the loop jump by 27 ms in that recording.

## Verification

- The Mic enhance tests pass in Docker: white noise gets more than 20 dB quieter, the notes of a voice keep their level within 1.5 dB with hiss, the hiss above 4 kHz under a voice gets more than 20 dB quieter, and the switch makes no click.
- On the recording of the profile, the Swift code makes the hiss above 4 kHz in the long pauses 17.6 dB quieter and does not change the level of the singing. The other values of Measured result come from Python, from the output of the Swift code.
- The loop tests pass in Docker: the loop plays a sound of the karaoke microphone 27 ms earlier than it came, plays a sound of the guitar at its own time, and puts an overdub with the 27 ms delay at the right frame, with Snap to notes on and off.
- The button shows on the channel strip of a voice in the simulator, and "Mic enhance" shows in the line under the instrument name.
- Not verified yet: the sound by ear, and the karaoke microphone on the iPhone.
