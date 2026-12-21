#!/usr/bin/env python3
"""Makiety 4 koncepcji papirusu opisu (Grafik, 21.12.2026, PROPOZYCJE – gra niczego z tego nie ładuje).

Dla każdej koncepcji (A zwój, B pergamin, C formularz, D wstęga):
  <out>/<k>_duzy.png   – papirus duży: opis towaru (sklep) i Maszyny (więcej linii), części góra/środek/dół
  <out>/<k>_sklep.png  – wklejony na zrzut sklepu (najechany towar), w miejscu dzisiejszego papirusu
  <out>/<k>_maszyny.png – wklejony na zrzut ekranu Maszyn (najechana Maszyna)
  <out>/czesci/<k>_{top,mid,bot}.png – trzy części do NinePatch/VBox (środek = kafel powtarzany w pionie)
  <out>/zestaw.png     – cztery koncepcje obok siebie

Zrzuty bazowe (z sond tests/scenes/shop_probe.tscn i machines_tab_probe.tscn) w <ref>:
  shop_hover.png (--still=wares --hover=1), shop_clean.png (--still=wares),
  mach_hover.png (--hover=glass_walk), mach_clean.png (bez --hover).

Uruchom: python3 art/v3/makiety/papirus_makiety.py <out> <ref>
"""
import os
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import papirus_wspolne as pw  # noqa: E402
from papirus_a_zwoj import ConceptA  # noqa: E402
from papirus_b_pergamin import ConceptB  # noqa: E402
from papirus_c_formularz import ConceptC  # noqa: E402
from papirus_d_wstega import ConceptD  # noqa: E402

SHOP = {"title": "FORGE A RING",
	"body": "Crowd: one more ring in the wall and faster waves, but every sinner is worth less.",
	"price": {"cur": "blood", "value": 40}}
MACH = {"title": "GLASS PATH", "sub": "PENANCE · TIER I · 1 SLOT · CYCLE 7S",
	"body": "They walk the glass, ringing at every step. Nobody dies here – Souls ×1, and the floor stays clean.",
	"price": {"cur": "soul", "value": 15}}

FIELD_W = 1401  # pole zakładki (bez prawego panelu)
SHOP_ITEM = (307, 680)  # środek x i górna krawędź najechanej ramki (towar 2)
MACH_ITEM = (1058, 345, 545)  # środek x, góra Maszyny, środek y (GLASS PATH)
BOTTOM_CLEAN_Y = 872


def clean(hover: Image.Image, base: Image.Image) -> Image.Image:
	"""Zrzut z najechaniem, ale bez dzisiejszego papirusu (dół pola podmieniony z zrzutu bez najechania)."""
	out = hover.convert("RGBA").copy()
	out.paste(base.convert("RGBA").crop((0, BOTTOM_CLEAN_Y, FIELD_W, 1080)), (0, BOTTOM_CLEAN_Y))
	return out


def label(img, xy, s):
	pw.text(img, xy, s, pw.BODY_PX, pw.FONT_BODY, pw.PAL["bone-shade"])


def big_sheet(c) -> Image.Image:
	a = c.draw(SHOP)
	b = c.draw(MACH)
	parts = pw.parts_from(c.paper, c.HT, c.HM, c.HB)
	sa, pad = pw.shadow(a)
	sb, _ = pw.shadow(b)
	gap = 60
	wide = a.width > 800
	if wide:
		W = max(sa.width, sb.width) + 2 * gap
		H = sa.height + sb.height + 3 * gap + 40
	else:
		W = sa.width + sb.width + 3 * gap
		H = max(sa.height, sb.height) + 2 * gap + 40
	ph = sum(p.height for p in parts) + 2 * 24
	pwid = parts[0].width
	W += pwid + gap + 40
	H = max(H, ph + 2 * gap + 40)
	out = Image.new("RGBA", (W, H), pw.PAL["void"] + (255,))
	label(out, (gap, 18), f"{c.key.upper()} – {c.name}: sklep (2–3 linie) i Maszyna (podtytuł + więcej linii)")
	if wide:
		out.alpha_composite(sa, (gap - pad, gap + 40 - pad))
		out.alpha_composite(sb, (gap - pad, gap * 2 + 40 + sa.height - 2 * pad))
		px = max(sa.width, sb.width) + gap * 2 - pad
	else:
		out.alpha_composite(sa, (gap - pad, gap + 40 - pad))
		out.alpha_composite(sb, (gap * 2 + sa.width - 3 * pad, gap + 40 - pad))
		px = sa.width + sb.width + gap * 3 - 4 * pad
	label(out, (px, 18), "części: góra / środek (kafel) / dół")
	y = gap + 40
	for p in parts:
		bg = Image.new("RGBA", p.size, pw.PAL["void-2"] + (255,))
		bg.alpha_composite(p)
		out.alpha_composite(bg, (px, y))
		y += p.height + 24
	return out.crop((0, 0, min(W, px + pwid + gap), H))


