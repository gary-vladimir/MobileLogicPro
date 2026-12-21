# Channel strip

A channel strip is the processing chain of one input of the audio interface. The app has one channel strip for each input, four at most. The instrument of a channel strip decides its presets and its effects: pitch correction, harmony and Mic enhance for a voice, Body for an acoustic guitar, drive and an amplifier sound for an electric guitar.

![The channel strip of an acoustic guitar with Body, Drive and Delay on](images/phone-channel-strip.png)

## Terms

- Interface: the USB audio device that connects the microphones, the instruments and the speaker to the iPhone.
- Instrument: what is connected to an input: Voice, Acoustic guitar, Electric guitar, Piano, Ukulele or Track.
- Preset: the EQ and compressor settings of a channel strip.
- EQ (equalizer): filters that make ranges of frequencies louder or softer.
- Compressor: lowers the level of loud passages, so the level stays more even.
- Reverb send: how much of a channel strip goes to the shared reverb.
- Key: the first note of the scale, from C to B. The app writes a key the way musicians write it, with a flat or with a sharp, for example Eb major and C# minor.
- Scale: the notes that pitch correction may move the voice to.
- Tempo: the speed of the song in beats per minute (BPM).
- Cent: 1/100 of a semitone.

## Signal path

```
input -> Body -> Mic enhance -> pitch correction -> harmony -> EQ -> compressor -> drive -> speaker cabinet -> chorus -> tremolo -> delay -> level -> mix
                                                                                                                              \-> reverb send -> shared reverb
```

Each instrument runs only its own parts:

| Instrument | Presets | Microphone sound | Pitch | Effects |
|---|---|---|---|---|
| Voice | Natural, Warm, Bright, Flat | Mic enhance | Correction, Harmony | Chorus, Echo |
| Acoustic guitar | Natural, Warm, Bright, Flat | Body | | Drive, Chorus, Tremolo, Delay |
| Electric guitar | Clean, Crunch, Lead, Flat | | | Drive, Chorus, Tremolo, Delay |
| Piano | Natural, Warm, Bright, Flat | | | Chorus, Tremolo, Delay |
| Ukulele | Natural, Warm, Bright, Flat | | | Chorus, Tremolo, Delay |
| Track | Flat only (not shown) | | | none |

Track is for any other instrument, for example a drum pad with its own sounds: it has Level and Reverb, and no EQ, compressor or effect. More than one channel strip can have the same instrument. For the voice, the app calls the delay Echo.

## Controls of a channel strip

- The label above the instrument name shows the input number. Press the instrument name to select the instrument.
- Off turns the channel strip off. The app does not process an input that is off, does not record a video of it, and leaves it out of the loop and out of the picture of the mix video. Its channel strip shows only the input number, the instrument and Turn on. Its settings stay stored.
- Mute only silences a channel strip: the app still processes and records its input.
- The line under the name lists the controls that are on, for example "Body, Drive, Delay Dotted 8th". A hold of a pedal button can switch a control that is far down the screen, and this line shows it without a scroll.
- The meter shows the level after the channel strip. Its segments are green, yellow above -12 dB and red above -3 dB. Keep the meters out of the red zone.
- CLIP, next to the meter, turns red for 2 seconds when the input of the interface reaches full level. Then the interface distorts the sound before the app gets it, and no setting of the app can repair it: turn the GAIN knob of the input down. The meter cannot show this, because Level and the compressor change the level after the input.
- Level sets the volume of the channel strip in the mix. Reverb sets the reverb send.
- Press the name of an effect to turn it on or off. The name has the color of the channel strip while the effect is on, and a slider for its amount shows below.

Every amount moves to its new value over a few milliseconds, so a switch or a slider makes no click.

Swap inputs, below the channel strips, exchanges input 1 and input 2 between the first two channel strips. Use it when their cables are connected the other way around. Input 3 and input 4 stay with the third and the fourth channel strip.

## Presets

Each preset sets a high-pass filter, a low shelf, a peak, a high shelf and the compressor. Flat applies no EQ and no compression. The values (frequency in Hz, gain in dB):

