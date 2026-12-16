# MobileLogicPro

A private iPhone app for live gigs. It replaces a MacBook that runs Logic Pro. The app takes the two or four inputs of a USB audio interface, each one a voice, an acoustic guitar, an electric guitar, a piano, a ukulele or any other instrument, for example a drum pad. It adds effects in real time, plays drum sounds for a MIDI drum pad, sends the mix to a speaker, can repeat a part that you play as a loop, and can record the mix. A Bluetooth foot pedal with four buttons controls the loop and switches effects.

## Screen

<p>
<img src="docs/stage-top.png" width="250" alt="Top of the screen while audio runs and a recording is in progress: the top bar, the songs, the Loop card while the loop waits for the first note, and the start of the channel strip of a voice">
<img src="docs/stage-loop.png" width="250" alt="Loop card while a loop of 5.2 seconds with two layers plays: the status line, the position bar, the four buttons, Loop level, Snap to notes and the inputs in the loop">
<img src="docs/stage-effects.png" width="250" alt="Channel strip of an acoustic guitar with Body, Drive and Delay on">
<img src="docs/stage-drums.png" width="250" alt="Drums card with the Domingo kit: the guide button, the four kits, the 9 pads in three rows, and the open hi-hat and the hi-hat pedal below them">
<img src="docs/stage-drum-editor.png" width="250" alt="Editor of the snare pad: the eight categories, the snare sounds, Level and Tune, and below them Drum level, Drum reverb and Sensitivity">
<img src="docs/stage-bottom.png" width="250" alt="End of the scroll area while audio is off: Key and tempo with the key A minor, Output, Pedal with the default hold actions and Reset all settings">
</p>

The pictures come from a simulator, with the language switch on EN. In all pictures except the last one, audio runs with the microphone of the Mac, so the top bar shows the devices of the Mac and the meters are empty. A simulator has no Bluetooth, so the pedal icon next to the word Loop is gray. All pictures show an interface with two inputs. With four inputs the screen has four channel strips, and the Loop card has four switches under Inputs in the loop.

The screen has three parts. The top bar and the bottom bar stay in place, and the part between them scrolls.

- Top bar: LIVE or OFF, the devices in use, the sample rate, the latency, the load, the language switch and the power button.
- Scroll area: the songs, the Loop card, the channel strips, Swap inputs, Drums (see Drums), Key and tempo, Output, Pedal and Reset all settings.
- Bottom bar: Record, Volume and the LIMIT light.

The language switch (EN and ES) sets every text of the app to English or Spanish, also the drum guide, the messages and the text of the recording videos. It works while audio runs. English is the default. The app keeps the language after a restart, and a song or Reset all settings does not change it.

## Hardware

The app works with the Behringer UMC202HD, which has two inputs, and with the Behringer UMC404HD, which has four. The app reads the number of inputs from the interface at each start and shows one channel strip for each input. No setting selects the interface. The app is not verified with a UMC404HD (see Status).

1. Connect a microphone or an instrument to each input of the interface. Every combination works, for example a microphone and a guitar, four microphones, four guitars, or a piano, two guitars and a microphone. An input can stay empty. Turn off its channel strip in the app (see Off in the Glossary).
2. Set the switches of the interface. A condenser microphone, such as the C01, needs the +48 V switch on. A guitar needs the LINE/INST button of its input in the INST position. A piano, a drum pad or another instrument with a line output needs the LINE position. If the CLIP light of an input turns on while the GAIN knob is low, press the PAD button of that input.
3. Connect the main output (MAIN OUT) of the interface to the Alto TS410 speaker. The app sends the mix to outputs 1 and 2 of the interface.
4. Connect the USB port of the interface to the USB-C port of the iPhone.
5. Stop the interface from sending the unprocessed inputs to the speaker. On the UMC202HD, turn off the DIRECT MONITOR button. The UMC404HD has no such button: turn its MIX knob fully to the playback side (PB).

The loop works without more hardware. To control it with a foot, use the pedal (see Pedal). The pedal connects to the iPhone by Bluetooth and needs no cable.

A MIDI drum pad with a USB port and the interface connect to the iPhone through a powered USB-C hub. The hub needs a charging input marked PD, a USB-A port for the cable of the UMC202HD, and a second data port for the pad. Connect a USB-C charger of 30 W or more to the PD input: the charger then powers the hub, the interface and the pad, and charges the iPhone. The pad sends a MIDI note for each hit, and the app plays its own drum sound for that note. Turn the volume of the pad fully down, so the speaker plays only the drums of the app. The app listens to every MIDI device that is connected, also one that is connected while audio runs.

The UMC202HD takes its power from the iPhone. If it does not start, or stops when +48 V is on, connect it through a powered USB-C hub. The UMC404HD has a power adapter. Connect the adapter to a wall socket, so the UMC404HD does not need power from the iPhone.

## Safety

The app sends only digital audio through USB, and iOS controls the power of the USB-C port. The app cannot put a harmful voltage on the iPhone or the interface. The risk is loud sound: feedback (the microphone hears the speaker, and the sound builds up to a loud tone) or a loud noise from a switch. Loud sound can damage the speaker and your hearing.

The app has five protections:

- Audio starts only when the input and the output are both a USB audio interface. With the built-in microphone, the built-in speaker, a headphone adapter to a car stereo, CarPlay, or a cable to a laptop, the app shows a message and stays silent.
- When the USB audio interface is not a Behringer UMC202HD or UMC404HD, the app shows its name and asks before it starts. The app asks one time per app start.
- When the interface is disconnected while audio runs, audio stops.
- The app runs one channel strip for each input of the connected interface. With the UMC202HD the app hides the third and the fourth channel strip and does not run them. Their settings stay stored for the next start with the UMC404HD. So the wrong interface cannot make an unexpected sound.
- The third and the fourth channel strip are muted in a new installation and after a reset.

The limiter keeps the output of the app below full level, but it does not stop feedback. Each open microphone lowers the speaker volume at which feedback starts, so turn off the channel strip of an input that you do not use. Do these steps before each start:

1. Turn the speaker off, or turn its volume to the minimum.
2. Turn the OUTPUT knob and every GAIN knob of the interface to the minimum.
3. Connect all cables. Then turn on +48 V and wait 10 seconds. The +48 V switch makes a loud noise when the speaker is on.
4. Keep the microphone behind the speaker and point it away from the speaker.
5. Turn on Airplane Mode. A phone call interrupts audio, and with the interface connected the speaker can also play the notification sounds of the iPhone.
6. Open the app and press the power button. Check that the top bar shows LIVE and the name of the interface.
7. Set the volume of the iPhone to the maximum with its volume buttons. The volume of the iPhone sets the output level of the interface, and at a low value the speaker stays silent.
8. Turn on the speaker at a low volume. Raise the GAIN knobs until the meters in the app move. Then raise Volume in the app, which is 0 in a new installation and after a reset, and raise the OUTPUT knob slowly.

To stop, turn the speaker down first, then press the power button, then turn off +48 V.

## Signal path

```
input 1 -> channel strip -> level --+--> limiter -> volume -> output
input 2 -> channel strip -> level --+
input 3 -> channel strip -> level --+
input 4 -> channel strip -> level --+
loop -------------------------------+
drums -> level ---------------------+
each level output -> reverb send -> shared reverb --+
loop reverb send -> shared reverb
drums reverb send -> shared reverb

channel strip: body -> pitch correction -> harmony -> EQ -> compressor -> drive -> speaker cabinet -> chorus -> tremolo -> delay
```

