"""Grubsza obwódka `void` gotowej ikony (zadanie: "edge": N px zamiast 1; 29.12.2026 – dusza, klucz, korona)."""
import numpy as np
from PIL import Image


def edge(im, job):
    a = np.asarray(im).copy()
    for i in range(int(job.get("edge", 1)) - 1):
        on = np.pad(a[..., 3] > 0, 1)
        grow = on[:-2, 1:-1] | on[2:, 1:-1] | on[1:-1, :-2] | on[1:-1, 2:]
        if i % 2:  # co drugi krok także po skosie – róg zaokrąglony, nie romb
            grow |= on[:-2, :-2] | on[2:, 2:] | on[:-2, 2:] | on[2:, :-2]
        a[grow & (a[..., 3] == 0)] = (*VOID, 255)
    return Image.fromarray(a, "RGBA")


VOID = (0x1b, 0x1a, 0x1d)
