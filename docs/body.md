# Body

Body makes the cable signal of an acoustic guitar sound like a microphone in front of the guitar. The pickup under the saddle of an electro-acoustic guitar hears the strings, but not the resonance of the wooden body. So the cable signal sounds thin and harsh. Body adds this resonance with a filter that is measured from one guitar, one pickup and one microphone position.

![The channel strip of an acoustic guitar with Body at 100 %](images/phone-channel-strip.png)

## Terms

- Cable signal: the signal of the pickup of the guitar, through the guitar cable.
- Microphone sound: the signal of a microphone 20 to 30 cm in front of the guitar.
- Filter: a calculation that changes the tone of a signal. Body uses an FIR filter (finite impulse response): each output sample is a weighted sum of the last 2048 input samples.
- Tap: one weight of the FIR filter.
- Channel strip: the processing chain of one input of the audio interface. Body is the first part of the channel strip of the instrument Acoustic guitar.
- Feedback: the speaker sound reaches the guitar or the microphone and builds up to a loud tone.

## Use Body

1. On the channel strip of the guitar, select the instrument Acoustic guitar.
2. Press Body under Microphone sound.
3. Set the Body slider. At 0 % the channel strip uses the cable signal alone, at 100 % the microphone sound alone, and at 50 % half of each.

Body makes the low range of the guitar louder, so feedback can start at a lower speaker volume. If a low tone builds up, lower the Body slider. Body adds no latency. A song does not change Body.

A hold of a pedal button can switch Body on and off (select it as a hold action in the Pedal card).

## How the filter is made

The filter comes from two recordings of the same playing: the cable and a microphone, at the same time. `tools/body_filter.py` finds the 2048 taps (43 ms at 48 kHz, the sample rate that the app requests) that make the filtered cable signal as close as possible to the microphone signal (a least-squares fit).

1. The sound needs time to travel from the guitar to the microphone. The tool moves the microphone signal earlier by this time, so the filter starts when the sound arrives and adds no latency.
2. The tool computes the least-squares filter.
3. That result is too quiet in the ranges that a filter cannot predict, mainly the treble. So the tool raises those ranges by up to 12 dB, to the long-term level of the microphone. This correction has minimum phase, so it adds no latency.
4. The tool sets the loudness of the result to the loudness of the cable, so the Body slider does not change the level much: at 50 % the level is about 2 dB lower. It selects the polarity that loses the least level at 50 %.

The tool does not learn from the seconds 60 to 90 and 260 to 290 of the recording. It prints how much of the microphone signal the filter explains in these parts. For the filter in the app this value is 57 %. The rest is the movement of the guitar, the noise of the pick and the fingers, and the room, which a fixed filter cannot add.

## Make the filter for another guitar

The filter in the app fits one guitar, its pickup and one microphone position. `DSP/Sources/DSP/BodyFilter.swift` contains the taps.

1. Turn the speaker off. Connect a microphone to input 1 and the cable of the guitar to input 2. Put the microphone 20 to 30 cm in front of the guitar.
2. Record 5 minutes of both inputs at the same time: every string, chords, single notes, soft and loud, strummed and picked. The CLIP lights of the interface must stay off. The app can make this recording: Record saves one video of each input, without effects, and the videos start at the same moment.
3. Save each input as a mono WAV file at 48 kHz and 16 bits: `measure/cable.wav` and `measure/mic.wav`. The two files must start at the same moment. Git ignores the `measure` folder.
4. Run the tool in Docker from the repository root. It writes a new `BodyFilter.swift`.

```bash
docker run --rm -v "$PWD":/workspace -w /workspace python:3.12-slim sh -c "pip install -q numpy scipy && python tools/body_filter.py measure/cable.wav measure/mic.wav"
```

5. Run the DSP tests, then install the app again.

## Processing

`DSP/Sources/DSP/Body.swift` runs the filter on the audio thread. It keeps the last 2048 input samples two times, one copy after the other, so the samples from the oldest to the newest are always one block in memory. The taps are stored in reverse order, so the filter reads the taps and the samples in the same direction. The sum uses four partial sums that the processor adds at the same time (SIMD), which makes an acoustic guitar with every effect 1.4 times faster than with one sum.

On a Mac with an M1 Max processor, an acoustic guitar with Body and every effect needs 1.3 % of one processor core. If the load in the top bar of the app comes close to 100 %, or the sound has gaps, turn off Body on one channel strip.

## Verification

- The Body filter passes its tests in Docker.
- Its sound is checked by ear with files made on the Mac from a recording of the guitar.
- On the iPhone with the guitar, Body sounds right by ear.