| Instrument | Preset | High-pass | Low shelf | Peak | High shelf | Compressor (threshold, ratio, makeup) |
|---|---|---|---|---|---|---|
| Voice | Natural | 90 | 200, -2 | 3000, +2 | 10000, +2 | -18 dB, 3:1, +3 dB |
| Voice | Warm | 80 | 200, +2 | 2500, -1.5 | 9000, -1 | -18 dB, 3:1, +3 dB |
| Voice | Bright | 110 | 250, -3 | 4500, +3 | 10000, +4 | -20 dB, 4:1, +4 dB |
| Acoustic guitar | Natural | 80 | 180, -2 | 1200, -3 | 8000, +2 | -16 dB, 2.5:1, +2 dB |
| Acoustic guitar | Warm | 70 | 150, +2 | 2000, -4 | 7000, -2 | -16 dB, 2.5:1, +2 dB |
| Acoustic guitar | Bright | 100 | 200, -4 | 3500, +2 | 8000, +4 | -16 dB, 3:1, +2 dB |
| Piano | Natural | 40 | 150, -1 | 2500, +1 | 9000, +1.5 | -16 dB, 2:1, +1.5 dB |
| Piano | Warm | 40 | 150, +2 | 3000, -2 | 8000, -2 | -16 dB, 2:1, +1.5 dB |
| Piano | Bright | 60 | 200, -2 | 4000, +2 | 9000, +4 | -16 dB, 2.5:1, +2 dB |
| Ukulele | Natural | 100 | 250, -2 | 1500, -3 | 8000, +2 | -16 dB, 2.5:1, +2 dB |
| Ukulele | Warm | 90 | 250, +2 | 2500, -4 | 7000, -2 | -16 dB, 2.5:1, +2 dB |
| Ukulele | Bright | 120 | 300, -3 | 4000, +2 | 9000, +3 | -16 dB, 3:1, +2 dB |

The peak cut near 1 to 2 kHz of the acoustic guitar and the ukulele reduces the harsh sound of a pickup under the saddle. The EQ values of the Ukulele presets are estimates and are not checked by ear.

### Amplifier presets

Clean, Crunch and Lead of the Electric guitar are for a guitar that is connected to the interface without an amplifier. Each one sets the drive and adds a speaker cabinet filter. The filter removes the frequencies above 5 kHz, as the speaker of a guitar amplifier does. The EQ comes before the drive: less bass and more middle keep the distorted sound clear.

| Preset | High-pass | Low shelf | Peak | High shelf | Compressor | Drive |
|---|---|---|---|---|---|---|
| Clean | 80 | 200, 0 | 2500, +2 | 6000, +3 | -18 dB, 3:1, +3 dB | 0 % |
| Crunch | 100 | 200, -3 | 800, +3 | 6000, 0 | off | 35 % |
| Lead | 120 | 200, -4 | 1000, +5 | 6000, 0 | off | 75 % |

Use Flat when the guitar comes from an amplifier simulator or from pedals.

## Pitch correction and harmony

Pitch correction moves each sung note to the nearest note of the scale. Harmony adds a second voice a third above, a third below or a fifth above the sung note.

1. Under Key and tempo, select the key and the scale of the song. For a song that changes key, select No key.
2. On the voice channel strip, press Correction or Harmony under Pitch to turn them on or off.
3. While Harmony is on, select 3rd up, 3rd down or 5th up.

The readout shows the target note and the distance of the sung note from it in cents.

- Scales with a name: Major, Minor, Chromatic (all 12 notes), Harmonic minor, Major pentatonic and Minor pentatonic.
- The note keyboard under Key and tempo shows one octave from C to B. A key is green while its note is in the scale, and the key of the song has a white border. A press on a note removes a green note from the scale or adds a gray note to it. The result is a Custom scale.
- No key moves each sung note to the nearest of all 12 notes. A sung note that is more than half a semitone off moves to the wrong note, because no scale excludes it. Harmony and the drum sounds that follow the key use the last key and scale, which the card shows. A press on a key turns No key off. A song stores No key and Strength.
- Strength is the share of the distance to the target note that the voice moves. 100 % moves it all the way, 50 % moves it half of the way and keeps more of the vibrato, 0 % does not change the pitch. Lower it when the voice sounds robotic. It does not change the harmony voice.
- Retune speed is the time that pitch correction takes to reach the target note. 0 ms gives the hard robotic effect, 30 ms sounds natural, higher values keep vibrato.
- The harmony voice uses only notes of the scale. With a scale that does not have 7 notes, it uses the Major scale, or the Minor scale when the scale has the minor third and not the major third. The harmony voice is silent on sounds without pitch, such as "s" and "t".
- Pitch correction adds 2 ms plus up to one period of the sung note to the latency.

How it works: `PitchDetector.swift` finds the frequency of the voice with the YIN algorithm (de Cheveigne and Kawahara, 2002), on a copy of the signal reduced to about 16 kHz to save processing time. `PitchShifter.swift` changes the pitch by reading a delay line faster or slower than it is written. When the read position gets too close to or too far from the write position, it jumps by exactly one period of the voice and crossfades, so the jump makes no click. `PitchCorrector.swift` selects the target note and runs one shifter for the corrected voice and one for the harmony voice.

## Effects

