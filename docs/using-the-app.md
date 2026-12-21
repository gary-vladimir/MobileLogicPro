# Using the app

MobileLogicPro has one screen. The top bar and the bottom bar stay in place, and the part between them scrolls.

![The screens of the app](images/screens.png)

## Terms

- Interface: the USB audio device that connects the microphones, the instruments and the speaker to the iPhone.
- Channel strip: the processing chain of one input of the interface: instrument, preset, level, reverb and effects.
- Instrument: what is connected to an input: Voice, Acoustic guitar, Electric guitar, Piano, Ukulele or Track.
- Song: a named copy of the key, the scale, the tempo, the effects and the drum kit.
- Load: the time that the app needs to process the sound, as a share of the available time. At 100 % the sound has gaps.
- Gap: a block of sound that was not ready in time. You hear a click or a short silence.
- Clipping: a signal that is too loud for the input of the interface. The interface cuts off the tops of the wave, and the sound is distorted.
- Latency: the time from a sound at an input to the same sound at the output.

## Screen

| Part | Contents |
|---|---|
| Top bar | LIVE or OFF, the devices in use, the sample rate, the latency, the load, the number of gaps, Reset all settings (the round arrow), the language button and the power button |
| Scroll area | the Loop card, the channel strips with Key and tempo under the first voice, Swap inputs, Drums, Output, Pedal and the songs |
| Bottom bar | Record, Volume and the LIMIT light |

The load in the top bar is the highest value of the last half second. After the first gap, the top bar shows the number of gaps since the start of audio in red. The LIMIT light turns red while the limiter lowers the gain of the mix.

Three lights and counts tell you why the sound is not clean:

| Sign | Cause | What to do |
|---|---|---|
| CLIP on a channel strip | the input of the interface clips | turn the GAIN knob of that input down |
| LIMIT in the bottom bar | the mix is too loud, and the limiter lowers it | lower Level of the channel strips, Loop level or Drum level |
| gaps in the top bar | the iPhone did not process a block in time | close other apps, and check the load |

## Language

The language button in the top bar shows the language of the app, EN or ES. A press changes every text of the app to the other language, also the drum guide, the messages and the text of the recording videos. It works while audio runs. English is the default. The app keeps the language after a restart, and a song or Reset all settings does not change it. In Spanish, the questions of iOS for access to the microphone, Bluetooth and Photos stay in the language of the iPhone. The note names stay C to B, as in chord charts.

## A gig, step by step

1. Do the start procedure of the safety documentation: speaker down, knobs down, cables, +48 V, Airplane Mode, power button, iPhone volume at maximum, then raise the levels slowly. The top bar shows the input device, the output device, the sample rate, the latency of the interface and the load.
2. On each channel strip, press the instrument name and select what is connected to its input. If the cables are connected the other way around, press Swap inputs. Press Off on the channel strip of each input that you do not use.
3. Play your loudest part and check that CLIP stays dark. Set Level and Reverb for each channel strip and select a preset. Keep the meters out of the red zone.
4. For a voice, turn on Correction or Harmony, and select the key and the scale of the song under Key and tempo, or No key for a song that changes key. This card is under the channel strip of the first voice. Without a voice it is under Drums. If the voice sounds robotic, lower Strength under Pitch.
5. For an acoustic guitar, turn on Body and set the Body slider. For a voice on the karaoke microphone, turn on Mic enhance.
6. Turn on the effects. For a delay, select a delay preset and set the tempo under Key and tempo: press Tap on each beat for one bar.
7. Press a song at the top of the screen to apply it.
8. Use the Loop card or the pedal to make loops, and the drum pad to play drums.
9. Press Record to record the set.

## Songs

A song is a named copy of the key, the scale, the tempo and the effects of all four channel strips, also of the ones that the screen does not show. A song also selects the drum kit and sets the drum reverb.

- The songs are at the end of the scroll area.
- Press a song to apply it. The song is green while the current key, tempo and effects are the ones of the song.
- Press + Song to save the current settings as a new song.
- Press and hold a song to save the current settings to it, or to delete it.

A song does not change the instruments, their presets, Body, Mic enhance, Level, Mute, Off, Swap inputs, Mono or Stereo, Volume, Loop level, the inputs in the loop and the hold actions of the pedal. A new installation has two songs: Take It All and Welcome to the Jungle.

## Settings

The app saves all settings and songs and restores them at the next start. An update of the app keeps them. The app does not save the loop. The screen stays on while audio runs, and audio continues when the screen is locked.

Press Reset all settings, the round arrow in the top bar, to set every setting to its value in a new installation. The app asks before it resets. The language button is between Reset all settings and the power button, so a finger that goes for the reset does not stop the audio. The songs and the language stay. The reset sets Volume to 0, so the speaker is silent until you raise Volume.

## Limits

- A song sets the effects of all four channel strips, also of the hidden ones. Example: with the UMC404HD you turn on Chorus on the third channel strip. Later, with the UMC202HD, you press a song that was saved without this Chorus. The song turns it off, and the screen does not show the change.
- A song that an older version of the app saved has no effects on the third and the fourth channel strip. To add them, set the effects, press and hold the song, and save the current settings to it.
- Before audio starts, the screen shows the channel strips of the last start. After a gig with the UMC404HD, the screen shows four channel strips with the UMC202HD connected, until you press the power button.

## Verification

- On the iPhone 18 Pro with the UMC202HD, a microphone on input 1 and an acoustic guitar on input 2, the app works: both inputs, reverb, pitch correction, harmony, chorus, delay and recording.
- On a simulator the app starts and stops audio, shows the input level of the Mac microphone, changes presets and the output mode while audio runs, saves, applies and deletes songs, changes the instrument of a channel strip, swaps the inputs while audio runs, resets all settings, and shows its icon on the home screen.
- On a simulator the language button changes every card, the alerts, the drum guide and the top bar to Spanish and back while audio runs, and Spanish stays after a restart.
- On a simulator, Off collapses the channel strip and removes its input from Inputs in the loop, and Turn on brings both back.
- The screen with the fixed top bar and bottom bar is checked on a simulator only.
- On a simulator with audio off, the top bar shows the state, Reset all settings, the language button and the power button in English and in Spanish, and Reset all settings asks before it resets. The top bar with audio on is not verified: the lines with the devices and the load have less room than before.
- On a simulator, each channel strip lists the controls that are on under its name, in English and in Spanish, and the top bar shows no gaps while audio runs.
- Not verified: the CLIP light and the gap count with real clipping and real gaps. A simulator has no interface, and its audio did not clip or skip in the test. The DSP tests cover the count of the clipped samples.
