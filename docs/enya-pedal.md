# Enya pedal

The loop pedal of MobileLogicPro is an Enya Inspire wireless footswitch with new firmware. Enya sells the footswitch as an accessory for its Inspire smart guitar: four buttons, four RGB lights, a battery, a USB-C charger and a power button. An iPhone app cannot read the footswitch with the firmware of Enya (see Reverse engineering of the Enya firmware). So the chip of the footswitch runs our own firmware, which offers a Bluetooth service that the app reads. No part is added and no part is soldered. The installation erased the firmware of Enya and cannot be undone, so the footswitch no longer works with the guitar.

![The Pedal card of the app, with the hold actions of button 3 and button 4](images/phone-key-and-tempo.png)

## Terms

- Bluetooth Low Energy (BLE): the low power version of Bluetooth that the pedal and the iPhone use.
- Peripheral: the BLE device that advertises and waits for a connection. The pedal is the peripheral.
- Central: the BLE device that searches and connects. The iPhone is the central.
- Advertisement: a short packet that a peripheral sends again and again, so a central can find it.
- GATT (Generic Attribute Profile): the table of values that a peripheral offers after a connection.
- Service: a group of values in the GATT table, with a UUID (a 128-bit identifier).
- Characteristic: one value in a service. A central can read it, write it, or ask for notifications.
- Notification: a message from the peripheral to the central each time a characteristic changes.
- Attribute handle: the number of a value in the GATT table. Handle 0 is not a valid handle.
- Firmware: the program on the chip of the pedal.
- Debounce: the time in which the firmware ignores a button after a change, because a metal contact bounces for a few milliseconds.
- WS2812: the protocol of the lights. Each light has a small driver chip that takes three bytes of colour from one data line.
- Loop: a recording that the app repeats without a pause. Layer: one recording in the loop, with its own length. Overdub: a recording while the loop plays, which adds a layer.
- Hold action: what a hold of button 3 or button 4 for 2 seconds does. It switches one control of one channel strip on or off.
- Channel strip: the processing chain of one input of the audio interface in the app.

## Summary

| Item | Value |
|---|---|
| Hardware | Enya Inspire wireless footswitch, unmodified case, buttons, lights and battery |
| Chip | WCH CH573F, 32-bit RISC-V with Bluetooth Low Energy, 448 KiB code memory, 32 KiB data memory, 60 MHz clock |
| Bluetooth name | `Loop Pedal` |
| Service | `F0A68958-AE3F-473D-B2F9-6DF09E5867B3` |
| Buttons characteristic | `F208F8FD-B08B-4C5B-BFEA-BB5F9EA2490E`, read and notify, 1 byte |
| Lights characteristic | `A5455726-2343-4D75-8F31-043EE400870C`, write, 12 bytes |
| Button scan | every 5 ms, 20 ms debounce |
| Advertising interval | 50 ms |
| Power off | hold the power button for 1.5 seconds, or 10 minutes without a connected app |
| Firmware source | `pedal/firmware/pedal/APP/main.c` |
| App source | `App/Pedal.swift` |

## Use the pedal

1. Press the power button of the pedal for about 1 second. Light 1 turns blue.
2. Open the app. The app searches for the pedal and connects. The pedal icon next to the word Loop turns green. No setting is needed. At the first start the iPhone asks for Bluetooth access. Press Allow. To change the answer later, open Settings > Privacy & Security > Bluetooth.
3. Start audio with the power button of the app. Light 1 changes from white to all four lights white: the loop is empty and ready.
4. Use the four buttons (see Buttons).
5. To switch the pedal off, hold the power button for 1.5 seconds. The lights go dark, and the pedal goes off when you release the button.

When the pedal goes off, the app connects again when the pedal comes back. The pedal switches itself off after 10 minutes without a connected app, so a pedal that stays on in a bag does not empty its battery. The USB-C port of the pedal charges the battery. The pedal connects only while the app is open, and it has one connection, so one iPhone uses it at a time.

