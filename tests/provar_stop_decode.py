# R52 uses the exact same write event as CMD_START.
# Exhaust old opcode, incoming byte, reset, selected write, enable.
checks=0
for old in range(16):
    for data in range(256):
        for reset in (0,1):
            for write in (0,1):
                for enabled in (0,1):
                    op = 0 if reset else data>>4 if write else old
                    start = not reset and write and enabled
                    stop_new = not reset and write and enabled and data>>4==0
                    assert stop_new == (start and op==0)
                    checks += 1
print(f"PASS STOP_DECODE model cases={checks}")
