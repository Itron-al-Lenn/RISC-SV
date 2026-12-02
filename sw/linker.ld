MEMORY
{
    ROM (rx)  : ORIGIN = 0x00000000, LENGTH = 16K
    RAM (rwx) : ORIGIN = 0x10000000, LENGTH = 16K
}

/* Entry point */
ENTRY(_start)

/* Stack size configuration */
__stack_size = 4K;

SECTIONS
{
    /* ROM Sections */
    .text : ALIGN(4)
    {
        *(.text._start)         /* Bootloader first */
        *(.text*)               /* All code sections */
        *(.rodata*)             /* Read-only data */
        . = ALIGN(4);
    } > ROM

    /* Store the end of ROM text for reference */
    __text_end = .;

    /* .data section stored in ROM but executed from RAM */
    .data : ALIGN(4)
    {
        __data_rom_start = LOADADDR(.data);
        __data_ram_start = .;
        *(.data*)
        *(.sdata*)
        . = ALIGN(4);
        __data_ram_end = .;
    } > RAM AT > ROM

    /* .bss section in RAM (zero-initialized) */
    .bss (NOLOAD) : ALIGN(4)
    {
        __bss_start = .;
        *(.bss*)
        *(.sbss*)
        *(COMMON)
        . = ALIGN(4);
        __bss_end = .;
    } > RAM

    /* Stack grows downward from top of RAM */
    .stack (NOLOAD) : ALIGN(16)
    {
        . = . + __stack_size;
        __stack_top = .;
    } > RAM

    /* Heap (optional, between bss and stack) */
    .heap (NOLOAD) : ALIGN(4)
    {
        __heap_start = .;
        . = ORIGIN(RAM) + LENGTH(RAM) - __stack_size;
        __heap_end = .;
    } > RAM

    /* Discard unnecessary sections */
    /DISCARD/ :
    {
        *(.comment)
        *(.eh_frame)
        *(.note*)
    }
}

/* Provide symbols for runtime checks */
__rom_start = ORIGIN(ROM);
__rom_end = ORIGIN(ROM) + LENGTH(ROM);
__ram_start = ORIGIN(RAM);
__ram_end = ORIGIN(RAM) + LENGTH(RAM);
