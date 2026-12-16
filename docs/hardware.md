# Hardware

MobileLogicPro runs on an iPhone 18 Pro with a Behringer USB audio interface and one powered speaker. A Bluetooth foot pedal and a MIDI drum pad are optional.

```
 microphone ----\                                    /---- Bluetooth ---- loop pedal
                 +--> UMC202HD --USB--> [hub] --USB-C--> iPhone 18 Pro
 guitar --------/        |                 ^
                         |                 +--USB-- MIDI drum pad (optional)
                         |                 +--PD--- USB-C charger, 30 W or more (optional)
                         +--MAIN OUT--> Alto TS410 speaker
```

## Terms

- Interface: the USB audio device that connects the microphones, the instruments and the speaker to the iPhone.
- +48 V: phantom power, the supply voltage that a condenser microphone needs.
- LINE/INST: the switch of an interface input for a line level device (LINE) or a guitar pickup (INST).
- PAD: a switch of an interface input that lowers a loud signal.
- Direct monitor: a function of the interface that sends the unprocessed inputs to the output.
- Powered USB-C hub: a hub with its own power input, marked PD (power delivery).

## Parts

| Part | Use |
|---|---|
| iPhone 18 Pro with iOS 18 or later | runs the app |
| Behringer UMC202HD | interface with two inputs, powered by the iPhone |
| Behringer UMC404HD | interface with four inputs and its own power adapter (not verified, see Limits) |
| C01 condenser microphone | voice |
| Electro-acoustic guitar | guitar, through a cable |
| Alto TS410 | powered speaker |
| Enya Inspire footswitch with our firmware | loop pedal (optional) |
| 9-pad USB MIDI drum pad | drums (optional) |
| Ugreen Uno 6-in-1 hub and a USB-C charger of 30 W or more | needed for the drum pad, optional otherwise |

The app reads the number of inputs from the interface at each start and shows one channel strip for each input. No setting selects the interface.

## Connect

1. Connect a microphone or an instrument to each input of the interface. Every combination works, for example a microphone and a guitar, four microphones, four guitars, or a piano, two guitars and a microphone. An input can stay empty: turn off its channel strip in the app with the Off button.
2. Set the switches of the interface:
   - A condenser microphone, such as the C01, needs the +48 V switch on.
   - A guitar needs the LINE/INST button of its input in the INST position.
   - A piano, a drum pad or another instrument with a line output needs the LINE position.
   - If the CLIP light of an input turns on while the GAIN knob is low, press the PAD button of that input.
3. Connect the main output (MAIN OUT) of the interface to the speaker. The app sends the mix to outputs 1 and 2 of the interface.
4. Connect the USB port of the interface to the USB-C port of the iPhone, directly or through the hub.
5. Stop the interface from sending the unprocessed inputs to the speaker. On the UMC202HD, turn off the DIRECT MONITOR button. The UMC404HD has no such button: turn its MIX knob fully to the playback side (PB).

Before the first start, read the safety procedure: the order of the steps protects the speaker and your hearing.

## Power

The UMC202HD takes its power from the iPhone. If it does not start, or stops when +48 V is on, connect it through a powered USB-C hub with a charger on the PD input.

The UMC404HD has a power adapter. Connect the adapter to a wall socket, so the UMC404HD does not need power from the iPhone.

## Drum pad and hub

The iPhone has one USB-C port. A MIDI drum pad and the interface connect through a powered USB-C hub. The hub needs a charging input marked PD, a USB-A port for the cable of the UMC202HD, and a second data port for the pad. Connect a USB-C charger of 30 W or more to the PD input: the charger then powers the hub, the interface and the pad, and charges the iPhone. Turn the volume of the pad fully down, so the speaker plays only the drums of the app.

## Pedal

The pedal connects to the iPhone by Bluetooth and needs no cable. The loop also works without it, with the buttons of the Loop card.

## Limits

The app is not verified with a UMC404HD:

- The iPhone can refuse the UMC404HD. Behringer lists macOS and Windows for it, not iOS. One user reports the message "This accessory requires too much power" on an iPad. Connect the power adapter to a wall socket before you connect the iPhone.
- iOS can give the app fewer than four inputs. The top bar then shows "2 ch", and the app shows two channel strips.
- The mix can come out of another output than MAIN OUT. The app sends the mix to outputs 1 and 2 and does not use outputs 3 and 4.
- If the name that iOS reports does not contain "UMC", the app asks about an unknown device one time per app start.
- The name PB for the playback side of the MIX knob comes from the manual.
- With an interface that gives more than four inputs, the app shows a message and stays silent.
- The app cannot read the knobs of the interface. With the MIX knob of the UMC404HD in the middle, the speaker plays each voice two times, one time without pitch correction. To check, set Volume to 0 and sing: the speaker must be silent.

Check these points in the first test with the UMC404HD: the iPhone accepts the interface with its power adapter connected, the top bar shows its name and "4 ch", the app does not ask about an unknown device, every input moves the meter of its channel strip, the mix comes out of MAIN OUT, the speaker is silent at Volume 0 with the MIX knob at PB, four acoustic guitars with Body play without gaps, and the load stays far below 100 %.
