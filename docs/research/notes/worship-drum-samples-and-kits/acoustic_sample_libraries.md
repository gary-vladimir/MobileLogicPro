# Acoustic drum sample libraries for a private worship drum pad app

Scope: free and paid acoustic kits that may be copied into the bundle of a private iPhone app (one user, not distributed) that plays 9 one-shot pads (kick, snare, closed hi-hat, 3 toms, crash, ride, second crash) with velocity layers and round robins. No file was downloaded. Facts come from pages fetched for this research.

## Which free libraries sound best and what each license allows

### Takeaway
No free library found is a "modern polished worship" kit out of the box; the best raw material is SM Drums (public domain or free-use, very deep sampling), Naked Drums (CC-BY-4.0, Yamaha Recording Custom, 10 round robins) and DRSKit or MuldjordKit (CC-BY-4.0), with compression, EQ and reverb applied in the app or before bundling. Every license found allows copying the WAV files into a private app; CC-BY needs a credit line and CC-BY-SA needs a credit line plus the same license on modified samples.

### Cited Findings

Candidate ranking (ranking is an inference; facts per row are cited below the table):

| Rank | Library | License | Vel. layers / RR | Mics | Format, rate | Size | Character |
|---|---|---|---|---|---|---|---|
| 1 | SM Drums v1.2 | Public Domain (SFZ catalog); "free use" (other sources) | up to 127 (or 32) vel, up to 8 RR | multi-mic and stereo | WAV, rate not stated | 2.2+ GB | "immaculately sampled collector drum kit" |
| 2 | Naked Drums (Wilkinson Audio) | CC-BY-4.0 | up to 5 vel, 10 RR | several mic layers | FLAC, 44.1 kHz | 1.3 GB | Yamaha Recording Custom, modern rock |
| 3 | DRSKit v2.1 (DrumGizmo) | CC-BY-4.0 | not stated | 13 mics incl. 2 OH, 2 ambience | FLAC in SFZ port, 44.1 kHz | 754.2 MB (SFZ port) | "jazz to rock" |
| 4 | MuldjordKit (FreePats stereo build) | CC-BY-4.0 | velocity layers, "randomized sounds" | stereo downmix of 16 ch | WAV/FLAC/SFZ/H2/SF2 | 223 MiB (SFZ+WAV) | general acoustic kit |
| 5 | Virtuosity Drums v0.925 | CC0 | up to 36 dynamics, no RR (cymbals: fewer layers, 4 RR) | 6 positions (OH, mid ribbon, room, snare, kick, lo-fi) | SFZ | ~1.1 GB | contemporary jazz club kit |
| 6 | Big Rusty Drums v1.100 (Karoryfer) | CC0-1.0 | not stated | not stated | ZIP, 4,400+ samples | 2.3 GB | rough, vintage, 1980s Polish kit |
| 7 | Salamander Drumkit | CC-BY-SA-3.0 | few vel layers, many samples per vel (closed hat: 2 vel x 20) | not stated | WAV + SFZ | ~370 MB | homemade birch stave kit |
| 8 | CrocellKit 1.1 / Aasimonster 2.1 (DrumGizmo) | CC-BY-4.0 | not stated | 15 ch / 16 ch | DrumGizmo | 5.5 GB / ~2.3 GB | metal kits |

