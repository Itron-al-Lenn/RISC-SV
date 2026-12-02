// Initialized data in .data section (will be copied from ROM to RAM)
int global_initialized = 0x12345678;
int global_array[3] = {0xAA, 0xBB, 0xCC};

// Uninitialized data in .bss section (should be zeroed)
int global_uninitialized;
int global_bss_array[4];

// Read-only data in .rodata section (stays in ROM)
const int constant_value = 0xDEADBEEF;

// Volatile MMIO pointer for output
#define MMIO_BASE 0x40000000
volatile unsigned int* mmio_output = (volatile unsigned int*)MMIO_BASE;

// Helper function to write to MMIO
void write_mmio(unsigned int value) {
    *mmio_output = value;
}

int main(void) {
    // Test 1: Check that .data was copied correctly from ROM to RAM
    // Signal: 0x1000_0001 if global_initialized is correct
    if (global_initialized == 0x12345678) {
        write_mmio(0x10000001);
    } else {
        write_mmio(0xE0000001);  // Error
    }

    // Test 2: Check array data was copied
    // Signal: 0x1000_0002 if array values are correct
    if (global_array[0] == 0xAA &&
        global_array[1] == 0xBB &&
        global_array[2] == 0xCC) {
        write_mmio(0x10000002);
    } else {
        write_mmio(0xE0000002);  // Error
    }

    // Test 3: Check that .bss was zeroed
    // Signal: 0x1000_0003 if bss is zeroed
    if (global_uninitialized == 0 &&
        global_bss_array[0] == 0 &&
        global_bss_array[1] == 0 &&
        global_bss_array[2] == 0 &&
        global_bss_array[3] == 0) {
        write_mmio(0x10000003);
    } else {
        write_mmio(0xE0000003);  // Error
    }

    // Test 4: Check that we can read from .rodata
    // Signal: 0x1000_0004 if rodata is accessible
    if (constant_value == 0xDEADBEEF) {
        write_mmio(0x10000004);
    } else {
        write_mmio(0xE0000004);  // Error
    }

    // Test 5: Check that we can modify .data in RAM
    global_initialized = 0x87654321;
    global_array[1] = 0xFF;

    // Signal: 0x1000_0005 if modifications worked
    if (global_initialized == 0x87654321 && global_array[1] == 0xFF) {
        write_mmio(0x10000005);
    } else {
        write_mmio(0xE0000005);  // Error
    }

    // Test 6: Check that we can write to .bss
    global_uninitialized = 0x11223344;
    global_bss_array[2] = 0x55667788;

    // Signal: 0x1000_0006 if bss writes worked
    if (global_uninitialized == 0x11223344 &&
        global_bss_array[2] == 0x55667788) {
        write_mmio(0x10000006);
    } else {
        write_mmio(0xE0000006);  // Error
    }

    // Test 7: Check stack works by using local variables
    int stack_var1 = 0xABCD;
    int stack_var2 = 0x1234;
    int stack_sum = stack_var1 + stack_var2;

    // Signal: 0x1000_0007 if stack operations worked
    if (stack_sum == 0xBE01) {
        write_mmio(0x10000007);
    } else {
        write_mmio(0xE0000007);  // Error
    }

    // Final success signal
    write_mmio(0xF000000F);

    return 0;
}
