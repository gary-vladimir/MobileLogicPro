# Process free studio drums into worship kits

Build three kits from free, bundle-safe studio samples, and get the modern worship sound from offline processing in Docker, not from a "worship" sample pack. The core source is **Naked Drums** by Wilkinson Audio (CC-BY-4.0, a license that only asks for a credit line): a Yamaha Recording Custom kit with a 22" kick, five toms, two crashes, a ride and hi-hats, recorded with **up to 5 velocity layers and 10 round robins** (a velocity layer is a recording at one playing strength; round robins are several recordings of the same strength, so repeated hits do not sound identical) ([SFZ Instruments](https://sfzinstruments.github.io/drums/naked_drums/)). **VCSL** (CC0, no conditions) adds claps, tambourine, shaker, congas, bongos, cowbell and güiro in about 25 MB ([GitHub VCSL](https://github.com/sgossner/VCSL)), and the app synthesizes the rest itself: 808 kick, sub drop and an ambient pad. Every paid worship pack checked either forbids passing on the raw samples or says nothing about loading them into your own app, so none is safe to bundle. A sox script (sox is a command line audio tool) in the devcontainer makes each raw hit sound like modern worship: lower tuning, EQ, compression and a long reverb rendered into the snare and tom files, because the app's shared reverb is a room reverb that the voice and guitar also use. The three kits are **Domingo** (acoustic worship: Tomlin, Redman, Maher, Newsboys, Hillsong United, La IBI, Gracia Soberana and every ballad), **Híbrido** (Elevation Rhythm, uptempo Evan Craft and TWICE) and **Alabanza** (Danilo Montero, Jesús Adrián Romero, Generación 12, En Espíritu y en Verdad). The first step replaces the 9 synthesized placeholders with 9 processed Naked Drums files on the same notes: about 5 MB in memory and no change to the note map. After that, four optional additions give the largest gain: the kit saved with each song, drums recorded into the looper, an 808 tuned to the song Key, and an ambient pad that follows the Key.

## Three kits cover fourteen artists because half the songs are ballads

