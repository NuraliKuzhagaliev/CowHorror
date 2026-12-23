#!/usr/bin/env python3
"""A slow line for two copies of the game on one computer (not shipped).

    python tools/qa/lag_proxy.py LISTEN_PORT HOST_PORT [one_way_ms=80] [jitter_ms=20] [seconds=600]

The joining copy connects to LISTEN_PORT; every packet reaches the other side late, as between two homes. Real ways of
going wrong at a change of place (a pose on the way while the host moves the team) show only with a delay.
"""

import heapq
import random
import selectors
import socket
import sys
import time


def main() -> None:
    listen, target = int(sys.argv[1]), ("127.0.0.1", int(sys.argv[2]))
    delay = float(sys.argv[3]) / 1000.0 if len(sys.argv) > 3 else 0.08
    jitter = float(sys.argv[4]) / 1000.0 if len(sys.argv) > 4 else 0.02
    until = time.monotonic() + (float(sys.argv[5]) if len(sys.argv) > 5 else 600.0)
    front = _socket(("127.0.0.1", listen))
    pick = selectors.DefaultSelector()
    pick.register(front, selectors.EVENT_READ, None)
    backs: dict[tuple, socket.socket] = {}
    queue: list[tuple[float, int, bytes, socket.socket, tuple]] = []
    number = 0
    while time.monotonic() < until:
        for key, _ in pick.select(max(0.0, min(0.005, queue[0][0] - time.monotonic())) if queue else 0.005):
            sock = key.fileobj
            try:
                data, sender = sock.recvfrom(65535)
            except ConnectionResetError:
                continue
            if key.data is None:
                if sender not in backs:
                    backs[sender] = _socket(("127.0.0.1", 0))
                    pick.register(backs[sender], selectors.EVENT_READ, sender)
                out, to = backs[sender], target
            else:
                out, to = front, key.data
            number += 1
            heapq.heappush(queue, (time.monotonic() + delay + random.uniform(0.0, jitter), number, data, out, to))
        while queue and queue[0][0] <= time.monotonic():
            _, _, data, out, to = heapq.heappop(queue)
            out.sendto(data, to)


def _socket(address: tuple[str, int]) -> socket.socket:
    made = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    made.bind(address)
    made.setblocking(False)
    return made


if __name__ == "__main__":
    main()
