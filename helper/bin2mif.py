#!/usr/bin/env python3
import sys

with open(sys.argv[1], "rb") as f:
    data = f.read()

# Pad to 16KB
data += b"\x00" * (16384 - len(data))

print("DEPTH = 4096;")
print("WIDTH = 32;")
print("ADDRESS_RADIX = HEX;")
print("DATA_RADIX = HEX;")
print("CONTENT")
print("BEGIN")

for i in range(0, len(data), 4):
    word = int.from_bytes(data[i : i + 4], "little")
    print(f"{i // 4:03X} : {word:08X};")

print("END;")
