#!/usr/bin/env python3
"""Koncepcja C papirusu opisu – URZĘDOWY FORMULARZ UNDEVIL INC. (Grafik, 21.12.2026, PROPOZYCJA).

Kartka wyrwana z bloczka zleceń firmy: perforacja u góry i u dołu (półokrągłe dziurki, poszarpany rąbek),
spinacz w lewym górnym rogu, nadrukowany pasek nagłówka „UNDEVIL INC. · WORK ORDER” z numerem formularza,
pionowy margines i linijki co 28 px (= linia tekstu Pixelify 22/28), pole opłaty, linia podpisu z parafką
i okrągłe pole „APPROVED” na pieczątkę. Rozwijanie = kartka wysuwa się w dół jak z drukarki/szczeliny.
Rozciągliwy w pionie: góra HT (perforacja, nagłówek, tytuł) / środek HM = 28 px (jedna linijka) / dół HB.

Uruchom: python3 art/v3/makiety/papirus_c_formularz.py <katalog>   (zapisze części c_top/c_mid/c_bot.png)
"""
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import papirus_wspolne as pw  # noqa: E402

PAPER = dict(light=(248, 240, 234), base=(234, 223, 215), dark=(204, 188, 180), stain=(176, 150, 136))
PRINT = (118, 30, 32)  # nadruk (czerwień firmowa, druk – ilustracja)
RULE = (196, 160, 158)
STEEL = ((40, 40, 48), (128, 128, 140), (226, 226, 236))
X_MARGIN = 46