## Buttons

The Loop card of the app has one screen button for each pedal button. A pedal button does the same as the screen button with its number. The name on a screen button shows what the next press does.

| Button | Empty loop | Waiting for the first note | Recording | Playing | Overdub | Stopped |
|---|---|---|---|---|---|---|
| 1 | Record | Record now | Play (end the first recording) | Overdub | Play (end the overdub) | Play |
| 2 | nothing | Cancel | Stop (end the recording, loop stays stopped) | Stop | Stop | Play from the start |
| 3 | nothing | Cancel | Cancel | Undo or Redo | Undo (end the overdub, remove its layer) | Undo or Redo |
| 4 | nothing | Cancel | Cancel | Clear | Clear | Clear |

Buttons 1 and 2 act when they go down, because the moment of their press sets the start and the end of the loop. Button 3 and button 4 act when they go down only while they have no hold action. With a hold action they act when they come up (see Hold actions). Each action needs one press.

## Hold actions

A hold of button 3 or button 4 for 2 seconds switches a control of a channel strip on or off, for example Drive on the guitar. An effect keeps the amount that the screen sets, and Harmony turns on with its last interval. For Mute, on means that the input is muted.

Select the hold action of each button in the Pedal card, near the end of the scroll area. The menu lists each input that is on, with the controls of its instrument: Mute, Body, Correction, Harmony, Drive, Chorus, Tremolo and Delay (Echo for a voice). Select Nothing to turn the hold action off. After an installation and after Reset all settings, button 3 switches Harmony of input 1 and button 4 switches Drive of input 2. These fit the default instruments: a voice on input 1 and a guitar on input 2. A hold action belongs to a channel strip, so it follows Swap inputs (the switch that exchanges input 1 and input 2).

The time that the button stays down decides what happens:

```
0 s          0.5 s                     2 s
|-- press --|------- nothing ---------|-- hold -->
  Undo or     release here does          control switches while
  Clear on    nothing, so a hold that    the button is still down
  release     is too short does not
              erase the loop
```

- A press shorter than 0.5 seconds does Undo or Clear when you release the button.
- A hold of 2 seconds switches the control while the button is still down. All four lights show the result for 1 second: magenta for on, dark for off.
- A release between 0.5 and 2 seconds does nothing.

The app measures the time with a timer on the main thread. That timer can fire up to a tenth of its time late, so a release after 2 seconds also counts as a hold, and the control switches one time only.

A hold does nothing when the interface has no such input, when the input is off, or when its instrument does not have the control. Example: with the Piano on input 2, a hold of button 4 does nothing, because the Piano has no Drive. The Pedal card then shows the reason in red, for example "Piano on input 2 has no Drive." The button still waits for its release, so the hold does not erase the loop. A hold also works while audio is off.

## Lights

The app sends the colours of the four lights to the pedal each time the state of the loop changes. Light 1 is the light of button 1.

| State | Lights | Colour values (red, green, blue) |
|---|---|---|
| No app connected | light 1 blue | 0, 0, 16 |
| Audio off | light 1 white | 16, 16, 16 |
| Empty loop | all white | 16, 16, 16 |
| Loop waits for the first note | all red, blinking | 64, 0, 0 and dark |
| Recording | all red | 64, 0, 0 |
| Overdub | yellow: one bright, three dim | 56, 56, 0 and 6, 6, 0 |
| Loop plays | green: one bright, three dim | 0, 64, 0 and 0, 6, 0 |
| Loop stopped | all blue | 0, 0, 64 |
| Power button down for 1.5 seconds | all dark | 0, 0, 0 |
| A hold switches a control on | all magenta for 1 second | 64, 0, 64 |
| A hold switches a control off | all dark for 1 second | 0, 0, 0 |

While the loop plays or records an overdub, the bright light shows the quarter of the loop that plays: light 1 in the first quarter, then light 2, light 3 and light 4. So the lights show where the loop is and when it starts again. A layer that is longer than the loop does not change this: the lights follow the first recording. The app uses levels of 64 of 255 at most.

