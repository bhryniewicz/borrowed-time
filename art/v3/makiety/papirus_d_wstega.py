#!/usr/bin/env python3
"""Koncepcja D papirusu opisu – WSTĘGA ROZWIJANA W BOK / „AKCJA” FIRMY (Grafik, 21.12.2026, PROPOZYCJA).

Szeroka, niska wstęga z dwiema pionowymi rolkami papieru po bokach – rozwija się od środka na boki (rolki odjeżdżają
i odsłaniają papier). Papier jak dokument wartościowy firmy (akcja/obligacja Undevil Inc.): ramka z giloszu
(splecione sinusoidy) w czerwieni firmowej, rozetki w rogach. Z lewej tytuł i opis, z prawej za pionową kreską
cena i okrągłe miejsce na pieczątkę. Zostaje na dole pola jak dzisiejsze papirusy (sklep, Maszyny).
Rozciągliwy w pionie: góra HT / środek HM (kafel 28 px – okres giloszu boków) / dół HB.

Uruchom: python3 art/v3/makiety/papirus_d_wstega.py <katalog>   (zapisze części d_top/d_mid/d_bot.png)
"""
import math
import os
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import papirus_wspolne as pw  # noqa: E402

PAPER = dict(light=(250, 238, 228), base=(236, 218, 204), dark=(196, 168, 152), stain=(168, 128, 110))
GUIL = (128, 28, 32)
ROLL_W = 30


