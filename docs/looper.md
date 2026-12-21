# Looper

The looper records a part that you play and repeats it without a pause, so you can sing or play over it. You control it with the four buttons of the Loop card or with the four buttons of the Bluetooth foot pedal. Snap to notes moves each press to the note that you meant, so the loop starts on its first note and repeats without a gap.

![The Loop card while a loop of 9.7 seconds plays](screens/loop-card.png)

## Terms

- Loop: a recording that the app repeats without a pause. The first recording sets the length of the loop.
- Layer: one recording in the loop. The first recording is layer 1. Each later layer has its own length and repeats with it.
- Overdub: a recording while the loop plays. It adds one layer to the loop.
- Channel strip: the processing chain of one input of the audio interface: effects, level and reverb send.
- Reverb send: how much of a channel strip goes to the shared reverb.
- Latency: the time from a sound at an input to the same sound at the output.
- Pedal: a Bluetooth foot pedal with four buttons and four lights. Its buttons do the same as the buttons of the Loop card.
- Snap to notes: the switch that moves the start and the end of a recording to the notes next to the presses.

## Use the looper

The Loop card has one button for each of the four buttons of the pedal. The number on a button is the number of the pedal button. The name on a button shows what the next press does. Button 1 is red while the loop records, and dark red while its next press starts a recording. A press of a button on the screen gives a tap that the finger feels. The icon next to the word Loop is green while the pedal is connected.

1. Under Inputs in the loop, select the inputs that the loop records. Drums is the drums of the MIDI drum pad. To sing over a guitar loop, turn the voice off there.
2. Press button 1 (Record) and play the part. With Snap to notes on, the recording starts with your first note.
3. Press button 1 (Play) on the first beat of the repeat, and play that beat. The recording ends and the loop plays.
4. To add a layer, press button 1 (Overdub), play, and press button 1 (Play) where the layer must start again. The layer gets its own length (see Layers with their own length).
5. Press button 3 (Undo) to remove the last layer. Press it again (Redo) to bring the layer back. A new overdub erases a layer that Undo removed.
6. Press button 2 (Stop) to stop the loop. Press it again (Play) to play the loop from its start.
7. Press button 4 (Clear) to erase the loop.

During the first recording, button 2 ends the recording and the loop stays stopped, and buttons 3 and 4 cancel the recording. During an overdub, button 3 ends the overdub and removes its layer.

The status line of the Loop card shows the state, the position, the length of the loop and the number of layers that play. During an overdub it shows the time that the overdub has recorded. The bar shows the position in the loop. During the first recording the bar shows the used part of the loop memory. Loop level sets the volume of the loop. A song does not change Loop level and the inputs in the loop.

## Layers with their own length

A layer repeats with its own length, as the tracks of a multi-track loop station do. Example with a loop of 4 seconds: a layer of 2 seconds plays two times in each pass of the loop, without silence. A layer of 8 seconds plays over two passes of the loop.

The length of a layer is a quarter of the loop, a half of the loop, or 1, 2, 3 or more times the loop. The layer takes the length nearest to the time between its two presses, so a press does not need exact timing. With these lengths every layer stays in time with the loop. A length such as 1.5 times the loop is not possible.

| Time between the presses, in loops | Length of the layer |
|---|---|
| less than 0.375 | a quarter of the loop |
| 0.375 to 0.75 | half of the loop |
| 0.75 to 1.5 | the loop |
| 1.5 to 2.5 | 2 times the loop |
| 2.5 to 3.5 | 3 times the loop, and so on |

- A layer does not play while it records. It plays from its first pass after the recording.
- When the second press comes before the end of the layer, the layer records until its end. The button already shows Overdub then.
- When the second press comes after the end of the layer, the layer keeps its first part and plays at once.
- To play a short part only one time in each pass of the loop, record the layer for a full pass of the loop.
- After its last layer, a line under the bar shows the length that the layer got, for example "Layer 3: 2 times the loop."
- After a stop, the loop plays from its first frame, at the point where the longest layer starts.

## States

```mermaid
stateDiagram-v2
    [*] --> Empty
    Empty --> Waiting: 1 (Snap to notes on)
    Empty --> Recording: 1 (Snap to notes off)
    Waiting --> Recording: first note, or 1 (Record now)
    Waiting --> Empty: 2, 3 or 4 (Cancel)
    Recording --> Playing: 1
    Recording --> Stopped: 2
    Recording --> Empty: 3 or 4 (Cancel)
    Playing --> Overdub: 1
    Overdub --> Playing: 1, or 3 (Undo removes the overdub)
    Playing --> Stopped: 2
    Overdub --> Stopped: 2
    Stopped --> Playing: 1 or 2
    Playing --> Playing: 3 (Undo or Redo)
    Stopped --> Stopped: 3 (Undo or Redo)
    Playing --> Empty: 4 (Clear)
    Overdub --> Empty: 4 (Clear)
    Stopped --> Empty: 4 (Clear)
```

When the memory is full during a recording, the recording ends and the loop plays.

## What the loop records

The loop records each input as the speaker plays it: with its preset, its effects, its level and its reverb send. A later change of a channel strip, Mute included, changes only what you play live. The loop keeps its own reverb send, and the shared reverb runs on the loop while it plays. So the reverb of the last note continues over the point where the loop starts again.

A layer holds all inputs in the loop as one sound. After you record a voice and a guitar in one layer, Undo removes both. The drums are in the loop with their level and their reverb send while Drums is selected. Snap to notes finds the hits of the drums as notes, so a hit can start a loop.

## Clicks and timing