Timing of the lights:

- The app checks the state every 50 ms and writes the lights only when the colours change.
- A colour reaches the lights about 60 ms after the check. So the app computes the quarter of the loop 60 ms ahead, and the bright light changes at the right moment.
- A blinking light changes four times per second.
- When the app disconnects, the firmware sets light 1 to blue by itself.

## How the app connects

`App/Pedal.swift` is the BLE central. It uses CoreBluetooth on the main queue.

```mermaid
sequenceDiagram
    participant App as App (central)
    participant Pedal as Pedal (peripheral)
    Pedal-->>App: advertisement every 50 ms (service UUID, name "Loop Pedal")
    App->>Pedal: connect
    App->>Pedal: discover service F0A68958...
    App->>Pedal: discover characteristics F208F8FD... and A5455726...
    App->>Pedal: enable notifications on F208F8FD...
    Note over App: pedal icon turns green
    Pedal-->>App: notification: 1 byte, bit 0 = button 1 ... bit 3 = button 4
    App->>Pedal: write 12 bytes of colour (with response)
    Pedal-->>App: link lost (pedal off)
    App->>Pedal: connect (no time limit)
```

1. When Bluetooth turns on, the app scans for devices that advertise the service UUID. It does not scan by name.
2. At the first result the app stops the scan and connects.
3. It discovers the service and the two characteristics, and enables notifications on the buttons characteristic. The pedal counts as connected when the notifications are on.
4. Each notification is one byte. The app compares it with the previous byte: a bit that changes from 0 to 1 is a button that goes down, a bit that changes from 1 to 0 is a button that comes up.
5. When the link is lost, the app clears the state of the buttons and the lights and asks iOS to connect again. A connection request in CoreBluetooth has no time limit, so the app connects again when the pedal comes back, also after a long time.

A pedal without the lights characteristic works too: the app then sends no colours. The second pedal (see Second pedal) is such a pedal.

## Bluetooth protocol

### Advertisement

The pedal advertises every 50 ms (80 units of 0.625 ms). The advertising packet holds the flags (general discoverable, no classic Bluetooth) and the complete list of 128-bit service UUIDs, which is the pedal service. The scan response holds the complete local name `Loop Pedal`. The GAP device name in the GATT table is also `Loop Pedal`.

### GATT table

| Attribute | UUID | Permissions | Value |
|---|---|---|---|
| Primary service | `F0A68958-AE3F-473D-B2F9-6DF09E5867B3` | read | |
| Characteristic declaration | | read | properties: read, notify |
| Buttons value | `F208F8FD-B08B-4C5B-BFEA-BB5F9EA2490E` | read | 1 byte |
| Client characteristic configuration | `2902` | read, write | notifications on or off |
| Characteristic declaration | | read | properties: write, write without response |
| Lights value | `A5455726-2343-4D75-8F31-043EE400870C` | write | 12 bytes |

The firmware stores the UUIDs with the last byte first, as the BLE library of the chip maker requires.

### Buttons value

One byte. A bit is 1 while its button is down.

```
bit:    7 6 5 4 | 3        2        1        0
value:  0 0 0 0 | button 4 button 3 button 2 button 1
```

Examples: `0x00` no button down, `0x01` button 1 down, `0x05` button 1 and button 3 down. The pedal sends one notification for each change of the byte, so the app receives the press and the release of each button. A read of the value gives the current byte. A read with an offset above 0 returns the error "attribute not long".

### Lights value

12 bytes: the red, green and blue level of each light, light 1 first. A level is 0 to 255.

```
byte:  0  1  2 | 3  4  5 | 6  7  8 | 9  10 11
       R1 G1 B1| R2 G2 B2| R3 G3 B3| R4 G4 B4
```

A write with another length returns the error "invalid attribute value size". A write with an offset returns "attribute not long". The app writes with response, so it knows that the pedal received the colours.

