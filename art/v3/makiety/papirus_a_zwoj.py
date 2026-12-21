#!/usr/bin/env python3
"""Koncepcja A papirusu opisu – ZWÓJ NA DRĄŻKACH (Grafik, 21.12.2026, PROPOZYCJA).

Pionowy zwój urzędowy: u góry ciemny drewniany drążek z żelaznymi gałkami, z którego zwisa pergamin; na dole
zwinięta rolka papieru z widocznymi zwojami na końcach. Rozwijanie = rolka zjeżdża w dół i odsłania papier.
Na papierze nagłówek firmy „UNDEVIL INC.”, tytuł, kreska z rombem, opis, wiersz ceny i okrągłe miejsce na pieczątkę.
Rozciągliwy w pionie: góra HT / środek HM (kafel) / dół HB.

Uruchom: python3 art/v3/makiety/papirus_a_zwoj.py <katalog>   (zapisze części a_top/a_mid/a_bot.png)
"""
import os
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import papirus_wspolne as pw  # noqa: E402

WOOD = ((20, 12, 11), (56, 32, 27), (112, 74, 60))
IRON = ((14, 13, 16), (58, 56, 66), (150, 146, 160))
PAPER = dict(light=(247, 232, 218), base=(228, 206, 188), dark=(184, 150, 132), stain=(150, 100, 84))


def sphere(img: Image.Image, cx: float, cy: float, r: float, ramp, ss: int = 4):
	"""Gałka: kula cieniowana z lewej-góry, obrys ink."""
	size = int(r * 2 + 4)
	yy, xx = np.mgrid[0:size * ss, 0:size * ss] / ss - size / 2
	d = np.sqrt(xx ** 2 + yy ** 2) / r
	inside = (d <= 1.0).astype(float)
	nz = np.sqrt(np.clip(1 - d ** 2, 0, 1))
	nx, ny = xx / r, yy / r
	L = np.array([-0.55, -0.6, 0.58])
	L /= np.linalg.norm(L)
	lam = np.clip(nx * L[0] + ny * L[1] + nz * L[2], 0, 1)
	dark, mid, light = (np.array(c, float) for c in ramp)
	col = np.where(lam[..., None] > 0.55, mid + (light - mid) * ((lam[..., None] - 0.55) / 0.45),
		dark + (mid - dark) * (lam[..., None] / 0.55))
	spec = (lam ** 40)[..., None] * 120
	col = np.clip(col + spec, 0, 255)
	rim = ((d > 0.9) & (d <= 1.0))[..., None]
	col = np.where(rim, col * 0.35, col)
	a = (inside * 255).astype(np.uint8)
	im = Image.fromarray(np.dstack([col.astype(np.uint8), a]), "RGBA")
	im = pw.down(im, ss)
	img.alpha_composite(im, (round(cx - size / 2), round(cy - size / 2)))