The fourteen artists use three drum styles. Style A is an acoustic pop-rock kit with big reverb. Style B is hybrid pop with 808, claps and snaps. Style C is Latin "alabanza" with congas, bongos, timbales, güiro and cowbell. These style assignments come from listening to the recordings; no source describes the drum sound of a specific song by these artists, so treat them as informed judgement. Tempos from MultiTracks master recordings support the split. The slow songs cluster at **64 to 92 BPM**: Chris Tomlin "Holy Forever" 72 BPM ([MultiTracks](https://www.multitracks.com/mtcomplete/Holy-Forever/)), Generación 12 "Ven y Lléname" 68 BPM ([MultiTracks](https://www.multitracks.com/songs/Generacion-12/Esto-Es-Un-Avivamiento/Ven-y-Llename/)), Adoración La IBI "Mi Vida Es Cristo" 70 BPM in 3/4 ([MultiTracks](https://www.multitracks.com/songs/Adoracion-La-IBI/El-Dios-Que-Adoramos/Mi-Vida-Es-Cristo/)) and TWICE "Por Siempre y Siempre" 78 BPM in 6/8 ([MultiTracks](https://www.multitracks.com/songs/TWICE/Identidad-(Acústico)/Por-Siempre-y-Siempre/multitracks/)). The fast songs sit at **123 to 136 BPM**: TWICE "En Ti Yo Confiaré" 123 BPM ([MultiTracks](https://www.multitracks.com/songs/TWICE/Identidad/En-Ti-Yo-Confiaré/)), Evan Craft "Tu Iglesia Cantará" 132 BPM ([MultiTracks](https://www.multitracks.com/songs/Evan-Craft/Que-Cante-La-Iglesia/Tu-Iglesia-Cantara/multitracks/)), Elevation Rhythm "Streetlights" 135 BPM ([MultiTracks](https://www.multitracks.com/songs/ELEVATION-RHYTHM/Streetlights-MultiTracks.com-Session/Streetlights/)) and Danilo Montero "A Ti" 136 BPM ([SongBPM](https://songbpm.com/@danilo-montero/a-ti)). About half of the songs checked are ballads, and every artist has them, so the acoustic kit with soft velocity layers is the default for most of a service.

Hybrid sounds are real practice, not a guess. Hillsong United's drummer blends kick and snare samples with his acoustic kit to get a sound that "lives in a different space" ([Roland Indonesia](https://rolandindonesia.com/interview-with-hillsong-uniteds-simon-kobler-and-peter-james/)). The Austin Stone worship drummer names his most used samples: a dry natural kick, **"a slightly verbed deep snare"**, a reverb-heavy tambourine, an 808 kick and a sub drop ([Austin Stone](https://www.austinstone.org/articles/technology-for-the-modern-worship-drummer)). One worship drummer says **15 to 20 sounds** cover most worship songs ([Worship Drummer course](https://worshipdrummer.teachable.com/p/spdsx)). Three kits of 9 pads give 27 slots, which is enough. The closest commercial product, MultiTracks "The Trilogy", is a plain 9-part kit with two crashes and a ride, processed with compression and reverb ([MultiTracks](https://www.multitracks.com/sounds/MultiTracks.com/The-Trilogy/)). That confirms the worship sound comes from processing a normal kit, not from special instruments.

The pad has no hi-hat pedal, and GM gives it two crashes and three toms. A one-person player gets more from a cross-stick and a tambourine than from a third tom and a second crash. The Domingo kit therefore keeps the GM layout for kick, snare, hat, two toms, crash and ride, and changes notes 48 and 57. The other two kits reuse the same positions for the same musical jobs: low sound on 43, accent on 45, color on 48 and 57.

| Note (pad label) | Domingo (style A, default) | Híbrido (style B) | Alabanza (style C) |
|---|---|---|---|
| 36 kick | Naked Drums 22" kick, big | 808 kick, synthesized in the song Key | Naked Drums kick, short and tight |
| 38 snare | Deep snare with long reverb | VCSL clap layered on the snare | Naked Drums snare, short room |
| 42 closed hi-hat | Tight closed hat | Same hat, shorter and brighter | VCSL cowbell (campana) |
| 43 tom | 16" floor tom, big | Boom: floor tom plus synthesized sub | VCSL conga, low open tone |
| 45 tom | 12" or 13" rack tom | Sonic Pi finger snap | VCSL conga, high open tone |
| 48 tom | Cross-stick (third tom if none exists) | Sub drop, synthesized in the song Key | VCSL bongo (timbale later) |
| 49 crash | Crash 1, long | Crash 1, long | Crash 1 |
| 51 ride | Ride bow | Reverse cymbal, length set by the song Tempo | VCSL güiro |
| 57 crash 2 | VCSL tambourine with long reverb | VCSL tambourine with long reverb | Crash 2 |

Two simplifications keep this small. The closed hat never needs choke logic (cutting the previous hat when a new one plays), because there is no open hat. Timbales are missing from VCSL, so Alabanza starts with a bongo on 48 and adds a timbale from Virtuosity Drums only if it is missed.

## Only CC0 and CC-BY sources survive the bundling test

Bundling raw samples in an app that plays them on each hit is distribution of the samples themselves, not use in a finished song. Most "royalty-free" licenses forbid exactly that. 99Sounds forbids redistribution "even for free" of the files on their own ([99Sounds](https://99sounds.org/license/)). Samples From Mars says use in an application needs a separate license ([Samples From Mars FAQ](https://samplesfrommars.com/pages/faq)). Splice forbids passing the sounds to a third party except inside a new recording or creative work ([Splice](https://splice.com/terms)). The GarageBand license forbids extracting its content or using it outside the Apple software, which restricts use, not only distribution ([Apple](https://www.apple.com/legal/sla/docs/GarageBand.pdf)). The worship-branded packs fail too. MultiTracks "The Trilogy" matches the 9 pads almost exactly, but its license allows one computer and **prohibits resampling** ([MultiTracks](https://www.multitracks.com/sounds/MultiTracks.com/The-Trilogy/)). The Loop Community drum pack (49.99 USD, 294 one-shots) shows no license terms on its page ([Loop Community](https://loopcommunity.com/patches/loop-community-drum-sample-pack-by-loop-community-1163-1163)). Sunday Sounds allows use on all your own devices and forbids sharing, but its terms do not mention your own software ([Sunday Sounds](https://support.sundaysounds.com/article/3337-what-does-a-sunday-sounds-product-license-include)). Buy The Trilogy only if MultiTracks confirms in writing that a private app may hold the files.

Among free kits, Naked Drums wins on sound and coverage. It has the shells, cymbals (Sabian HH, AA, AAX and Zildjian A) and three-plus toms of a modern pop-rock kit, and the deepest round robin count of the candidates ([SFZ Instruments](https://sfzinstruments.github.io/drums/naked_drums/)). DRSKit and MuldjordKit are also CC-BY-4.0 but are described as general kits "from jazz to rock" ([DrumGizmo](https://drumgizmo.org/wiki/doku.php?id=kits:drskit)). MuldjordKit has one practical advantage: a stereo premix of 223 MiB ([FreePats](https://freepats.zenvoid.org/Percussion/acoustic-drum-kit.html)), so it is the fallback if Naked Drums is hard to process. SM Drums samples deeply, but sources disagree on whether it is "Public Domain" ([SFZ Instruments](https://sfzinstruments.github.io/drums/sm_drums/)) or "free use" ([Bedroom Producers Blog](https://bedroomproducersblog.com/2015/03/19/sm-drums-free-samples/)), and it downloads from Google Drive, so skip it. The CC0 kits sound wrong for this music: Big Rusty Drums is a rough vintage kit ([Karoryfer](https://shop.karoryfer.com/pages/free-big-rusty-drums)) and Virtuosity Drums is a jazz club kit ([Versilian](https://versilian-studios.com/virtuosity-drums/)).

For percussion, VCSL is CC0 and stores each instrument in its own folder, so only the needed folders are downloaded: Claps 1.2 MB, Tambourine 1 6.4 MB, Shaker Small 1.8 MB, Conga 4.8 MB, Bongos 6.6 MB, Cowbells 2.7 MB and Guiro 1.5 MB, most with velocity layers and 2 round robins ([GitHub API listing](https://api.github.com/repos/sgossner/VCSL/contents/Idiophones/Struck%20Idiophones)). The Sonic Pi sample set is CC0 and includes the finger snaps `perc_snap` and `perc_snap2` ([Sonic Pi](https://github.com/sonic-pi-net/sonic-pi/blob/main/etc/samples/README.md)). The 808, the sub drop, the boom layer and the reverse cymbal need no source: the app makes them from sines and from a reversed crash. CC-BY-4.0 asks for attribution where credits appear ([DrumGizmo](https://drumgizmo.org/wiki/doku.php?id=kits:drskit)), and CC0 waives all rights ([Creative Commons](https://creativecommons.org/publicdomain/zero/1.0/legalcode)). A private app that is never shared owes nothing in practice, but one credit line in the README ("Naked Drums by Wilkinson Audio, CC BY 4.0") costs nothing and covers a later share with another church.

## Processing in Docker creates the worship sound

The current `Drums` engine sums all voices into one mono signal, and the dry mix is mono; only the shared reverb is stereo. Render every sample as **mono, 48 kHz, 16-bit WAV**. Stereo cymbals would need a stereo drum path, which is not needed now. The shared reverb is a Freeverb room shared with voice and guitar, and each song sets only the drum send. A worship snare needs a long plate-like tail (the dense, bright reverb of a metal plate) that would be wrong on the voice. The answer is to **render each drum's own reverb into its sample file** in the devcontainer, then keep the in-app drum send low (about 0.05 to 0.1) so the drums still sit in the same room as the voice.

One shell script, for example `tools/make_kit.sh`, reads a small map (note, source file, processing settings) and runs sox on each file. The raw library stays outside git; only the processed WAV files go into the app. The settings below are starting values to tune by ear on the real pad, not measured worship standards (no source gives tuning or reverb times for worship samples).

| Piece | Tuning | EQ | Compression | Reverb rendered into the file | Length after trim |
|---|---|---|---|---|---|
| Kick | none | high-pass 30 Hz, +4 dB at 60 Hz, -4 dB at 350 Hz, +2 dB at 4 kHz | 4:1, fast | short room, low level | 0.8 to 1.2 s |
| Snare | -1 to -2 semitones | +3 dB at 180 Hz, -3 dB at 900 Hz, +2 dB at 5 kHz | 4:1 | long plate-like, about 2 s, 20 ms pre-delay | 2.5 s |
| Toms | -1 semitone | -4 dB at 400 Hz, +2 dB at 3 kHz | 3:1 | hall, about 1.5 s | 2.5 s |
| Closed hat | none | high-pass 300 Hz | none | none | 0.5 s |
| Crashes, ride | none | high-pass 300 Hz, cut harsh highs if needed | none | none | 4 to 5 s with a fade |
| Tambourine | none | high-pass 400 Hz | light | long, about 2 s | 2.5 s |

A snare line looks like this. `pad` adds silence so the reverb tail has room, the two `reverse` steps cut the tail below -60 dB, and `gain -n -1` sets the peak to -1 dBFS before the script applies the level of each pad.

```sh
sox snare_raw.flac -b 16 38.wav remix - pitch -150 highpass 60 \
  equalizer 180 1q +3 equalizer 900 1.5q -3 equalizer 5k 1q +2 \
  compand 0.002,0.12 6:-70,-70,-20,-20,0,-15 4 \
  pad 0 2.5 reverb 70 40 100 100 20 -8 \
  reverse silence 1 0.005 -60d reverse rate 48k gain -n -1
```

Naked Drums stores several microphone layers. Read its SFZ files after the download to see whether a close and overhead mix already exists; if not, the script mixes close, overhead and room files with `sox -m` before the chain above. Velocity layers follow the pad's real range of **11 to 104**, not 1 to 127: with 4 layers the bands are 11 to 34, 35 to 57, 58 to 80 and 81 to 104. Inside a band the app keeps a small gain change, because the layer already carries most of the loudness and timbre.

Memory stays small. Float32 mono at 48 kHz is 192 KB per second. One file per pad with the lengths above is about 26 seconds of audio, or **about 5 MB**. A full kit with 4 layers and 3 round robins for drums and 2 by 2 for cymbals is about 200 seconds, or **about 38 MB** in memory and half that in the bundle. Load only the active kit.

Long rendered tails change one engine detail. Today 16 voices are reused in turn with no fade. A ride in eighth notes at 130 BPM is about 4.3 hits per second, so with a 4-second tail it needs about 17 voices, and the oldest voice is cut with a click. Limit each pad to 2 voices and fade the older one over 5 ms on a new hit. That is also how a real cymbal behaves: a new hit does not add a second full cymbal.

## Start with nine files, then add layers and kits

| Step | Work | Done when |
|---|---|---|
| Domingo, one file per pad | Install sox in the devcontainer. Write `tools/make_kit.sh`. Render one mid-strong hit per pad from Naked Drums on the GM notes the pad already sends (kick, snare, hat, 3 toms, 2 crashes, ride). The app loads the WAV files into `Drums` at start; the synthesized sounds stay for tests and as a fallback. Add the 2-voices-per-pad limit and the credit line. | Each pad plays its new sound on the iPhone, DSP tests pass in Docker, ride eighths at 130 BPM play with no click, and the new kit sounds better than the placeholders. |
| Domingo final map | Note 48 becomes cross-stick (if Naked Drums has one), note 57 becomes the VCSL tambourine with rendered reverb. | A ballad and an anthem can be played on the pad without a missing sound. |
| Velocity layers and round robins | 4 layers on the 11 to 104 bands, 3 round robins for drums, 2 by 2 for cymbals. | Soft verse hits sound different, not only quieter, and repeated hits are not identical. |
| Híbrido and Alabanza | Second and third kit from the table, with a kit picker in the drum card. | Each kit plays a full song of its style in a rehearsal. |

## Four optional additions with real value

**Kit saved with each song (optional).** Songs already restore the Key, the Tempo, the effects and the drum reverb. Adding the kit to that list is a few lines, and it removes a screen action between songs, which is the moment a one-person player has no free hand.

**Drums into the looper (optional).** Today the drums go to the output but not into the loop. One person cannot hold sticks and a guitar at the same time. With the drums in the loop, the player records one or two bars of groove on the pad, then plays guitar and sings over it. Add the drum signal to the loop signal and the loop reverb send, but not to the looper's note detection input, so drum hits do not disturb the detection of guitar notes. This is the addition that turns the pad from a separate instrument into part of the one-person setup.

**808 and sub drop tuned to the song Key (optional, part of Híbrido).** The app knows the Key, so it synthesizes the 808 and the sub drop at song load with the root note in the lowest octave (C1 is 32.7 Hz, B1 is 61.7 Hz). The existing placeholder code already builds kicks from a falling sine, so the work is small. An 808 that is not in the key fights the bass of the guitar, and a fixed 808 sample cannot follow 12 keys. The reverse cymbal on 51 uses the same idea with the Tempo: reverse a crash and cut it to one bar of the song tempo, so a hit on beat 1 rises into the next downbeat.

**Ambient pad that follows the Key (optional).** Worship pads are long drones in the song key, used "as ambient pad drones to fill out a worship song" and to bridge songs, and they work in major and minor keys ([MultiTracks](https://helpcenter.multitracks.com/en/articles/4465760-getting-started-with-worship-pads-by-mari-jacintho)). Players fade in the pad of the next song's key as the current song ends ([Loop Community](https://loopcommunity.com/blog/?p=7284)). No free 12-key pad set with a license that allows bundling was found, so synthesize it: root, fifth and octave with no third (so it fits major and minor), 3 to 5 detuned saw waves per note, which is the classic pad base ([Sound On Sound](https://www.soundonsound.com/techniques/perfect-pads)), a low-pass filter near 2 kHz with a slow movement, 2 to 4 s attack, and a high send to the shared reverb. For shimmer, add an octave-up copy into a long reverb ([Sound On Sound](https://www.soundonsound.com/techniques/creating-shimmer-reverb-effects)); the DSP package already has a pitch shifter and a reverb. On a song change, crossfade over 4 to 8 s if the Key changes and keep playing if it does not. Start and stop it from the screen or from a pedal hold action, because the pad's knobs and buttons send no MIDI. It is worth it because a one-person player has no keyboardist, and silence during prayer, reading and transitions is the most noticeable gap in a small service. It costs no license and no download.

## Conclusion

The search for a ready "worship drum pack" was the wrong question: the bundle-safe libraries are all plain studio kits, and the worship sound is a processing recipe that the project can own, version in git and rerun. That moves the quality risk from licensing to ear tuning, which the user controls. The real open risks are small and testable: Naked Drums' folder layout and microphone mix are unknown until download, a cross-stick in Naked Drums is not confirmed, the artist style assignments rest on listening rather than published sources, and the pad's narrow 11 to 104 velocity range may make the softest layer hard to reach. The step with the largest effect on the one-person setup is not a better snare. It is putting the drums into the looper.

## Downloads to approve

Download first (step 1):

| Name | URL | License | Size |
|---|---|---|---|
| Naked Drums (Wilkinson Audio) | https://github.com/sfzinstruments/WilkinsonAudio.NakedDrums/ (the exact archive or release file was not checked) | CC-BY-4.0, credit line needed | 1.3 GB, FLAC, 44.1 kHz |
| sox and libsox-fmt-all, into the devcontainer | Ubuntu package archive, `apt-get install sox libsox-fmt-all` | GPL and LGPL (tool only, not bundled) | not measured, a few MB |

Download later, per step:

| Name | URL | License | Size |
|---|---|---|---|
| VCSL folders Tambourine 1, Claps, Shaker Small, Conga, Bongos, Cowbells, Guiro | https://github.com/sgossner/VCSL | CC0 | about 25 MB in total |
| Sonic Pi `perc_snap`, `perc_snap2` | https://github.com/sonic-pi-net/sonic-pi/tree/main/etc/samples | CC0 | not recorded, two short files |
| Virtuosity Drums v0.925 (only if timbales are missed) | https://versilian-studios.com/Distro/Virtuosity_Drums_v0.925.zip | CC0 | about 1.1 GB |
| MuldjordKit SFZ+WAV (only if Naked Drums fails) | https://github.com/freepats/muldjordkit/releases/download/2020-10-18/MuldjordKit-SFZ+WAV-20201018.7z | CC-BY-4.0 | 223 MiB |
