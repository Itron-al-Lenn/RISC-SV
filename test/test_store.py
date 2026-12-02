from test.util import PROJ_PATH, check_ram, run_till_end, runner

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge

INSTRUCTION_FILE = PROJ_PATH / "test" / "instructions" / "store.hex"
RAM_BASE = 0x1000_0000


def test_cpu_shift():
    runner(
        "system",
        instruction_file=INSTRUCTION_FILE,
        test_module="test.test_store",
    )


@cocotb.test()
async def cpu(dut):
    # Setup clock
    clock = Clock(dut.clock_i, 100, unit="ns")
    cocotb.start_soon(clock.start())

    # Reset the CPU
    dut.reset_i.value = 1
    await RisingEdge(dut.clock_i)
    await RisingEdge(dut.clock_i)
    dut.reset_i.value = 0

    await run_till_end(dut, INSTRUCTION_FILE)
    await RisingEdge(dut.clock_i)
    await RisingEdge(dut.clock_i)

    check_ram(dut, RAM_BASE + 0x204, 0x00005678)
    check_ram(dut, RAM_BASE + 0x208, 0x00000078)
    check_ram(dut, RAM_BASE + 0x20C, 0x34567878)
    check_ram(dut, RAM_BASE + 0x210, 0x00000012)
