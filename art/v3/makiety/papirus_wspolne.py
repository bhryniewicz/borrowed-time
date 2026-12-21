#!/usr/bin/env python3
"""Wspólne narzędzia makiet papirusu opisu (Grafik, 21.12.2026, PROPOZYCJE – nic z gry tego nie ładuje).

Papirus to ILUSTRACJA (filtr liniowy, wolne barwy, antyaliasing, faktura), tekst na nim to UI pikselowe:
Silkscreen (WIELKIE, bez AA) i Pixelify Sans 22/28 w tokenach `Pal`. Każda koncepcja jest rozciągliwa w pionie –
trzy części: góra (HT) / środek (HM, powtarzany kafel) / dół (HB). Faktura i brzegi są okresowe z okresem HM,
więc góra przechodzi w środek, a środek w dół bez szwu przy dowolnej liczbie kafli.

Moduły koncepcji (papirus_a_zwoj.py, papirus_b_pergamin.py, papirus_c_formularz.py, papirus_d_wstega.py)
dają klasę z `paper(H)` (sam papier + ozdoby), `content_rect(H)` i `draw(content)`.
`papirus_makiety.py` składa z nich makiety i wklejki na zrzuty.
"""
import math
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from scipy.ndimage import distance_transform_edt, gaussian_filter

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", "..", ".."))

# 21 tokenów (assets/palette/tokens.json) – tylko do TEKSTU i znaków UI na papirusie.
PAL = {
	"void": (0x1b, 0x1a, 0x1d), "void-2": (0x24, 0x23, 0x2a), "panel": (0x35, 0x34, 0x41),
	"ash-light": (0x4b, 0x4a, 0x5a), "bone": (0xf3, 0xd8, 0xd8), "bone-shade": (0xd8, 0xb5, 0xb5),
	"flesh": (0xb1, 0x8b, 0x8b), "flesh-dark": (0x8a, 0x6a, 0x6c), "alarm": (0xef, 0x1a, 0x1a),
	"blood": (0xac, 0x17, 0x17), "scab": (0x6e, 0x17, 0x19), "ink": (0, 0, 0), "void-deep": (0x0d, 0x0c, 0x0f),
	"scab-dark": (0x3a, 0x14, 0x16), "scab-deep": (0x2a, 0x15, 0x17), "grace-dark": (0x4f, 0x8a, 0x4c),
}

FONT_TITLE = os.path.join(REPO, "assets/fonts/BTSilkscreenPL.ttf")
FONT_BODY = os.path.join(REPO, "assets/fonts/PixelifySans-Variable.ttf")
ICON_BLOOD = os.path.join(REPO, "assets/ui/side_panel/v6/cur/cur-blood.png")
ICON_SOUL = os.path.join(REPO, "assets/ui/side_panel/v6/cur/cur-soul.png")

TITLE_PX = 24
LABEL_PX = 16
BODY_PX = 22
BODY_LH = 28


def font(path: str, px: int) -> ImageFont.FreeTypeFont:
	return ImageFont.truetype(path, px)


# ---------------------------------------------------------------- szum i faktura

def pnoise(h: int, w: int, sigma, seed: int, wrap_x: bool = False) -> np.ndarray:
	"""Wygładzony szum 0..1, okresowy w pionie (mode wrap) – kafel środka nie ma szwu."""
	rng = np.random.default_rng(seed)
	n = rng.standard_normal((h, w))
	n = gaussian_filter(n, sigma, mode=("wrap", "wrap" if wrap_x else "reflect"))
	n -= n.min()
	return n / (n.max() + 1e-9)


def fibre_texture(hp: int, w: int, seed: int, blot=None) -> dict:
	"""Pola faktury (okres hp w pionie): plamy, drobne ziarno, włókna poziome i pionowe, kropki."""
	f = {}
	f["blot"] = pnoise(hp, w, blot or (hp / 5.0, 34.0), seed)
	f["mid"] = pnoise(hp, w, (5.0, 9.0), seed + 1)
	f["grain"] = pnoise(hp, w, 0.7, seed + 2)
	f["fib_h"] = pnoise(hp, w, (0.6, 14.0), seed + 3)
	f["fib_v"] = pnoise(hp, w, (10.0, 0.6), seed + 4)
	rng = np.random.default_rng(seed + 5)
	dots = (rng.random((hp, w)) > 0.9994) * rng.random((hp, w))
	f["dots"] = np.clip(gaussian_filter(dots, 1.1, mode="wrap") * 5.0, 0, 1)
	fox = pnoise(hp, w, (3.0, 4.0), seed + 6)
	f["fox"] = np.clip((fox - 0.80) * 6.0, 0, 1) ** 1.5  # rdzawe plamki (foxing)
	return f