class ConceptC:
	key = "c"
	name = "Urzędowy formularz Undevil Inc."
	W = 540
	HT, HM, HB = 118, 28, 136
	TOP, BOT = 12, 10  # rąbek perforacji
	SEED = 73

	def paper(self, H: int) -> Image.Image:
		W, hp = self.W, self.HM
		rgb = pw.paper_rgb(H, W, hp, self.SEED, **PAPER, stain_k=0.5, fib_k=0.55, blot=(hp / 3.0, 40.0))
		left = pw.edge_profile(H, hp, self.SEED + 1, 0.8, 0.4) + 3
		right = pw.edge_profile(H, hp, self.SEED + 2, 0.8, 0.4) + 3
		m = pw.mask_from_edges(H, W, left, right)
		x = np.arange(W)
		yy = np.arange(H)[:, None] + 0.5
		rng = np.random.default_rng(self.SEED + 3)
		# perforacja: poszarpany rąbek (wyrwane między dziurkami) i rząd dziurek
		tear_t = self.TOP + 1.2 * np.abs(np.sin(x * math.pi / 12)) + rng.random(W) * 1.2
		tear_b = H - self.BOT - 1.2 * np.abs(np.sin(x * math.pi / 12 + 1)) - rng.random(W) * 1.2
		m *= np.clip(yy - tear_t[None, :], 0, 1) * np.clip(tear_b[None, :] - yy, 0, 1)
		for hy in (self.TOP + 1, H - self.BOT - 1):
			for hx in range(6, W, 12):
				r = np.sqrt((x[None, :] - hx) ** 2 + (yy - hy) ** 2)
				m *= np.clip(r - 3.2, 0, 1)
		rgb = pw.edge_darken(rgb, m, (170, 140, 128), 22.0, 0.22)
		rgb = pw.edge_darken(rgb, m, (120, 92, 84), 2.0, 0.4, rim=0.45, rim_col=(110, 84, 78))
		img = pw.to_rgba(rgb, m)
		ink = Image.new("RGBA", (W, H), (0, 0, 0, 0))
		d = ImageDraw.Draw(ink)
		# pionowy margines (podwójna kreska) i linijki – okresowe co HM
		for xm in (X_MARGIN - 2, X_MARGIN + 2):
			d.line([(xm, self.TOP + 2), (xm, H - self.BOT - 2)], fill=PRINT + (110,), width=1)
		y = self.HT + self.HM - 3
		while y < H - self.HB:
			d.line([(X_MARGIN + 6, y), (W - 22, y)], fill=RULE + (170,), width=1)
			y += self.HM
		# nagłówek: pasek nadruku
		d.rectangle([X_MARGIN + 6, 22, W - 22, 48], fill=PRINT + (235,))
		d.rectangle([X_MARGIN + 6, 51, W - 22, 52], fill=PRINT + (200,))
		# pod tytułem podwójna kreska
		d.rectangle([X_MARGIN + 6, self.HT - 12, W - 22, self.HT - 11], fill=PRINT + (210,))
		d.rectangle([X_MARGIN + 6, self.HT - 8, W - 22, self.HT - 8], fill=PRINT + (150,))
		# dół: kreska, ramka pola opłaty, linia podpisu
		y0 = H - self.HB
		d.rectangle([X_MARGIN + 6, y0 + 6, W - 22, y0 + 7], fill=PRINT + (210,))
		d.rectangle([X_MARGIN + 6, y0 + 18, X_MARGIN + 176, y0 + 58], outline=PRINT + (200,), width=2)
		d.line([(X_MARGIN + 6, y0 + 94), (X_MARGIN + 230, y0 + 94)], fill=PRINT + (170,), width=1)
		# druk nierówny: alfa nadruku × szum
		a = np.asarray(ink.getchannel("A")).astype(float)
		noise = pw.pnoise(H, W, 0.8, self.SEED + 7)
		ink.putalpha(Image.fromarray((a * (0.72 + 0.4 * noise)).clip(0, 255).astype(np.uint8)))
		img.alpha_composite(ink)
		img.putalpha(Image.fromarray((np.asarray(img.getchannel("A")).astype(float)
			* (np.asarray(pw.to_rgba(rgb, m).getchannel("A")) > 0)).astype(np.uint8)))
		_scribble(img, X_MARGIN + 30, y0 + 86)
		_thumb(img, W - 158, H - 44, self.SEED)
		_clip(img, 20, 0)
		return img

	def layout_h(self, c: dict) -> int:
		n = len(pw.wrap(c["body"], self.W - X_MARGIN - 50))
		if c.get("sub"):
			n += 1
		return self.HT + max(2, n) * self.HM + self.HB

	def draw(self, c: dict, H: int = 0, paper: Image.Image = None) -> Image.Image:
		H = H or self.layout_h(c)
		img = paper if paper is not None else self.paper(H)
		W = self.W
		x0 = X_MARGIN + 14
		pw.text(img, (x0, 35), "UNDEVIL INC.", pw.LABEL_PX, pw.FONT_TITLE, pw.PAL["bone"], anchor="lm")
		pw.text(img, (W - 30, 35), "WORK ORDER 9-C", pw.LABEL_PX, pw.FONT_TITLE, pw.PAL["bone-shade"], anchor="rm")
		pw.text(img, (x0, 62), "ITEM", pw.LABEL_PX, pw.FONT_TITLE, pw.PAL["flesh-dark"], anchor="lm")
		pw.text(img, (W - 30, 62), "NO. 000666", pw.LABEL_PX, pw.FONT_TITLE, pw.PAL["flesh-dark"], anchor="rm")
		pw.text(img, (x0, 88), c["title"], pw.TITLE_PX, pw.FONT_TITLE, pw.PAL["void"], anchor="lm")
		y = self.HT
		if c.get("sub"):
			pw.text(img, (x0, y + 14), c["sub"], pw.LABEL_PX, pw.FONT_TITLE, pw.PAL["scab"], anchor="lm")
			y += self.HM
		for ln in pw.wrap(c["body"], W - X_MARGIN - 50):
			pw.text(img, (x0, y + 13), ln, pw.BODY_PX, pw.FONT_BODY, pw.PAL["scab-deep"], anchor="lm")
			y += self.HM
		y0 = H - self.HB
		pw.text(img, (x0, y0 + 38), "FEE", pw.LABEL_PX, pw.FONT_TITLE, pw.PAL["flesh-dark"], anchor="lm")
		pw.price_row(img, x0 + 50, y0 + 26, c["price"])
		pw.text(img, (x0, y0 + 105), "AUTHORIZED", pw.LABEL_PX, pw.FONT_TITLE, pw.PAL["flesh-dark"], anchor="lm")
		pw.text(img, (W - 82, y0 + 18), "APPROVED", pw.LABEL_PX, pw.FONT_TITLE, pw.PAL["scab"], anchor="mm")
		pw.seal_slot(img, W - 82, y0 + 70, 42, ink=PRINT, alpha=0.75)
		return img


