"""Oczy Żelaznego Palacza oświetlają twarz wokół: dwa płaskie stopnie, gasną razem z paleniskiem (bordo, 2.01.2027)."""
import numpy as np

import mat_look as L

BLASK, BARWA = ((11, .24), (5, .46)), '#e8823a'                            # promień [px taśmy], siła


def farba(img, b, grupy, hx):
    k = grupy['oczy'].astype(np.float32)
    if not k.any():
        return img
    on = (b['part'] > 0) & ~grupy['oczy'] & ~grupy['ogien']
    for px, s in BLASK:
        a = L.cv2.dilate(k, L.disk(int(px * b['K'])))
        a = (L.blur(a, .5 * b['K']) * s * min(1., b['HEAT']) * on)[..., None]
        img = img * (1 - a) + hx(BARWA) * a
    return img