## Firmware

`pedal/firmware/pedal/APP/main.c` is the firmware. It runs on TMOS, the task system of the BLE library of the chip maker. The main loop runs from RAM, as in the examples of the kit.

### Start

1. `main` sets `PA12` high at once, so the board keeps its power (see Board).
2. It sets the clock to 60 MHz, starts the BLE stack and the hardware layer, and starts the peripheral role.
3. It registers the GATT table, the advertisement and the scan response, and sets the advertising interval.
4. It configures the button pins and the power button pin as inputs with pull-up resistors, and the light pin as an output.
5. It sets light 1 to blue and starts the poll task.

### Poll task

The poll task runs every 5 ms. Each run does these steps:

1. Read the four button pins. A button whose level differs from the stored bit changes its bit, but only when its last change is 4 polls (20 ms) or more ago. This is the debounce.
2. When the byte differs from the last byte that a central received, send a notification. When the notification fails (for example, no free buffer), the next poll tries again.
3. When the app wrote new colours, send them to the lights.
4. Check the power button (see Power).
5. Count the time without a connected app (see Power).

### Power

The power control of the board is a push button that springs back. After a press, the board gives power for about 10 seconds, and while the button is down it also stays on. The firmware keeps the power on by setting `PA12` high. Setting `PA12` low switches the board off.

At the start the power button is still down from the press that switched the pedal on. So the firmware counts the power button only after its first release. After that, 300 polls (1.5 seconds) with the button down make the lights dark and set `PA12` low. The board stays on while the button is down, so the pedal goes off when you release the button.

Without a connected app, the firmware counts polls. At 120 000 polls (10 minutes) it switches the board off in the same way. A connection sets the count to 0.

### Lights

The four lights share one data line on `PA11`. The firmware sends 12 bytes, three for each light. The lights take green first, then red, then blue, so the firmware changes the order of the bytes the app writes. Each bit is a high pulse followed by a low pulse:

| Bit | High | Low |
|---|---|---|
| 1 | about 0.8 us | about 0.3 us |
| 0 | about 0.3 us | about 0.8 us |

The firmware makes the pulses with `nop` instructions: at 60 MHz one `nop` is about 17 ns. The function runs from RAM with all interrupts off, because the timing is strict and a wait for flash memory or an interrupt would change a bit. The 12 bytes take about 0.1 ms.

### Connection events

When a central connects, the firmware stores the connection. When the link ends, it clears the connection, sets light 1 to blue and starts advertising again. The notification switch of a central is cleared when its link ends.

## Board

| Function | Pin | Level |
|---|---|---|
| Keep the power on | `PA12` | high keeps the board on, low switches it off |
| Power button | `PA4` | low while the button is down |
| Button 1 | `PB4` | low while the button is down |
| Button 2 | `PB7` | low while the button is down |
| Button 3 | `PB12` | low while the button is down |
| Button 4 | `PB13` | low while the button is down |
| Lights | `PA11` | data line of the four lights, light 1 first |

The pins are measured with test firmware (see Test firmware).

- The chip is a WCH CH573F, a Bluetooth microcontroller. An IP5306 power chip charges the battery from the USB-C port.
- The board has a row of holes with the labels `RX`, `TX`, `TIO`, `TCK` and `GND`, and two pairs of holes with the labels `RST` and `BOOT`. The maker of the chip documents these connections for the installation of new firmware.
- With a wire that joins the two `BOOT` holes, the chip starts in its programming mode. In this mode the chip appears on the Mac over the USB-C port as the USB device with vendor `0x4348` and product `0x55E0`, for about 10 seconds. If no programming tool talks to it in that time, the firmware starts. So new firmware goes through the USB-C port, and the holes `RX`, `TX` and `GND` are not needed.
- `wchisp info` reads the chip in that mode: type CH573, 448 KiB of code memory, 32 KiB of data memory, loader version 02.90. The settings of the chip show that the reset pin is off, the debug connection (`TIO`, `TCK`) is off, and the firmware cannot be read out. So a copy of the firmware of Enya was not possible.
- A wire that joins the two `RST` holes does not restart the chip, because the reset pin is off.
- Each button has a 5.1 kilohm resistor and a capacitor next to it.
- Each of the four lights is an RGB light of about 2 mm with a driver chip inside its package. The lights and the copper lines around them are too small for work with a hand soldering iron.
- The board pulls the pin `PA15` low. Its use is not known, and nothing needs it.

