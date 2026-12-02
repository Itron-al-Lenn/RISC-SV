from test.util import PROJ_PATH, runner

INSTRUCTION_FILE = PROJ_PATH / "test" / "instructions" / "bootloader.hex"


def test_bootloader():
    runner(
        "system",
        instruction_file=INSTRUCTION_FILE,
        test_module="test.bootloader.test",
        clean=True,
    )