Input 3 and input 4 exist only with an interface that has four inputs. The instrument of a channel strip decides which parts of the channel strip run (see Instrument in the Glossary). The app records the signal after the limiter and before the volume control, so the volume slider does not change the recording level. The loop records the level output and the reverb send of each channel strip that is in the loop. The recording of the mix contains the loop and the drums. The drums are not in the loop.

## Glossary

- Interface: the USB audio device that connects the microphones, the instruments and the speaker to the iPhone.
- Channel strip: the processing chain of one input. The app has one for each input of the interface, four at most. The label above the instrument name shows the input of the channel strip.
- Off: the state of a channel strip whose input you do not use. Press Off on the channel strip to turn it off, and Turn on to turn it on again. The app does not process an input that is off, does not record a video of it, and leaves it out of the loop and out of the picture of the mix video. Its channel strip shows only the input number, the instrument and Turn on. Its settings stay stored. Mute only silences a channel strip: the app still processes and records its input.
- Instrument: what is connected to an input: Voice, Acoustic guitar, Electric guitar, Piano, Ukulele or Track. The instrument sets the presets and the effects of the channel strip. Voice has pitch correction, harmony, chorus and echo. Acoustic guitar and Electric guitar have drive, chorus, tremolo and delay. Acoustic guitar also has Body. Piano and Ukulele have chorus, tremolo and delay. Track is for any other instrument, for example a drum pad: it has Level and Reverb, and no EQ, compressor or effect. More than one channel strip can have the same instrument.
- Drums: the sounds that the app plays for a MIDI drum pad (see Drums).
- Drum kit: the sounds of the 9 pads, the open hi-hat and the hi-hat pedal, with a level and a tuning for each pad. The app has four kits.
- Preset: the EQ and compressor settings of a channel strip. Voice, Acoustic guitar, Piano and Ukulele have Natural, Warm, Bright and Flat. Track has only Flat, so its channel strip shows no preset. Electric guitar has Clean, Crunch, Lead and Flat. Flat applies no EQ and no compression.
- Amplifier preset: Clean, Crunch and Lead of the Electric guitar. They are for a guitar that is connected to the interface without an amplifier. Each one sets the drive and adds a speaker cabinet filter. The filter removes the frequencies above 5 kHz, like the speaker of a guitar amplifier. Use Flat when the guitar comes from an amplifier simulator or from pedals.
- Swap inputs: exchanges input 1 and input 2 between the first two channel strips. Use it when their cables are connected the other way around. Input 3 and input 4 stay with the third and the fourth channel strip.
- Body: makes the cable signal of the Acoustic guitar sound like a microphone in front of the guitar. The pickup under the saddle of the guitar does not hear the resonance of the guitar body. Body adds this resonance with a filter that is measured from one guitar (see Body filter). At 0 % the channel strip uses the cable signal alone, at 100 % the microphone sound alone, and at 50 % half of each. Body adds no latency.
- Key: the first note of the scale, from C to B. The app writes a key the way musicians write it, with a flat or with a sharp, for example Eb major and C# minor.
- Scale: the notes that pitch correction may move the voice to. The scales with a name are Major, Minor, Chromatic (all 12 notes), Harmonic minor, Major pentatonic and Minor pentatonic. A scale that you change on the note keyboard is a Custom scale.
- Note keyboard: one octave of piano keys from C to B under Key and tempo. A key is green while its note is in the scale. The key of the song has a white border.
- Pitch correction: moves each sung note to the nearest note of the scale.
- Retune speed: the time pitch correction takes to reach the target note. 0 ms gives the hard robotic effect, 30 ms sounds natural, higher values keep vibrato.
- Harmony: adds a second voice a third above, a third below or a fifth above the sung note. The second voice uses only notes of the scale. With a scale that does not have 7 notes, it uses the Major scale, or the Minor scale when the scale has the minor third and not the major third. The second voice is silent on sounds without pitch, such as "s" and "t".
- Drive: overdrive. It clips the signal softly, like an amplifier that is turned up too far.
- Chorus: adds a copy of the signal with a slowly moving pitch, so one voice or guitar sounds like two.
- Tremolo: moves the volume down and up 5 times per second.
- Delay: repeats the signal after a set time. For the Voice instrument the app calls it Echo. When you turn the delay off, the last repeats fade out.
- Tempo: the speed of the song in beats per minute (BPM).
- Delay preset: the time, the number and the tone of the repeats. Slapback gives one repeat after 110 ms. Quarter repeats on every beat with a dark tone. Dotted 8th repeats after 3/4 of a beat, so picked eighth notes turn into a stream of sixteenth notes. Ambient gives many soft repeats. Take It All is the dotted eighth delay for the song "Take It All" by Hillsong United. Jungle is the delay of the intro of "Welcome to the Jungle" by Guns N' Roses: one repeat every 318 ms. All presets except Slapback and Jungle follow the tempo.
- Reverb send: how much of a channel strip goes to the shared reverb.
- Limiter: lowers the gain when the mix is too loud, to protect the speaker. The LIMIT light in the bottom bar turns red when it works.
- Load: the time that the app needs to process the sound, as a share of the available time. The top bar shows the highest value of the last half second. At 100 % the sound has gaps.
- Mono: outputs 1 and 2 of the interface carry the same signal. Use Mono with one speaker. Stereo sends a different reverb signal to each output.
- Song: a named copy of the key, the scale, the tempo and the effects of all four channel strips, also of the ones that the screen does not show. A song does not change the instruments, their presets, Body, Level, Mute, Off, Swap inputs, Mono or Stereo, Volume, and the hold actions of the pedal. A new installation has two songs: Take It All and Welcome to the Jungle.
- Loop: a recording that the app repeats without a pause. The first recording sets the length of the loop.
- Layer: one recording in the loop. The first recording is layer 1.
- Overdub: a recording while the loop plays. It adds one layer to the loop.
- Snap to notes: moves the start and the end of a loop recording to the notes next to the presses (see Snap to notes).
- Pedal: a Bluetooth foot pedal with four buttons and four lights. Its buttons control the loop and its lights show the state of the loop (see Pedal).
- Hold action: what a hold of pedal button 3 or button 4 for 2 seconds does. It switches one control of one channel strip on or off, for example Drive (see Hold actions).
- Audio unit: an audio processing component that iOS runs on the real-time audio thread.

## Use

1. Do the steps in Safety. The top bar shows the input device, the output device, the sample rate, the input-to-output latency of the interface and the load.
2. On each channel strip, press the instrument name and select what is connected to its input. If the cables are connected the other way around, press Swap inputs. Press Off on the channel strip of each input that you do not use.
3. Set Level and Reverb for each channel strip and select a preset. The segments of a meter are green, yellow above -12 dB and red above -3 dB. Keep the meters out of the red zone.
4. For a voice, press Correction or Harmony under Pitch to turn pitch correction or harmony on or off, and select the key and the scale of the song under Key and tempo. To make a Custom scale, press a note on the note keyboard: the press removes a green note from the scale or adds a gray note to it. Pitch correction moves a sung note that is not in the scale to the nearest green note. While Harmony is on, select 3rd up, 3rd down or 5th up. The readout shows the target note and the distance of the sung note from it in cents (1 cent is 1/100 of a semitone). Pitch correction adds 2 ms plus up to one period of the sung note to the latency.
5. For an acoustic guitar, press Body under Microphone sound and set the Body slider. Body makes the low range of the guitar louder, so feedback can start at a lower speaker volume. If a low tone builds up, lower the Body slider.
6. Press the name of an effect under Effects to turn it on or off. The name has the color of the channel strip while the effect is on, and a slider for its amount shows below.
7. For a delay, select a delay preset and set the tempo of the song under Key and tempo: press Tap on each beat for one bar, or use the - and + buttons. A new delay preset sets the delay slider to the level that fits the preset.
8. Press a song at the top of the screen to apply it. The song is green while the current key, tempo and effects are the ones of the song. Press + Song to save the current settings as a new song. Press and hold a song to save the current settings to it, or to delete it.
9. Press Record to record. Press it again to stop. The app saves one video of the mix and one video of each input that is on to the Photos app: three videos with two inputs, five videos with four inputs. Keep the app open while the button shows Saving.
10. Press Reset all settings at the end of the scroll area to set every setting to its value in a new installation. The songs and the language stay. The reset sets Volume to 0, so the speaker is silent until you raise Volume.

