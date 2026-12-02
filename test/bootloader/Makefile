# Makefile for building bootloader test program

# Toolchain
PREFIX = riscv32-unknown-elf-
CC = $(PREFIX)gcc
AS = $(PREFIX)as
LD = $(PREFIX)ld
OBJCOPY = $(PREFIX)objcopy
OBJDUMP = $(PREFIX)objdump

# Directories
BUILD_DIR = ../../build
SW_DIR = ../../sw

# Flags
CFLAGS = -march=rv32i -mabi=ilp32 -nostdlib -nostartfiles -ffreestanding -O2 -Wall
ASFLAGS = -march=rv32i -mabi=ilp32
LDFLAGS = -T $(SW_DIR)/linker.ld -nostdlib

# Source files
BOOTLOADER_S = $(SW_DIR)/bootloader.s
TEST_C = test_bootloader.c
LINKER_LD = $(SW_DIR)/linker.ld

# Output files (in build directory)
OUTPUT_ELF = $(BUILD_DIR)/bootloader_test.elf
OUTPUT_BIN = $(BUILD_DIR)/bootloader_test.bin
OUTPUT_HEX = $(BUILD_DIR)/bootloader_test.hex
OUTPUT_DUMP = $(BUILD_DIR)/bootloader_test.dump

# Object files (in build directory)
BOOTLOADER_O = $(BUILD_DIR)/bootloader.o
TEST_O = $(BUILD_DIR)/test_bootloader.o

.PHONY: all clean dump

all: $(BUILD_DIR) $(OUTPUT_HEX) $(OUTPUT_DUMP)

# Create build directory if it doesn't exist
$(BUILD_DIR):
	mkdir -p $(BUILD_DIR)

# Assemble bootloader
$(BOOTLOADER_O): $(BOOTLOADER_S) | $(BUILD_DIR)
	$(AS) $(ASFLAGS) -o $@ $<

# Compile C program
$(TEST_O): $(TEST_C) | $(BUILD_DIR)
	$(CC) $(CFLAGS) -c -o $@ $<

# Link everything together
$(OUTPUT_ELF): $(BOOTLOADER_O) $(TEST_O) $(LINKER_LD)
	$(LD) $(LDFLAGS) -o $@ $(BOOTLOADER_O) $(TEST_O)

# Create binary
$(OUTPUT_BIN): $(OUTPUT_ELF)
	$(OBJCOPY) -O binary $< $@

# Create hex file for simulation
$(OUTPUT_HEX): $(OUTPUT_ELF)
	$(OBJCOPY) -O verilog --verilog-data-width 4 $< $@
	@cp $@ ../instructions/bootloader.hex

# Create disassembly for debugging
$(OUTPUT_DUMP): $(OUTPUT_ELF)
	$(OBJDUMP) -D $< > $@

dump: $(OUTPUT_DUMP)
	@cat $(OUTPUT_DUMP)

clean:
	rm -f $(BUILD_DIR)/bootloader.o $(BUILD_DIR)/test_bootloader.o
	rm -f $(OUTPUT_ELF) $(OUTPUT_BIN) $(OUTPUT_HEX) $(OUTPUT_DUMP)

# Print memory layout information
info: $(OUTPUT_ELF)
	@echo "=== Memory Layout ==="
	@$(PREFIX)nm -n $(OUTPUT_ELF) | grep -E "(__data_rom_start|__data_ram_start|__data_ram_end|__bss_start|__bss_end|__stack_top|_start|main)"
	@echo ""
	@echo "=== Section Sizes ==="
	@$(PREFIX)size $(OUTPUT_ELF)
	@echo ""
	@echo "=== Section Headers ==="
	@$(PREFIX)objdump -h $(OUTPUT_ELF)
