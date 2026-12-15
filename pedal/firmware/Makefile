# Builds the firmware inside the Docker image of this folder. SDK is the kit of the chip maker in the image.
# APP is the folder with the application sources. The default is the Bluetooth example of the kit, without changes.
APP ?= $(SDK)/BLE/Peripheral
OUT ?= build

CROSS = riscv64-unknown-elf-
SOURCES = $(wildcard $(SDK)/SRC/StdPeriphDriver/*.c) $(SDK)/SRC/RVMSIS/core_riscv.c $(SDK)/SRC/Startup/startup_CH573.S \
          $(wildcard $(SDK)/BLE/HAL/*.c) $(wildcard $(APP)/APP/*.c) $(wildcard $(APP)/Profile/*.c)
INCLUDES = -I$(SDK)/SRC/StdPeriphDriver/inc -I$(SDK)/SRC/RVMSIS -I$(SDK)/BLE/HAL/include -I$(SDK)/BLE/LIB \
           -I$(APP)/APP/include -I$(APP)/Profile/include
# The compiler needs the two extension names to accept the instructions of the kit.
# The linker needs the plain name to find its support libraries for this chip.
COMPILE_ARCH = -march=rv32imac_zicsr_zifencei -mabi=ilp32
LINK_ARCH = -march=rv32imac -mabi=ilp32
CFLAGS = $(COMPILE_ARCH) -msmall-data-limit=8 -mno-save-restore --specs=picolibc.specs -Os -std=gnu99 \
         -fsigned-char -ffunction-sections -fdata-sections -fno-common $(INCLUDES)
LDFLAGS = $(LINK_ARCH) --specs=picolibc.specs -nostartfiles -T $(SDK)/SRC/Ld/Link.ld -Wl,--gc-sections \
          -Wl,--print-memory-usage -L$(SDK)/SRC/StdPeriphDriver -L$(SDK)/BLE/LIB -lISP573 -lCH57xBLE

$(OUT)/firmware.bin: $(SOURCES)
	rm -rf $(OUT)/obj && mkdir -p $(OUT)/obj
	cd $(OUT)/obj && $(CROSS)gcc $(CFLAGS) -c $(SOURCES)
	$(CROSS)gcc $(OUT)/obj/*.o $(LDFLAGS) -o $(OUT)/firmware.elf
	$(CROSS)objcopy -O binary $(OUT)/firmware.elf $@
	$(CROSS)size $(OUT)/firmware.elf
