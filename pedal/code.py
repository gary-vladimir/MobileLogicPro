# Firmware of the loop pedal for the Seeed XIAO nRF52840 with CircuitPython.
# The pedal is a Bluetooth Low Energy peripheral with one service. The service has one characteristic that holds one byte: bit 0 is 1 while button 1 is down, bit 1 is for button 2, bit 2 for button 3 and bit 3 for button 4. The pedal notifies each change of the byte.
import time

import board
import digitalio
from adafruit_ble import BLERadio
from adafruit_ble.advertising.standard import ProvideServicesAdvertisement
from adafruit_ble.characteristics import Characteristic
from adafruit_ble.characteristics.int import Uint8Characteristic
from adafruit_ble.services import Service
from adafruit_ble.uuid import VendorUUID

# Each button connects its pin to GND. The pins have a pull-up resistor, so a pin reads low while its button is down.
PINS = (board.D0, board.D1, board.D2, board.D3)
# After a change the pedal ignores the same button for 20 ms, because the contact of a button bounces.
DEBOUNCE_NS = 20_000_000


class PedalService(Service):
    uuid = VendorUUID("F0A68958-AE3F-473D-B2F9-6DF09E5867B3")
    buttons = Uint8Characteristic(
        uuid=VendorUUID("F208F8FD-B08B-4C5B-BFEA-BB5F9EA2490E"),
        properties=Characteristic.READ | Characteristic.NOTIFY,
        initial_value=0,
    )


lines = []
for pin in PINS:
    line = digitalio.DigitalInOut(pin)
    line.switch_to_input(pull=digitalio.Pull.UP)
    lines.append(line)

ble = BLERadio()
ble.name = "Loop Pedal"
service = PedalService()
advertisement = ProvideServicesAdvertisement(service)

mask = 0
changed = [0] * len(lines)
while True:
    if not ble.connected and not ble.advertising:
        ble.start_advertising(advertisement)
    now = time.monotonic_ns()
    new = mask
    for index, line in enumerate(lines):
        down = not line.value
        if down != bool(mask & (1 << index)) and now - changed[index] >= DEBOUNCE_NS:
            new ^= 1 << index
            changed[index] = now
    if new != mask:
        mask = new
        service.buttons = mask
