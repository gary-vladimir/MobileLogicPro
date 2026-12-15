# Builds the firmware inside the Docker image of this folder. SDK is the kit of the chip maker in the image.
# APP is the folder with the application sources. The default is the firmware of the pedal. APP=$(SDK)/BLE/Peripheral builds the Bluetooth example of the kit.
# The options and the order of the files are those of the project files of the kit.
# DEFINES=-DDEBUG=1 adds the text output on the serial pin TX, as in the build of the chip maker.
APP ?= pedal
OUT ?= build
DEFINES ?=
# The compiler runs in the output folder, so the path of the application must be complete.
override APP := $(abspath $(APP))

CROSS = riscv-none-embed-
SOURCES = $(sort $(wildcard $(SDK)/SRC/StdPeriphDriver/*.c)) $(SDK)/SRC/Startup/startup_CH573.S $(SDK)/SRC/RVMSIS/core_riscv.c \
          $(sort $(wildcard $(APP)/Profile/*.c)) $(sort $(wildcard $(SDK)/BLE/HAL/*.c)) $(sort $(wildcard $(APP)/APP/*.c))
OBJECTS = $(addprefix $(OUT)/obj/,$(addsuffix .o,$(basename $(notdir $(SOURCES)))))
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
	$(CROSS)gcc $(OBJECTS) $(LDFLAGS) -o $(OUT)/firmware.elf
	$(CROSS)objcopy -O binary $(OUT)/firmware.elf $@
	$(CROSS)size $(OUT)/firmware.elf
