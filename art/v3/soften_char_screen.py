import sys, numpy as np, cv2
src, out, amp, cell = sys.argv[1], sys.argv[2], float(sys.argv[3]), int(sys.argv[4])
im = cv2.imread(src).astype(np.float32)
h, w = im.shape[:2]
rng = np.random.default_rng(7)
def noise(c):
    n = rng.standard_normal((h // c + 2, w // c + 2)).astype(np.float32)
    return cv2.resize(n, (w, h), interpolation=cv2.INTER_CUBIC)
im = cv2.GaussianBlur(im, (0, 0), 1.3)
# dwie skale drgania pędzla
dx = amp * noise(cell) + amp * 0.5 * noise(max(3, cell // 2))
dy = amp * noise(cell) + amp * 0.5 * noise(max(3, cell // 2))
xs, ys = np.meshgrid(np.arange(w, dtype=np.float32), np.arange(h, dtype=np.float32))
o = cv2.remap(im, xs + dx, ys + dy, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REFLECT)
o = cv2.medianBlur(np.clip(o, 0, 255).astype(np.uint8), 3).astype(np.float32)
o = cv2.GaussianBlur(o, (0, 0), 0.7)
cv2.imwrite(out, np.clip(o, 0, 255).astype(np.uint8))