## Build the firmware

Build the firmware in Docker from the repository root:

```bash
docker build -t pedal-firmware pedal/firmware
```

```bash
docker run --rm -v "$PWD/pedal/firmware:/work" pedal-firmware make
```

The result is `pedal/firmware/build/firmware.bin`. The build prints the memory use of the firmware.

The Docker image (`pedal/firmware/Dockerfile`) contains:

- The compiler xPack GNU RISC-V Embedded GCC 8.2.0-3.1. The chip maker builds its kit with this version.
- The software kit of the chip maker, `CH573EVT.ZIP` version 2.6 from wch.cn: drivers, the BLE library and examples.
- Two changes to the kit. The kit marks two interrupt handlers with `interrupt("WCH-Interrupt-fast")`, a name that only the compiler edition of the chip maker knows. With that name a handler saves no registers, because the chip saves them, and returns with the instruction `mret`. The image makes these handlers functions without added code (`naked`), and adds the `mret` by hand to the one that returns. The kit is also written for Windows, where file names ignore capitals, so the image adds links with the names that the sources ask for.

The build checks both downloads with SHA-256 checksums. The compiler exists only for Intel processors, so Docker on an Apple processor emulates it and prints a platform warning.

`pedal/firmware/Makefile` takes these variables:

| Variable | Default | Use |
|---|---|---|
| `APP` | `pedal` | folder with the application sources |
| `OUT` | `build` | output folder |
| `DEFINES` | empty | extra compiler options, for example `-DDEBUG=1` for text output on the `TX` pin |

`make APP=/opt/EVT/EXAM/BLE/Peripheral DEFINES=-DDEBUG=1` builds the Bluetooth example of the kit. Its result has the same instructions as the file `Peripheral.hex` that the kit contains. This check shows that the compiler and the options are the ones of the chip maker.

## Install the firmware

The programming tool runs on the Mac, because it needs the USB port, which Docker on a Mac cannot reach.

1. Install the programming tool (see Programming tool).
2. Open the case of the footswitch. Join the two holes with the label `BOOT` with a wire.
3. Connect the USB-C port of the footswitch to the Mac.
4. Press the power button of the footswitch and hold it. The first time, macOS asks to allow the accessory. Press Allow.
5. While the button is down, run the command below. Hold the button until the tool reports `Verify OK`, which takes about 5 seconds. With a short press the board can lose power before the end of the installation.
6. Remove the wire. With the wire in the holes, each start of the pedal takes 10 seconds longer, and the power button must stay down for that time.

```bash
~/.local/bin/wchisp flash pedal/firmware/build/firmware.bin
```

## Programming tool

`wchisp` installs firmware on the chip of the footswitch. Version 0.3.0 lists the CH573F as tested, and it connects over USB or over a serial port. To install it, download `wchisp-v0.3.0-macos-arm64.tar.gz` from the releases of the GitHub project `ch32-rs/wchisp`, and copy the program `wchisp` from the archive to `~/.local/bin`. The SHA-256 checksum of the archive is `a17dd422f7697bfe35c7c837c16bf99a7193300bcdc276c1253332b3a023e936`.

The commands `wchisp probe` and `wchisp info` only read the chip. The commands `flash`, `erase`, `config` and `eeprom` change the chip.

## Test firmware

Two more programs in `pedal/firmware` found the pins of the board. Both keep the power on with `PA12` and switch the board off after 2 minutes.