Stop, Clear, Undo and Redo fade the sound over a few milliseconds, so a button makes no click. At the end of the first recording, the app records for a few more milliseconds and mixes this sound into the start of the loop. So the point where the loop starts again makes no click. A layer does the same at the point where it starts again.

The interface delays the sound: you hear the loop late, and your notes reach the app late. The app moves each overdub back by the latency that the top bar shows, so a layer stays in time with the loop.

The wireless karaoke microphone sends its sound 27 ms later than the other inputs. While Mic enhance is on for a channel strip in the loop, the loop delays the other inputs by 27 ms, so all inputs reach the loop at the same time. The loop then plays 27 ms ahead of its input and moves each overdub back by 27 ms more. So the loop and its layers stay in time with the player.

## Memory

The loop memory holds 5 minutes of audio and uses 115 MB at 48 kHz. It holds two values for each sample: the signal of the channel strips and their reverb send. Each layer uses its own length. A loop has 32 layers at most. While the memory has no room for one more layer as long as the loop, button 1 is gray during play.

The loop exists only while audio runs. The power button of the app, a disconnected interface and a phone call erase it. The app does not save the loop.

## Snap to notes

A press of a foot is not exact, and a press of the pedal reaches the app about 30 ms late. With Snap to notes on, the loop listens for the starts of the notes in its inputs and moves a press to the note next to it. The switch is on after an installation.

- The first recording starts with the first note after the press. Until then the status line shows "Waiting for the first note" and the lights of the pedal blink red. So the loop has no silence before its first note. To record from the press on, press button 1 again (Record now). Buttons 2, 3 and 4 cancel.
- When you press button 1 up to 120 ms after your first note, the recording starts with that note. The loop keeps the last third of a second of its inputs for this.
- The first recording ends at the note next to the press, at most 120 ms before or after it. The loop plays from the press on. When the note comes after the press, the end of the loop moves to that note.
- An overdub that you start up to 120 ms after its first note contains that note.
- An overdub that you start before its first note can be longer than its layer. The layer then starts later, at its first note at most, so it keeps its last notes.
- An overdub without sound does not become a layer, so it uses no memory and no step of Undo.
- A press of button 2 (Stop) in the last 0.3 seconds of the loop stops the loop at its end, so the last notes play. A second press stops at once.

A press without a clear note next to it keeps its own moment, as with the switch off. Examples: a start in a sound that already plays, an end in a held chord, and most sung loops. After the first recording, a line under the bar shows what the loop did, for example "Start at the first note. End 45 ms before the press."

### Note detection

`DSP/Sources/DSP/NoteDetector.swift` finds the starts of notes:

1. It follows the energy of the inputs with a fast filter (4 ms) and a slow filter (50 ms). The energy counts high frequencies more, because the attack of a plucked or strummed string is bright.
2. A note starts where the level rises to 2.5 times the level of the last 50 ms and to 4 times the noise of the inputs. The noise is the lowest slow level of the last 8 seconds.
3. Attacks within 100 ms count as one note, because one strum gives several attacks.
4. The start of the note is where the level first reaches one eighth of its peak.

The detector reads the inputs before the channel strips, so a preset or an effect does not change what it finds. A note that does not stand out from the sound before it is not found, for example a soft note close after a loud one. That is intended: a press without a clear note keeps its own moment.

### Measured effect

A simulation with 5 minutes of recorded guitar shows the effect. The recording is single notes and chords with pauses. The simulation presses at 250 pairs of notes, with a delay of 30 ms and a timing error of 35 ms (standard deviation).

With the switch off, the length of the loop is wrong by 33 ms in the middle case, and by 82 ms or more in 1 of 10 loops. With the switch on, it is wrong by less than 1 ms in 9 of 10 loops, and 7 of the 250 loops are wrong by more than 20 ms.

The 7 loops with a large error have a second note within 120 ms of the note that the press meant. Detection tuned on synthetic test tones alone missed soft notes after loud ones on the real recording, so the detector is tuned on real playing. Steady strumming is the least tested kind of playing.

## Code

- `DSP/Sources/DSP/Looper.swift`: the loop recorder and its state machine. The UI thread calls `press` and writes the level, the latency and the switch. The audio thread does everything else. Each value that both threads use is one machine word, so a read never sees a partial write.
- `DSP/Sources/DSP/Mixer.swift`: sums the inputs of the loop, and delays the inputs other than the karaoke microphone while the loop records it.
- `DSP/Sources/DSP/NoteDetector.swift`: the note detector.
- `App/AudioEngine.swift`: `press(_:)` is the entry point for the buttons of the screen and of the pedal.

## Limits

- All inputs share one loop.
- A layer cannot be removed alone when it is not the last one.
- The loop exists only while audio runs.

## Verification

- The loop and Snap to notes pass their tests in Docker: record, play, overdub, undo, redo, stop, clear, the fades, the latency of an overdub, the 27 ms delay of the karaoke microphone, the memory limit, a layer of half the loop, a layer of two times the loop, presses that are 40 ms early or late, the start after a stop with a long layer, the inputs in the loop, the drums in the loop, the detection of notes, the start with the first note, the start before a late press, the end at the note next to the press, the overdub that starts late, the overdub without sound and the stop at the end of the loop.
- On the iPhone with the interface and the pedal, the loop works: the four buttons of the pedal control it, the lights show its state, and a loop with Snap to notes starts with its first note and repeats without a gap, checked by ear.
- On a simulator the Loop card shows the state that waits for the first note, records with Record now, plays, and adds a layer. A tap on a drum pad starts a loop that waits for its first note. A simulator gives silence as input, so the sound of the loop is not checked there.
- Not verified: layers with their own length on the iPhone, and the line of the Loop card that shows the length of the last layer.