def rod(img: Image.Image, x0: int, y0: int, x1: int, y1: int, ramp, vertical=False, ss: int = 4):
	"""Drążek / walec z zaokrąglonymi końcami, obrys ink."""
	w, h = x1 - x0, y1 - y0
	rgb = pw.cylinder(w, h, *ramp, vertical=vertical, spec=0.16)
	grain = pw.pnoise(h, w, (8.0, 0.5) if vertical else (0.5, 8.0), 77 + x0 + y0)
	rgb = rgb * (0.82 + 0.36 * grain)[..., None]
	lay, d = pw.ss_layer(w, h, ss)
	rr = (min(w, h) // 2) * ss
	d.rounded_rectangle([0, 0, w * ss - 1, h * ss - 1], radius=rr, fill=(255, 255, 255, 255))
	m = np.asarray(pw.down(lay, ss).getchannel("A")).astype(float) / 255
	# obrys: maska pomniejszona o 1,5 px
	from scipy.ndimage import distance_transform_edt
	dist = distance_transform_edt(m > 0.5)
	rgb = rgb * np.clip(dist / 1.8, 0.0, 1.0)[..., None] ** 0.6
	img.alpha_composite(pw.to_rgba(rgb, m), (x0, y0))


class ConceptA:
	key = "a"
	name = "Zwój na drążkach"
	W = 560
	PX0, PX1 = 34, 526  # papier w poziomie
	HT, HM, HB = 76, 64, 66
	SEED = 31

	def paper(self, H: int) -> Image.Image:
		W, hp = self.W, self.HM
		img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
		pwid = self.PX1 - self.PX0
		top_y, bot_y = 22, H - 40  # papier od drążka do rolki
		h = bot_y - top_y
		# faktura okresowa liczona od y = 0 obrazu: wiersz obrazu y ↔ wiersz faktury y mod HM (bez szwów)
		rgb = pw.paper_rgb(H, pwid, hp, self.SEED, **PAPER, stain_k=0.9)[top_y:bot_y]
		left = pw.edge_profile(H, hp, self.SEED + 10, 1.6)[top_y:bot_y] + 2.5
		right = pw.edge_profile(H, hp, self.SEED + 11, 1.6)[top_y:bot_y] + 2.5
		a = pw.mask_from_edges(h, pwid, left, right)
		rgb = pw.edge_darken(rgb, a, (150, 108, 88), 26.0, 0.35)
		rgb = pw.edge_darken(rgb, a, (110, 66, 50), 4.0, 0.6, rim=0.75, rim_col=(64, 36, 30))
		# cień pod górnym drążkiem i zawinięcie papieru w rolkę na dole
		y = np.arange(h)[:, None, None]
		rgb = rgb * (1 - 0.45 * np.exp(-(y - 10) / 9.0).clip(0, 1) * (y >= 10))
		rgb = rgb * (1 - 0.35 * np.exp(-(h - 1 - y) / 10.0))
		img.alpha_composite(pw.to_rgba(rgb, a), (self.PX0, top_y))
		# górny drążek + gałki
		rod(img, 14, 14, W - 14, 40, WOOD)
		for cx in (14, W - 14):
			rod(img, cx + (12 if cx < W / 2 else -18), 11, cx + (18 if cx < W / 2 else -12), 43, IRON, vertical=True)
			sphere(img, cx, 27, 12, IRON)
		# dolna rolka: zwinięty papier (walec w barwach papieru) z drążkiem w środku
		ry0 = H - 46
		rod(img, 10, ry0 + 12, W - 10, ry0 + 28, WOOD)
		for cx in (10, W - 10):
			sphere(img, cx, ry0 + 20, 10, IRON)
		roll = pw.cylinder(pwid + 10, 34, (112, 78, 64), (206, 180, 160), (240, 224, 206), spec=0.12)
		lay, d = pw.ss_layer(pwid + 10, 34)
		d.rounded_rectangle([0, 0, (pwid + 10) * 4 - 1, 34 * 4 - 1], radius=10 * 4, fill=(255, 255, 255, 255))
		m = np.asarray(pw.down(lay).getchannel("A")).astype(float) / 255
		tex = pw.paper_rgb(34, pwid + 10, 34, self.SEED + 5, **PAPER)
		roll = roll * (tex / np.array(PAPER["base"], float)) ** 0.8
		from scipy.ndimage import distance_transform_edt
		roll = pw.edge_darken(roll, m, (90, 56, 46), 2.0, 0.6)
		img.alpha_composite(pw.to_rgba(roll, m), (self.PX0 - 5, ry0 + 3))
		# zwoje na końcach rolki (spirala) i linia krawędzi zawinięcia
		ss = 4
		lay, d = pw.ss_layer(W, H, ss)
		for ex in (self.PX0 - 1, self.PX1 + 1):
			d.ellipse([(ex - 7) * ss, (ry0 + 3) * ss, (ex + 7) * ss, (ry0 + 37) * ss], fill=(196, 168, 146, 255),
				outline=(60, 36, 30, 255), width=int(1.5 * ss))
			for i, rr in enumerate((12, 8, 4)):
				d.ellipse([(ex - rr * 0.45) * ss, (ry0 + 20 - rr) * ss, (ex + rr * 0.45) * ss, (ry0 + 20 + rr) * ss],
					outline=(92, 60, 48, 220), width=int(1.2 * ss))
		d.line([(self.PX0 + 6) * ss, (ry0 + 6) * ss, (self.PX1 - 6) * ss, (ry0 + 6) * ss], fill=(255, 248, 236, 70),
			width=2 * ss)
		img.alpha_composite(pw.down(lay, ss))
		return img

	def layout_h(self, c: dict) -> int:
		lines = pw.wrap(c["body"], self.PX1 - self.PX0 - 72)
		need = 22 + 34 + 18 + (24 if c.get("sub") else 0) + len(lines) * pw.BODY_LH + 18 + 92
		fixed = self.HT + self.HB
		k = max(1, -(-(need + 64 - fixed) // self.HM))
		return fixed + k * self.HM

	def draw(self, c: dict, H: int = 0, paper: Image.Image = None) -> Image.Image:
		H = H or self.layout_h(c)
		img = paper if paper is not None else self.paper(H)
		cx = (self.PX0 + self.PX1) / 2
		x0, x1 = self.PX0 + 36, self.PX1 - 36
		y = 56
		# nagłówek firmy: drobny druk z kreskami
		pw.text(img, (cx, y), "UNDEVIL INC.", pw.LABEL_PX, pw.FONT_TITLE, pw.PAL["scab"], anchor="mm")
		hw = pw.text_w("UNDEVIL INC.", pw.LABEL_PX, pw.FONT_TITLE) / 2 + 12
		_rule(img, x0, cx - hw, y, pw.PAL["scab"])
		_rule(img, cx + hw, x1, y, pw.PAL["scab"])
		y += 18
		pw.text(img, (cx, y + 16), c["title"], pw.TITLE_PX, pw.FONT_TITLE, pw.PAL["void"], anchor="mm")
		y += 38
		_diamond_rule(img, cx, y, 150)
		y += 14
		if c.get("sub"):
			pw.text(img, (cx, y + 8), c["sub"], pw.LABEL_PX, pw.FONT_TITLE, pw.PAL["scab"], anchor="mm")
			y += 24
		for ln in pw.wrap(c["body"], x1 - x0):
			pw.text(img, (cx, y + 14), ln, pw.BODY_PX, pw.FONT_BODY, pw.PAL["scab-deep"], anchor="mm")
			y += pw.BODY_LH
		# wiersz ceny (lewo) i pieczęć (prawo) – przyklejone do dołu
		by = H - self.HB - 40
		pw.text(img, (x0, by - 26), "FEE", pw.LABEL_PX, pw.FONT_TITLE, pw.PAL["flesh-dark"])
		pw.price_row(img, x0, by - 6, c["price"])
		pw.seal_slot(img, x1 - 40, by + 2, 42)
		return img


def _rule(img, xa, xb, y, col):
	from PIL import ImageDraw
	d = ImageDraw.Draw(img)
	d.line([(round(xa), round(y)), (round(xb), round(y))], fill=tuple(col) + (255,), width=2)


def _diamond_rule(img, cx, y, half):
	"""Kreska z rombem (druk scab)."""
	from PIL import ImageDraw
	d = ImageDraw.Draw(img)
	col = pw.PAL["scab"] + (255,)
	d.line([(round(cx - half), y), (round(cx - 10), y)], fill=col, width=2)
	d.line([(round(cx + 10), y), (round(cx + half), y)], fill=col, width=2)
	d.polygon([(cx, y - 6), (cx + 6, y), (cx, y + 6), (cx - 6, y)], fill=pw.PAL["blood"] + (255,))


if __name__ == "__main__":
	out = sys.argv[1] if len(sys.argv) > 1 else "."
	c = ConceptA()
	for n, im in zip(("top", "mid", "bot"), pw.parts_from(c.paper, c.HT, c.HM, c.HB)):
		im.save(os.path.join(out, f"a_{n}.png"))
