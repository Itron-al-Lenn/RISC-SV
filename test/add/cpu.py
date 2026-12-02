from test.util import check_reg

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge


@cocotb.test()
async def apu(dut):
    # Setup clock
    clock = Clock(dut.clock_i, 10, unit="ns")
    cocotb.start_soon(clock.start())

    # Reset the CPU
    dut.reset_i.value = 1
    await RisingEdge(dut.clock_i)
    await RisingEdge(dut.clock_i)
    dut.reset_i.value = 0

    # Run for 6 clock cycles (more than enough for our 4 instructions)
    for _ in range(5):
        await RisingEdge(dut.clock_i)

    check_reg(dut, 1, 10)
    check_reg(dut, 2, 15)
    check_reg(dut, 3, 25)
    check_reg(dut, 4, 15)
