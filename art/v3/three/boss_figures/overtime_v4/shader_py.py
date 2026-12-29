"""Odpowiednik shaders/boss_smoke.gdshader w Pythonie (podglądy): im = klatka w barwach ekranu, k = px ekranu na px taśmy, z = powiększenie."""
import cv2, numpy as np
BAY = (np.array([0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5], np.float32).reshape(4, 4) + .5) / 16


def ekran(im, k, z, grain=2, steps=6, dense=1.2):
    a = im.astype(np.float32); a[..., :3] *= a[..., 3:] / 255; a = cv2.resize(a, None, fx=k, fy=k, interpolation=cv2.INTER_LINEAR); al = a[..., 3] / 255; c = a[..., :3] / np.maximum(al, 1e-3)[..., None]
    g = cv2.resize(a, (a.shape[1] // grain, a.shape[0] // grain), interpolation=cv2.INTER_AREA); h, w = g.shape[:2]; b = np.tile(BAY, (h // 4 + 1, w // 4 + 1))[:h, :w]; ga = g[..., 3] / 255; gc = g[..., :3] / np.maximum(ga, 1e-3)[..., None]
    ga = np.floor(np.minimum(ga * dense, .97) * steps + b) / steps; l = gc.max(-1) / 255; q = np.maximum(np.floor(l * 12 + np.roll(b, 2, 0)) / 12, .04); gc *= (q / np.maximum(l, .02))[..., None]
    up = lambda x: cv2.resize(x, (a.shape[1], a.shape[0]), interpolation=cv2.INTER_NEAREST); s = np.clip((al - .95) / .04, 0, 1); A = up(ga) * (1 - s) + al * s; C = up(gc) * (1 - s[..., None]) + c * s[..., None]
    o = np.uint8(np.clip(np.dstack([C, A * 255]), 0, 255)); return cv2.resize(o, None, fx=z, fy=z, interpolation=cv2.INTER_NEAREST) if z != 1 else o


def na(tlo, o, x=0, y=0):
    h, w = o.shape[:2]; a = o[..., 3:].astype(np.float32) / 255; t = tlo[y:y + h, x:x + w]; t[:] = np.uint8(t * (1 - a) + o[..., :3] * a); return tlo
