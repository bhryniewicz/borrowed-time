#!/usr/bin/env python3
"""Warstwy do sondy rozwijania papirusu (tests/scenes/parchment_unroll_probe.tscn) – Grafik, 21.12.2026, PROPOZYCJA.

Zapisuje do <out>:
  tlo_sklep.png                – zrzut sklepu z najechanym towarem, bez dzisiejszego papirusu (z papirus_makiety)
  a_papier.png, a_rolka.png    – A: papier z tekstem bez dolnej rolki / sama dolna rolka (zjeżdża w dół)
  c_kartka.png                 – C: cała kartka formularza (wysuwa się w dół ze szczeliny)
  c_szczelina.png              – C: szczelina (mosiężna listwa), z której wychodzi kartka
  warstwy.json                 – pozycje na ekranie 1920×1080 i rozmiary

Uruchom: python3 art/v3/makiety/papirus_warstwy_animacji.py <out> <ref>
"""
import json
import os
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import papirus_wspolne as pw  # noqa: E402
import papirus_makiety as mk  # noqa: E402
from papirus_a_zwoj import ConceptA, IRON, rod  # noqa: E402
from papirus_c_formularz import ConceptC  # noqa: E402


def main(out, ref):
	os.makedirs(out, exist_ok=True)
	base = mk.clean(Image.open(os.path.join(ref, "shop_hover.png")), Image.open(os.path.join(ref, "shop_clean.png")))
	base.save(os.path.join(out, "tlo_sklep.png"))
	meta = {}
	# A – zwój: papier (z górnym drążkiem i tekstem) + dolna rolka osobno
	a = ConceptA()
	full = a.draw(mk.SHOP)
	H = full.height
	cut = H - 47
	paper = np.array(full)
	paper[cut:, :, 3] = 0
	Image.fromarray(paper).save(os.path.join(out, "a_papier.png"))
	roll = full.crop((0, cut, full.width, H))
	roll.save(os.path.join(out, "a_rolka.png"))
	x = min(max(24, mk.SHOP_ITEM[0] - full.width / 2), mk.FIELD_W - 24 - full.width)
	y = mk.SHOP_ITEM[1] - H - 6
	meta["a"] = {"pos": [round(x), round(y)], "size": [full.width, H], "roll_y": cut, "top_h": 44}
	# C – formularz: cała kartka + szczelina nad nią
	c = ConceptC()
	card = c.draw(mk.SHOP)
	card.save(os.path.join(out, "c_kartka.png"))
	x = min(max(24, mk.SHOP_ITEM[0] - card.width / 2), mk.FIELD_W - 24 - card.width)
	y = mk.SHOP_ITEM[1] - card.height - 6
	slot = Image.new("RGBA", (card.width + 40, 22), (0, 0, 0, 0))
	rod(slot, 0, 2, slot.width, 20, ((12, 11, 14), (52, 50, 60), (138, 132, 146)))
	d = pw.ss_layer(slot.width, slot.height)
	lay, dr = d
	dr.rectangle([14 * 4, 9 * 4, (slot.width - 14) * 4, 13 * 4], fill=(5, 4, 6, 255))
	slot.alpha_composite(pw.down(lay))
	slot.save(os.path.join(out, "c_szczelina.png"))
	meta["c"] = {"pos": [round(x), round(y)], "size": [card.width, card.height], "slot_pos": [round(x) - 20, round(y) - 12]}
	with open(os.path.join(out, "warstwy.json"), "w") as f:
		json.dump(meta, f, indent=1)


if __name__ == "__main__":
	main(sys.argv[1], sys.argv[2])