SM Drums:
- License listed as "Public Domain", v1.2, 2.2+ GB, WAV download at https://drive.google.com/file/d/1DHs_jQyNGfls6j3mvyO9F8DpK8vkySLa/view?usp=sharing, described as "an immaculately sampled collector drum kit": [SFZ Instruments, SM Drums](https://sfzinstruments.github.io/drums/sm_drums/)
- Other sources call it royalty free "free use" for commercial and private productions, not public domain, so the exact license name is uncertain: [Bedroom Producers Blog](https://bedroomproducersblog.com/2015/03/19/sm-drums-free-samples/); [Audiotechnology](https://audiotechnology.com/news/a-free-sampled-drum-kit-that-will-blow-your-mind)
- Velocity layers reported as up to 127 and up to 8 round robins in multi-mic and stereo; a later article says up to 32 velocity layers (conflict): [rekkerd.org](https://rekkerd.org/?p=58487); [Bedroom Producers Blog, 2016](https://bedroomproducersblog.com/2016/03/17/sm-drums-kontakt-sforzando/)
- A stereo Reaper RS5K version and a TX16WX version with no velocity layers but many round robins exist: [Bedroom Producers Blog, 2016](https://bedroomproducersblog.com/2016/03/17/sm-drums-kontakt-sforzando/)

Naked Drums:
- CC-BY-4.0, 1.3 GB, FLAC, 44.1 kHz, up to 5 velocity layers, 10 round robins, several mic layers; Yamaha Recording Custom shells, Remo heads, 22" kick, toms 10/12/13/14/16", Ayotte 14x5 snare and Pearl 13x6.5 snare, Sabian HH/AA/AAX and Zildjian A cymbals (2 crashes, ride bow and bell, hi-hats); repository https://github.com/sfzinstruments/WilkinsonAudio.NakedDrums/: [SFZ Instruments, Naked Drums](https://sfzinstruments.github.io/drums/naked_drums/)

DrumGizmo kits:
- DRSKit: CC BY 4.0, attribution required when samples are used; 13 mics (close on snare, toms, kick, ride, hi-hat; 2 overheads; 2 ambience); kick, 1 rack tom, 2 floor toms, snare, Paiste 602 hi-hat, 2 crashes, ride; "usable for everything from jazz to rock"; download https://drumgizmo.org/kits/DRSKit/DRSKit2_1.zip: [DrumGizmo DRSKit](https://drumgizmo.org/wiki/doku.php?id=kits:drskit)
- DRSKit SFZ port: 754.2 MB, FLAC, 44.1 kHz: [SFZ Instruments, DRS Kit](https://sfzinstruments.github.io/drums/drs_kit/)
- CrocellKit 1.1: CC BY 4.0, 5.5 GB, 15 channels (ambience L/R, OH L/R/C, hi-hat, ride, snare top/bottom, 4 toms, kick in/out), 3 crashes, ride, china, splash; metal/rock kit; download https://drumgizmo.org/kits/CrocellKit/CrocellKit1_1.zip; a downmixed stereo version exists: [DrumGizmo CrocellKit](https://drumgizmo.org/wiki/doku.php?id=kits:crocellkit)
- Aasimonster 2.1: CC BY 4.0, ~2.3 GB, 16 channels from 14 mics, "large deathmetal drumkit"; download https://drumgizmo.org/kits/Aasimonster/aasimonster2_1.zip: [DrumGizmo Aasimonster](https://drumgizmo.org/wiki/doku.php?id=kits:the_aasimonster)
- MuldjordKit: CC-BY-4.0, SFZ port 347.3 MB: [SFZ Instruments catalog](https://sfzinstruments.github.io/drums/)
- MuldjordKit FreePats build: CC BY 4.0, stereo (downmix of the 16-channel original), velocity layers in all formats, recorded by Lars Muldjord in 2010; 2 kicks, 4 toms, snare, hi-hat, 2 crashes, 2 rides, china; SFZ+WAV 223 MiB at https://github.com/freepats/muldjordkit/releases/download/2020-10-18/MuldjordKit-SFZ+WAV-20201018.7z, SFZ+FLAC 157 MiB, Hydrogen 131 MiB: [FreePats acoustic drum kit](https://freepats.zenvoid.org/Percussion/acoustic-drum-kit.html)

Karoryfer:
- Big Rusty Drums, Swirly Drums, Unruly Drums and Frankensnare are listed as CC0-1.0 (2.3 GB, 1.6 GB, 2 GB, 900 MB); Swirly is punk/indie plus unusual percussion with brushes; every Unruly drum is a snare: [SFZ Instruments catalog](https://sfzinstruments.github.io/drums/)
- Big Rusty Drums GitHub repository license: "CC0 1.0 Universal": [GitHub, karoryfer.big-rusty-drums](https://github.com/sfzinstruments/karoryfer.big-rusty-drums)
- Big Rusty Drums v1.100: 4,400+ samples, 2.3 GB; 24x18 kick, 14x8 snare (center, edge, rimshot, sidestick and more), toms 22/18/15/14", 14" Sabian HHX Evolution hi-hat with tip hits at six openness degrees, 22" Sabian ride, 17" Sabian AAX V-Crash, 18" HHX China; described as "nice and rough"; the product page gives no license, mic, velocity or round robin data: [Karoryfer, Big Rusty Drums](https://shop.karoryfer.com/pages/free-big-rusty-drums)
- The four drum libraries became free and open source in April 2023: [KVR news](https://www.kvraudio.com/news-print.php?id=57708)

Virtuosity Drums (Versilian Studios):
- CC0; SFZ; ~1.1 GB; 1,000 samples in 4,900 files; mics: Blue Hummingbird overheads, Samar stereo ribbon mid, sE RN17 room pair, Shure 545SD snare, Blue Hummingbird kick, 1950s Shure lo-fi; kick, snare, toms up to 36 dynamic layers with no round robins; cymbals fewer layers with 4 round robins; hi-hat closed, half-open, 3/4, open, pedal, splash; contemporary jazz club kit; download https://versilian-studios.com/Distro/Virtuosity_Drums_v0.925.zip: [Versilian Studios](https://versilian-studios.com/virtuosity-drums/)

Salamander Drumkit:
- CC-BY-SA-3.0, ~370 MB, WAV with SFZ; torrent at https://archive.org/download/SalamanderDrumkit/SalamanderDrumkit_archive.torrent: [SFZ Instruments, Salamander](https://sfzinstruments.github.io/drums/salamander/); [archive.org](https://archive.org/details/SalamanderDrumkit)
- README: share-alike applies only if you modify the samples or build new libraries from them; "doesn't have many velocity layers, but instead many samples per velocity"; closed hat 2 velocity layers x 20 samples; 18x18 kick, 12x7 rack tom, 14x14 floor tom, 2 snares, Paiste crashes and ride; homemade birch stave kit: [GitHub, endolith/Salamander-Drumkit](https://github.com/endolith/Salamander-Drumkit)

AVL Drumkits (Black Pearl, Red Zeppelin):
- 5 velocity layers per piece (MIDI ranges 1-26, 27-52, 53-77, 78-102, 103-127), 44.1 kHz 16-bit mono per GitHub repack; Black Pearl is a jazz-style setup with small kick and tight snare; cymbals in Black Pearl reported as one layer: [GitHub, studiorack/avl-drumkits](https://github.com/studiorack/avl-drumkits); [Mixbus manual](https://www.manula.com/manuals/harrison-consoles/mixbus-32c-v6/1/en/topic/avl-drumkits-black-pearl-and-red-zeppelin); [x42 avldrums](https://x42-plugins.com/x42/x42-avldrums)

VSCO 2 CE:
- License CC0-1.0; the repository has "Percussion" folders, but the page lists no drum kit pieces, layers or rates: [GitHub, sgossner/VSCO-2-CE](https://github.com/sgossner/VSCO-2-CE)

Other kits found:
- Sam's Sonor (Sonor Force 3001, CC-BY-SA-4.0, size not stated) and TKDrums G1/L1 (Gretsch and Ludwig, "Freemium", free Basic tier): [SFZ Instruments catalog](https://sfzinstruments.github.io/drums/)

License meaning (CC texts):
- CC0 waives all rights; no attribution needed: [CC0 1.0 legal code](https://creativecommons.org/publicdomain/zero/1.0/legalcode)
- DrumGizmo CC BY 4.0 kits ask for attribution when used: [DrumGizmo DRSKit](https://drumgizmo.org/wiki/doku.php?id=kits:drskit)

### Inferences
- For a private app with one user, all licenses above allow copying the WAV files into the app bundle. CC-BY and CC-BY-SA only add conditions when the work is shared; adding a credits line (author, kit, license link) in the app costs nothing and covers a later share.
- CC0 (Karoryfer, Virtuosity, VSCO 2 CE) is the cleanest if the app is ever shared. Big Rusty and Virtuosity are not modern worship sounds (vintage rough, jazz), so CC0 and sound fit conflict.
- Naked Drums is the best fit by kit choice (Yamaha Recording Custom, Sabian/Zildjian, 22" kick, 10 round robins). SM Drums has the deepest sampling but the exact license text should be read from the download before use.
- Modern worship kits are typically processed (compression, EQ, big plate or hall reverb). Raw multi-mic kits need a mix of close, overhead and room plus processing to reach that sound; a stereo premix (FreePats Muldjord, SM Drums RS5K, CrocellKit stereo) avoids mixing mics in the app.
- Starting small: MuldjordKit FreePats SFZ+WAV (223 MiB, stereo, CC-BY-4.0) is the fastest kit to wire into the Swift sampler for a first test; then compare Naked Drums and SM Drums.

### Gaps
- Velocity layer and round robin counts for Big Rusty, Swirly, DRSKit, MuldjordKit and SM Drums per piece were not on the fetched pages (Big Rusty has a user guide PDF in its repo that was not read).
- Sample rate and bit depth are not stated for most kits (Naked Drums and DRSKit SFZ: 44.1 kHz; AVL: 44.1 kHz 16-bit).
- The AVL Drumkits license was not found.
- The SM Drums license text (public domain vs "free use") was not read from the source.
- Not checked for lack of budget: Hydrogen kit list, Pianobook drum kits, 99Sounds, Bedroom Producers Blog roundups, Freesound packs, Sonic Pi samples, Swirly Drums product page.
- No user reviews were found that compare these kits for worship music; sound descriptions come from the publishers.

## Paid worship drum packs and their licenses

### Takeaway
Worship-branded packs exist (MultiTracks "The Trilogy - Big Worship Drums", Loop Community Drum Sample Pack $49.99, Sunday Sounds), but none of the fetched license texts mention loading samples into your own sampler or app; Sunday Sounds and MultiTracks forbid sharing, and MultiTracks also forbids "resampling", so a private app is likely allowed by Sunday Sounds terms and unclear for MultiTracks.

### Cited Findings
- MultiTracks "The Trilogy - Big Worship Drums": Sakae Trilogy kit with Ludwig 402 snare; 261 WAV samples for 9 components (kick, 2 snares, rack and floor toms, hats, 2 crashes, ride); multiple velocity layers; 4 mic mixes (Big, Dry, Natural, Overheads); processed with compression and reverb to be "mix-ready"; WAV plus presets for Logic, GarageBand, Kontakt, Ableton, Trigger 2; license: one computer at a time, sharing, resale and resampling prohibited; price not shown: [MultiTracks.com](https://www.multitracks.com/sounds/MultiTracks.com/The-Trilogy/)
- Loop Community Drum Sample Pack: $49.99, 294 one-shots (3 kicks, 3 tom sets, 7 snares, 2 hi-hats, 1 ride, 2 crashes), multiple velocities, multiple mic options, 24-bit 44.1 kHz; no round robins or license terms on the page: [Loop Community](https://loopcommunity.com/patches/loop-community-drum-sample-pack-by-loop-community-1163-1163)
- Sunday Sounds license: use on as many of your own devices as you like; one license per device for teams; use in live and recorded performances allowed; sharing products, downloads, or samples built from them is forbidden; hardware samplers and own software are not mentioned: [Sunday Sounds support](https://support.sundaysounds.com/article/3337-what-does-a-sunday-sounds-product-license-include); [Sunday Sounds terms](https://sundaysounds.com/pages/terms-and-conditions)
- Roland's own SPD-SX kits are sold through Roland Cloud under a personal non-exclusive license: [Roland SPD-SX support](https://www.roland.com/us/support/by_product/spd-sx/owners_manuals/10585584-b395-404c-b5f2-8e03451ce31c/)

### Inferences
- The Trilogy matches the 9 pads almost exactly and is pre-processed for a worship mix, so it is the closest to "the sound" among products found. "Resampling prohibited" probably targets building new sample packs, but copying the files into a private app should be confirmed with MultiTracks support before purchase.
- Sunday Sounds terms allow any number of your own devices and forbid only sharing, so a private one-user app looks allowed; confirm for a specific drum product.

### Gaps
- No drum product from Sunday Sounds, Worship Drummer Samples or Churchfront was checked; prices and license text for those are unknown.
- MultiTracks price and the full MultiTracks sounds license were not found.
- Loop Community license terms were not on the product page.

## Memory budget for the app

### Takeaway
A set of 9 pieces x 6 velocity layers x 3 round robins is about 87 MB as 16-bit stereo at 48 kHz, or about 174 MB if the app keeps samples as 32-bit float stereo in memory; cymbal tails are most of that, so trimming crash and ride tails or using mono for kick, snare and toms gives the largest savings.

### Cited Findings
- No source was used; all figures below are arithmetic (see Inferences).

### Inferences
- Bytes per second at 48 kHz: 16-bit mono 96 KB, 16-bit stereo 192 KB, 24-bit stereo 288 KB, Float32 stereo (typical AVAudioPCMBuffer format in memory) 384 KB.
- Assumed sample lengths: kick 1.5 s, snare 1.5 s, closed hat 0.6 s, 3 toms 2.5 s each, 2 crashes 5 s each, ride 4 s. One full set of 9 pieces is about 25 s, and cymbals are about 14 s of it.

| Layers x RR | Samples per piece | Total audio | 16-bit mono | 16-bit stereo | Float32 stereo |
|---|---|---|---|---|---|
| 4 x 2 | 8 | ~201 s | ~19 MB | ~39 MB | ~77 MB |
| 6 x 3 | 18 | ~452 s | ~43 MB | ~87 MB | ~174 MB |
| 8 x 4 | 32 | ~803 s | ~77 MB | ~154 MB | ~308 MB |

- WAV files in the bundle are the 16-bit or 24-bit size; memory use doubles or more if they are converted to Float32 on load.
- Cymbals need fewer velocity layers but long tails; a crash with 4 layers x 2 RR at 5 s stereo Float32 is about 15 MB per crash.
- 44.1 kHz sources (Naked Drums, DRSKit) can stay at 44.1 kHz if the audio engine resamples, or be converted to 48 kHz once before bundling.

### Gaps
- Actual sample lengths of each library were not measured, since nothing was downloaded.

## Which pieces fit the 9 pads without a hi-hat pedal

### Takeaway
Use a tight closed tip hit for the hi-hat pad, two contrasting crashes, a ride bow hit, and the three largest-contrast toms; Big Rusty, Virtuosity, Salamander and Naked Drums have the needed pieces, and Big Rusty and Virtuosity also offer semi-open hats if a looser hat is wanted.

### Cited Findings
- Big Rusty Drums: hi-hat tip hits at six openness degrees (choose the tightest or second step), ride bow and bell, 17" crash plus 17" sizzle crash as second crash, toms 15/18/22": [Karoryfer, Big Rusty Drums](https://shop.karoryfer.com/pages/free-big-rusty-drums)
- Virtuosity Drums: hi-hat closed, half-open, 3/4 open; only low and high tom (two toms, so a third would need a pitched copy); one crash plus ride and flat ride: [Versilian Studios](https://versilian-studios.com/virtuosity-drums/)
- Salamander: closed hat 2 x 20 samples (strong round robin), semi-open via CC4, 3 Paiste/Stagg crashes, 2 rides, 2 toms only (rack and floor): [GitHub, endolith/Salamander-Drumkit](https://github.com/endolith/Salamander-Drumkit)
- Naked Drums: toms 10/12/13/14/16", 2 crashes, ride bow and bell, hi-hats: [SFZ Instruments, Naked Drums](https://sfzinstruments.github.io/drums/naked_drums/)
- DRSKit: 1 rack tom and 2 floor toms (3 toms), 2 crashes (Paiste Giant Beat, Formula 602), ride: [DrumGizmo DRSKit](https://drumgizmo.org/wiki/doku.php?id=kits:drskit)
- MuldjordKit FreePats: 4 toms, 2 crashes, 2 rides, 1 hi-hat: [FreePats](https://freepats.zenvoid.org/Percussion/acoustic-drum-kit.html)
- MultiTracks Trilogy: exactly 9 components with 2 crashes and a ride: [MultiTracks.com](https://www.multitracks.com/sounds/MultiTracks.com/The-Trilogy/)

### Inferences
- Pad map: kick, snare center hit, closed hat tip (tight), toms high/mid/floor, crash 1 (brighter, smaller), ride bow, crash 2 (larger or darker). DRSKit, Naked Drums, MuldjordKit and Big Rusty give 3 real toms; Salamander and Virtuosity have only 2.
- Without a pedal, a closed hat never needs choke logic; if a slightly open hat is chosen, the app should cut the previous hat voice on each new hat hit (voice stealing on the same pad) so open hats do not pile up.
- A worship-style "washy" groove often uses a loose hat or ride; a second hat sample (semi-open) on the same pad at high velocity is possible with Big Rusty or Virtuosity, but that adds complexity and is not needed for a first version.

### Gaps
- Exact hi-hat articulations of Naked Drums, DRSKit and MuldjordKit are not stated on the fetched pages.
