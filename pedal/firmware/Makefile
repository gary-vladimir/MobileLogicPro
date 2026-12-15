# Builds the firmware inside the Docker image of this folder. SDK is the kit of the chip maker in the image.
# APP is the folder with the application sources. The default is the Bluetooth example of the kit, without changes.
# The options are the options of the project files of the kit. DEFINES=-DDEBUG=1 adds the text output on the serial pin TX.
APP ?= $(SDK)/BLE/Peripheral
OUT ?= build
DEFINES ?=

CROSS = riscv-none-embed-
SOURCES = $(wildcard $(SDK)/SRC/StdPeriphDriver/*.c) $(SDK)/SRC/RVMSIS/core_riscv.c $(SDK)/SRC/Startup/startup_CH573.S \
          $(wildcard $(SDK)/BLE/HAL/*.c) $(wildcard $(APP)/APP/*.c) $(wildcard $(APP)/Profile/*.c)
INCLUDES = -I$(SDK)/SRC/StdPeriphDriver/inc -I$(SDK)/SRC/RVMSIS -I$(SDK)/BLE/HAL/include -I$(SDK)/BLE/LIB \
           -I$(APP)/APP/include -I$(APP)/Profile/include
ARCH = -march=rv32imac -mabi=ilp32 -mcmodel=medany -msmall-data-limit=8 -mno-save-restore
CFLAGS = $(ARCH) -Os -std=gnu99 -fmessage-length=0 -fsigned-char -ffunction-sections -fdata-sections -fno-common \
         $(DEFINES) $(INCLUDES)
LDFLAGS = $(ARCH) -nostartfiles -T $(SDK)/SRC/Ld/Link.ld -Wl,--gc-sections -Wl,--print-memory-usage \
          --specs=nano.specs --specs=nosys.specs -L$(SDK)/SRC/StdPeriphDriver -L$(SDK)/BLE/LIB -lISP573 -lCH57xBLE

$(OUT)/firmware.bin: $(SOURCES)
	rm -rf $(OUT)/obj && mkdir -p $(OUT)/obj
	cd $(OUT)/obj && $(CROSS)gcc $(CFLAGS) -c $(SOURCES)
	$(CROSS)gcc $(OUT)/obj/*.o $(LDFLAGS) -o $(OUT)/firmware.elf
	$(CROSS)objcopy -O binary $(OUT)/firmware.elf $@
	$(CROSS)size $(OUT)/firmware.elf
