# Build environment for the firmware of the CH573F chip of the footswitch.
# The compiler exists only for Intel processors, so the image is an Intel image. Docker on an Apple processor emulates it.
FROM --platform=linux/amd64 debian:bookworm-slim

RUN apt-get update \
 && apt-get install -y --no-install-recommends ca-certificates curl unzip make \
 && rm -rf /var/lib/apt/lists/*

# xPack GNU RISC-V Embedded GCC 8.2.0-3.1 is the compiler that the chip maker builds its kit with.
# With this version our build of the Bluetooth example has the same instructions as the build of the chip maker.
RUN curl -sSL --proto '=https' -o /tmp/gcc.tgz \
    "https://github.com/xpack-dev-tools/riscv-none-embed-gcc-xpack/releases/download/v8.2.0-3.1/xpack-riscv-none-embed-gcc-8.2.0-3.1-linux-x64.tgz" \
 && echo "3d40fab50ebad8424ff85748f25d2eaee50f86a5d5222abd7a45a2e490f1e4f5  /tmp/gcc.tgz" | sha256sum -c - \
 && mkdir -p /opt/gcc && tar -xzf /tmp/gcc.tgz -C /opt/gcc --strip-components=3 \
 && rm /tmp/gcc.tgz
ENV PATH=/opt/gcc/bin:$PATH

ENV SDK=/opt/EVT/EXAM

# CH573EVT.ZIP version 2.6 is the software kit of the chip maker (drivers, Bluetooth library, examples).
RUN curl -sSL --proto '=https' -o /tmp/evt.zip "https://file.wch.cn/download/file?id=337" \
 && echo "6aad780deb540211ff8e4992c3900235e29fad786d583c45cc69e9c421d88b98  /tmp/evt.zip" | sha256sum -c - \
 && unzip -q /tmp/evt.zip 'EVT/EXAM/SRC/*' 'EVT/EXAM/BLE/HAL/*' 'EVT/EXAM/BLE/LIB/*' 'EVT/EXAM/BLE/Peripheral/*' -d /opt \
 && rm /tmp/evt.zip

# The kit marks two interrupt handlers with a name that only the compiler edition of the chip maker knows.
# With that name the handler saves no registers, because the chip saves them, and returns with the instruction mret.
# The standard marker of this compiler adds its own saves. To get the instructions of the chip maker,
# the handlers become functions without any added code, and the first one gets its mret by hand. The second one never returns.
RUN sed -i 's/__attribute__((interrupt("WCH-Interrupt-fast")))/__attribute__((naked))/' $SDK/BLE/HAL/RTC.c $SDK/SRC/StdPeriphDriver/CH57x_sys.c \
 && sed -i 's/^    RTCTigFlag = 1;/    RTCTigFlag = 1; __asm__ volatile("mret");/' $SDK/BLE/HAL/RTC.c

# The kit is written for Windows, where file names ignore capitals. These links give the names that the sources ask for.
RUN ln -s config.h $SDK/BLE/HAL/include/CONFIG.h && ln -s CH57xBLE_LIB.h $SDK/BLE/LIB/CH57xBLE_LIB.H

WORKDIR /work
