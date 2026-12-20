#!/usr/bin/env python3
"""Szeroki, niski papirus opisu w stylu papirusów Ocalonego (Grafik, 20.12.2026, ROBOCZE).

Autor (20.12.2026): opis po najechaniu na towar ma wyglądać jak papirusy po wyborze ofiary (ReelScroll –
`assets/anim/reels_scrolls/scroll_loop.png`): pergamin w plamach (bone / bone-shade / flesh / flesh-dark z ditherem
szachownicy), postrzępione boki z obrysem, ciemne drążki u góry i u dołu z gałkami-czaszkami.
Tu ten sam papirus rozciągnięty w poziomie: drążki, gałki i brzegi wycięte z klatki 0 taśmy `scroll_loop`
(3-slice: lewy koniec, środek powtarzany kolumną, prawy koniec), pergamin w środku generowany od nowa (plamy
z wygładzonego szumu, progi wg udziału barw w oryginale, dither 2×2 na granicach) – bez pieczęci i ramki treści.
Tylko tokeny palety (barwy przepisane z oryginału), alfa 0/255.

  assets/ui/menu/wide_scroll.png – W×H natywnie (id ui_wide_scroll), na ekranie ×2 (Nearest).

Użycie: python3 art/v3/gen_wide_scroll.py
"""
import os

import numpy as np
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SRC = os.path.join(ROOT, "assets/anim/reels_scrolls/scroll_loop.png")
OUT = os.path.join(ROOT, "assets/ui/menu/wide_scroll.png")
W, H = 620, 80
FRAME_W = 148
SEED = 7

# Pasy w klatce źródła (px): [y0, y1) – górny drążek z początkiem pergaminu, brzegi pergaminu, dolny brzeg z drążkiem.
TOP = (0, 11)
BODY = (128, 128 + H - 11 - 14)  # pod ramką treści (kończy się ok. y 125), boki bez kropek
BOTTOM = (218, 232)
LEFT_W = 24  # lewy koniec (gałka, obrys, brzeg pergaminu)
RIGHT_X = 124  # prawy koniec od tej kolumny do FRAME_W
MID_COL = {TOP: 60, BODY: 28, BOTTOM: 100}  # BODY: kolumna z samym pergaminem (kreska podziału zaczyna się od x 32)  # kolumna-wzór środka pasa

PAPER = [(243, 216, 216), (216, 181, 181), (177, 139, 139), (138, 106, 108)]  # bone, bone-shade, flesh, flesh-dark
SHARE = [0.34, 0.90, 0.985]  # skumulowany udział barw w oryginale (jasna, podstawowa, ciemna; reszta najciemniejsza)


def band(frame: np.ndarray, rows: tuple, out_w: int) -> np.ndarray:
	"""Pas 3-slice: lewy koniec, środek z jednej kolumny, prawy koniec."""
	part = frame[rows[0]:rows[1]]
	left = part[:, :LEFT_W]
	right = part[:, RIGHT_X:]
	mid_w = out_w - left.shape[1] - right.shape[1]
	mid = np.repeat(part[:, MID_COL[rows]:MID_COL[rows] + 1], mid_w, axis=1)
	return np.concatenate([left, mid, right], axis=1)


def paper(h: int, w: int) -> np.ndarray:
	"""Pergamin w plamach: szum o dwóch skalach → progi wg udziału barw, dither 2×2 na granicach."""
	rng = np.random.default_rng(SEED)
	from scipy.ndimage import gaussian_filter
	n = gaussian_filter(rng.standard_normal((h, w)), (6.0, 12.0)) * 1.0
	n += gaussian_filter(rng.standard_normal((h, w)), 1.6) * 0.2
	n = (n - n.mean()) / (n.std() + 1e-6)
	bayer = np.array([[0.0, 0.5], [0.75, 0.25]]) - 0.375
	d = np.tile(bayer, (h // 2 + 1, w // 2 + 1))[:h, :w] * 0.35
	v = -(n + d)  # jasne plamy tam, gdzie szum wysoki
	qs = np.quantile(v, SHARE)
	idx = np.digitize(v, qs)
	out = np.zeros((h, w, 4), np.uint8)
	for i, c in enumerate(PAPER):
		out[idx == i] = c + (255,)
	return out


def main() -> None:
	frame = np.asarray(Image.open(SRC).convert("RGBA"))[:, :FRAME_W]
	img = np.concatenate([band(frame, TOP, W), band(frame, BODY, W), band(frame, BOTTOM, W)], axis=0)
	assert img.shape[0] == H, img.shape
	# piksele pergaminu z wycinków → nowy pergamin (bez szwów powtórzonej kolumny i bez śladów ramki treści)
	fill = paper(H, W)
	rgb = img[..., :3].astype(int)
	is_paper = np.zeros(img.shape[:2], bool)
	for c in PAPER:
		is_paper |= (np.abs(rgb - np.array(c)).sum(-1) == 0) & (img[..., 3] == 255)
	# brzegowe piksele gałek-czaszek też są w barwach pergaminu – zostają tylko wewnątrz obrysu pergaminu (kolumny
	# między lewym a prawym brzegiem, wiersze pod górnym drążkiem i nad dolnym)
	inside = np.zeros_like(is_paper)
	inside[8:H - 6, 12:W - 12] = True
	sel = is_paper & inside
	img = img.copy()
	img[sel] = fill[sel]
	img[img[..., 3] < 128] = (0, 0, 0, 0)
	img[..., 3] = np.where(img[..., 3] >= 128, 255, 0)
	os.makedirs(os.path.dirname(OUT), exist_ok=True)
	Image.fromarray(img, "RGBA").save(OUT)
	print(OUT, img.shape)


if __name__ == "__main__":
	main()
