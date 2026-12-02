from test.util import runner

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge, Timer


def test_reg_file():
    runner("reg_file")


@cocotb.test()
async def reg_file_basic(dut):
    # Create a clock with 10ns period
    clock = Clock(dut.clock_i, 10, unit="ns")
    cocotb.start_soon(clock.start())

    # Initialize inputs
    dut.wr_enable_i.value = 0
    dut.rd_address_i.value = 0
    dut.rs1_address_i.value = 0
    dut.rs2_address_i.value = 0
    dut.rd_data_i.value = 0

    for _ in range(2):
        await RisingEdge(dut.clock_i)

    # Write to register 1 and read it back
    dut.wr_enable_i.value = 1
    dut.rd_address_i.value = 1
    dut.rd_data_i.value = 0xABCD1234
    await RisingEdge(dut.clock_i)

    dut.wr_enable_i.value = 0
    dut.rs1_address_i.value = 1
    await Timer(1, unit="ns")  # Small delay for combinational read
    assert int(dut.rs1_data_o.value) == 0xABCD1234, (
        f"TC1 Failed: rs1_data_o=0x{int(dut.rs1_data.value):x}, expected=0xABCD1234"
    )

    # Try writing to register 0 (should remain 0)
    dut.wr_enable_i.value = 1
    dut.rd_address_i.value = 0
    dut.rd_data_i.value_i = 0x12345678
    await RisingEdge(dut.clock_i)

    dut.wr_enable_i.value = 0
    dut.rs1_address_i.value = 0
    await Timer(1, unit="ns")
    assert int(dut.rs1_data_o.value) == 0, (
        f"TC2 Failed: rs1_data_o=0x{int(dut.rs1_data.value):x}, expected=0x0"
    )

    # Write multiple registers and read using both ports
    dut.wr_enable_i.value = 1
    dut.rd_address_i.value = 2
    dut.rd_data_i.value = 0xAAAA5555
    await RisingEdge(dut.clock_i)

    dut.rd_address_i.value = 3
    dut.rd_data_i.value = 0x55551111
    await RisingEdge(dut.clock_i)

    dut.wr_enable_i.value = 0
    dut.rs1_address_i.value = 2
    dut.rs2_address_i.value = 3
    await Timer(1, unit="ns")
    assert int(dut.rs1_data_o.value) == 0xAAAA5555, (
        f"TC3 Failed rs1: rs1_data_o=0x{int(dut.rs1_data.value):x}, expected=0xAAAA5555"
    )
    assert int(dut.rs2_data_o.value) == 0x55551111, (
        f"TC3 Failed rs2: rs2_data_o=0x{int(dut.rs2_data.value):x}, expected=0x55551111"
    )

    # Test write enable functionality
    dut.wr_enable_i.value = 0  # Disabled
    dut.rd_address_i.value = 4
    dut.rd_data_i.value = 0xDEADBEEF
    await RisingEdge(dut.clock_i)

    dut.rs1_address_i.value = 4
    await Timer(1, unit="ns")

    if dut.rs1_data_o.value.is_resolvable:
        assert int(dut.rs1_data_o.value) != 0xDEADBEEF, (
            "TC4 Failed: Write occurred when wr_enable=0"
        )
    else:
        dut._log.info("Register 4 has undefined value, which is ok")


@cocotb.test()
async def reg_file_random_access(dut):
    for _ in range(50):
        import random

        # Setup clock
        clock = Clock(dut.clock_i, 10, unit="ns")
        cocotb.start_soon(clock.start())

        # Initialize
        dut.wr_enable_i.value = 0
        await RisingEdge(dut.clock_i)

        # Test random values to random registers (except x0)
        test_values = {}
        dut.wr_enable_i.value = 1
        for i in range(10):
            reg = random.randint(1, 31)
            value = random.randint(0, 0xFFFFFFFF)
            test_values[reg] = value

            dut.rd_address_i.value = reg
            dut.rd_data_i.value = value
            await RisingEdge(dut.clock_i)

        # Disable writes
        dut.wr_enable_i.value = 0
        await RisingEdge(dut.clock_i)

        # Read back and verify all values
        for reg, expected_value in test_values.items():
            dut.rs1_address_i.value = reg
            await Timer(1, unit="ns")
            assert int(dut.rs1_data_o.value) == expected_value, (
                f"Random test failed: reg[{reg}]=0x{int(dut.rs1_data_o.value):x}, expected=0x{expected_value:x}"
            )
