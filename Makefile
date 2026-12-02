# Toolchain
PREFIX = riscv32-unknown-elf-
CC = $(PREFIX)gcc
AS = $(PREFIX)as
LD = $(PREFIX)ld
OBJCOPY = $(PREFIX)objcopy
OBJDUMP = $(PREFIX)objdump
NM = $(PREFIX)nm
SIZE = $(PREFIX)size

# Directories
BUILD_DIR = build
SW_DIR = sw

# Flags
CFLAGS = -march=rv32i -mabi=ilp32 -nostdlib -nostartfiles -ffreestanding -O2 -Wall
ASFLAGS = -march=rv32i -mabi=ilp32
LDFLAGS = -T $(SW_DIR)/linker.ld -nostdlib

# Bootloader source
BOOTLOADER_S = $(SW_DIR)/bootloader.s
BOOTLOADER_O = $(BUILD_DIR)/bootloader.o

# Automatically find all C programs in sw/
C_PROGRAMS = $(wildcard $(SW_DIR)/*.c)
PROGRAM_NAMES = $(patsubst $(SW_DIR)/%.c,%,$(C_PROGRAMS))

# Output files
ELFS = $(addprefix $(BUILD_DIR)/,$(PROGRAM_NAMES:=.elf))
BINS = $(addprefix $(BUILD_DIR)/,$(PROGRAM_NAMES:=.bin))
HEXS = $(addprefix $(BUILD_DIR)/,$(PROGRAM_NAMES:=.hex))
DUMPS = $(addprefix $(BUILD_DIR)/,$(PROGRAM_NAMES:=.dump))

.PHONY: all clean dump info

all: $(ELFS)

# Create build directory
$(BUILD_DIR):
	mkdir -p $(BUILD_DIR)

# Assemble bootloader
$(BOOTLOADER_O): $(BOOTLOADER_S) | $(BUILD_DIR)
	$(AS) $(ASFLAGS) -o $@ $<

# Compile C programs and link with bootloader
$(BUILD_DIR)/%.elf: $(SW_DIR)/%.c $(BOOTLOADER_O) | $(BUILD_DIR)
	$(CC) $(CFLAGS) -c -o $(BUILD_DIR)/$*.o $<
	$(LD) $(LDFLAGS) -o $@ $(BOOTLOADER_O) $(BUILD_DIR)/$*.o
	$(OBJCOPY) -O binary $@ $(BUILD_DIR)/$*.bin
	$(OBJCOPY) -O verilog --verilog-data-width 4 $@ $(BUILD_DIR)/$*.hex
	$(OBJDUMP) -D $@ > $(BUILD_DIR)/$*.dump

dump: $(DUMPS)
	@for f in $^; do echo "=== $$f ==="; cat $$f; done

clean:
	rm -rf $(BUILD_DIR)

info: $(ELFS)
	@for elf in $^; do \
		echo "=== Info for $$elf ==="; \
		echo "--- Memory Layout ---"; \
		$(NM) -n $$elf | grep -E "(__data_rom_start|__data_ram_start|__data_ram_end|__bss_start|__bss_end|__stack_top|_start|main)"; \
		echo ""; \
		echo "--- Section Sizes ---"; \
		$(SIZE) $$elf; \
		echo ""; \
		echo "--- Section Headers ---"; \
		$(OBJDUMP) -h $$elf; \
		echo ""; \
	done
