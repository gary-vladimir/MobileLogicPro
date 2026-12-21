# Recording

Record saves the mix that the speaker plays, each input before its effects, and the drums, as videos in the Photos app. Use the mix to share the set, and the separate inputs to mix the song again later, for example in Logic Pro.

## Terms

- Mix: the sum of all channel strips, the loop and the drums, as the speaker plays it.
- Channel strip: the processing chain of one input of the audio interface.
- Drums: the sounds that the app plays for the MIDI drum pad and for the pads on the screen. The app numbers the drums as the input after the inputs of the interface: input 3 with two inputs, input 5 with four inputs.
- Limiter: the last part of the signal path of the app. It keeps the output below full level.
- AAC: the compressed audio format of the videos.
- H.264: the compressed picture format of the videos.
- Badge: the colored circle with the drawing of the instrument.

## Record

1. Press Record in the bottom bar. The button shows the time of the recording.
2. Press it again to stop.
3. Keep the app open while the button shows Saving.

The app saves one video of the mix, one video of each input that is on, and one video of the drums when a pad played during the recording: four videos with two inputs and the drums, six videos with four inputs and the drums. When you stop the first recording, the iPhone asks to add to your Photos. Press Allow.

## What the videos contain

The video of the mix contains the signal after the limiter and before the volume control, so the Volume slider does not change the recording level. It contains the loop and the drums.

The video of an input contains the signal that the interface sends for that input, in mono, before the channel strip: no effects, and Level, Mute and Swap inputs do not change it. The videos of the inputs start at the same moment, so the inputs stay in time when you import them into another app. An input that is off has no video.

The video of the drums contains the drums in mono, with the levels of the pads and Drum level, before the reverb. A recording without a hit of a pad has no video of the drums.

The sound of each video is AAC at 192 kbit/s, and the picture is H.264 at 400 kbit/s. Each video is about 4.5 MB per minute, so a recording with four inputs and the drums makes about 27 MB per minute in total. On a simulator, Saving takes 4 to 10 seconds for each minute of each video. Record is not available until Saving ends.

If the app cannot save a video, for example because access to Photos is off, it shows a message and keeps the recording as an audio file in the Files app, under On My iPhone, in the MobileLogicPro folder. An audio file is removed only after its video is in Photos, so a failure does not lose the recording.

## The picture

Each video has a square picture of 1080 by 1080 pixels. The badge has the color of the channel strip and a drawing of its instrument: a microphone for Voice, an acoustic guitar, an electric guitar, a ukulele, a keyboard for Piano and a waveform for Track. The drums have a pink badge with a snare drum. The badge of the mix has faders in the colors of all its inputs.

- The mix: the badge, the name of the song (or "Recording" when no song is green), the date, the key, the tempo, and one row for each input that is on. A row shows the instrument, the preset, two of the effects that are on when you stop, and the number of the other effects. A muted input has a red speaker. The drums have a row with the kit when they played.
- An input or the drums: the badge, the name of the song, the instrument, the key, the tempo and the date. The tag at the top right shows the input number.

The picture moves with the sound, at 15 frames per second:

- The waveform of the recording lights up to the playhead, and the time under it counts up.
- The light around the badge is brighter when the sound is louder, and the badge grows a little.
- Each new sound, for example a drum hit or a strum, sends a ring out of the badge.

The first frame is the thumbnail in the Photos app.

The last line of each picture reports the sound problems during the recording, for example "Clipped inputs: 2. Gaps: 0. Limiter: 3.5 s.":

- Clipped inputs: the inputs of the interface that reached full level. Their GAIN knob is too high, and the videos of these inputs are distorted too.
- Gaps: the number of blocks of sound that were not ready in time. Each one is a click or a short silence in the speaker and in the mix.
- Limiter: the time that the limiter lowered the mix by more than 2 %. A long time means that the mix is too loud.

"Clipped inputs: none. Gaps: 0. Limiter: 0.0 s." means that the app found no problem. The line then starts with a green seal, and otherwise with an orange warning sign.

## Live sound and recording

While you play, the effects sound weaker than in the recording, about half as strong at a low speaker volume. The app does not cause the difference:

- You hear your voice inside your head, and the guitar directly, without effects. The corrected voice, the harmony voice, the reverb and the delay repeats come only from the speaker.
- The room adds its own reverb, which hides the reverb of the app.

The audience is farther away and hears mostly the speaker, so it hears a sound close to the recording. Set the amount of each effect with a recording and headphones, not by ear while you play.

A second cause is possible: the interface adds the unprocessed inputs to its output. To check, set Volume in the app to 0 and play. The speaker must be silent.

## Code

`App/AudioEngine.swift` writes the mix, the inputs and the drums to audio files while audio runs. The audio thread puts the drums in a queue without a lock (`DSP/Sources/DSP/SampleQueue.swift`), and the recording of the mix takes them from it. `App/RecordingVideo.swift` measures the loudness of each file, makes a video from it and saves the video to Photos. SwiftUI draws the parts of the picture that do not move, once. Each frame copies them and draws the moving parts on top with Core Graphics. Blending a large image in each frame is slow, so the light around the badge has 10 brightness steps, drawn over the picture before the first frame. `App/InstrumentIcon.swift` has the drawings of the instruments.

## Verification

- On a simulator the app records the mix and the input and saves each one to Photos as a video with a sound track and a picture track. The picture ends with "Clipped inputs: none. Gaps: 0. Limiter: 0.0 s.".
- On a simulator a recording with taps on the pads saves a video of the drums as input 3, with the hits at the same time as in the mix, and the picture of the mix lists the kit. A recording without a hit saves no video of the drums.
- On a simulator, test videos from a voice recording of 72 s and a guitar recording of 5 minutes show the right badge, rows and waveform for the mix with two, three and five inputs and for each instrument, and the waveform lights up to the playhead. A video of 5 minutes is 23 MB and took 19 to 50 s to save.
- On the iPhone, recording of the mix works.
- Not verified: the videos of the separate inputs and of the drums on the iPhone, a recording with an input that is off, and the time that Saving takes on the iPhone. A simulator has one input and its recordings are silent.