class ConceptD:
	key = "d"
	name = "Wstęga rozwijana w bok"
	W = 1040
	HT, HM, HB = 48, 28, 48
	SEED = 94
	SPLIT = 0.70  # podział: opis | cena + pieczęć

	def px(self):
		return ROLL_W - 6, self.W - ROLL_W + 6  # papier między rolkami (wchodzi pod rolki)

	def paper(self, H: int, open_k: float = 1.0) -> Image.Image:
		W, hp = self.W, self.HM
		p0, p1 = self.px()
		pwid = p1 - p0
		img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
		rgb = pw.paper_rgb(H, pwid, hp, self.SEED, **PAPER, stain_k=0.6, fib_k=0.8, blot=(hp / 2.0, 60.0))
		x = np.arange(pwid)
		yy = np.arange(H)[:, None] + 0.5
		rng = np.random.default_rng(self.SEED + 1)
		top = 5 + np.abs(np.convolve(rng.standard_normal(pwid), np.ones(5) / 5, "same")) * 1.6
		bot = H - 5 - np.abs(np.convolve(rng.standard_normal(pwid), np.ones(5) / 5, "same")) * 1.6
		m = np.clip(yy - top[None, :], 0, 1) * np.clip(bot[None, :] - yy, 0, 1)
		m = m * np.ones((H, pwid))
		rgb = pw.edge_darken(rgb, m, (160, 116, 98), 16.0, 0.3)
		rgb = pw.edge_darken(rgb, m, (96, 60, 50), 2.0, 0.5, rim=0.6, rim_col=(84, 50, 42))
		# papier ciemnieje pod rolkami (zawija się)
		sx = np.minimum(x, pwid - 1 - x)[None, :, None]
		rgb = rgb * (1 - 0.45 * np.exp(-sx / 10.0))
		img.alpha_composite(pw.to_rgba(rgb, m), (p0, 0))
		self._guilloche(img, H)
		for rx in (0, W - ROLL_W):
			self._roll(img, rx, H)
		return img

	def _guilloche(self, img, H):
		ss = 4
		lay, d = pw.ss_layer(img.width, H, ss)
		W = self.W
		ix0, ix1 = ROLL_W + 14, W - ROLL_W - 14
		iy0, iy1 = 14, H - 14
		col = GUIL + (150,)
		# poziome pasy (góra/dół): splecione sinusoidy
		for yc in (iy0, iy1):
			for k in range(4):
				ph = k * math.pi / 2
				pts = [((x) * ss, (yc + 4.0 * math.sin(2 * math.pi * x / 22 + ph)) * ss) for x in np.arange(ix0 + 16, ix1 - 16, 0.5)]
				d.line(pts, fill=col, width=int(0.9 * ss))
		# pionowe pasy (boki) – okres 28 px = HM (kafel bez szwu)
		for xc in (ix0, ix1):
			for k in range(4):
				ph = k * math.pi / 2
				pts = [((xc + 4.0 * math.sin(2 * math.pi * y / 28 + ph)) * ss, y * ss) for y in np.arange(-28, H + 28, 0.5)
					if iy0 + 16 <= y <= iy1 - 16]
				d.line(pts, fill=col, width=int(0.9 * ss))
		# rozetki w rogach (r = R + a·sin(nθ))
		for cx in (ix0, ix1):
			for cy in (iy0, iy1):
				for k, (R, a, n) in enumerate(((10, 3, 7), (7, 2.2, 7), (4, 1.5, 5))):
					pts = []
					for t in np.linspace(0, 2 * math.pi, 240):
						r = R + a * math.sin(n * t + k)
						pts.append(((cx + r * math.cos(t)) * ss, (cy + r * math.sin(t)) * ss))
					d.line(pts + pts[:1], fill=GUIL + (190,), width=int(0.9 * ss))
		# pionowa kreska podziału opis | cena
		xs = ix0 + (ix1 - ix0) * self.SPLIT
		d.line([(xs * ss, (iy0 + 16) * ss), (xs * ss, (iy1 - 16) * ss)], fill=GUIL + (130,), width=int(1.2 * ss))
		img.alpha_composite(pw.down(lay, ss))

	def _roll(self, img, rx, H):
		from papirus_a_zwoj import rod
		rh = H + 2
		roll = pw.cylinder(ROLL_W, rh, (104, 72, 60), (214, 192, 174), (246, 232, 216), vertical=True, spec=0.12)
		tex = pw.paper_rgb(rh, ROLL_W, self.HM, self.SEED + 7 + rx, **PAPER)
		roll = roll * (tex / np.array(PAPER["base"], float)) ** 0.3
		lay, d = pw.ss_layer(ROLL_W, rh)
		d.rounded_rectangle([0, 0, ROLL_W * 4 - 1, rh * 4 - 1], radius=6 * 4, fill=(255, 255, 255, 255))
		m = np.asarray(pw.down(lay).getchannel("A")).astype(float) / 255
		roll = pw.edge_darken(roll, m, (70, 44, 36), 1.6, 0.7)
		img.alpha_composite(pw.to_rgba(roll, m), (rx, 0))
		# czoła rolki u góry i u dołu: elipsy ze zwojami
		ss = 4
		lay, d = pw.ss_layer(img.width, H, ss)
		cx = rx + ROLL_W / 2
		for cy in (4, H - 4):
			d.ellipse([(cx - 14) * ss, (cy - 4) * ss, (cx + 14) * ss, (cy + 4) * ss], fill=(200, 172, 150, 255),
				outline=(64, 40, 34, 255), width=int(1.2 * ss))
			for r in (10, 6, 2.5):
				d.ellipse([(cx - r) * ss, (cy - r * 0.3) * ss, (cx + r) * ss, (cy + r * 0.3) * ss],
					outline=(96, 62, 50, 210), width=int(1.0 * ss))
		img.alpha_composite(pw.down(lay, ss))

	def layout_h(self, c: dict) -> int:
		ix0, ix1 = ROLL_W + 14, self.W - ROLL_W - 14
		tw = (ix1 - ix0) * self.SPLIT - 50
		n = len(pw.wrap(c["body"], tw)) + (1 if c.get("sub") else 0)
		need = 26 + 34 + max(2, n) * pw.BODY_LH + 22
		return self.HT + self.HB + max(2, -(-(need - self.HT - self.HB) // self.HM)) * self.HM

	def draw(self, c: dict, H: int = 0, paper: Image.Image = None) -> Image.Image:
		H = H or self.layout_h(c)
		img = paper if paper is not None else self.paper(H)
		ix0, ix1 = ROLL_W + 14, self.W - ROLL_W - 14
		xs = ix0 + (ix1 - ix0) * self.SPLIT
		x0 = ix0 + 30
		y = 28
		pw.text(img, (x0, y + 14), c["title"], pw.TITLE_PX, pw.FONT_TITLE, pw.PAL["void"], anchor="lm")
		tw = pw.text_w(c["title"], pw.TITLE_PX, pw.FONT_TITLE)
		pw.text(img, (x0 + tw + 18, y + 16), "· UNDEVIL INC.", pw.LABEL_PX, pw.FONT_TITLE, pw.PAL["scab"], anchor="lm")
		y += 36
		if c.get("sub"):
			pw.text(img, (x0, y + 10), c["sub"], pw.LABEL_PX, pw.FONT_TITLE, pw.PAL["scab"], anchor="lm")
			y += 24
		for ln in pw.wrap(c["body"], xs - x0 - 24):
			pw.text(img, (x0, y + 14), ln, pw.BODY_PX, pw.FONT_BODY, pw.PAL["scab-deep"], anchor="lm")
			y += pw.BODY_LH
		# prawa strefa: cena (z etykietą) i pieczęć
		cy = H / 2
		pw.text(img, (xs + 28, cy - 22), "FEE", pw.LABEL_PX, pw.FONT_TITLE, pw.PAL["flesh-dark"], anchor="lm")
		pw.price_row(img, xs + 28, cy - 6, c["price"])
		pw.seal_slot(img, ix1 - 62, cy, 40)
		return img


if __name__ == "__main__":
	out = sys.argv[1] if len(sys.argv) > 1 else "."
	c = ConceptD()
	for n, im in zip(("top", "mid", "bot"), pw.parts_from(c.paper, c.HT, c.HM, c.HB)):
		im.save(os.path.join(out, f"d_{n}.png"))
