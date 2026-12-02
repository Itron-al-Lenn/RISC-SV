#include <stdint.h>

// MMIO base addresses from top-level
#define GPIO_BASE 0x40000000
#define LEDS_ADDR (GPIO_BASE + 0x4)

// Pointer to MMIO LED register
volatile uint32_t* leds = (volatile uint32_t*)LEDS_ADDR;

// Simple delay function
void delay(volatile int count) {
    while (count--) {
        __asm__ volatile("nop");
    }
}

int main(void) {
    uint32_t pattern = 0x1;  // Start with LED0 on

    while (1) {
        *leds = pattern;       // Output pattern to LEDs
        delay(16666667);       // Simple busy-wait delay

        // Rotate pattern left
        pattern <<= 1;
        if (pattern > 0x3FF) { // Only 10 LEDs
            pattern = 0x1;
        }
    }

    return 0;
}