- `make APP=pins OUT=build/pins` builds the firmware `Pedal Pins`. Every 50 ms it reads all pins and then changes their internal resistors between pull-up and pull-down. A pin with the same level in both states has a signal from the board. A pin that follows the resistor is open. The advertisement holds the levels as manufacturer data, so a computer reads them without a connection. A press of each button shows its pin.
- `make APP=lights OUT=build/lights` builds the firmware `Pedal Lights`. It sends a different pattern on each free pin, and a light keeps the last colour that it receives. So the pattern that stays on the lights shows the pin of the lights. The patterns use blue, white and yellow, because these colours look the same when a light swaps red and green. The lights showed 3 blue: the pattern of `PA11`.

## Reverse engineering of the Enya firmware

This section records the firmware of Enya and why an iPhone app could not use it. The footswitch had this firmware until our firmware replaced it.

### The footswitch

- The footswitch was a peripheral with the name `Enya_SONIC_FSB`. Its advertisement had no name and no data, and macOS reported it as not connectable. A connection from the Mac worked. This was tested only in pairing mode.
- A slow fade of the lights meant that the footswitch searched for its guitar. Buttons 2 and 3 together started pairing mode, and the lights then blinked fast.
- It offered one service, `FFEA`, with one characteristic, `FFEB` (read and write, 200 bytes, all zero). It had no characteristic that notifies.
- It sent one message when a button went down and one message when the button went up:

```
AA 55 00 07 24 11 MM 00 T2 T1 T0 CS
```

`MM` is the button: `01`, `02`, `04` and `08` for buttons 1 to 4, and `00` for a release. `T2 T1 T0` is the time since the footswitch started, in milliseconds. `CS` is a checksum: the sum of all bytes after `AA 55`, the checksum included, ends in `FF`. Example of the rule: a press of button 1 at 4660 ms (`00 12 34`) has the bytes `00 07 24 11 01 00 00 12 34`, which add up to `0x83`, so `CS` is `7C`.

### Why the iPhone cannot read it

The footswitch sent these messages as notifications with the attribute handle 0. A central matches a notification to a characteristic by its handle, and 0 is not a valid handle. macOS drops these notifications before a program receives them, and iOS uses the same Bluetooth software. Only the system log of the Mac shows them:

```bash
/usr/bin/log show --last 5m --info --debug --predicate 'process == "bluetoothd" AND eventMessage CONTAINS "Unable to find parent service"'
```

Use `/usr/bin/log`, because in zsh `log` is a built-in command.

### The route through the guitar

The Enya Inspire guitar receives these messages and offers them to an app:

- The guitar advertises with the name `Inspire` and the service `AB00`. It is the central for the footswitch and a peripheral for an app, both at the same time.
- It offers the service `AB11` with the characteristics `AB12` (write) and `AB13` (notify).
- It sends one message on `AB13` for each press of a footswitch button, also when the same button is pressed again:

```
AA 55 00 0B 20 0C NN 02 00 00 00 00 00 00 00 CS
```

`NN` is `01`, `02`, `03` and `00` for buttons 1 to 4. The checksum follows the same rule. An app could read the footswitch this way, but the guitar had to be on, and each press changed the effect of the guitar.

A Mac that advertised as `Inspire` with the service `AB00` and offered the service `AB11` got no connection from the footswitch. So the footswitch checks more than the name and the service.

### Decision

These options were considered:

1. Read the footswitch from the iPhone directly. Not possible: iOS drops the notifications.
2. Read it through the guitar. Not usable on stage: the guitar must be on and changes its sound at each press.
3. A new pedal with a separate microcontroller and simple push buttons. This is the second pedal (see Second pedal). It works, but needs a new case.
4. New firmware on the chip of the footswitch. The case, the buttons, the lights, the battery and the charger stay. The firmware of Enya is lost.

Option 4 is the pedal in use. The firmware of Enya could not be read out (see Board), so it cannot be restored.