The picture of each video is one still image. For the mix it shows a music note, the name of the song (or "Recording" when no song is green), the date, the duration, the key, the tempo, and for each input that is on the instrument, the preset and the effects that are on when you stop. The sound of each video is the recording in AAC format at 192 kbit/s. If the app cannot save a video, for example because access to Photos is off, it shows a message and keeps the recording as an audio file in the Files app, under On My iPhone, in the MobileLogicPro folder.

The video of an input contains the signal that the interface sends for that input, in mono, before the channel strip: no effects, and Level, Mute and Swap inputs do not change it. Use these videos to process the song later, for example in Logic Pro. Their picture shows the number of the input in a circle. The videos of the inputs start at the same moment, so the inputs stay in time when you import them. An interface with one input gives one such video.

The two songs of a new installation put the guitar effects on the second channel strip, so select the guitar there. They leave the other channel strips without effects.

For "Take It All", press the Take It All song. It turns on Delay with the Take It All delay preset, and sets the key to B major and the tempo to 152 BPM, the values of the original recording. The repeat comes 296 ms after each note. Pick the riff in eighth notes. If the band plays at another tempo, press Tap in time with the drummer. The level and the number of repeats are usual values for a dotted eighth delay, not values measured from the recording. Change the level with the delay slider.

For "Welcome to the Jungle", press the Welcome to the Jungle song. It turns on Drive and Delay with the Jungle delay preset. The delay time of 318 ms, the five to six repeats and the repeat level equal to the picked notes are the settings of the original recording. The amount of Drive is an estimate. The original uses the delay in the intro only, so turn Delay off after the intro. The song sets the tempo to 122 BPM and the key to Eb minor, because the guitars of the original are tuned one semitone down. With a guitar in standard tuning, select the key E.

The app saves all settings and songs and restores them at the next start. It does not save the loop. An update of the app keeps them. The screen stays on while audio runs, and audio continues when the screen is locked.

## Loop

The Loop card has one button for each of the four buttons of the pedal. The number on a button is the number of the pedal button. Each action needs one press. On the pedal, button 3 and button 4 also have a hold action (see Hold actions). A button on the screen does the same as the pedal button with its number. The name on a button shows what the next press does. The icon next to the word Loop is green while the pedal is connected (see Pedal).

1. Under Inputs in the loop, select the inputs that the loop records. To sing over a guitar loop, turn the voice off there.
2. Press button 1 (Record) and play the part. The recording starts with your first note (see Snap to notes).
3. Press button 1 (Play) on the first beat of the repeat, and play that beat. The recording ends and the loop plays.
4. To add a layer, press button 1 (Overdub), play, and press button 1 (Play). An overdub can be shorter or longer than the loop.
5. Press button 3 (Undo) to remove the last layer. Press it again (Redo) to bring the layer back. A new overdub erases a layer that Undo removed.
6. Press button 2 (Stop) to stop the loop. Press it again (Play) to play the loop from its start.
7. Press button 4 (Clear) to erase the loop.

During the first recording, button 2 ends the recording and the loop stays stopped, and buttons 3 and 4 cancel the recording. During an overdub, button 3 ends the overdub and removes its layer.

The status line of the Loop card shows the state, the position, the length of the loop and the number of layers that play. The bar shows the position in the loop. During the first recording the bar shows the used part of the loop memory.

The loop records each input as the speaker plays it, with its preset, its effects, its Level and its reverb send. A later change of a channel strip, Mute included, changes only what you play live. Loop level sets the volume of the loop. A song does not change Loop level and the inputs in the loop.

Stop, Clear, Undo and Redo fade the sound over a few milliseconds, so a button makes no click. At the end of the first recording the app records for a few more milliseconds and mixes this sound into the start of the loop, so the point where the loop starts again makes no click.

The interface delays the sound: you hear the loop late, and your notes reach the app late. The app moves each overdub back by the latency that the top bar shows, so a layer stays in time with the loop.

The loop memory holds 5 minutes of audio and uses 115 MB at 48 kHz. Each layer uses the length of the loop, so a loop of 30 seconds has room for 10 layers. A loop has 32 layers at most. When the first recording fills the memory, the recording ends and the loop plays. While the memory has no room for one more layer, button 1 is gray during play.

The loop exists only while audio runs. The power button, a disconnected interface and a phone call erase it.

### Snap to notes

A press of a foot is not exact, and a press of the pedal reaches the app about 30 ms late. With the switch Snap to notes on, the loop listens for the starts of the notes in its inputs and moves a press to the note next to it. The switch is on after an installation.

- The first recording starts with the first note after the press. Until then the status line shows "Waiting for the first note" and the lights of the pedal blink red. So the loop has no silence before its first note. To record from the press on, press button 1 again (Record now). Buttons 2, 3 and 4 cancel.
- When you press button 1 up to 120 ms after your first note, the recording starts with that note. The loop keeps the last third of a second of its inputs for this.
- The first recording ends at the note next to the press, at most 120 ms before or after it. The loop plays from the press on. When the note comes after the press, the end of the loop moves to that note.
- An overdub that you start up to 120 ms after its first note contains that note.
- An overdub without sound does not become a layer, so it uses no memory and no step of Undo.
- A press of button 2 (Stop) in the last 0.3 seconds of the loop stops the loop at its end, so the last notes play. A second press stops at once.

A press without a clear note next to it keeps its own moment, as with the switch off: a start in a sound that already plays, an end in a held chord, and most sung loops. After the first recording, a line under the bar shows what the loop did, for example "Start at the first note. End 45 ms before the press."

The loop finds a note where the level of its inputs rises to 2.5 times the level of the last 50 ms and to 4 times the noise of the inputs. It reads the inputs before the channel strips, so a preset or an effect does not change what it finds. Attacks within 100 ms count as one note, because one strum gives several attacks. A soft note close after a loud one is not found.

A simulation with 5 minutes of recorded guitar shows the effect. The simulation presses at 250 pairs of notes, with a delay of 30 ms and a timing error of 35 ms (standard deviation). With the switch off, the length of the loop is wrong by 33 ms in the middle case and by 82 ms or more in 1 of 10 loops. With the switch on, it is wrong by less than 1 ms in 9 of 10 loops. 7 of the 250 loops are wrong by more than 20 ms, because a second note lies within 120 ms of the note that the press meant. With the pedal on the footswitch, a loop starts with its first note and repeats without a gap. This is a listening check and not a measurement.

## Drums

A MIDI drum pad sends a note for each hit (MIDI is the standard protocol for notes between instruments). The pad sends the General MIDI drum notes 36, 38, 42, 43, 45, 48, 49, 51 and 57, and the app plays the sound of the kit for each note. The pads of the Drums card show the notes in three rows: the cymbals at the top (49, 51, 57), the toms in the middle (48, 45, 43), and the hi-hat, the snare and the kick at the bottom (42, 38, 36).

