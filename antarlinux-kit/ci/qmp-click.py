"""Send pointer input to this CI guest's USB tablet, not to a live desktop."""
import json
import socket
import sys
import time

path, frame, x, y, count = sys.argv[1:]
with open(frame, "rb") as image:
    assert image.readline().strip() == b"P6"
    width, height = map(int, image.readline().split())
assert (width, height) == (1280, 800), "pointer targets require the baseline resolution"
x, y = int(x), int(y)
with socket.socket(socket.AF_UNIX) as qmp:
    qmp.settimeout(8)
    qmp.connect(path)
    with qmp.makefile("rb") as incoming:
        json.loads(incoming.readline())

        def cmd(name, args=None):
            data = {"execute": name}
            if args is not None:
                data["arguments"] = args
            qmp.sendall(json.dumps(data).encode() + b"\n")
            while True:
                line = incoming.readline()
                if not line:
                    raise EOFError("QEMU closed the monitor connection")
                reply = json.loads(line)
                if "error" in reply:
                    raise RuntimeError(reply["error"])
                if "return" in reply:
                    return

        cmd("qmp_capabilities")

        def send(*events):
            cmd("input-send-event", {"events": events})

        send(*({"type": "abs", "data": {"axis": axis, "value": round(pixel * 32767 / (dimension - 1))}}
               for axis, pixel, dimension in (("x", x, width), ("y", y, height))))
        time.sleep(0.4)
        for _ in range(int(count)):
            for down in (True, False):
                send({"type": "btn", "data": {"down": down, "button": "left"}})
                time.sleep(0.08)
