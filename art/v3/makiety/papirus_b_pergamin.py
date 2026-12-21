#!/usr/bin/env python3
"""Koncepcja B papirusu opisu – PERGAMIN WYSUWANY ZZA PRZEDMIOTU (Grafik, 21.12.2026, PROPOZYCJA).

Wyrwany kawał pergaminu w kolorze ochry, z nadpalonymi, postrzępionymi brzegami (osmalenie → zwęglony rąbek,
kilka dziurek), z języczkiem u dołu, którym „wychodzi” zza najechanej ramki przedmiotu. Rozwijanie = pergamin
wysuwa się w górę zza przedmiotu (odsłanianie od dołu). Pod tytułem odręczny zawijas tuszem; pieczątka firmy
na prawym dolnym rogu, częściowo poza papierem (jak przybita na brzegu).
Rozciągliwy w pionie: góra HT / środek HM (kafel) / dół HB (z języczkiem).

Uruchom: python3 art/v3/makiety/papirus_b_pergamin.py <katalog>   (zapisze części b_top/b_mid/b_bot.png)
"""
import math
import os
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import papirus_wspolne as pw  # noqa: E402

PAPER = dict(light=(246, 228, 198), base=(224, 196, 158), dark=(170, 128, 90), stain=(128, 82, 52))
CHAR = (38, 22, 16)
SCORCH = (122, 70, 40)


def col_profile(w: int, seed: int, amp: float, fine: float = 1.0) -> np.ndarray:
	rng = np.random.default_rng(seed)
	from scipy.ndimage import gaussian_filter
	a = gaussian_filter(rng.standard_normal(w), 10.0)
	b = gaussian_filter(rng.standard_normal(w), 1.5)
	c = rng.standard_normal(w) * 0.4
	return np.abs(a) / (np.abs(a).max() + 1e-9) * amp + np.abs(b) / (np.abs(b).max() + 1e-9) * amp * 0.5 * fine + c * fine