The drum pad has two jacks for foot pedals: KICK and HI-HAT. Both pedals are switches: each press sends velocity 100, and a held pedal sends nothing more. The kick pedal sends note 36, so it plays the sound of the kick pad. The hi-hat pedal sends note 44 (pedal hi-hat). With the hi-hat pedal connected, the hi-hat pad sends note 46 (open hi-hat) while the pedal is up and note 42 while it is down. Note 46 and note 44 have their own tiles below the hi-hat pad: Open 46 and Pedal. Domingo and Híbrido play the open hi-hat and the pedal hi-hat. Alabanza plays its cowbell with the pedal up, and Acústico its shaker, so the hi-hat pad sounds the same with the pedal up or down. A hit of note 42 or note 44 stops an open hi-hat that still sounds, as on a real hi-hat.

- Status: the top of the card shows the names of the connected USB and Bluetooth MIDI devices, or "No drum pad". It does not show the network MIDI session of iOS or the MIDI sources of other apps.
- Guide: the question mark next to the status opens the drum guide. It is for a drummer who plays an acoustic kit and has not used the app: a quick start, the layout of the pads, what to expect, how to change the kit, a tutorial for the first setup, songs, tips for worship, limits and solutions to problems.
- Kits: Domingo is an acoustic worship kit for Sunday songs and ballads. Híbrido has an 808, claps, snaps, a boom, a sub drop and a reverse cymbal for modern worship. Alabanza has Latin percussion for fast songs of praise. Acústico has cajón and hand percussion for acoustic sets. A song selects a kit, and the changes of the user to each kit stay.
- Pads: a tap on a pad plays it and opens it in the editor. A hit of the drum also opens its pad, so the drum shows which pad is which. Each pad lights up at a hit, brighter for a harder hit.
- Editor: select a category, then a sound. The pad plays the new sound. Level and Tune (6 semitones up or down) belong to the pad.
- Drum level, Drum reverb and Sensitivity belong to all pads. A song sets the drum reverb. Sensitivity multiplies the strength of each hit: above × 1.0 a softer hit plays the loud recordings.
- Reset sets the sounds, the levels and the tuning of the kit back to the start values.

A harder hit plays a louder recording: each sound has up to 5 velocity layers (recordings at one playing strength). The pad sends a velocity of 104 at most, so the app plays velocity 104 at full strength. Each layer has up to 6 round robins (recordings of the same strength), which play in turn, so repeated hits do not sound the same. A second hit of the same pad within 50 ms is a false trigger of the pad, and the app ignores it. A pad plays two sounds at most: a new hit fades out the oldest sound of its pad in 5 ms, so a fast ride pattern does not click.

The 808, the boom and the sub drop are made by the app in the key of the song (C1 to B1, 33 Hz to 62 Hz), so they do not clash with the bass notes of the song. The reverse cymbal is a crash played backwards, one bar of the tempo of the song long, so a hit on beat 1 rises into the next bar. A change of the key or the tempo makes these sounds again.

## Pedal

The pedal for the loop is the Enya Inspire wireless footswitch, a pedal with four buttons and four lights that Enya sells for the Inspire guitar. An iPhone app cannot read the footswitch with the firmware of Enya (see Enya firmware). So the chip of the footswitch has our own firmware. The footswitch keeps its buttons, lights, battery, charger and power button, and no part is added. The installation erased the firmware of Enya and cannot be undone, so the footswitch does not work with the guitar.

### Use the pedal

1. Press the power button of the pedal for about 1 second. Light 1 turns blue.
2. Open the app. The app searches for the pedal and connects. The icon next to the word Loop turns green. No setting is needed. At the first start the iPhone asks for Bluetooth access. Press Allow. To change the answer later, open Settings > Privacy & Security > Bluetooth.
3. Start audio. Each button of the pedal now does the same as the button with its number in the Loop card (see Loop). A hold of button 3 or button 4 switches an effect (see Hold actions).
4. To switch the pedal off, hold the power button for 1.5 seconds. The lights go dark, and the pedal goes off when you release the button.

When the pedal goes off, the app connects again when the pedal comes back. The pedal switches itself off after 10 minutes without a connected app, so a pedal that stays on does not empty its battery. The USB-C port of the pedal charges the battery.

### Hold actions

Hold button 3 or button 4 of the pedal for 2 seconds to switch a control of a channel strip on or off. An effect keeps the amount that the screen sets, and Harmony turns on with its last interval. For Mute, on means that the input is muted.

Select the hold action of each button in the Pedal card, near the end of the scroll area. The menu lists each input that is on, with the controls of its instrument: Mute, Body, Correction, Harmony, Drive, Chorus, Tremolo and Delay (Echo for a voice). Select Nothing to turn the hold action off. The button then acts when it goes down. After an installation and after a reset, button 3 switches Harmony of input 1 and button 4 switches Drive of input 2. These fit the default instruments: a voice on input 1 and a guitar on input 2. A hold action belongs to a channel strip, so it follows Swap inputs. The card also shows whether the pedal is connected.

- A press shorter than 0.5 seconds does Undo or Clear when you release the button.
- A hold of 2 seconds switches the control while the button is still down. The lights show the result for 1 second (see Lights).
- A release between 0.5 and 2 seconds does nothing. So a hold that is too short does not erase the loop.

A hold does nothing when the interface has no such input, when the input is off, or when its instrument does not have the control. Example: with the Piano on input 2, a hold of button 4 does nothing, because the Piano has no Drive. The Pedal card then shows the reason in red, for example "Piano on input 2 has no Drive." The button still waits for its release, so the hold does not erase the loop.

Buttons 1 and 2 have no hold action. The moment of their press sets the start and the end of a loop, so they act when they go down. A hold also works while audio is off.

### Lights

The app sends the colours of the four lights to the pedal when the state of the loop changes. Light 1 is the light of button 1.

| State | Lights |
|---|---|
| No app connected | light 1 blue |
| Audio off | light 1 white |
| Empty loop | all white |
| Loop waits for the first note | all red, blinking |
| Recording | all red |
| Overdub | yellow: one bright, three dim |
| Loop plays | green: one bright, three dim |
| Loop stopped | all blue |
| Power button down for 1.5 seconds | all dark |
| A hold switches a control on | all magenta for 1 second |
| A hold switches a control off | all dark for 1 second |

While the loop plays or records an overdub, the bright light shows the quarter of the loop that plays: light 1 in the first quarter, then light 2, light 3 and light 4. So the lights show where the loop is and when it starts again.

### Firmware

`pedal/firmware/pedal` is the firmware of the pedal. The pedal is a Bluetooth Low Energy peripheral (the side that advertises and waits for a connection) with the name `Loop Pedal`. It offers the service `F0A68958-AE3F-473D-B2F9-6DF09E5867B3` with two characteristics:

- `F208F8FD-B08B-4C5B-BFEA-BB5F9EA2490E` (read and notify) holds one byte. Bit 0 is 1 while button 1 is down, bit 1 is for button 2, bit 2 for button 3 and bit 3 for button 4. The pedal notifies each change of the byte, so the app receives the press and the release of each button. The firmware reads the buttons every 5 ms. After a change it ignores the same button for 20 ms, because the contact of a button bounces.
- `A5455726-2343-4D75-8F31-043EE400870C` (write) takes 12 bytes: the red, green and blue level of each of the four lights, light 1 first.

The firmware uses these pins of the chip. They are measured with test firmware.

| Function | Pin | Level |
|---|---|---|
| Keep the power on | `PA12` | high keeps the board on, low switches it off |
| Power button | `PA4` | low while the button is down |
| Button 1 | `PB4` | low while the button is down |
| Button 2 | `PB7` | low while the button is down |
| Button 3 | `PB12` | low while the button is down |
| Button 4 | `PB13` | low while the button is down |
| Lights | `PA11` | data line of the four lights, light 1 first |

