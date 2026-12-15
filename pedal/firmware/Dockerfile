# Build environment for the firmware of the CH573F chip of the footswitch.
FROM debian:bookworm-slim

RUN apt-get update \
 && apt-get install -y --no-install-recommends ca-certificates curl unzip make \
    gcc-riscv64-unknown-elf binutils-riscv64-unknown-elf picolibc-riscv64-unknown-elf \
 && rm -rf /var/lib/apt/lists/*

ENV SDK=/opt/EVT/EXAM

# CH573EVT.ZIP version 2.6 is the software kit of the chip maker (drivers, Bluetooth library, examples).
RUN curl -sSL --proto '=https' -o /tmp/evt.zip "https://file.wch.cn/download/file?id=337" \
 && echo "6aad780deb540211ff8e4992c3900235e29fad786d583c45cc69e9c421d88b98  /tmp/evt.zip" | sha256sum -c - \
 && unzip -q /tmp/evt.zip 'EVT/EXAM/SRC/*' 'EVT/EXAM/BLE/HAL/*' 'EVT/EXAM/BLE/LIB/*' 'EVT/EXAM/BLE/Peripheral/*' -d /opt \
 && rm /tmp/evt.zip

# The kit marks two interrupt handlers for the compiler of the chip maker. The standard marker does the same job with this compiler.
RUN sed -i 's/interrupt("WCH-Interrupt-fast")/interrupt/' $SDK/BLE/HAL/RTC.c $SDK/SRC/StdPeriphDriver/CH57x_sys.c

# The kit is written for Windows, where file names ignore capitals. These links give the names that the sources ask for.
RUN ln -s config.h $SDK/BLE/HAL/include/CONFIG.h && ln -s CH57xBLE_LIB.h $SDK/BLE/LIB/CH57xBLE_LIB.H

WORKDIR /work
