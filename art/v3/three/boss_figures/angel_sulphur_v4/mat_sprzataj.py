"""Matowe klatki Anioła Siarki, po _mat/tasmy.py, przed --gra: python3 mat_sprzataj.py <wynik>
Usuwa pojedyncze piksele (uśpione ziarnka żaru) i – gdy ciało już leży – płaskie skrawki szaty wciśniętej w posadzkę (poniżej DOL)."""
import glob
import os
import sys

import cv2
import numpy as np
from PIL import Image

DOL, LEZY = 489, 14                                                        # px kadru (stopy 484), klatka die od której szata jest wciśnięta
for f in sorted(glob.glob(sys.argv[1] + '/kl/*.png')):
    a, (t, i) = np.asarray(Image.open(f)).copy(), os.path.basename(f)[:-4].split('_')
    if t == 'die' and int(i) >= LEZY:
        a[DOL:] = 0
        a[DOL - 2:DOL, :, :3] = a[a[..., 3] > 200][:, :3].min(0)            # cięcie zamyka kontur
    n, lab, st, _ = cv2.connectedComponentsWithStats((a[..., 3] > 8).astype(np.uint8), connectivity=8)
    a[np.isin(lab, [k for k in range(1, n) if st[k, 4] < 6])] = 0
    Image.fromarray(a).save(f)