Build the firmware in Docker from the repository root:

```bash
docker build -t pedal-firmware pedal/firmware
```

```bash
docker run --rm -v "$PWD/pedal/firmware:/work" pedal-firmware make
```

The result is `pedal/firmware/build/firmware.bin`. The image contains the compiler xPack GNU RISC-V Embedded GCC 8.2.0-3.1 and the software kit of the chip maker, `CH573EVT.ZIP` version 2.6 from wch.cn. The build checks both downloads with SHA-256 checksums. The kit holds the drivers, the Bluetooth library and examples, and the chip maker builds it with this compiler version. The compiler exists only for Intel processors, so Docker on an Apple processor emulates it and prints a platform warning.

To install the firmware on the footswitch:

1. Install the programming tool (see Programming tool).
2. Open the case of the footswitch. Join the two holes with the label `BOOT` with a wire.
3. Connect the USB-C port of the footswitch to the Mac.
4. Press the power button of the footswitch and hold it. The first time, macOS asks to allow the accessory. Press Allow.
5. While the button is down, run the command below. Hold the button until the tool reports `Verify OK`, which takes about 5 seconds. With a short press the board can lose power before the end of the installation.
6. Remove the wire. With the wire in the holes, each start of the pedal takes 10 seconds longer, and the power button must stay down for that time.

```bash
~/.local/bin/wchisp flash pedal/firmware/build/firmware.bin
```

The folder has two more programs, which found the pins of the board. `make APP=pins OUT=build/pins` builds firmware that keeps the power on for 2 minutes and reports the level of every pin in its advertisement, with the name `Pedal Pins`. `make APP=lights OUT=build/lights` builds firmware that sends a different pattern to the lights on each free pin, so the pattern that the lights show is the pin of the lights. `make APP=/opt/EVT/EXAM/BLE/Peripheral DEFINES=-DDEBUG=1` builds the Bluetooth example of the kit. Its result has the same Bluetooth instructions as the file `Peripheral.hex` that the kit contains, which checks the compiler.

### Programming tool

`wchisp` installs firmware on the chip of the footswitch. It runs on the Mac, because it needs the USB port, which Docker on a Mac cannot reach. Version 0.3.0 lists the CH573F as tested, and it connects over USB or over a serial port. To install it, download `wchisp-v0.3.0-macos-arm64.tar.gz` from the releases of the GitHub project `ch32-rs/wchisp`, and copy the program `wchisp` from the archive to `~/.local/bin`. The SHA-256 checksum of the archive is `a17dd422f7697bfe35c7c837c16bf99a7193300bcdc276c1253332b3a023e936`. The commands `wchisp probe` and `wchisp info` only read the chip. The commands `flash`, `erase`, `config` and `eeprom` change the chip.

### Board of the footswitch

- The chip is a WCH CH573F, a Bluetooth microcontroller. An IP5306 power chip charges the battery from the USB-C port.
- The power control is a push button that springs back. After a press the board gives power for about 10 seconds. In that time the firmware must set `PA12` high to keep the power on. While the button is down, the board also stays on.
- The board has a row of holes with the labels `RX`, `TX`, `TIO`, `TCK` and `GND`, and two pairs of holes with the labels `RST` and `BOOT`. The maker of the chip documents these connections for the installation of new firmware.
- With a wire that joins the two `BOOT` holes, the chip starts in its programming mode. In this mode the chip appears on the Mac over the USB-C port as the USB device with vendor `0x4348` and product `0x55E0`, for about 10 seconds. If no programming tool talks to it in that time, the firmware starts. So new firmware goes through the USB-C port, and the holes `RX`, `TX` and `GND` are not needed.
- `wchisp info` reads the chip in that mode: type CH573, 448 KiB of code memory, 32 KiB of data memory, loader version 02.90. The settings of the chip show that the reset pin is off, the debug connection (`TIO`, `TCK`) is off, and the firmware cannot be read out. So a copy of the firmware of Enya was not possible.
- A wire that joins the two `RST` holes does not restart the chip, because the reset pin is off.
- Each button has a 5.1 kilohm resistor and a capacitor next to it.
- Each of the four lights is an RGB light of about 2 mm with a driver chip inside its package. The lights use the WS2812 protocol: one data line carries three bytes for each light. The lights and the copper lines around them are too small for work with a hand soldering iron.
- The board pulls the pin `PA15` low. Its use is not known, and nothing needs it.

### Enya firmware

The footswitch had this firmware until our firmware replaced it. This section records why an iPhone app could not use it.

- The footswitch was a peripheral with the name `Enya_SONIC_FSB`. Its advertisement had no name and no data, and macOS reported it as not connectable. A connection from the Mac worked. This was tested only in pairing mode.
- A slow fade of the lights meant that the footswitch searched for its guitar. Buttons 2 and 3 together started pairing mode, and the lights then blinked fast.
- It offered one service, `FFEA`, with one characteristic, `FFEB` (read and write, 200 bytes, all zero). It had no characteristic that notifies.
- It sent one message when a button went down and one message when the button went up:

```
AA 55 00 07 24 11 MM 00 T2 T1 T0 CS
```

`MM` is the button: `01`, `02`, `04` and `08` for buttons 1 to 4, and `00` for a release. `T2 T1 T0` is the time since the footswitch started, in milliseconds. `CS` is a checksum: the sum of all bytes after `AA 55`, the checksum included, ends in `FF`.

The footswitch sent these messages as notifications with the attribute handle 0. A handle is the number of a value in the table that a Bluetooth device offers, and 0 is not a valid handle. macOS drops these notifications before a program receives them, and iOS uses the same Bluetooth software. Only the system log of the Mac shows them:

```bash
/usr/bin/log show --last 5m --info --debug --predicate 'process == "bluetoothd" AND eventMessage CONTAINS "Unable to find parent service"'
```

The Enya Inspire guitar receives these messages and offers them to an app:

- The guitar advertises with the name `Inspire` and the service `AB00`. It is the central (the side that connects) for the footswitch and a peripheral for an app, both at the same time.
- It offers the service `AB11` with the characteristics `AB12` (write) and `AB13` (notify).
- It sends one message on `AB13` for each press of a footswitch button, also when the same button is pressed again:

```
AA 55 00 0B 20 0C NN 02 00 00 00 00 00 00 00 CS
```

`NN` is `01`, `02`, `03` and `00` for buttons 1 to 4. The checksum follows the same rule. An app could read the footswitch this way, but the guitar had to be on and each press changed the effect of the guitar. A Mac that advertised as `Inspire` with the service `AB00` and offered the service `AB11` got no connection from the footswitch.

### Second pedal

A Seeed XIAO nRF52840 board with the firmware `pedal/code.py` and CircuitPython 10 is a second pedal. It has the same name, the same service and the characteristic of the buttons, so the app connects to it in the same way. It has no lights. Buttons 1 to 4 connect the pins `D0` to `D3` to `GND`. To install the firmware:

1. Connect the board to the Mac by USB and press its `RST` button two times quickly. The drive `XIAO-SENSE` appears.
2. Download the CircuitPython 10 file for the board `Seeed_XIAO_nRF52840_Sense` from circuitpython.org. This build also runs on the board without sensors. Copy the file to the drive with `cp -X`. The command reports an input/output error, because the board restarts at the end of the copy. The drive returns with the name `CIRCUITPY`.
3. Download the Adafruit CircuitPython BLE library for CircuitPython 10 from its GitHub releases. Copy its folder `lib/adafruit_ble` to `CIRCUITPY/lib`.
4. Copy `pedal/code.py` to `CIRCUITPY/code.py`. The board restarts with the new firmware.