def tile_rows(a: np.ndarray, h: int) -> np.ndarray:
	reps = h // a.shape[0] + 1
	return np.tile(a, (reps,) + (1,) * (a.ndim - 1))[:h]


def paper_rgb(h: int, w: int, hp: int, seed: int, light, base, dark, stain=None, stain_k: float = 0.0,
		fib_k: float = 1.0, blot=None, ring_k: float = 0.0) -> np.ndarray:
	"""Kolor papieru (h×w×3, float 0..255) z faktury okresowej hp. light/base/dark – barwy rampy papieru."""
	f = fibre_texture(hp, w, seed, blot)
	t = {k: tile_rows(v, h) for k, v in f.items()}
	v = 0.55 * t["blot"] + 0.30 * t["mid"] + 0.15 * t["grain"]
	v = (v - v.mean()) / (v.std() + 1e-9)
	light = np.array(light, float)
	base = np.array(base, float)
	dark = np.array(dark, float)
	k_l = np.clip(v * 0.55, 0, 1)[..., None]
	k_d = np.clip(-v * 0.45, 0, 1)[..., None]
	rgb = base + (light - base) * k_l + (dark - base) * k_d
	fib = (t["fib_h"] - 0.5) * 2.0 * 0.6 + (t["fib_v"] - 0.5) * 2.0 * 0.35
	rgb += fib[..., None] * 18.0 * fib_k
	rgb -= t["dots"][..., None] * 70.0
	if stain is not None and stain_k > 0:
		s = t["blot"]
		ring = np.exp(-((s - 0.84) ** 2) / 0.0004)  # cienka krawędź zacieku
		inside = np.clip((s - 0.84) * 5, 0, 1)
		st = np.array(stain, float)
		rgb = rgb + (st - rgb) * (ring * ring_k + inside * 0.20 + t["fox"] * 0.55)[..., None] * stain_k
	return np.clip(rgb, 0, 255)


def edge_profile(h: int, hp: int, seed: int, amp: float, fine: float = 1.0) -> np.ndarray:
	"""Okresowy (hp) profil postrzępionego brzegu: przesunięcie w px dla każdego wiersza."""
	rng = np.random.default_rng(seed)
	a = gaussian_filter(rng.standard_normal(hp), 6.0, mode="wrap")
	b = gaussian_filter(rng.standard_normal(hp), 1.2, mode="wrap")
	c = rng.standard_normal(hp) * 0.35
	p = a / (np.abs(a).max() + 1e-9) * amp + b / (np.abs(b).max() + 1e-9) * amp * 0.45 * fine + c * fine
	return tile_rows(p, h)


def mask_from_edges(h: int, w: int, left: np.ndarray, right: np.ndarray, ss: int = 4) -> np.ndarray:
	"""Maska alfa 0..1 z antyaliasingiem: wiersz y wypełniony od left[y] do w-right[y]."""
	xs = (np.arange(w * ss) + 0.5) / ss
	m = np.zeros((h, w))
	for y in range(h):
		row = ((xs >= left[y]) & (xs <= w - right[y])).astype(float)
		m[y] = row.reshape(w, ss).mean(1)
	return m


def edge_darken(rgb: np.ndarray, alpha: np.ndarray, col, width: float, k: float, rim: float = 0.0,
		rim_col=None) -> np.ndarray:
	"""Przyciemnienie / przypalenie przy brzegu (odległość od krawędzi maski)."""
	d = distance_transform_edt(alpha > 0.5)
	e = np.exp(-d / width)[..., None] * k
	out = rgb + (np.array(col, float) - rgb) * e
	if rim > 0:
		r = np.clip(1.6 - d, 0, 1)[..., None] * rim
		out = out + (np.array(rim_col if rim_col else col, float) - out) * r
	return out