def _scribble(img, x, y):
	"""Parafka tuszem na linii podpisu (ilustracja, AA)."""
	ss = 4
	lay, d = pw.ss_layer(img.width, img.height, ss)
	pts = []
	for i in range(160):
		t = i / 159
		px = x + t * 150
		py = y - 6 * math.sin(t * 19) * (1 - t) - 8 * math.exp(-((t - 0.15) ** 2) / 0.004) + t * 4
		pts.append((px * ss, py * ss))
	d.line(pts, fill=(36, 30, 46, 220), width=int(1.6 * ss), joint="curve")
	img.alpha_composite(pw.down(lay, ss))


def _thumb(img, cx, cy, seed):
	"""Krwawy odcisk kciuka (rozmazany, półprzezroczysty) – krew pokazana wprost, ale dyskretnie."""
	w, h = 44, 58
	yy, xx = np.mgrid[0:h, 0:w].astype(float)
	u, v = (xx - w / 2) / (w / 2), (yy - h / 2) / (h / 2)
	r = np.sqrt(u ** 2 + (v * 0.95) ** 2)
	n = pw.pnoise(h, w, 1.2, seed + 40)
	ridges = 0.5 + 0.5 * np.sin(v * 22 - (u ** 2) * 9 + n * 5)
	env = np.clip(1 - r, 0, 1) ** 0.6 * (0.55 + 0.45 * pw.pnoise(h, w, 4.0, seed + 41))
	a = np.clip(ridges * env * 1.4 - 0.12, 0, 1) * 0.62
	col = np.zeros((h, w, 3)) + np.array(pw.PAL["blood"], float) * 0.85
	im = pw.to_rgba(col, a).rotate(-24, resample=Image.BICUBIC, expand=True)
	img.alpha_composite(im, (round(cx - im.width / 2), round(cy - im.height / 2)))


def _clip(img, x, y):
	"""Spinacz stalowy w lewym górnym rogu (ilustracja, AA, światło z lewej-góry)."""
	ss = 4
	lay, d = pw.ss_layer(img.width, img.height, ss)
	def loop(off, col, w):
		s = lambda v: v * ss
		d.rounded_rectangle([s(x + off[0]), s(y + off[1]), s(x + 14 + off[0]), s(y + 46 + off[1])], radius=s(7),
			outline=col, width=int(w * ss))
		d.rounded_rectangle([s(x + 4 + off[0]), s(y + 8 + off[1]), s(x + 11 + off[0]), s(y + 38 + off[1])],
			radius=s(3.5), outline=col, width=int(w * ss))
	loop((1.5, 2), (0, 0, 0, 90), 2.6)  # cień
	loop((0, 0), STEEL[0] + (255,), 2.8)
	loop((-0.4, -0.4), STEEL[1] + (255,), 1.8)
	loop((-0.8, -0.8), STEEL[2] + (200,), 0.7)
	img.alpha_composite(pw.down(lay, ss))


if __name__ == "__main__":
	out = sys.argv[1] if len(sys.argv) > 1 else "."
	c = ConceptC()
	for n, im in zip(("top", "mid", "bot"), pw.parts_from(c.paper, c.HT, c.HM, c.HB)):
		im.save(os.path.join(out, f"c_{n}.png"))