## Second pedal

A Seeed XIAO nRF52840 board with the firmware `pedal/code.py` and CircuitPython 10 is a second pedal. It has the same name, the same service and the same buttons characteristic, so the app connects to it in the same way. It has no lights characteristic, so the app sends no colours. Buttons 1 to 4 connect the pins `D0` to `D3` to `GND`. The pins have pull-up resistors, and the firmware ignores a button for 20 ms after a change. To install the firmware:

1. Connect the board to the Mac by USB and press its `RST` button two times quickly. The drive `XIAO-SENSE` appears.
2. Download the CircuitPython 10 file for the board `Seeed_XIAO_nRF52840_Sense` from circuitpython.org. This build also runs on the board without sensors. Copy the file to the drive with `cp -X`. The command reports an input/output error, because the board restarts at the end of the copy. The drive returns with the name `CIRCUITPY`.
3. Download the Adafruit CircuitPython BLE library for CircuitPython 10 from its GitHub releases. Copy its folder `lib/adafruit_ble` to `CIRCUITPY/lib`.
4. Copy `pedal/code.py` to `CIRCUITPY/code.py`. The board restarts with the new firmware.

For a later change of the firmware, connect the board and do only step 4.

## Capture tool

`tools/pedal_capture.swift` connects to one BLE device, lists its services and characteristics, and prints each value that the device sends. It also reads each readable characteristic two times per second and prints the changes. The argument is the name of the device or the start of its identifier. Without an argument the tool lists the connectable devices and connects to the one with the strongest signal that is not an Apple device.

```bash
swift tools/pedal_capture.swift "Loop Pedal"
```

The tool runs on the Mac and not in Docker, because Docker on a Mac has no access to Bluetooth. Start it from a terminal program that has the Bluetooth permission of macOS.

## Troubleshooting

| Symptom | Cause | Action |
|---|---|---|
| Light 1 stays blue, the pedal icon stays gray | the app has no Bluetooth access, or the app is closed | open the app; check Settings > Privacy & Security > Bluetooth |
| Light 1 is white, the other lights are off | the app is connected, audio is off | press the power button of the app |
| The pedal goes off after a few seconds | the firmware did not start, the board gives power only for 10 seconds | install the firmware again |
| A start takes 10 seconds and needs the power button down | the wire is still in the `BOOT` holes | remove the wire |
| A hold of button 3 or 4 does nothing | the input is off, missing, or its instrument has no such control | read the red text in the Pedal card |
| `wchisp` finds no chip | the board lost power, or the `BOOT` wire is missing | hold the power button during the whole installation |
| Another iPhone cannot connect | the pedal has one connection | close the app on the first iPhone |

## Limits

- The firmware does not use the sleep mode of the chip, so the battery lasts a shorter time than with the firmware of Enya. The time is not measured.
- Charging is not measured. The charge light next to the USB-C port reacts to a cable, and the firmware does not touch the charger.
- A change of the firmware needs the open case and a wire in the `BOOT` holes.
- The footswitch no longer works with the Enya Inspire guitar.

## Verification

- With our firmware the pedal starts with a short press, the app connects, the four buttons control the loop, the colours of the lights work, a press of 1.5 seconds switches the pedal off, and the pedal switches itself off 10 minutes after the start without an app (measured).
- A loop with Snap to notes starts with its first note and repeats without a gap on the iPhone with the pedal, checked by ear.
- Hold actions are checked on a simulator, where a test sends button changes to `Pedal.swift`. A press of 0.2 seconds does Clear, and a release after 1 second does nothing. A hold of 2 seconds switches Drive and Harmony on and off and selects the colour of the lights. A release after 2.05 seconds, before the late timer of the hold, switches the control one time. With input 2 off, a hold of button 4 does nothing and does not clear the loop.
- Not checked on the pedal: the blinking red lights, the bright light that moves with the loop, and the colours of the hold actions.
