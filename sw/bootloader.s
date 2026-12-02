.section .text._start
.global _start
_start:
    /* Copy .data from ROM to RAM */
    la   t0, __data_rom_start
    la   t1, __data_ram_start
    la   t2, __data_ram_end
copy_loop:
    bgeu t1, t2, zero_bss
    lw   t3, 0(t0)
    sw   t3, 0(t1)
    addi t0, t0, 4
    addi t1, t1, 4
    j    copy_loop

zero_bss:
    /* Zero out .bss section */
    la   t0, __bss_start
    la   t1, __bss_end
zero_loop:
    bgeu t0, t1, init_stack
    sw   zero, 0(t0)
    addi t0, t0, 4
    j    zero_loop

init_stack:
    /* Initialize stack pointer */
    la   sp, __stack_top

    /* Jump to main program */
    call main

halt:
    /* Infinite loop after main returns */
    j    halt