class ConceptB:
	key = "b"
	name = "Pergamin wysuwany zza przedmiotu"
	W = 500
	HT, HM, HB = 64, 40, 84
	TAB_W, TAB_H = 96, 30
	SEED = 52

	def paper(self, H: int) -> Image.Image:
		W, hp = self.W, self.HM
		body_b = H - self.TAB_H  # dolna krawędź (bez języczka)
		rgb = pw.paper_rgb(H, W, hp, self.SEED, **PAPER, stain_k=1.0, fib_k=1.3, blot=(hp / 4.0, 26.0))
		left = pw.edge_profile(H, hp, self.SEED + 1, 4.0, 1.5) + 7
		right = pw.edge_profile(H, hp, self.SEED + 2, 4.0, 1.5) + 7
		m = pw.mask_from_edges(H, W, left, right)
		# górny i dolny brzeg (postrzępione, z kolumnowym profilem) + języczek u dołu na środku
		top = col_profile(W, self.SEED + 3, 7.0, 1.6) + 4
		bot = col_profile(W, self.SEED + 4, 6.0, 1.6) + 4
		x = np.arange(W)
		cx = W / 2
		tab = np.clip(1 - np.abs(x - cx) / (self.TAB_W / 2), 0, 1)
		tab = (np.sin(tab * math.pi / 2) ** 1.4) * self.TAB_H
		bottom_y = body_b - bot + tab  # dolna granica w px od góry
		yy = np.arange(H)[:, None] + 0.5
		m_tb = np.clip(yy - top[None, :] + 0.5, 0, 1) * np.clip(bottom_y[None, :] - yy + 0.5, 0, 1)
		# rogi: obcięte ukośnie (wydarte)
		for (x0, y0, sx, sy) in ((0, 0, 1, 1), (W, 0, -1, 1), (0, body_b, 1, -1), (W, body_b, -1, -1)):
			d = (x[None, :] - x0) * sx + (yy - y0) * sy
			m_tb *= np.clip(d - 13 + np.sin(x[None, :] * 0.9) * 1.5, 0, 1)
		m = m * m_tb
		# dziurki po ogniu w górnej i dolnej części (stałe, nie w kaflu)
		rng = np.random.default_rng(self.SEED + 9)
		holes = [(W * 0.82, 15, 5.5), (W * 0.6, body_b - 9, 3.5)]
		for i, (hx, hy, hr) in enumerate(holes):
			ang = np.arctan2(yy - hy, x[None, :] - hx)
			wob = 1 + 0.35 * np.sin(ang * 3 + i) + 0.2 * np.sin(ang * 7 + 2 * i)
			r = np.sqrt((x[None, :] - hx) ** 2 + ((yy - hy) * 1.25) ** 2)
			m *= np.clip(r - hr * wob, 0, 1)
		rgb = pw.edge_darken(rgb, m, SCORCH, 12.0, 0.55)
		rgb = pw.edge_darken(rgb, m, CHAR, 3.0, 0.85, rim=1.0, rim_col=CHAR)
		# miękki pas światła przez środek (pergamin wypukły) i lekkie zagięcie w poprzek nad języczkiem
		v = 1 + 0.05 * np.cos((x - cx) / W * math.pi)[None, :, None]
		rgb = rgb * v
		return pw.to_rgba(rgb, m)

	def layout_h(self, c: dict) -> int:
		lines = pw.wrap(c["body"], self.W - 96)
		need = 28 + 36 + 18 + (26 if c.get("sub") else 0) + len(lines) * pw.BODY_LH + 8 + 40 + self.TAB_H + 14
		fixed = self.HT + self.HB
		k = max(1, -(-(need - fixed) // self.HM))
		return fixed + k * self.HM

	def draw(self, c: dict, H: int = 0, paper: Image.Image = None) -> Image.Image:
		H = H or self.layout_h(c)
		img = paper if paper is not None else self.paper(H)
		W = self.W
		cx = W / 2
		x0, x1 = 48, W - 48
		y = 28
		pw.text(img, (cx, y + 16), c["title"], pw.TITLE_PX, pw.FONT_TITLE, pw.PAL["void"], anchor="mm")
		y += 36
		_flourish(img, cx, y, pw.text_w(c["title"], pw.TITLE_PX, pw.FONT_TITLE) / 2 + 26)
		y += 18
		if c.get("sub"):
			pw.text(img, (cx, y + 8), c["sub"], pw.LABEL_PX, pw.FONT_TITLE, pw.PAL["scab"], anchor="mm")
			y += 26
		for ln in pw.wrap(c["body"], x1 - x0):
			pw.text(img, (cx, y + 14), ln, pw.BODY_PX, pw.FONT_BODY, pw.PAL["scab-deep"], anchor="mm")
			y += pw.BODY_LH
		by = H - self.TAB_H - 46
		pw.price_row(img, x0 - 4, by, c["price"])
		pw.seal_slot(img, W - 74, H - self.TAB_H - 44, 40, alpha=0.8, label_col=pw.PAL["scab"])
		return img


def _flourish(img, cx, y, half):
	"""Odręczny zawijas tuszem pod tytułem: kreska o zmiennej grubości z pętelką w środku (ilustracja, AA)."""
	ss = 4
	lay, d = pw.ss_layer(img.width, img.height, ss)
	col = pw.PAL["scab"] + (235,)
	n = 120
	for i in range(n):
		t = i / (n - 1)
		xa = cx - half + 2 * half * t
		ya = y + math.sin(t * math.pi * 2) * 2.2
		wdt = 0.5 + 2.4 * math.sin(t * math.pi) ** 3
		d.ellipse([(xa - wdt) * ss, (ya - wdt * 0.6) * ss, (xa + wdt) * ss, (ya + wdt * 0.6) * ss], fill=col)
	for i in range(60):
		a = i / 59 * 2 * math.pi
		xa = cx + math.sin(a) * 7
		ya = y - 3 + (1 - math.cos(a)) * -2.5 + 3
		d.ellipse([(xa - 1.1) * ss, (ya - 1.1) * ss, (xa + 1.1) * ss, (ya + 1.1) * ss], fill=col)
	img.alpha_composite(pw.down(lay, ss))


if __name__ == "__main__":
	out = sys.argv[1] if len(sys.argv) > 1 else "."
	c = ConceptB()
	for n, im in zip(("top", "mid", "bot"), pw.parts_from(c.paper, c.HT, c.HM, c.HB)):
		im.save(os.path.join(out, f"b_{n}.png"))