- Drive: overdrive. It clips the signal softly, like an amplifier that is turned up too far.
- Chorus: adds a copy of the signal with a slowly moving pitch, so one voice or guitar sounds like two.
- Tremolo: moves the volume down and up 5 times per second.
- Delay (Echo for a voice): repeats the signal after a set time. When you turn the delay off, the last repeats fade out over up to 20 seconds.

### Delay presets

| Preset | Time | Repeats | Tone |
|---|---|---|---|
| Slapback | 110 ms | one repeat | 5 kHz |
| Quarter | one beat | feedback 40 % | dark, 2.5 kHz |
| Dotted 8th | 3/4 of a beat | feedback 30 % | 5 kHz |
| Ambient | 3/4 of a beat | feedback 60 %, many soft repeats | 2 kHz |
| Take It All | 3/4 of a beat at 152 BPM | feedback 35 % | 6 kHz |
| Jungle | 318 ms | feedback 45 % | 6 kHz |

All presets except Slapback and Jungle follow the tempo. With Dotted 8th, picked eighth notes turn into a stream of sixteenth notes. A new delay preset sets the delay slider to the level that fits the preset.

Set the tempo under Key and tempo: press Tap on each beat for one bar, or use the - and + buttons. A pause of more than 2 seconds starts a new count.

## Shared parts

All channel strips share these parts:

- Reverb: one Freeverb room reverb (8 parallel comb filters and 4 allpass filters per side). Each channel strip, the loop and the drums have their own reverb send.
- Limiter: lowers the gain when the mix is too loud, to protect the speaker. It keeps the output below 89 % of full level. The gain drops at once, stays while the mix stays loud, and recovers in about 100 ms after the mix is softer. The gain follows the highest peak of the last 30 ms to 60 ms, so it does not move inside one cycle of a low note, and a loud bass note keeps its shape. The LIMIT light in the bottom bar turns red when it works. The limiter does not stop feedback.
- Mono or Stereo, under Output. Mono sends the same signal to outputs 1 and 2 of the interface. Use Mono with one speaker. Stereo sends a different reverb signal to each output.
- One key, one scale and one tempo. No key applies to all channel strips.

## Example songs

The two songs of a new installation put the guitar effects on the second channel strip, so select the guitar there. They leave the other channel strips without effects.

For "Take It All" by Hillsong United, press the Take It All song. It turns on Delay with the Take It All delay preset, and sets the key to B major and the tempo to 152 BPM, the values of the original recording. The repeat comes 296 ms after each note. Pick the riff in eighth notes. If the band plays at another tempo, press Tap in time with the drummer. The level and the number of repeats are usual values for a dotted eighth delay, not values measured from the recording. Change the level with the delay slider.

For "Welcome to the Jungle" by Guns N' Roses, press the Welcome to the Jungle song. It turns on Drive and Delay with the Jungle delay preset. The delay time of 318 ms, the five to six repeats and the repeat level equal to the picked notes are the settings of the original recording. The amount of Drive is an estimate. The original uses the delay in the intro only, so turn Delay off after the intro. The song sets the tempo to 122 BPM and the key to Eb minor, because the guitars of the original are tuned one semitone down. With a guitar in standard tuning, select the key E.

## Limits

- All inputs share one key, one scale, one tempo and one reverb. Two singers cannot have pitch correction in two different keys.
- Swap inputs exchanges input 1 and input 2 only. When the cables of input 3 and input 4 are connected the other way around, exchange the cables, or select the other instrument on each of the two channel strips.
- Each open microphone lowers the speaker volume at which feedback starts. With four microphones, feedback starts at a speaker volume about 6 dB lower than with one microphone. Turn off the channel strip of an input that you do not use.

## Verification

- The DSP tests in Docker cover the EQ filters, the compressor, the limiter and its hold, the count of clipped input samples, the switch of pitch correction and harmony without a click, the reverb, pitch detection, pitch correction for one and for two voices, its strength, No key, the scales, Custom scales, the note names of each key, harmony, drive, chorus, tremolo, delay, the presets of every instrument, Track without effects, the speaker cabinet filter, the swap of the inputs and inputs that are off.
- On the iPhone with a microphone on input 1 and an acoustic guitar on input 2: reverb, pitch correction, harmony, chorus and delay work. Pitch correction in Eb major sounds right by ear.
- On a simulator: every control of the channel strip, the key names, No key, the Scale menu and the note keyboard. The channel strip of Track shows only Level and Reverb, and the channel strip of Ukulele shows Chorus, Tremolo and Delay.
- Not verified on the iPhone: Strength and No key with a live voice, the amplifier presets, the piano presets, Ukulele, Track, and the scales other than Major with sound.