def place_shop(c, base, paper):
	if isinstance(c, ConceptD):
		pos = ((FIELD_W - paper.width) / 2 - 40, 1080 - 14 - paper.height)
	else:
		x = min(max(24, SHOP_ITEM[0] - paper.width / 2), FIELD_W - 24 - paper.width)
		tuck = c.TAB_H - 6 if isinstance(c, ConceptB) else -6  # B: języczek chowa się za górną krawędź ramki
		pos = (x, SHOP_ITEM[1] - paper.height + tuck)
	out = pw.on_screen(base, paper, pos)
	if isinstance(c, ConceptB):  # ramka przedmiotu nad języczkiem (pergamin wychodzi zza niej)
		out.alpha_composite(base.convert("RGBA").crop((226, SHOP_ITEM[1], 390, SHOP_ITEM[1] + 30)), (226, SHOP_ITEM[1]))
	return out


def place_mach(c, base, paper):
	if isinstance(c, ConceptD):
		pos = ((FIELD_W - paper.width) / 2 - 20, 1080 - 14 - paper.height)
	elif isinstance(c, ConceptB):
		pos = (MACH_ITEM[0] - paper.width / 2, MACH_ITEM[1] - paper.height + c.TAB_H - 4)
	else:
		pos = (MACH_ITEM[0] - 120 - paper.width, MACH_ITEM[2] - paper.height / 2)
	return pw.on_screen(base, paper, pos)


def main(out: str, ref: str):
	os.makedirs(os.path.join(out, "czesci"), exist_ok=True)
	shop = clean(Image.open(os.path.join(ref, "shop_hover.png")), Image.open(os.path.join(ref, "shop_clean.png")))
	mach = clean(Image.open(os.path.join(ref, "mach_hover.png")), Image.open(os.path.join(ref, "mach_clean.png")))
	shop.save(os.path.join(out, "_baza_sklep.png"))
	mach.save(os.path.join(out, "_baza_maszyny.png"))
	thumbs = []
	for c in (ConceptA(), ConceptB(), ConceptC(), ConceptD()):
		big_sheet(c).save(os.path.join(out, f"{c.key}_duzy.png"))
		for n, im in zip(("top", "mid", "bot"), pw.parts_from(c.paper, c.HT, c.HM, c.HB)):
			im.save(os.path.join(out, "czesci", f"{c.key}_{n}.png"))
		s = place_shop(c, shop, c.draw(SHOP))
		s.save(os.path.join(out, f"{c.key}_sklep.png"))
		m = place_mach(c, mach, c.draw(MACH))
		m.save(os.path.join(out, f"{c.key}_maszyny.png"))
		thumbs.append((s, m))
	z = Image.new("RGBA", (1920, 1080 * 2 // 2), pw.PAL["void"] + (255,))
	for i, (s, m) in enumerate(thumbs):
		z.alpha_composite(s.resize((480, 270), Image.LANCZOS), (i * 480, 0))
		z.alpha_composite(m.resize((480, 270), Image.LANCZOS), (i * 480, 280))
	z.crop((0, 0, 1920, 550)).save(os.path.join(out, "zestaw.png"))


if __name__ == "__main__":
	main(sys.argv[1], sys.argv[2])