For a later change of the firmware, connect the board and do only step 4.

### Capture tool

`tools/pedal_capture.swift` connects to one Bluetooth Low Energy device, lists its services and characteristics, and prints each value that the device sends. It also reads each readable characteristic two times per second and prints the changes. The argument is the name of the device or the start of its identifier. Without an argument the tool lists the connectable devices and connects to the one with the strongest signal that is not an Apple device.

```bash
swift tools/pedal_capture.swift "Loop Pedal"
```

The tool runs on the Mac and not in Docker, because Docker on a Mac has no access to Bluetooth. Start it from a terminal program that has the Bluetooth permission of macOS.

## Live sound and recording

The recording is the signal that the app sends to the speaker. While you play, the effects sound weaker than in the recording, about half as strong at a low speaker volume. The app does not cause the difference:

- You hear your voice inside your head, and the guitar directly, without effects. The corrected voice, the harmony voice, the reverb and the delay repeats come only from the speaker.
- The room adds its own reverb, which hides the reverb of the app.

The audience is farther from you and hears mostly the speaker, so the audience hears a sound close to the recording. Set the amount of each effect with a recording and headphones, not by ear while you play.

A second cause is possible: the interface adds the unprocessed inputs to its output. To check, set Volume in the app to 0 and play. The speaker must be silent. If it is not, do step 5 of Hardware.

## Limits

### Not verified with the UMC404HD

- The iPhone can refuse the UMC404HD. Behringer lists macOS and Windows for it, not iOS. Example: one user reports the message "This accessory requires too much power" on an iPad. Connect the power adapter to a wall socket before you connect the iPhone.
- iOS can give the app fewer than four inputs. The top bar then shows "2 ch", and the app shows two channel strips.
- The mix can come out of another output than MAIN OUT. The app sends the mix to outputs 1 and 2 and does not use outputs 3 and 4.
- If the name that iOS reports does not contain "UMC", the app asks about an unknown device one time per app start.
- The name PB for the playback side of the MIX knob comes from the manual.

### Not verified with the drum pad

- The drums are not checked on the iPhone. The pad is checked on the Mac only (see Status).
- The hub is the Ugreen Uno 6-in-1 (USB-C, PD input, two USB-A and two USB-C data ports). It is not checked with the iPhone, the UMC202HD and the pad together.
- The time from a hit to the sound is not measured. The audio block adds about 3 ms to the time of the interface.
- A charger on the hub can cause a hum in the speaker. Then try another wall socket or another charger.

### Not verified with the pedal

- The time that the battery of the pedal lasts with our firmware is not measured. The firmware does not use the sleep mode of the chip, so the battery lasts a shorter time than with the firmware of Enya.
- Charging of the battery is not measured. The charge light next to the USB-C port reacts to a cable, and the firmware does not touch the charger.
- The red lights that blink and the bright light that moves with the loop are not checked on the pedal.
- Snap to notes is checked by ear with the pedal and measured only in a simulation (see Snap to notes). Steady strumming is the least tested kind of playing.
- Hold actions and their colours are not checked on the pedal (see Status).

### Known limits

- In Spanish, the questions of iOS for access to the microphone, Bluetooth and Photos stay in the language of the iPhone. The note names stay C to B, as in chord charts.
- The app cannot read the knobs of the interface. Example: with the MIX knob of the UMC404HD in the middle, the speaker plays each voice two times, one time without pitch correction. To check, set Volume to 0 and sing: the speaker must be silent.
- More open microphones make feedback start earlier. Example: with four microphones, feedback starts at a speaker volume about 6 dB lower than with one microphone.
- Four channel strips need two times the processing of two. On a Mac with an M1 Max processor, a voice with every effect needs 0.9 % of one processor core, and an acoustic guitar with every effect 1.3 %. So four inputs need about 5 % (see Processing speed). The speed is not measured on the iPhone, but the top bar shows the load there. If the load comes close to 100 %, or the sound has gaps or crackles, turn off Body on one channel strip.
- Swap inputs exchanges input 1 and input 2 only. Example: when the cables of input 3 and input 4 are connected the other way around, exchange the cables, or select the other instrument on each of the two channel strips.
- All inputs share one key, one scale, one tempo, one reverb and one loop. Example: two singers cannot have pitch correction in two different keys.
- The pedal connects only while the app is open. The pedal has one connection, so one iPhone uses it at a time.
- A change of the firmware of the pedal needs the open case and a wire (see Firmware).
- A layer of the loop holds all inputs in the loop as one sound. Example: after you record a voice and a guitar in one layer, Undo removes both.
- A song sets the effects of all four channel strips, also of the hidden ones. Example: with the UMC404HD you turn on Chorus on the third channel strip. Later, with the UMC202HD, you press a song that was saved without this Chorus. The song turns it off, and the screen does not show the change.
- A song that an older version of the app saved has no effects on the third and the fourth channel strip. To add them, set the effects, press and hold the song, and save the current settings to it.
- Before audio starts, the screen shows the channel strips of the last start. Example: after a gig with the UMC404HD, the screen shows four channel strips with the UMC202HD connected, until you press the power button.
- A change of the kit, of a sound or of a tuning stops the drum sounds that play.
- The drum kit has no timbales and no conga slap: the free libraries that allow this use have none.
- The drums are not in the loop, and a recording makes no separate file of the drums.
- With an interface that gives more than four inputs, the app shows a message and stays silent.
- A recording with four inputs makes five videos, about 7 MB per minute in total, and Saving takes longer.

## Layout

- `App/`: the iOS app (SwiftUI). `AudioEngine.swift` configures the audio session and the AVAudioEngine graph. `MixerAudioUnit.swift` is the audio unit that runs the DSP code. `ContentView.swift` is the screen. `Settings.swift` stores the settings. `Song.swift` stores the songs. `RecordingVideo.swift` makes the video of a recording and saves it to Photos. `Pedal.swift` connects to the pedal, tells a press of its buttons from a hold, and sets its lights. `DrumPad.swift` reads the notes of a MIDI drum pad. `DrumLibrary.swift` lists the drum sounds and the kits and loads the sounds. `DrumsCard.swift` is the Drums card, and `DrumGuide.swift` is its guide. `Language.swift` stores the language and gives the English or the Spanish text. `Drums/` contains the drum sounds (see Drum sounds).
- `DSP/`: Swift package with the audio processing code. It has no Apple dependencies, so its tests run in Docker. `Looper.swift` is the loop, and `NoteDetector.swift` finds the starts of notes for Snap to notes. `Drums.swift` plays the drum sounds, and `DrumSynth.swift` makes the 808, the sub drop, the boom and the reverse cymbal.
- `MobileLogicPro.xcodeproj` and `Info.plist`: the Xcode project.
- `.devcontainer/`: Docker development container (image `swift:6.2`).
- `tools/body_filter.py`: makes the Body filter (see Body filter).
- `pedal/firmware`: the firmware of the pedal and its build in Docker (see Firmware). `pedal/` is the firmware, and `pins/` and `lights/` are the test programs that found the pins of the board.
- `pedal/code.py`: the firmware of the second pedal (see Second pedal).
- `tools/pedal_capture.swift`: prints what a Bluetooth pedal sends (see Pedal).
- `tools/make_kit.py`: makes the drum sounds (see Drum sounds).
- `AppIcon.svg`: the source of the app icon. `App/Assets.xcassets` contains the PNG file that Xcode uses.
- `docs/`: the pictures of the screen for this file.
- `about.md`: the original goal and hardware description.
- `agents.md`: rules for LLM sessions.