def to_rgba(rgb: np.ndarray, alpha: np.ndarray) -> Image.Image:
	a = np.clip(alpha * 255, 0, 255).astype(np.uint8)
	return Image.fromarray(np.dstack([np.clip(rgb, 0, 255).astype(np.uint8), a]), "RGBA")


def ss_layer(w: int, h: int, ss: int = 4):
	"""Warstwa w nadpróbkowaniu do rysowania kształtów z AA (rysuj w px×ss, potem down())."""
	im = Image.new("RGBA", (w * ss, h * ss), (0, 0, 0, 0))
	return im, ImageDraw.Draw(im)


def down(im: Image.Image, ss: int = 4) -> Image.Image:
	return im.resize((im.width // ss, im.height // ss), Image.LANCZOS)


def cylinder(w: int, h: int, dark, mid, light, vertical: bool = False, spec: float = 0.35) -> np.ndarray:
	"""Walec (drążek, zwinięty papier): cieniowanie cos, światło z lewej-góry."""
	n = w if vertical else h
	t = np.linspace(-1, 1, n)
	shade = np.cos(np.clip(t + 0.35, -1.5, 1.5) * 1.05)  # przesunięte światło
	dark, mid, light = (np.array(c, float) for c in (dark, mid, light))
	col = np.where(shade[:, None] > 0.5, mid + (light - mid) * ((shade[:, None] - 0.5) * 2),
		dark + (mid - dark) * (shade[:, None] * 2).clip(0, 1))
	hl = np.exp(-((t + 0.45) ** 2) / 0.012)[:, None] * spec * 255
	col = np.clip(col + hl, 0, 255)
	if vertical:
		return np.tile(col[None, :, :], (h, 1, 1))
	return np.tile(col[:, None, :], (1, w, 1))


# ---------------------------------------------------------------- tekst (UI pikselowe, bez AA)

def _draw(img: Image.Image) -> ImageDraw.ImageDraw:
	d = ImageDraw.Draw(img)
	d.fontmode = "1"  # bez antyaliasingu – piksele jak w Godocie (FontFile antialiasing = None)
	return d


def text(img, xy, s, px, path, col, anchor="la"):
	_draw(img).text((round(xy[0]), round(xy[1])), s, font=font(path, px), fill=tuple(col) + (255,), anchor=anchor)


def text_w(s, px, path) -> float:
	return font(path, px).getlength(s)


def spaced(s: str, sp: int = 2) -> str:
	return s


def wrap(s: str, width: float, px: int = BODY_PX, path: str = FONT_BODY) -> list:
	f = font(path, px)
	out, cur = [], ""
	for word in s.split():
		t = (cur + " " + word).strip()
		if f.getlength(t) <= width:
			cur = t
		else:
			out.append(cur)
			cur = word
	if cur:
		out.append(cur)
	return out


def price_row(img, x, y, price: dict, col=PAL["void"], anchor="l"):
	"""Ikona waluty (pikselowa, 22×24, ×1) + liczba Silkscreen 24. Zwraca szerokość."""
	icon = Image.open(ICON_BLOOD if price.get("cur", "blood") == "blood" else ICON_SOUL).convert("RGBA")
	s = str(price["value"])
	tw = text_w(s, TITLE_PX, FONT_TITLE)
	w = icon.width + 8 + tw
	x0 = x if anchor == "l" else (x - w if anchor == "r" else x - w / 2)
	x0 = round(x0)
	img.alpha_composite(icon, (x0, round(y)))
	text(img, (x0 + icon.width + 8, y + 2), s, TITLE_PX, FONT_TITLE, col)
	return w


def seal_slot(img, cx, cy, r, ink=(110, 23, 25), alpha=0.55, label="L.S.", dash=10, label_col=PAL["flesh-dark"]):
	"""Okrągłe miejsce na pieczątkę Undevil Inc. (pieczątkę projektuje kto inny): przerywany okrąg + „L.S.”
	(locus sigilli – „miejsce pieczęci” na prawdziwych dokumentach). Okrąg to druk na papierze (ilustracja, AA)."""
	ss = 4
	lay, d = ss_layer(img.width, img.height, ss)
	n = max(12, int(2 * math.pi * r / dash))
	for i in range(n):
		if i % 2:
			continue
		a0 = 360.0 * i / n
		a1 = 360.0 * (i + 1) / n
		d.arc([(cx - r) * ss, (cy - r) * ss, (cx + r) * ss, (cy + r) * ss], a0, a1,
			fill=tuple(ink) + (int(255 * alpha),), width=2 * ss)
	r2 = r - 6
	d.ellipse([(cx - r2) * ss, (cy - r2) * ss, (cx + r2) * ss, (cy + r2) * ss],
		outline=tuple(ink) + (int(255 * alpha * 0.45),), width=1 * ss)
	img.alpha_composite(down(lay, ss))
	if label:
		text(img, (cx, cy), label, LABEL_PX, FONT_TITLE, label_col, anchor="mm")


# ---------------------------------------------------------------- składanie

def shadow(img: Image.Image, off=(8, 10), blur=7, opacity=0.62, col=(8, 6, 8)) -> Image.Image:
	"""Miękki cień ilustracji (w grze: drugi sprite tej samej maski, przyciemniony i przesunięty)."""
	pad = blur * 3 + max(abs(off[0]), abs(off[1]))
	W, H = img.width + pad * 2, img.height + pad * 2
	a = Image.new("L", (W, H), 0)
	a.paste(img.getchannel("A"), (pad + off[0], pad + off[1]))
	a = a.filter(ImageFilter.GaussianBlur(blur))
	a = a.point(lambda v: int(v * opacity))
	sh = Image.new("RGBA", (W, H), tuple(col) + (0,))
	sh.putalpha(a)
	out = Image.new("RGBA", (W, H), (0, 0, 0, 0))
	out.alpha_composite(sh)
	out.alpha_composite(img, (pad, pad))
	return out, pad


def on_screen(base: Image.Image, img: Image.Image, pos, with_shadow=True) -> Image.Image:
	out = base.convert("RGBA").copy()
	if with_shadow:
		s, pad = shadow(img)
		out.alpha_composite(s, (round(pos[0]) - pad, round(pos[1]) - pad))
	else:
		out.alpha_composite(img, (round(pos[0]), round(pos[1])))
	return out


def preview_sheet(img: Image.Image, bg=(27, 26, 29), margin=60, zoom_box=None, zoom=2) -> Image.Image:
	"""Duży podgląd: papirus z cieniem na tle `void`, obok powiększenie fragmentu ×2 (bez wygładzania)."""
	s, pad = shadow(img)
	W = s.width + margin * 2
	H = s.height + margin * 2
	z = None
	if zoom_box:
		z = img.crop(zoom_box)
		zb = Image.new("RGBA", z.size, tuple(bg) + (255,))
		zb.alpha_composite(z)
		z = zb.resize((z.width * zoom, z.height * zoom), Image.NEAREST)
		W += z.width + margin
		H = max(H, z.height + margin * 2)
	out = Image.new("RGBA", (W, H), tuple(bg) + (255,))
	out.alpha_composite(s, (margin, margin))
	if z:
		out.alpha_composite(z, (s.width + margin * 2, margin))
	return out


def parts_from(render, ht: int, hm: int, hb: int):
	"""Trzy części z wyrenderowanego papirusu o wysokości ht + 3·hm + hb: góra, środkowy kafel, dół."""
	full = render(ht + 3 * hm + hb)
	top = full.crop((0, 0, full.width, ht))
	mid = full.crop((0, ht + hm, full.width, ht + 2 * hm))
	bot = full.crop((0, full.height - hb, full.width, full.height))
	return top, mid, bot


def assemble(top, mid, bot, k: int) -> Image.Image:
	out = Image.new("RGBA", (top.width, top.height + mid.height * k + bot.height), (0, 0, 0, 0))
	out.alpha_composite(top, (0, 0))
	for i in range(k):
		out.alpha_composite(mid, (0, top.height + i * mid.height))
	out.alpha_composite(bot, (0, top.height + k * mid.height))
	return out
