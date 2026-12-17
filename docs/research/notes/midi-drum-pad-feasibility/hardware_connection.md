# Hardware connection: 9-pad drum pad to iPhone app

## Product identity and MIDI behaviour of the drum pad

### Takeaway
The exact product could not be identified. "Music enlightenment" is a generic seller phrase used on many unbranded Chinese 9-pad drum kits. Listings claim USB MIDI that sends one note per pad, but no listing publishes a note map, class compliance, or a "local off" function, so the user must test the pad.

### Cited Findings
- Many near-identical unbranded 9-pad kits (roll-up and tabletop) are sold under brand names such as Aursear, Ficcug, Costway and Topteng. They claim two built-in speakers, a USB MIDI jack for computers and devices, and a headphone jack. Some also claim Bluetooth. ([Walmart Ficcug](https://www.walmart.com/ip/Ficcug-Electronic-Drum-Set-Kids-Adults-9-Pads-Portable-MIDI-Roll-up-Drum-Kit-Dual-Speakers-Headset-Jack-Drumsticks-Foot-Pedals-for-Beginners/928347913), [Walmart Costway](https://www.walmart.com/ip/Costway-Electronic-Roll-Up-Drum-Set-9-Pads-MIDI-Drum-w-Speaker-Headphone-LED-Lights/214242552), [Best Buy Topteng](https://www.bestbuy.com/product/topteng-9-pad-roll-up-electronic-drum-set-with-stereo-speakers-foot-pedals-portable-practice-kit-ideal-gift-for-beginners/J3R9F7YY34/sku/12656022))
- Costway uses the phrase: the set "helps to promote music enlightenment". ([Costway](https://www.costway.com/electronic-drum-set-with-2-build-in-stereo-speakers-for-kids.html))
- The closest match is an unbranded Reverb listing: a 9-pad tabletop kit with velocity sensitivity and LED pad lights. It connects to a computer by USB-C and sends a unique MIDI note from each pad. The listing names no brand and gives no note chart. Reverb blocked direct fetch, so this comes from the search snippet only. ([Reverb listing](https://reverb.com/item/97383302-9-pads-electronic-drum-pad-electronic-tabletop-drum-set-portable-digital-drum-kit-with-velocity-sensitivity-led-drum-pad-lights-midi-mac-pc-support-ideal-gift-for-beginners))
- One review of a cheap USB roll-up kit reports that a pad hit triggered several notes at once in GarageBand. This is one anecdote about a different product. ([The Gadgeteer](https://the-gadgeteer.com/review/dream_cheeky_usb_drum_kit))
- Better 9-pad units (ddrum NIO, Lekato/HXW PD705) have a MIDI setup menu and assignable notes. A Donner-style MZ923 manual has a "Pad MIDI Setting" section. ([ddrum NIO manual](https://ddrum.com/dd_nio_user_manual_v1-01), [MZ923 manual](https://www.bax-shop.nl/downloads/products/9000-0148-5905/mz923_handleiding_eng.pdf), [Reverb PD705](https://reverb.com/item/67183612-lekato-pd705-sampling-drum-percussion-sampler-pad-all-in-one-multipad-tabletop))

### Inferences
- Pads of this class that advertise "MIDI, Mac/PC support, plug and play" usually use a generic USB-MIDI class chip, so a class-compliant device on iOS is likely, not confirmed.
- Note numbers are probably from the General MIDI drum map (channel 10, for example 36 kick, 38 snare, 42 closed hi-hat), but the user must check this with a MIDI monitor app (for example MIDI Wrench or midimittr on iOS, or the app itself through CoreMIDI).
- The app can remap any note number in software. An on-pad note map is therefore not required.
- Cheap pads usually send MIDI regardless of the internal sound. The volume knob at zero is the likely way to mute the internal speakers. A true "local off" setting is unlikely on this class of product.

### Gaps
- No manual, model number or MIDI implementation chart found for a pad with this exact box text (REC, AUX IN, display, rotary knob, built-in power supply).
- Not confirmed whether the pad sends note off, which velocity curve it uses, or whether it sends MIDI when the volume is at zero.
- Not confirmed whether the USB-C port on the pad is a data port or a power-only port on some variants.

## USB-C MIDI device into a 5-pin DIN MIDI IN

### Takeaway
A USB MIDI device cannot connect to a DIN MIDI IN directly: it needs a USB host box. The cheapest reputable option is the CME H2MIDI Pro (about 45 to 50 USD/EUR). Kenton MIDI USB Host Mk3 and DOREMiDi UMH boxes also work.

### Cited Findings
- CME H2MIDI Pro: USB-A host port that accepts class-compliant USB MIDI devices (up to 8 in/8 out through a USB hub), one 5-pin DIN in, one 5-pin DIN out, filter, mapper and router. Price: 49.99 USD at Perfect Circuit, 44 EUR at Thomann, 44 GBP at Andertons. ([Perfect Circuit](https://www.perfectcircuit.com/cme-h2midi-pro.html), [Thomann](https://thomannmusic.com/cme_h2midi_pro.htm), [Andertons](https://www.andertons.co.uk/cme-h2midi-pro-usb-hostclient-1-in-1-out-midi-with-filter-mapper-router))
- Kenton MIDI USB Host Mk3: USB-A host port plus 5-pin DIN in and out. One Sweetwater page shows 136.40 USD (date of that price unclear). One owner reports a 74 USD sale price. ([Sweetwater](https://www.sweetwater.com/store/detail/MIDIUSBHost3--kenton-midi-usb-host-mk3-usb-host-to-midi-converter/reviews), [Equipboard](https://equipboard.com/items/kenton-midi-usb-host))
- DOREMiDi UMH-10 "USB MIDI Host" converts a USB MIDI device into a standard 5-pin MIDI device. Prices seen: 43 USD (eBay), 99.99 CAD (Long and McQuade). The newer UMH-20 is listed at 210 GBP from a China-based seller. ([eBay](https://www.ebay.com/itm/126893115701), [Long and McQuade](https://long-mcquade.com/GearHunter/806629/DoreMIDI-USB-MIDI-HOST.htm), [OnBuy](https://www.onbuy.com/gb/p/doremidi-high-speed-usb-midi-interfaces-host-box-midi-host-usb-to-midi-converter~p82800906/))
- Miditech USB MIDI Host is another product in this category. ([Equipboard](https://equipboard.com/items/miditech-usb-midi-host))

### Inferences
- USB has fixed roles. The drum pad is a USB device. A DIN MIDI IN is a serial input. A host box must supply USB power, enumerate the pad and translate packets to serial MIDI. The host box needs its own power (USB power supply) and a USB-C to USB-A cable or adapter for the pad.
- The chain would be: pad (USB-C) -> host box -> DIN cable -> UMC404HD MIDI IN -> USB -> iPhone. That chain needs the UMC404HD (about 100 to 130 USD), the host box (about 45 to 140 USD), a DIN cable and power for both boxes.
- Added latency: DIN MIDI runs at 31,250 bit/s with 10 bits per byte, so a 3-byte note on takes about 0.96 ms. The host box adds its own USB poll and processing time (likely about 1 ms, not measured in any source found).

### Gaps
- No found measurements of H2MIDI Pro or Kenton host latency.
- "Doremidi UTH" and "MTH" model names were not found; only UMH-10 and UMH-20 were found.

## UMC404HD MIDI and power on iPhone/iPad

### Takeaway
User reports say the UMC404HD MIDI IN/OUT works on iPad through CoreMIDI as a class-compliant device. The power reports conflict, so plan to use its external power adapter. Behringer documentation on iOS was not found.

### Cited Findings
- Audiobus forum users report the UMC404HD MIDI in/out working on iPad, with and without a hub. Another user calls it solid with an iPad Pro. ([Audiobus forum](https://forum.audiob.us/discussion/comment/495804/), [Audiobus unboxing thread](https://forum.audiob.us/discussion/31020/behringer-umc404hd-unboxing-daveypoo-the-mobile-music-minstrel))
- Reported problems: volume only controllable with the iPad buttons, very low input gain in some apps, audio dropouts in some apps while MIDI still works. (Same Audiobus/Loopy Pro forum results as above; [Loopy Pro forum](https://forum.loopypro.com/discussion/comment/312684/))
- A KVR thread (2019, older) reports the UMC404HD needed more power after the iOS 13 update. ([KVR](https://kvraudio.com/forum/viewtopic.php?p=7604757))
- Power: B&H and Long and McQuade say it can be bus-powered or use the supplied adapter. Thomann lists "USB Bus-Powered: No" and the manual says the interface requires external power. Long and McQuade gives maximum power as 2.5 W. ([B&H](https://www.bhphotovideo.com/c/product/1119778-REG/behringer_umc404hd_audphile_4x4_midi_interface.html), [Thomann](https://www.thomannmusic.com/behringer_umc404hd.htm), [Long and McQuade](https://www.long-mcquade.com/67988/Pro_Audio_Recording/Audio_Interfaces/Behringer/U-Phoria_UMC404HD_Audiophile_4x4_24-Bit_192_kHz_USB_Audio_MIDI_Interface.htm), [Manuals.plus](https://manuals.plus/asin/B00TTX73YA))
- MIDI on the UMC404HD is one 5-pin DIN in and one 5-pin DIN out. ([Long and McQuade](https://www.long-mcquade.com/67988/Pro_Audio_Recording/Audio_Interfaces/Behringer/U-Phoria_UMC404HD_Audiophile_4x4_24-Bit_192_kHz_USB_Audio_MIDI_Interface.htm))

### Inferences
- With the external adapter connected, the iPhone powers nothing, so the UMC404HD power draw is no problem.
- The UMC404HD path only makes sense if the user also wants its 4 inputs. For the drum pad alone it is the most expensive option.

### Gaps
- No Behringer statement on iOS support for MIDI found.
- No reports specific to iPhone 17/18 with the UMC404HD found.

## USB-C hub: audio interface plus drum pad on the iPhone

### Takeaway
Forum reports say a class-compliant audio interface plus class-compliant MIDI controllers through a powered USB-C hub with Power Delivery works on iPad. This option works with the current UMC202HD and needs only a hub (about 20 to 60 USD). It adds no measurable latency beyond USB.

### Cited Findings
- An iPad Pro user runs a Zoom U24 audio interface plus several MIDI controllers through a powered hub, "flawlessly for a year". ([Audiobus forum](https://forum.audiob.us/discussion/comment/1126573/))
- Users advise a USB-C hub with Power Delivery (PD): plug the charger into the PD port. Some hubs can charge or pass data but not both at the same time. ([Audiobus thread](https://forum.audiob.us/discussion/49770/ipad-pro-with-usb-c-usb-hub-other-connection-advice))
- iPadOS uses only one audio interface at a time; the last one connected wins. ([Audiobus forum results](https://forum.audiob.us/discussion/comment/983612/))
- One report of a MIDI controller cutting out next to an audio interface on a hub used an old iPad Air 2 with the Lightning camera adapter, so it may not apply to USB-C. ([Audiobus forum results](https://forum.audiob.us/discussion/comment/903266/))
- Loopy Pro documentation: USB gives minimal latency; hubs must be adequately powered; powered hubs are recommended for stable USB connections. ([Loopy Pro wiki](https://wiki.loopypro.com/Bluetooth_vs._USB_Connections))
- A Steinberg forum thread reports an audio interface and a MIDI controller failing together on a hub (desktop context). ([Steinberg forum](https://forums.steinberg.net/t/audio-interface-midi-controller-wont-work-with-hub/675498))

### Inferences
- If the drum pad also presents itself as a USB audio device, iOS could pick it as the audio route instead of the Behringer. The app should then set the route, or the user should connect the Behringer last. Cheap pads are usually MIDI only on USB, but this is not confirmed.
- The drum pad has its own power supply, so it draws little or no USB power. The UMC202HD is bus-powered, so a PD hub with a charger is the safe choice.
- USB MIDI on iOS (full-speed USB, 1 ms frames) adds about 1 ms. CoreMIDI gives timestamps, so the app can schedule the sound accurately.

### Gaps
- No found reports from iPhone 17/18 users with this exact setup; reports are from iPad users.
- No Apple document found that lists the limits for USB hubs on iPhone.

## Bluetooth MIDI (WIDI Uhost)

### Takeaway
CME WIDI Uhost (about 70 USD) turns a class-compliant USB MIDI device into a Bluetooth LE MIDI device that pairs with iOS. Expect about 7 ms average with 3 to 11 ms range between WIDI devices, and more to an iPhone (iOS minimum BLE connection interval 11.25 ms). That jitter is a risk for fast finger drumming.

### Cited Findings
- WIDI Uhost "adds Bluetooth MIDI to your class compliant MIDI controllers ... via USB", works as USB host with USB OTG cables, and pairs USB MIDI devices with iOS/macOS. Power: USB bus power or external via USB-C. Price 69.99 USD, OTG cable packs 9.99 USD. ([CME WIDI Uhost](https://www.cme-pro.com/widi-uhost/))
- CME claims latency "as low as 3ms between 2 WIDI devices". ([CME WIDI Uhost](https://www.cme-pro.com/widi-uhost/))
- A user who measured programmatically found 7 ms between Uhost and Bud Pro, range 3 to 11 ms, and says 3 ms is the minimum with "always some jitter". ([Thomann reviews](https://www.thomannmusic.com/cme_widi_uhost_reviews.htm))
- CME article: oscilloscope test between two WIDI Masters: lowest 3 ms, highest 10 ms, average 5 to 6 ms. iOS minimum BLE connection interval 11.25 ms; macOS 7.5 ms. Total round trip of a MIDI setup "can easily be 15ms". ([CME](https://www.cme-pro.com/the-truth-about-bluetooth-midi/))
- Apple guidance (via Silicon Labs): a BLE MIDI accessory should request a connection interval of 15 ms or less, first 11.25 ms, then 15 ms if rejected. ([Silicon Labs](https://docs.silabs.com/bluetooth/2.13/bluetooth-code-examples-applications/midi-over-ble))
- A user found iPhone 12 Bluetooth MIDI latency with a Roland keyboard too high for live play. ([Audiobus forum](https://forum.audiob.us/discussion/comment/1124347/))

### Inferences
- With an iPhone as the receiver, the interval is 11.25 to 15 ms, so latency is about 0 to 15 ms per note, varying from note to note (jitter). BLE MIDI packets carry timestamps, which can reduce jitter if the app uses them, at the cost of added fixed delay.
- WIDI Bud (USB-A dongle) is a device-side product for computers; for a USB MIDI drum pad the Uhost is the right CME product.

### Gaps
- No found measurements of WIDI Uhost to iPhone latency or of finger drumming over BLE MIDI.

## Latency acceptable for a drummer

### Takeaway
About 10 ms of constant latency is usually not noticed by percussionists. Jitter matters more than constant delay. All wired options (USB hub, USB host plus DIN) add about 1 to 2 ms, far below the app's audio buffer latency.

### Cited Findings
- QMUL study (Jack, Stockman, McPherson, 2016/2018) with percussive digital instruments: conditions 0, 10, 20 ms and 10 ms with jitter. Zero latency was rated significantly better than 10 ms with jitter and 20 ms; no significant difference between 0 and 10 ms. ([QMUL paper](https://qmro.qmul.ac.uk/xmlui/bitstream/handle/123456789/44614/Jack%20Action-sound%20Latency%202018%20Accepted.pdf?sequence=1))
- University of Regensburg JND study (n=37): mean just-noticeable difference 49 ms at 0 ms base latency, lower for musically sophisticated participants. ([Regensburg](https://epub.uni-regensburg.de/59003/1/JND_Audio_Latency.pdf))
- Above about 30 ms, participants slowed down and lost synchrony in a clapping task. (From the same search results; source page not opened.)

### Inferences
- Budget for the app: USB MIDI about 1 ms, DIN plus host box about 2 ms, BLE MIDI 5 to 15 ms with jitter. Add the iOS audio output latency (buffer plus converter, often 5 to 10 ms at small buffers). The wired options keep the total near 10 ms; BLE can push it to 15 to 25 ms with jitter.
- Recommendation order: 1) USB-C PD hub with UMC202HD plus pad (cheapest, lowest latency); 2) UMC404HD plus CME H2MIDI Pro (only if 4 inputs are also wanted); 3) WIDI Uhost (wireless, highest latency and jitter).

### Gaps
- No drummer-specific study on e-drum pads found; the often-quoted "under 10 ms" rule comes from the QMUL result and general practice.
- Wessel and Wright (2002) 10 ms latency and 1 ms jitter guideline is commonly cited but was not opened in this research.
