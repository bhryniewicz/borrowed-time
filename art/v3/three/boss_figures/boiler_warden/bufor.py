#!/usr/bin/env python3
"""Bufory klatek (f32, ok. 40–50 MB na klatkę) <-> spakowane npz (float16), żeby komplet nie zajmował 2 GB.
bufor.py pakuj|wypakuj <katalog f32> <katalog npz> <taśma_klatka>     pakuj kasuje spakowane pliki f32
bufor.py brzeg <katalog klatek> <x stóp w klatce> <x stóp w taśmie> <taśma>   przycina końcówki trenu do 4 px od brzegu kadru"""
import glob, os, sys
import numpy as np
from PIL import Image
op, a, b, c, *d = sys.argv[1:]; F = [f'{a}/{c}_{k}.f32' for k in range(3)]
if op == 'pakuj':
    np.savez_compressed(f'{b}/{c}.npz', *[np.fromfile(f, np.float32).astype(np.float16) for f in F])
    for f in F: os.remove(f)
elif op == 'wypakuj':
    with np.load(f'{b}/{c}.npz') as z: [z[f'arr_{k}'].astype(np.float32).tofile(f) for k, f in enumerate(F)]
else:
    for p in glob.glob(f'{a}/{d[0]}_*.png'):
        m = np.asarray(Image.open(p)).copy(); m[:, :int(b) - int(c) + 4] = 0; Image.fromarray(m).save(p)
