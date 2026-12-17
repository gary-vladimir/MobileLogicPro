# Hybrid, percussion and ambient pad sources for a private worship drum pad app

Scope: one-shot samples for a 9-pad General MIDI drum pad (notes 36, 38, 42, 43, 45, 48, 49, 51, 57) in a private iPhone app (one user, not on the App Store, not sold), plus ambient worship pads in the key of the song. No file was downloaded. Folder listings for VCSL come from the GitHub API (file names and sizes only).

## Hybrid and electronic one-shots (808 kick and sub, clap, snap, rim, electronic toms, boom hits, reverse swells, risers, impacts)

### Takeaway
Only CC0 sources clearly allow bundling the raw files inside an app: Sonic Pi's bundled sample set (CC0, contains 808 kick, boom kick, snaps, impacts, swooshes, electronic snares and toms), Karoryfer free libraries (all CC0), Versilian VSCO 2 CE and VCSL (CC0), and individual CC0 sounds on Freesound. Commercial "royalty-free" free packs (99Sounds, Cymatics, Samples From Mars, Splice) forbid redistribution of the raw samples, so bundling them in an app is not covered.

### Cited Findings
- Sonic Pi bundled samples taken from Freesound are "placed in the public domain via the Creative Commons 0 License"; the `arovane_` and Black Dog samples were donated under CC0 ([Sonic Pi samples README](https://github.com/sonic-pi-net/sonic-pi/blob/main/etc/samples/README.md)).
- Sonic Pi sample names relevant to hybrid worship: `bd_808`, `bd_boom`, `bd_haus`, `bd_fat`, `bd_zum`, `bd_tek` (kicks); `perc_snap`, `perc_snap2` (finger snaps); `perc_impact_1`, `perc_impact_2` (impacts); `perc_swoosh`, `perc_swash`, `ambi_swoosh`, `ambi_dark_woosh` (swells and whooshes); `elec_snare`, `elec_hi_snare`, `elec_fuzz_tom`, `elec_hollow_kick`, `elec_soft_kick`; `drum_heavy_kick`, `drum_tom_*_soft/hard`, `drum_cymbal_*`, `drum_splash_*`, `drum_cowbell`, `drum_roll`; `ambi_drone`, `ambi_choir`, `ambi_glass_hum` ([Sonic Pi samples README](https://github.com/sonic-pi-net/sonic-pi/blob/main/etc/samples/README.md)).
- Karoryfer: "All our free sample libraries are under a Creative Commons Zero license." Older downloads may include a less permissive license, "but we changed that and now they are all CC0." Exception: Marie Ork (voice bank) ([Karoryfer free samples](https://shop.karoryfer.com/pages/free-samples)).
- Karoryfer free libraries useful here: Big Rusty Drums, Unruly Drums, Swirly Drums, Frankensnare, The Hat With The Phat, Gogodze Phu Vol I (bobobo drums, cajon) and Vol II (drum kit), Caveman Cosmonaut (sampled 1980s Polish analog keys), String Cyborgs and Cowsynth (subtractive synths), Zamenhof Stickmusterstuch Error (glitches). Sizes are not stated on the page; downloads are zip archives hosted by the GitHub "sfzinstruments" organization ([Karoryfer free samples](https://shop.karoryfer.com/pages/free-samples)).
- VSCO 2 CE: "The library is under a Creative Commons 0 (i.e. public domain) license"; WAV set "Licensed under CC0 ... you can do whatever you want with these samples"; about 3 GB; WAV 44.1 kHz 16 or 24 bit at https://github.com/sgossner/VSCO-2-CE, SFZ at https://github.com/sgossner/VSCO-2-CE/releases ([Versilian VSCO 2 CE](https://versilian-studios.com/vsco-community/)). VSCO 2 CE is orchestral: no 808, clap or electronic content was found on the page.
- Freesound license summary: CC0 "you can do pretty much what you want with the sound"; CC-BY requires crediting the original creators; CC-BY-NC "you can't earn any money with the piece of work you create"; Sampling+ is being removed because "it's a difficult license to interpret" ([Freesound FAQ](https://freesound.org/help/faq/)).
- A Freesound pack by user Sadiquecat states that all sounds are CC0, but it is an acoustic kit with only a few 808-style items (search snippet of [Freesound sound 565860](https://freesound.org/people/Sadiquecat/sounds/565860), not verified per sound).
- 99Sounds: "You do not have the right to sell or redistribute (even for free) the audio files downloaded from 99Sounds ... on their own or as a separate attachment from any of your work." The sounds "may not be used to create 'noise apps,' 'white noise apps,' 'sleep sound apps,' and similar software." Credit is not obligatory ([99Sounds license](https://99sounds.org/license/)).
- Cymatics: secondary sources quote "100% royalty free" with "redistribution and repackaging are strictly prohibited"; a quoted pack license (DESTINY BETA) is "for a single user only and non-transferable" and "prohibits direct redistribution". The primary Cymatics license text was not found ([Freesound forum thread](https://freesound.org/forum/legal-help-and-attribution-questions/45171); [Position Is Everything review](https://www.positioniseverything.net/tools/cymatics/)). Uncertain.
- Samples From Mars FAQ: "You may not re-distribute these products or sounds in any way, free or paid, individually or as a group." The license covers music only; use in a website, application or software needs a separate license. The FAQ does not state separate terms for free packs ([Samples From Mars FAQ](https://samplesfrommars.com/pages/faq)). Free packs include Free 808 From Mars and Free SP From Mars ([Bedroom Producers Blog](https://bedroomproducersblog.com/2019/08/09/808-from-mars-free/); [KVR](https://www.kvraudio.com/news/samples-from-mars-releases-free-sp-1200-drum-samples-and-found-sounds-from-mars-drum-sample-collections-32980)).
- Splice Terms: licensees may not "sublicense the Sounds in isolation as sound effects, loops, or as source material for any other form of sample" (section 2.3.1.4(a)), may not "redistribute Sounds in new sample packs" (2.3.1.4(d)), and may not "distribute, or transfer the Sounds to a third party" except inside a New Recording or Creative Work (2.3.1.4(c)). Creative Works include "video games, film or television projects" ([Splice Terms](https://splice.com/terms)).

### Inferences
- Bundling raw one-shots in an app that plays them on demand is distribution of the samples "as is", not a "New Recording". 99Sounds, Samples From Mars and Splice texts exclude it; Cymatics probably also excludes it. A private, non-distributed app may be lower risk in practice, but the license text does not make an exception for it.
- Best legal starting set for the 9 pads: kick and 808 sub from Sonic Pi `bd_808`/`bd_boom`/`drum_heavy_kick`; snaps from `perc_snap`/`perc_snap2`; impacts from `perc_impact_*`; swells from `perc_swoosh`/`ambi_swoosh`; claps from VCSL `Claps` (see Percussion); toms and boom floor tom from Karoryfer Big Rusty Drums or VCSL `Tom 1`/`Tom 2`/`Bass Drum 1`.
- A reverse cymbal swell can be made in code by reversing a CC0 cymbal (VCSL `Suspended Cymbal 1`, Sonic Pi `drum_splash_hard`), which avoids any extra source. A layered clap can be made by playing 2 or 3 VCSL clap round robins with 5 to 15 ms offsets.
- An 808 sub can be synthesized (sine with pitch drop and long decay) in the key of the song, because the app knows the key. This is not from a source; it is a design suggestion.

### Gaps
- Bedroom Producers Blog's own free packs and MusicRadar SampleRadar packs: license text not checked. Treat as "no redistribution" until verified.
- Hydrogen drumkit licenses (they vary per kit, some GPL or CC) were not checked.
- File sizes and sample rates of individual Sonic Pi samples were not recorded.
- No CC0 Freesound pack dedicated to 808, claps and snaps was confirmed; individual sounds must be checked one by one with the Freesound CC0 license filter.

## Percussion (tambourine, shaker, cajon, congas, bongos, timbales, guiro, cowbell, hand claps)

### Takeaway
Versilian Community Sample Library (VCSL, CC0) covers almost the full list with velocity layers and round robins: cajon, claps, tambourine, shakers, conga and quinto, bongos (open and muted), cowbells, guiro. Virtuosity Drums (CC0) adds timbale, conga, bongo, shaker, guiro, cowbell, cabasa. Iowa MIS and Philharmonia are weaker fits: Iowa lacks most Latin hand drums, and Philharmonia forbids distributing samples "as is".

### Cited Findings
- VCSL: "This collection is under a Creative Commons 0 license"; it uses extra round robins or velocity layers "where warranted (e.g. percussion)" ([VCSL on GitHub](https://github.com/sgossner/VCSL)).
- VCSL `Idiophones/Struck Idiophones` contains Agogo Bells, Cabasa, Cajon, Claps, Clash Cymbals, Claves, Cowbells, Guiro, Hi-Hat Cymbal, Mark Trees, Shaker Large, Shaker Small, Sleigh Bells, Suspended Cymbal 1 and 2, Tambourine 1 and 2, Triangles, Vibraslap, Woodblock and others; `Membranophones/Struck Membranophones` contains Bass Drum 1 and 2, Bongos, Conga, Darbuka, Frame Drum, Snare Drum Modern 1 to 3, Tom 1 and 2, Timpani ([GitHub API listing of VCSL](https://api.github.com/repos/sgossner/VCSL/contents/Idiophones/Struck%20Idiophones)).
- VCSL file details from the same API listing: Cajon 18 files, about 4.1 MB (3 hit types, dynamics pp to fff, 2 round robins); Claps 10 files, about 1.2 MB (6 group clap round robins plus 4 solo clap velocity layers); Tambourine 1 7 files, about 6.4 MB (hits, rolls, shakes); Shaker Small 16 files, about 1.8 MB (up and down strokes, rolls, 2 round robins); Conga 34 files, about 4.8 MB (conga and quinto, open and muted hits, up to 3 velocities, 2 round robins); Bongos 28 files, about 6.6 MB (open and muted, 3 velocities, 2 round robins); Cowbells 13 files, about 2.7 MB; Guiro 6 files, about 1.5 MB ([VCSL repository](https://github.com/sgossner/VCSL)).
- Virtuosity Drums is "open source (Creative Commons 0)"; auxiliary percussion: cowbell, vibraslap, bongo, conga, tumba, timbale, agogo bell, cabasa, shaker, whistle, guiro, claves, woodblock, cuica, triangle, sleigh bell, bell tree; snare includes cross-stick and rimshot; kick, snare and toms have up to 36 dynamic layers; cymbals have 4 round robins; 1.1 GB, SFZ, download https://versilian-studios.com/Distro/Virtuosity_Drums_v0.925.zip ([Versilian Virtuosity Drums](https://versilian-studios.com/virtuosity-drums)). It is also listed as a CC0 free library by Karoryfer ([Karoryfer free samples](https://shop.karoryfer.com/pages/free-samples)). Its auxiliary percussion comes from VSCO 2 Pro, not VSCO 2 CE (search snippet, [KVR](https://www.kvraudio.com/news/kvrdc21-versilian-studios-virtuosity-drums---free-jazz-drum-kit-library-for-windows-and-macos-sforzando-and-aria-player-52208)).
- Karoryfer Gogodze Phu Vol I contains bobobo drums and cajon; Swirly Drums is brushed drums and percussion; both CC0 ([Karoryfer free samples](https://shop.karoryfer.com/pages/free-samples)).
- University of Iowa MIS: recordings "may be downloaded and used for any projects, without restrictions" (search snippet of [Iowa MIS](https://theremin.music.uiowa.edu/MIS.html)). Hand percussion section has woodblocks, granite blocks, claves, guiro, castanets, triangles at pp, mf, ff; AIFF 24-bit 44.1 kHz stereo; no formal terms of use on the page; tambourines are a separate section; no conga, bongo, cajon, shaker, cowbell or claps ([Iowa MIS hand percussion](https://theremin.music.uiowa.edu/MIShandpercussion.html)). A 2011 discussion left commercial use unresolved ([MetaFilter](https://metafilter.com/102076/Free-HighQuality-Musical-Instrument-Samples)).
- Philharmonia: "You are free to use these samples as you wish, including releasing them as part of a commercial work. The only restriction is that they must not be sold or made available 'as is' (i.e. as samples or as a sampler instrument)." ([Philharmonia sound samples](https://philharmonia.co.uk/audio-sound-samples/)). A GitHub mirror labels them CC BY-SA 3.0, which conflicts with the official text ([skratchdot/philharmonia-samples](https://github.com/skratchdot/philharmonia-samples/)).
- Freesound has multi-velocity conga uploads (for example Seidhepriest, sampled "in 4 velocity zones"), but no license was confirmed in the search ([Freesound sound 234376](https://freesound.org/people/Seidhepriest/sounds/234376/)).

### Inferences
- VCSL alone fills the percussion list for a 9-pad app with about 30 MB of WAV, all CC0, so it is the simplest first source. Cajon "bass" and "slap" likely map to VCSL `hit1`/`hit2`/`hit3`, but the file names do not say which is which; listen before mapping.
- Timbales are missing from VCSL; Virtuosity Drums has them, but the files are inside a 1.1 GB SFZ zip.
- Philharmonia samples bundled in an app are "made available as is", so they are excluded.

### Gaps
- Conga "slap" articulation: VCSL file names show "HitN" (normal) and "HitFM" (probably muted), no explicit slap. Not verified by listening.
- Timbale articulations and file sizes inside Virtuosity Drums were not checked.
- VSCO 2 CE percussion contents were not listed on the Versilian page.

## Ambient worship pads

### Takeaway
Worship pads are long (about 8 minutes), sustained drone recordings, one per key, played under songs, between songs and under speaking. Players fade them in near the end of a song in the key of the next song, and crossfade on key change. No free 12-key pad set with a license that allows bundling was found, so synthesizing the pad in the app is the safest path; the app already knows the key.

### Cited Findings
- MultiTracks lists three uses: "As ambient pad drones to fill out a worship song," "As a transition tool to bridge gaps between songs," and "A soundscaping tool for live performance." Its set has 7 sounds per key, works "at any bpm and time signature", and "equally well in songs that are in Major or Minor keys"; files are about 8 minutes, WAV and MP3 ([MultiTracks help center](https://helpcenter.multitracks.com/en/articles/4465760-getting-started-with-worship-pads-by-mari-jacintho)).
- Loop Community: pads act "as the glue between the songs"; "as the first song is ending, I start slowly fading in a Pad in the new key that my next song is in"; "The slower the fade, the less obvious it will be"; pads "fill the empty gap and quiet space between songs"; Prime with Crossfade on crossfades to the next pad when "Next" is pressed ([Loop Community blog](https://loopcommunity.com/blog/?p=7284)).
- Apps that do this: Worship Pads Pro (looped pads in every key, fade in and fade out, 1.99 USD) ([App Store](https://apps.apple.com/us/app/id1586199401)); Setlist Genius automatically crossfades pads and keeps the pad playing when the next song is in the same key ([App Store](https://apps.apple.com/us/app/setlist-genius/id1599615188)); Playback Pad Player transitions between song keys and crossfades between keys ([MultiTracks Pad Player](https://www.multitracks.com/products/playback/padplayer)); Worship Backing Band player has a crossfade button for a pad in the key of the next song ([Worship Backing Band blog](https://www.worshipbackingband.com/blog/?p=862)).
- Churchfront offers free pads made by producer Boomer Bate for the Churchfront community, delivered by email as a Dropbox link after a form ([Churchfront pads tutorials](https://churchfrontpads.squarespace.com/blog/2018/3/26/how-to-play-ambient-worship-pads-on-an-iphone-or-ipad)). No license text was found; the Churchfront about page returned 404.
- Worship Tutorials sells pad sets with all 12 major keys for 9.99 USD as a zip of about 500 MB with 12 MP3 files ([Worship Tutorials pads](https://worshiptutorials.com/pads/)). License for bundling not found.
- Recipe elements from sound design sources: detuned stacked saw oscillators (Super-Saw style) are the classic pad base ([Sound On Sound, perfect pads](https://www.soundonsound.com/techniques/perfect-pads)); unison around 4 voices with detune about 15, tuned by ear ([MusicRadar](https://musicradar.com/how-to/atmospheric-pad-polysynth)); saw waves give "a nice grittiness" that works with added reverb ([SourceAudio](https://www.sourceaudio.com/?p=4857)); shimmer is "octave-up pitch shifting and a suitably long and washy reverb", and lowering the top-cut filter smooths it ([Sound On Sound, shimmer](https://www.soundonsound.com/techniques/creating-shimmer-reverb-effects)); ambient pads need constant slow movement and long reverb tails ([zZounds blog](https://blog.zzounds.com/?p=35999)).

### Inferences
- The typical pad sound is a soft, bright-but-filtered chord drone (root, fifth, octave, often without the third so it fits major and minor) with a very long reverb and an octave-up shimmer. MultiTracks' claim that one pad works for major and minor supports the "no third" design.
- Simple synthesis recipe for the app (AVAudioEngine): for the song key, play root (around C3 to B3), fifth and octave, plus root two octaves up at low level. Each note: 3 to 5 saw oscillators detuned by plus or minus 5 to 15 cents, plus one sine an octave down. Low-pass filter around 1.5 to 3 kHz with a slow LFO (0.05 to 0.2 Hz) on cutoff. Attack 2 to 4 s, release 4 to 8 s. Then AVAudioUnitReverb (large hall or cathedral, high wet mix), and for shimmer a second send through AVAudioUnitTimePitch at +1200 cents into the reverb at low level. On key change, start the new key pad and crossfade over 4 to 8 s; if the key is the same, keep playing.
- Rendering the 12 keys once at app start (or at build time) into buffers avoids live DSP cost, and the result is the app's own work, so no license is involved.

### Gaps
- Karl Verkade pads: no page or license was found.
- Loop Community free pads and Churchfront free pads: license text not found. Without written permission, bundling them is not covered.
- No Reddit discussion was retrieved; the live usage notes come from vendor blogs.

## Other cheap sounds sample pad players trigger

### Takeaway
Swells (reverse cymbal), whooshes, impacts, a boom hit and a count-in click are the common extras. All can come from CC0 Sonic Pi or VCSL files, or be generated in code.

### Cited Findings
- CC0 Sonic Pi samples include `perc_swoosh`, `ambi_swoosh`, `ambi_dark_woosh`, `perc_impact_1`, `perc_impact_2`, `bd_boom`, `elec_tick`, `elec_blip`, `perc_snap` ([Sonic Pi samples README](https://github.com/sonic-pi-net/sonic-pi/blob/main/etc/samples/README.md)).
- Setlist Genius pairs pads with a click track that changes per song ([App Store](https://apps.apple.com/us/app/setlist-genius/id1599615188)).

### Inferences
- A count-in (4 clicks at the song tempo, accented first beat) is a few lines of code with a synthesized click or `elec_tick`, since the app already knows the tempo.
- A reverse snare or reverse cymbal timed to end on the downbeat can be generated by reversing a CC0 sample and starting it one bar (or one beat) before the next downbeat, using the known tempo.
- A riser (filtered noise sweep with rising pitch over 2 to 8 bars) can be synthesized in code; no sample is needed.

### Gaps
- No primary source listing the sounds worship sample-pad players use most was found; the list above is inference from the CC0 contents and app features.