## Test

Run the DSP tests in Docker from the repository root:

```bash
docker run --rm -v "$PWD":/workspace -w /workspace/DSP swift:6.2 swift test
```

The tests cover the EQ filters, the compressor, the limiter, the reverb, pitch detection, pitch correction for one and for two voices, the scales, Custom scales, the note names of each key, harmony, the Body filter, drive, chorus, tremolo, delay, the presets of every instrument, Track without effects, the drums: velocity layers, round robins, the two sounds of a pad, pad levels, sensitivity, the hi-hat pedal, the stop of the open hi-hat, a change of kit while audio runs, tuning, the 808 in the key and the reverse cymbal, the speaker cabinet filter, the swap of the inputs, inputs that are off, four inputs, mono and stereo output, processing speed with two and with four inputs, and the loop: record, play, overdub, undo, redo, stop, clear, the fades, the latency of an overdub, the memory limit, the inputs in the loop, the detection of notes, and Snap to notes: the start with the first note, the start before a late press, the end at the note next to the press, the overdub that starts late, the overdub without sound and the stop at the end of the loop. Add `-c release` after `swift test` to test an optimized build, which is the build that the app uses.

### Processing speed

Docker on a Mac does not show the real processing speed. It runs the Body filter and the pitch detector about 10 times slower than the processor of the Mac runs them outside Docker. To measure the speed, run the DSP tests in a release build on a simulator, where `iPhone 17 Pro` is the name of an installed simulator:

```bash
cd DSP && xcodebuild test -scheme DSP -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -configuration Release ENABLE_TESTABILITY=YES -derivedDataPath /tmp/MobileLogicPro-dsptest | grep SPEED
```

Each line shows one part of the signal path: the processing time for one sample, and the share of one processor core that the part needs at 48 kHz. The Body filter and the pitch detector need the most. Both use four or two sums that the processor adds at the same time, which makes a voice with every effect 2.5 times faster and an acoustic guitar with every effect 1.4 times faster than with one sum.

Check that the app compiles, without a simulator or a device:

```bash
xcodebuild -project MobileLogicPro.xcodeproj -target MobileLogicPro -sdk iphonesimulator -configuration Debug SYMROOT=/tmp/MobileLogicPro-build build
```

On a simulator the app uses the microphone and the speakers of the Mac. A simulator has no USB port, so the app does not require a USB audio interface there, and it asks before it starts with the devices of the Mac. Set Volume to 0 before you press the power button: the speakers feed back into the microphone. At the first start, macOS asks for microphone access for the Simulator. Allow it and open the app again, because the app closes when the request waits longer than 9 seconds.

A simulator has one input, so the app shows two channel strips there. To see four channel strips, close the app, run this command, and open the app again. The app shows four channel strips until audio starts.

```bash
xcrun simctl spawn booted defaults write com.garynunez.MobileLogicPro strips -int 4
```

## Drum sounds

The drum sounds come from three free libraries:

- Naked Drums by Wilkinson Audio, licensed under CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/): the kicks, the snares, the cross-stick, the hi-hats, the toms and the cymbals. The kit is a Yamaha Recording Custom with Sabian and Zildjian cymbals, recorded with several microphones.
- VCSL (Versilian Community Sample Library), CC0 (no conditions): tambourine, shaker, claps, congas, bongos, cowbell, güiro, claves and cajón.
- The samples of Sonic Pi, CC0: the finger snaps and the impact.

`tools/make_kit.py` mixes the microphones of each hit and processes it with sox (a command line audio tool): lower tuning for the snare and the toms, EQ, compression, and reverb where the sound needs it. All files of one sound get the same gain, so a soft layer stays softer than a loud one. The result is one mono 16-bit file at 48 kHz for each velocity layer and round robin, `App/Drums/<sound>_<layer>_<round robin>.wav`: 282 files, 47 MB. Each run changes all files a little, because sox adds random dither noise, so commit only the files of a new sound. The app loads only the sounds of the kit in use. The shared reverb of the app is a room for the voice and the guitar, so the long drum reverb is in the files and the drum reverb send of the app is low by default.

The libraries are about 1.4 GB and stay out of git. Download them into `samples/`:

```bash
git clone --depth 1 https://github.com/sfzinstruments/WilkinsonAudio.NakedDrums.git samples/NakedDrums
```

```bash
git clone --depth 1 --filter=blob:none --sparse https://github.com/sgossner/VCSL.git samples/VCSL
```

```bash
git -C samples/VCSL sparse-checkout set "Idiophones/Struck Idiophones/Cajon" "Idiophones/Struck Idiophones/Claps" "Idiophones/Struck Idiophones/Claves" "Idiophones/Struck Idiophones/Cowbells" "Idiophones/Struck Idiophones/Guiro" "Idiophones/Struck Idiophones/Shaker, Small" "Idiophones/Struck Idiophones/Tambourine 1" "Idiophones/Struck Idiophones/Tambourine 2" "Membranophones/Struck Membranophones/Bongos" "Membranophones/Struck Membranophones/Conga"
```

```bash
mkdir -p samples/SonicPi && for f in perc_snap perc_snap2 perc_impact1; do curl -sL -o samples/SonicPi/$f.flac https://raw.githubusercontent.com/sonic-pi-net/sonic-pi/main/etc/samples/$f.flac; done
```

Make the drum sounds in Docker. The `ls` makes Docker read the folders of `samples/` first: without it, Docker can miss files in a folder that is new.

```bash
docker run --rm -v "$PWD":/workspace -w /workspace python:3.12-slim sh -c "ls -R samples > /dev/null && apt-get update -qq && apt-get install -y -qq sox libsox-fmt-all && python -I tools/make_kit.py"
```

The settings of each sound are in the table `SOUNDS` of the script. They are starting values, and only the Domingo kit is checked by ear, in a demo made from the files.

## App icon

After a change of `AppIcon.svg`, make the PNG file again:

```bash
docker run --rm -v "$PWD":/workspace -w /workspace debian:trixie-slim sh -c "apt-get update -qq && apt-get install -y -qq librsvg2-bin && rsvg-convert -w 1024 -h 1024 AppIcon.svg -o App/Assets.xcassets/AppIcon.appiconset/AppIcon.png"
```

## Body filter

The Body filter fits one guitar, its pickup and one microphone position. `DSP/Sources/DSP/BodyFilter.swift` contains the filter. To make it for another guitar:

1. Turn the speaker off. Connect a microphone to input 1 and the cable of the guitar to input 2. Put the microphone 20 to 30 cm in front of the guitar.
2. Record 5 minutes of both inputs at the same time: every string, chords, single notes, soft and loud, strummed and picked. The CLIP lights must stay off.
3. Save each input as a mono WAV file at 48 kHz and 16 bits: `measure/cable.wav` and `measure/mic.wav`. The two files must start at the same moment. Git ignores the `measure` folder.
4. Run the tool in Docker from the repository root:

```bash
docker run --rm -v "$PWD":/workspace -w /workspace python:3.12-slim sh -c "pip install -q numpy scipy && python tools/body_filter.py measure/cable.wav measure/mic.wav"
```

5. Run the tests, then install the app again.

