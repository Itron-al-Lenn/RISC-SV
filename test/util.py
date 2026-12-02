import os
from pathlib import Path

from cocotb_tools.runner import get_runner
from cocotb.triggers import RisingEdge

PROJ_PATH = Path(os.path.dirname(__file__)).parent
RAM_BASE = 0x1000_0000


def runner(
    feature: str,
    instruction_file: Path | None = None,
    parameters: list[tuple[str, str, str]] | None = None,
    clean: bool = True,
    test_module: str | None = None,
):
    if test_module is None:
        test_module = f"test.test_{feature}"
    src_path = PROJ_PATH / "src"
    sources = list(src_path.rglob("*.v")) + list(src_path.rglob("*.sv"))
    sources.sort(key=lambda f: 0 if f.name == "types.sv" else 1)

    passed_parameters = {}
    build_args = ["-DSIMULATION"]
    plusargs = []

    if instruction_file is not None:
        plusargs.append(f"+INIT_FILE={str(instruction_file.resolve())}")

    if parameters:
        for feature, name, value in parameters:
            passed_parameters[f"{feature}.{name}"] = value

    runner = get_runner("icarus")
    runner.build(
        build_dir=".sim_build",
        waves=True,
        sources=sources,
        hdl_toplevel=feature,
        clean=clean,
        parameters=passed_parameters,
        build_args=build_args,
    )
    runner.test(
        waves=True,
        hdl_toplevel=feature,
        test_module=test_module,
        plusargs=plusargs,
    )


def check_reg(dut, reg_num: int, expected_value: int):
    value = int(dut.cpu_core.registers.register.value[reg_num])
    assert value == expected_value, (
        f"Register x{reg_num} should be {expected_value:08X}, got {value:08X}"
    )


def check_ram(dut, address: int, expected_value: int):
    local_addr = address - RAM_BASE

    ram = dut.data_memory.mem.value

    value = (
        int(ram[local_addr + 0])
        | (int(ram[local_addr + 1]) << 8)
        | (int(ram[local_addr + 2]) << 16)
        | (int(ram[local_addr + 3]) << 24)
    )

    assert value == expected_value, (
        f"RAM at {address:08X} ({local_addr:04X} local) "
        f"should be {expected_value:08X}, got {value:08X}"
    )


def to_signed32(val):
    return val if val < 0x80000000 else val - 0x100000000


def count_lines(filename):
    with open(filename, "r") as f:
        return sum(1 for _ in f)


LOAD_OPCODE = 0b0000011


def count_loads(filename):
    """Loads take two cycles (they stall one cycle for the registered memory read)."""
    with open(filename, "r") as f:
        words = [w for line in f for w in line.split() if not w.startswith("@")]
    return sum(1 for w in words if int(w, 16) & 0x7F == LOAD_OPCODE)


async def run_till_end(dut, instruction_file, extra_cycles=2):
    num_instructions = count_lines(instruction_file)
    num_cycles = num_instructions + count_loads(instruction_file) + extra_cycles
    for _ in range(num_cycles):
        await RisingEdge(dut.clock_i)
