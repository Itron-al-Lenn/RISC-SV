prefix := env("PREFIX", "riscv32-none-elf-")

# Directories
build_dir := "build"
sw_dir := "sw"

# Flags
cflags := "-march=rv32i -mabi=ilp32 -nostdlib -nostartfiles -ffreestanding -O2 -Wall"
asflags := "-march=rv32i -mabi=ilp32"
ldflags := "-T " + sw_dir + "/linker.ld -nostdlib"

# Build every C program in sw/
default: build

# Build every C program in sw/
build: bootloader
    #!/usr/bin/env bash
    set -euo pipefail
    for src in {{ sw_dir }}/*.c; do
        {{ just_executable() }} --justfile {{ justfile() }} _link "$(basename "$src" .c)" "$src"
    done

# Build one program from sw/<name>.c
program name: bootloader (_link name sw_dir / name + ".c")

# Rebuild test/instructions/bootloader.hex from test/bootloader/test_bootloader.c
bootloader-test: bootloader (_link "bootloader_test" "test/bootloader/test_bootloader.c")
    cp {{ build_dir }}/bootloader_test.hex test/instructions/bootloader.hex

# Assemble the bootloader
bootloader:
    @mkdir -p {{ build_dir }}
    {{ prefix }}as {{ asflags }} -o {{ build_dir }}/bootloader.o {{ sw_dir }}/bootloader.s

[private]
_link name src:
    {{ prefix }}gcc {{ cflags }} -c -o {{ build_dir }}/{{ name }}.o {{ src }}
    {{ prefix }}ld {{ ldflags }} -o {{ build_dir }}/{{ name }}.elf {{ build_dir }}/bootloader.o {{ build_dir }}/{{ name }}.o
    {{ prefix }}objcopy -O binary {{ build_dir }}/{{ name }}.elf {{ build_dir }}/{{ name }}.bin
    {{ prefix }}objcopy -O verilog --verilog-data-width 4 {{ build_dir }}/{{ name }}.elf {{ build_dir }}/{{ name }}.hex
    {{ prefix }}objdump -D {{ build_dir }}/{{ name }}.elf > {{ build_dir }}/{{ name }}.dump

# Print the disassembly of every program
dump: build
    #!/usr/bin/env bash
    set -euo pipefail
    for f in {{ build_dir }}/*.dump; do
        echo "=== $f ==="
        cat "$f"
    done

# Show memory layout and section sizes of every program
info: build
    #!/usr/bin/env bash
    set -euo pipefail
    for elf in {{ build_dir }}/*.elf; do
        echo "=== Info for $elf ==="
        echo "--- Memory Layout ---"
        {{ prefix }}nm -n "$elf" | grep -E "(__data_rom_start|__data_ram_start|__data_ram_end|__bss_start|__bss_end|__stack_top|_start|main)" || true
        echo
        echo "--- Section Sizes ---"
        {{ prefix }}size "$elf"
        echo
        echo "--- Section Headers ---"
        {{ prefix }}objdump -h "$elf"
        echo
    done

# Run the cocotb test suite (extra arguments go to pytest)
test *args:
    pytest {{ args }}

# Remove build output
clean:
    rm -rf {{ build_dir }}
