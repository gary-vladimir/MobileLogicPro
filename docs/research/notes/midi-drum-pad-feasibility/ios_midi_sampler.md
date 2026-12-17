# iOS MIDI drum pad to sampler: architecture, latency, memory

Scope: an iOS 18+ app (iPhone, installed with Xcode) with a custom `AUAudioUnit` subclass that mixes four inputs, a looper and a reverb at 128 frames and 48 kHz. The question is how to add a 9-pad MIDI drum pad that triggers drum samples into the same mix, looper and recording.

## CoreMIDI on iOS: receive, hot-plug, Bluetooth, hand-off to the audio thread

### Takeaway
Create a client and an input port with `MIDIInputPortCreateWithProtocol` (MIDI 1.0 UMP), connect every source, and push note events with their host timestamps into a lock-free single-producer, single-consumer ring buffer that the render block drains. The AU route (`scheduleMIDIEventListBlock` to `AURenderEvent` in the render block) also works and gives sample-time placement, but the ring buffer is simpler because the DSP package already owns the render loop.

### Cited Findings
- The older `MIDIInputPortCreate` is deprecated and renamed to `MIDIInputPortCreateWithProtocol(_:_:_:_:_:)` ([Apple Developer Forums](https://developer.apple.com/forums/thread/656657)).
- A Swift example creates the port with `MIDIInputPortCreateWithProtocol(client, portName as CFString, ._2_0, &port, block)`; passing `._1_0` instead gives MIDI 1.0 channel voice messages in UMP form ([gist](https://gist.github.com/sonsongithub/6520ac3f537e3e9b7d3f74e576ae70c5); [Apple: Incorporating MIDI 2 into your apps](https://developer.apple.com/documentation/coremidi/incorporating-midi-2-into-your-apps.md)).
- MIDI 2 destinations receive `MIDIEventList`; legacy destinations receive `MIDIPacketList` regardless of the source format ([Apple: Incorporating MIDI 2 into your apps](https://developer.apple.com/documentation/coremidi/incorporating-midi-2-into-your-apps.md)).
- The receive block type is `(UnsafePointer<MIDIEventList>, UnsafeMutableRawPointer?) -> Void` and it runs on a high-priority CoreMIDI thread, so work in it should stay light ([Apple: MIDIReceiveBlock](https://developer.apple.com/documentation/coremidi/midireceiveblock.md)).
- `MIDIEventListForEachEvent` walks the events of a `MIDIEventList` without manual packet parsing ([Apple: Core MIDI functions](https://developer.apple.com/documentation/coremidi/core-midi-functions.md)).
- For AUs, the UMP equivalent of `AUScheduleMIDIEventBlock` is `AUMIDIEventListBlock` / `scheduleMIDIEventListBlock`; `AUScheduleMIDIEventBlock` accepts only valid MIDI 1.0 bytes ([Apple Developer Forums thread 688123](https://developer.apple.com/forums/thread/688123)).
- `AURenderEvent` is a union with members `head` (`AURenderEventHeader`, gives the type), `MIDI` (`AUMIDIEvent`), `parameter` and `MIDIEventsList` (`AUMIDIEventList`) ([Apple: AURenderEvent](https://developer.apple.com/tutorials/data/documentation/audiotoolbox/aurenderevent.md)).
- `CABTMIDICentralViewController` (CoreAudioKit) shows nearby Bluetooth LE MIDI peripherals; selecting one pairs it; the app acts as the BLE central ([Apple: CABTMIDICentralViewController](https://developer.apple.com/documentation/coreaudiokit/cabtmidicentralviewcontroller.md)).
- On iOS 16+ and macOS 13+ the system reconnects paired BLE MIDI peripherals automatically when they power on, if the device supports pairing ([Apple: MIDI Bluetooth](https://developer.apple.com/documentation/coremidi/midi-bluetooth.md)).

### Inferences
- Recommended receive path: `MIDIClientCreateWithBlock` (its notify block reports setup changes, so the app reconnects new sources on hot-plug), one input port with protocol `._1_0`, `MIDIPortConnectSource` for each source. In the receive block, decode note-on (status 0x9n, velocity > 0) into a small POD struct `{hostTime: UInt64, note: UInt8, velocity: UInt8}` and push it into a preallocated SPSC ring buffer (atomics only). The render block pops all events at the start of each cycle.
- Sample-accurate placement: convert the event host time to a frame offset in the current buffer using the render timestamp (`AudioTimeStamp.mHostTime`, `mach_timebase_info`). Live events always arrive "late" relative to the block being rendered, so true placement requires a fixed delay of one buffer (2.67 ms). Two choices: (a) play at frame 0 of the next block (lowest average latency, 0 to 2.67 ms jitter), or (b) add a constant one-buffer delay and place at the exact offset (constant latency, no jitter). The latency study below rates jitter as worse than a constant 10 ms, which favors (b) if the total stays under about 10 ms.
- The AU path (`scheduleMIDIEventListBlock` -> render events) is useful only if the drum sampler is a separate AU; inside the existing AU the ring buffer avoids the extra API surface.

### Gaps
- No fetched Apple page confirmed the exact `MIDINotification` message IDs (`kMIDIMsgSetupChanged`, `kMIDIMsgObjectAdded`) for iOS 18; these names come from the CoreMIDI headers and should be checked in Xcode.
- Info.plist: `CABTMIDICentralViewController` uses Bluetooth, so `NSBluetoothAlwaysUsageDescription` is likely required; USB MIDI needs no entitlement. Neither was confirmed by a fetched source.
- iOS 26 / late-2026 CoreMIDI changes were not found; no new deprecations beyond the `MIDIPacketList`-based APIs surfaced.

## Option A: AVAudioUnitSampler

### Takeaway
`AVAudioUnitSampler` loads SF2, DLS, EXS24, aupreset or audio files and outputs one stereo bus. It has no documented choke group or round robin API, so hi-hat choke needs a one-voice zone trick in an aupreset, and its output must be routed into the custom AU as an input bus to reach the looper and recording.

### Cited Findings
- Loads from "an `aupreset` file, DLS, or SF2 sound bank; an EXS24 instrument; a single audio file; or an array of audio files"; output is "a single stereo bus"; API: `loadInstrument(at:)`, `loadAudioFiles(at:)`, `loadSoundBankInstrument(at:program:bankMSB:bankLSB:)`, `globalTuning`, `overallGain`, `stereoPan`, `masterGain`; available since iOS 8; inherits from `AVAudioUnitMIDIInstrument` ([Apple: AVAudioUnitSampler](https://developer.apple.com/tutorials/data/documentation/avfaudio/avaudiounitsampler.md)).
- The aupreset is a property list understood by the AU; AUSampler documentation is largely missing; a "voice count" key exists ([Infinum: AU Sampler](https://infinum.com/blog/getting-started-with-au-sampler/)).
- Hi-hat choke workaround: put open and closed hi-hat in one zone with one voice of polyphony; which note wins was unclear to the poster ([coreaudio-api list, 2011](https://lists.apple.com/archives/coreaudio-api/2011/Oct/msg00113.html)).
- The aupreset connection constants are undocumented and appear internal ([coreaudio-api list, 2020](https://lists.apple.com/archives/coreaudio-api/2020/May/msg00011.html)).
- Developers report bugs with multiple `AVAudioUnitSampler` instances and with consolidated (monolith) audio files ([Apple Forums 709564](https://developer.apple.com/forums/thread/709564); [Apple Forums 809226](https://developer.apple.com/forums/thread/809226)).

### Inferences
- Graph: `AVAudioUnitSampler` -> custom AU (give the AU a second input bus, or mix it in via its existing input) -> output. Because AVAudioEngine pulls the sampler inside the same render cycle, it adds no buffer of latency; it renders the whole buffer with notes starting at frame 0 unless events carry sample offsets.
- MIDI from CoreMIDI to the sampler goes through `startNote` / `sendMIDIEvent` on the main or MIDI thread, or `auAudioUnit.scheduleMIDIEventBlock`; both are outside the DSP package's control, so timing and voice stealing are a black box.
- Velocity layers work via SF2/EXS/aupreset zones. Round robin is not a documented feature.
- Good for a quick prototype (a day), weak for choke, round robin and determinism.

### Gaps
- No measured latency figure for `AVAudioUnitSampler` was found.
- Maximum polyphony / default voice count was not found in a fetched source.

## Option B: custom sampler inside the DSP package

### Takeaway
A fixed-voice drum sampler is small (roughly a few hundred lines of Swift) and fits the existing no-allocation, no-lock render model. Preload all samples as Float32 at 48 kHz, use a fixed voice pool (for example 32 voices), velocity-layer selection, round robin counters, choke groups and a short fade on voice steal.

### Cited Findings
- AudioKit's DunneAudioKit contains a Sampler and a Synth (plus Chorus, Flanger, Stereo Delay) by Shane Dunne, MIT license ([GitHub: DunneAudioKit](https://github.com/AudioKit/DunneAudioKit)).
- AudioKit ROMPlayer plays SFZ files and is listed as MIT (aggregator, not the repo LICENSE) ([awesome.ecosyste.ms: ROMPlayer](https://awesome.ecosyste.ms/projects/github.com%2FAudioKit%2FROMPlayer)).
- sfizz: C++17 SFZ library, BSD-2-Clause, C and C++ APIs, documented mobile cross-compilation, hobbyist-maintained ([GitHub: sfizz](https://github.com/sfztools/sfizz)).
- In Logic's EXS24 the "hi-hat mode" is a group with Voices = 1; the most recently triggered sample mutes the other ([Apple MainStage help](https://help.apple.com/mainstage/mac/2.2/en/mainstage/logicproinstruments/chapter_11_section_16.html)).
- In VirSyn AudioLayer, mute (choke) groups are a per-zone group ID that stops other sounding zones with the same ID ([forum.audiob.us](https://forum.audiob.us/discussion/comment/529751)).

### Inferences
- Core structures: `Sample { frames: UnsafeBufferPointer<Float>, channels }`; `Pad { note, layers: [[Sample]] (velocity x round robin), chokeGroup, gain, pan }`; `Voice { sample, position, gain, fadeOut, active }`. All allocated at kit load on a background thread, swapped into the audio thread with an atomic pointer exchange; the old kit is freed later off the audio thread.
- Render per voice: copy or add `min(remaining, frames - startOffset)` frames, gain from velocity (`(v/127)^curve`, curve about 1.5 to 2), stop at end. Choke: on note-on, start a 2 to 5 ms fade on all voices in the same group. Voice steal: oldest voice, with a short fade to avoid clicks.
- Size: about 300 to 600 lines of Swift for sampler plus kit loader (WAV decode with `AVAudioFile` off the audio thread). sfizz is larger and in C++, which needs a bridging layer; it is worth it only if SFZ kit compatibility matters.
- The output adds into the existing mix bus before the looper and recorder, so drums are included with no routing change.

### Gaps
- DunneAudioKit Sampler feature list (round robin, choke groups) could not be read; the docs page returned no content.
- Hydrogen (GPL, desktop C++) was not researched; its GPL license makes code reuse unsuitable for a closed app.

## AudioKit components and license

### Takeaway
AudioKit and DunneAudioKit are MIT. `AppleSampler` wraps `AVAudioUnitSampler` (same limits as Option A). The DunneAudioKit Sampler is a C++ DSP sampler with SFZ loading. Both add a large dependency and their own engine model, so they suit reference reading more than direct inclusion.

### Cited Findings
- AudioKit is MIT-licensed and targets iOS, macOS (including Catalyst) and tvOS ([GitHub: AudioKit](https://github.com/AudioKit/AudioKit)).
- DunneAudioKit is MIT and contains the Sampler ([GitHub: DunneAudioKit](https://github.com/AudioKit/DunneAudioKit)).

### Inferences
- That `AppleSampler` wraps `AVAudioUnitSampler` and that the Dunne Sampler is C++ with SFZ support is from prior knowledge of AudioKit 5, not confirmed by a fetched page in this session.

### Gaps
- Current AudioKit release number and iOS minimum were not shown on the fetched page.

## Latency budget from pad hit to sound

### Takeaway
Expected total about 5 to 10 ms over USB, under the about 10 ms level that players rate as equal to zero latency. Bluetooth LE MIDI adds 7.5 to 15 ms of connection interval, so USB is the better choice for drumming.

### Cited Findings
- Percussive instrument study: players rated 0 ms and 10 ms the same; 20 ms and 10 ms with jitter were rated worse; timing accuracy did not change ([Jack et al. 2018, QMUL](https://qmro.qmul.ac.uk/xmlui/bitstream/handle/123456789/44614/Jack%20Action-sound%20Latency%202018%20Accepted.pdf?sequence=1)).
- Latency JND depends on task; some musicians perceive about 10 ms ([Uni Regensburg JND study](https://epub.uni-regensburg.de/59003/1/JND_Audio_Latency.pdf)).
- Drum module makers target 1 to 2 ms response (blog claim, not a study) ([drummerworld](https://www.drummerworld.com/articles/news/electronic-drumming-and-latency-how-to-work-through-it/)).
- USB polls at 1 ms at best; average USB MIDI latency estimated about 0.5 ms, with no hard bound; another poster measured 2 to 3 ms in practice ([coreaudio-api list, 2011](https://lists.apple.com/archives/coreaudio-api/2011/May/msg00039.html)).
- USB MIDI class drivers do not timestamp in hardware and cannot know device latency ([coreaudio-api list, 2005](https://lists.apple.com/archives/coreaudio-api/2005/Jul/msg00102.html)).
- BLE MIDI connection interval minimum is 11.25 ms on iOS and 7.5 ms on macOS (vendor claim) ([CME](https://www.cme-pro.com/the-truth-about-bluetooth-midi/)); a developer measured a 15 ms interval with iOS ([bluetooth-dev list](https://lists.apple.com/archives/list/bluetooth-dev@lists.apple.com/thread/4FWTFGC45DJATHAXXXOCJF7GBX7WYCBR)).

### Inferences
- Budget (USB pad, USB audio interface, 128 frames at 48 kHz):
  - pad scan and velocity detection: 1 to 2 ms (pad firmware)
  - USB MIDI transport: 0.5 to 3 ms
  - CoreMIDI delivery to receive block: under 1 ms (not measured)
  - wait for next render block: 0 to 2.67 ms (or a fixed 2.67 ms with sample-accurate placement)
  - output buffer plus interface output latency: about 2.67 ms plus 1 to 3 ms (read `AVAudioSession.outputLatency` and `ioBufferDuration` on the device)
  - total: about 5 to 12 ms
- Measure it: record the pad's acoustic hit and the output with a second mic, or loop a MIDI note-out back in.

### Gaps
- No measured CoreMIDI delivery latency on iOS 18 or iPhone hardware was found.
- No measured output latency for a specific USB interface on iPhone was found.

## Memory

### Takeaway
A 9-pad kit with 4 velocity layers and 2 round robins is about 20 to 80 MB as Float32; preloading is fine on an iPhone with 8 GB or more of RAM. Streaming from disk is not needed.

### Cited Findings
- `com.apple.developer.kernel.increased-memory-limit` is a Boolean entitlement for a higher memory limit on supported devices; check headroom with `os_proc_available_memory()` ([Apple: entitlement](https://developer.apple.com/tutorials/data/documentation/bundleresources/entitlements/com.apple.developer.kernel.increased-memory-limit.md); [Apple: os_proc_available_memory](https://developer.apple.com/documentation/os/os_proc_available_memory.md)).
- `os_proc_available_memory` returns 0 if the process exceeds its limit; available on iOS 13+ ([opensource.apple.com proc.h](https://opensource.apple.com/source/xnu/xnu-6153.61.1/libsyscall/os/proc.h.auto.html)).
- Developers report the entitlement not changing the value on some devices ([Apple Forums 740831](https://developer.apple.com/forums/thread/740831); [Apple Forums 770868](https://developer.apple.com/forums/thread/770868)).

### Inferences
- Stereo Float32 at 48 kHz = 384 KB per second. Int16 = 192 KB per second.
- Example: 9 pads x 4 layers x 2 round robins = 72 samples. Average 1.5 s (kicks and snares about 1 s, cymbals 3 to 5 s) gives about 108 s of audio: about 41 MB Float32, about 21 MB Int16. With 8 layers and 4 round robins: about 165 MB Float32.
- Float32 avoids conversion on the audio thread; Int16 halves memory with one multiply per sample. For this kit size Float32 is the simpler choice.
- Touch every page after load (or use `mlock`-like prefaulting by reading the buffer once) so the first hit does not page-fault on the audio thread.

### Gaps
- No official per-device memory limit for iPhone 18 Pro was found; Apple does not publish it.

## How other apps handle external MIDI drum pads

### Takeaway
GarageBand iOS has no note remapping for drums; users fix mappings in the pad or with a MIDI filter app. Drum apps with MIDI learn exist. The app should ship a General MIDI default map plus per-pad MIDI learn.

### Cited Findings
- GarageBand iOS cannot remap drum notes; a user could not reach a crash cymbal on a kit ([Apple Community](https://discussions.apple.com/thread/251170018)).
- Users remap with MidiBridge (for example snare 31 -> 38) or StreamByter between the kit and GarageBand ([Loopy Pro forum](https://forum.loopypro.com/discussion/50834/changing-midi-notes-playing-roland-v-drums-in-garageband-ios)).
- Logic Pro for iPad documents drum pad and MIDI mapping in its own guide ([Apple: Logic Pro for iPad](https://support.apple.com/guide/logicpro-ipad/lpip321ebfe1/ipados)).
- Drums XD offers MIDI learn; a MIDI monitor app helps find each pad's note number ([Loopy Pro forum](https://forum.loopypro.com/discussion/3306/midi-drum-assignment)).

### Inferences
- Default map: General MIDI drum notes (36 kick, 38 snare, 42 closed hi-hat, 46 open hi-hat, 49 crash, 51 ride, toms 41/45/48). MIDI learn: tap a pad slot in the app, hit the physical pad, store the note. Accept any channel or a chosen channel.
- Treat note-on with velocity 0 as note-off; drums ignore note-off except for choke.

### Gaps
- No primary source found for Drum Pads 24, Groove Rider or BeatMaker MIDI mapping details.

## Recommendation summary

### Takeaway
Use Option B: a custom fixed-voice sampler in the DSP package, fed by a CoreMIDI input port through a lock-free ring buffer, mixed before the looper and recorder. Start with one sample per pad and GM note map, then add velocity layers, choke groups, round robin and MIDI learn.

### Cited Findings
- See the sections above for sources.

### Inferences
- Main pitfalls: allocation or file I/O on the audio thread at kit load (swap with an atomic pointer instead); page faults on first hit (prefault); clicks on voice steal and choke (short fade); velocity 0 note-ons; sample rate mismatch (resample at load to 48 kHz); hot-plug reconnect; BLE latency; `AVAudioSession` buffer size not honored (read back `ioBufferDuration`).
- Start small: (1) CoreMIDI receive and log notes; (2) one WAV per pad, fixed 16 voices, play at frame 0; (3) velocity gain; (4) hi-hat choke; (5) layers and round robin; (6) MIDI learn UI.

### Gaps
- None beyond those listed per section.
