# Recording

Record saves the mix that the speaker plays and each input before its effects, as videos in the Photos app. Use the mix to share the set, and the separate inputs to mix the song again later, for example in Logic Pro.

## Terms

- Mix: the sum of all channel strips, the loop and the drums, as the speaker plays it.
- Channel strip: the processing chain of one input of the audio interface.
- Limiter: the last part of the signal path of the app. It keeps the output below full level.
- AAC: the compressed audio format of the videos.

## Record

1. Press Record in the bottom bar. The button shows the time of the recording.
2. Press it again to stop.
3. Keep the app open while the button shows Saving.

The app saves one video of the mix and one video of each input that is on: three videos with two inputs, five videos with four inputs. When you stop the first recording, the iPhone asks to add to your Photos. Press Allow.

## What the videos contain

The video of the mix contains the signal after the limiter and before the volume control, so the Volume slider does not change the recording level. It contains the loop and the drums.

The video of an input contains the signal that the interface sends for that input, in mono, before the channel strip: no effects, and Level, Mute and Swap inputs do not change it. The videos of the inputs start at the same moment, so the inputs stay in time when you import them into another app. An input that is off has no video.

The picture of each video is one still image:

- The mix: a music note, the name of the song (or "Recording" when no song is green), the date, the duration, the key, the tempo, and for each input that is on, the instrument, the preset and the effects that are on when you stop.
- An input: the number of the input in a circle.

The last line of each picture reports the sound problems during the recording, for example "Clipped inputs: 2. Gaps: 0. Limiter: 3.5 s.":

- Clipped inputs: the inputs of the interface that reached full level. Their GAIN knob is too high, and the videos of these inputs are distorted too.
- Gaps: the number of blocks of sound that were not ready in time. Each one is a click or a short silence in the speaker and in the mix.
- Limiter: the time that the limiter lowered the mix by more than 2 %. A long time means that the mix is too loud.

"Clipped inputs: none. Gaps: 0. Limiter: 0.0 s." means that the app found no problem.

The sound of each video is AAC at 192 kbit/s. A recording with four inputs makes about 7 MB per minute in total, and Saving takes longer.

If the app cannot save a video, for example because access to Photos is off, it shows a message and keeps the recording as an audio file in the Files app, under On My iPhone, in the MobileLogicPro folder. An audio file is removed only after its video is in Photos, so a failure does not lose the recording.

## Live sound and recording

While you play, the effects sound weaker than in the recording, about half as strong at a low speaker volume. The app does not cause the difference:

- You hear your voice inside your head, and the guitar directly, without effects. The corrected voice, the harmony voice, the reverb and the delay repeats come only from the speaker.
- The room adds its own reverb, which hides the reverb of the app.

The audience is farther away and hears mostly the speaker, so it hears a sound close to the recording. Set the amount of each effect with a recording and headphones, not by ear while you play.

A second cause is possible: the interface adds the unprocessed inputs to its output. To check, set Volume in the app to 0 and play. The speaker must be silent.

## Code

`App/AudioEngine.swift` writes the mix and the inputs to audio files while audio runs. `App/RecordingVideo.swift` makes a video from each file, with the still picture, and saves it to Photos.

## Verification

- On a simulator the app records the mix and the input and saves each one to Photos as a video with a sound track and a picture track. The picture ends with "Clipped inputs: none. Gaps: 0. Limiter: 0.0 s.".
- On the iPhone, recording of the mix works.
- Not verified: the videos of the separate inputs on the iPhone, and a recording with an input that is off. A simulator has one input and its recordings are silent.