The tool finds the 2048 filter values (43 ms at 48 kHz, the sample rate that the app requests) that make the cable signal as close as possible to the microphone signal. That result is too quiet in the ranges that a filter cannot predict, mainly the treble, so the tool raises those ranges by up to 12 dB to the long-term level of the microphone. Then it sets the loudness of the result to the loudness of the cable, so the Body slider does not change the level much: at 50 % the level is about 2 dB lower. The tool does not learn from the seconds 60 to 90 and 260 to 290 of the recording. It prints how much of the microphone signal the filter explains in these parts. For the filter in the app this value is 57 %. The rest is the movement of the guitar, the noise of the pick and the fingers, and the room, which a fixed filter cannot add.

## Install on the iPhone

Xcode on the Mac installs the app through a USB-C cable. You need an Apple Account (the account that you use for iCloud and the App Store). No paid developer account is needed. The iPhone needs iOS 18 or later, and both devices need an internet connection during the installation. Each step starts with the device on which you do it.

Xcode must be as new as the iPhone. Xcode 26.1 cannot install the app on an iPhone 18 Pro with iOS 27.2: Run stops with "The developer disk image could not be mounted on this device", and the pairing needs the command in Prepare the iPhone. Xcode 27 supports this iPhone and needs macOS Tahoe 26.6 or later.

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
5. iPhone: open Settings > Privacy & Security and scroll to the bottom. Press Developer Mode and turn it on. Press Restart. The Developer Mode row exists only after Xcode used the iPhone. If the row is missing, select the iPhone in Xcode and press Run (steps 1 and 3 of Install the app). Xcode reports that Developer Mode is disabled. Then close the Settings app on the iPhone and open it again. If Xcode shows "iPhone is not available because pairing is in progress" for more than a minute, unlock the iPhone and run `xcrun devicectl manage pair --device iPhone` in the Terminal app of the Mac, where `iPhone` is the name of the iPhone in `xcrun devicectl list devices`.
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
3. iPhone: open MobileLogicPro. When the iPhone asks for Bluetooth access, press Allow. The app uses Bluetooth only for the pedal (see Pedal).
4. iPhone: press the power button. When the iPhone asks for microphone access, press Allow. Without it, the app receives silence. To change the answer later, open Settings > Privacy & Security > Microphone.
5. iPhone: when you stop the first recording, the iPhone asks to add to your Photos. Press Allow.

### Renew the app

With a free Apple Account the app stops opening after 7 days. To renew it, connect the iPhone to the Mac, open the project in Xcode, and press Run. Settings, songs and recordings stay on the iPhone. Renew the app on the day before a gig.

## Status

The DSP tests pass in Docker. The app compiles for the simulator and for the iPhone. On a simulator the app starts and stops audio, shows the input level of the Mac microphone, changes presets and the output mode while audio runs, records the mix and the input and saves each one to Photos as a video with a sound track and a picture track, runs with harmony and every effect on, saves, applies and deletes songs, changes the instrument of a channel strip, swaps the inputs while audio runs, resets all settings, and shows its icon on the home screen. The device checks work on a simulator: the app refuses to start without a USB audio interface, and asks before it uses a device that is not the UMC202HD. The name that iOS reports for the UMC202HD is not verified. If the name does not contain "UMC", the app asks at each app start. On the iPhone 18 Pro with the UMC202HD, a microphone on input 1 and an acoustic guitar on input 2, the app works: both inputs, reverb, pitch correction, harmony, chorus, delay and recording. The amplifier presets, the piano presets, the latency, the videos of the two inputs and the screen with the pinned top bar and bottom bar are not verified on the iPhone. Every control of that screen is checked on a simulator. The key names, the Scale menu and the note keyboard are checked on a simulator. Pitch correction in Eb major sounds right by ear on the iPhone. The other new scales and a Custom scale pass their tests and are not verified with sound in the app. A simulator has one input and its recordings are silent here, so the sound of the input videos is not verified. The Body filter passes its tests, and its sound is checked by ear with files made on the Mac from a recording of the guitar. The Body switch and the Body slider show on a simulator. On the iPhone with the guitar, Body sounds right by ear. The processing speed is measured on a simulator on a Mac (see Processing speed), not on the iPhone. The loop and Snap to notes pass their tests in Docker. On the iPhone with the interface and the pedal, the loop works: the four buttons of the pedal control it, the lights of the pedal show its state, and a loop with Snap to notes starts with its first note and repeats without a gap, checked by ear. On a simulator the Loop card shows the state that waits for the first note, records with Record now, plays, and adds a layer. A simulator gives silence as input, so the sound of the loop and the line about the start and the end of the loop are not checked there. The Loop level slider, the switches under Inputs in the loop, Undo, Redo and Clear are not checked again with this version.

The pedal works with our firmware: it starts with a short press on its battery, the app connects to it, the buttons and the colours of the lights work, a press of 1.5 seconds switches it off, and it switches itself off 10 minutes after the start without an app, which is measured. See Not verified with the pedal for what is open.

Hold actions are checked on a simulator, where a test sends button changes to the code of the pedal. A press of 0.2 seconds does Clear, and a release after 1 second does nothing. A hold of 2 seconds switches Drive and Harmony on and off, and selects the colour of the lights. A release after 2.05 seconds, before the late timer of the hold, switches the control one time. Button 1 acts when it goes down. With input 2 off, a hold of button 4 does nothing and does not clear the loop. The Pedal card lists the controls of each input that is on, selects a control and Nothing, and keeps Nothing after a restart. It shows the reason in red when the instrument of an input has no such control, and Reset all settings restores the default hold actions.

Ukulele and Track pass their tests in Docker. On a simulator the channel strip of Track shows only Level and Reverb, and the channel strip of Ukulele shows Chorus, Tremolo and Delay. The EQ values of the Ukulele presets are estimates and are not checked by ear. Neither instrument is verified on the iPhone.

On a simulator the language switch changes every card, the alerts, the drum guide and the top bar to Spanish and back while audio runs, and Spanish stays after a restart. The drums pass their tests in Docker. On a simulator the Drums card shows the four kits, a tap on a pad selects it and opens it in the editor, a new kit plays, the 808 shows the key of the song, and a recording of the mix while pads are tapped has the drums in it. The sound of the kits other than Domingo is not checked by ear. On the Mac, the drum pad shows as a class compliant USB MIDI device named "USB MIDI" and sends the notes in Drums (see Glossary). The notes of the kick pedal, the hi-hat pedal and the hi-hat pad with the pedal up and down are checked on the Mac too. On a simulator, a kit that an older version of the app saved with 9 or 10 pads gets the open hi-hat and the hi-hat pedal. On a simulator the Drums card shows, but a simulator does not see the MIDI devices of the Mac. The drums are not verified on the iPhone.

Off passes its test in Docker. On a simulator, Off collapses the channel strip and removes its input from Inputs in the loop, and Turn on brings both back. A recording with an input that is off is not verified.

Four inputs pass their tests in Docker, and the app compiles for the simulator and for the iPhone. The app is not verified with a UMC404HD. With this version, only the loop and the pedal are checked on the iPhone with the UMC202HD. On a simulator the screen with two channel strips looks as before, and the screen with four channel strips shows the third and the fourth channel strip and four switches under Inputs in the loop. The Mute button and the Drive switch of the fourth channel strip work there. Audio with four inputs is not verified anywhere (see Limits). The load in the top bar is checked on a simulator with a release build and a silent input, where it shows 0 % to 8 %. It is not verified on the iPhone. With this version audio starts and stops on a simulator with the microphone of the Mac. Check these points in the first test with the UMC404HD: the iPhone accepts the interface with its power adapter connected, the top bar shows its name and "4 ch", the app does not ask about an unknown device, every input moves the meter of its channel strip, the mix comes out of MAIN OUT, the speaker is silent at Volume 0 with the MIX knob at PB, four acoustic guitars with Body play without gaps, and the load stays far below 100 %.
