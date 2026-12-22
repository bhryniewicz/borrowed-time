#!/usr/bin/env python3
"""Alembik – tło z drugiej ilustracji autora (23.12.2026) i warstwy przegród dopasowane do jej wnęk.

Źródło: art/v3/src/alembik_tlo_autor_v2.webp (1672×941) – BEZ przemalowania, tylko skala K do wysokości 1080;
obraz jest szerszy od pola zakładki (1401), więc gra stawia go z przesunięciem `bg_x` (kolba i lada na osi pola),
a nadmiar z prawej widać dopiero w szerszym oknie.
Drzwiczki, łańcuch i kołatka – części z gen_alembic_bg.py (pierwsza ilustracja autora) w rozmiarze nowych wnęk.
Światło pracującej przegrody – to samo co dotąd, przełożone na zieleń ilustracji i dodane do jej kamienia.

Uruchom: python3 art/v3/gen_alembic_bg_v2.py   (nadpisuje wynik gen_alembic_bg.py)
"""
import json
import os
import sys

import cv2
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import gen_alembic_bg as v1  # noqa: E402

SRC = os.path.join(HERE, "src", "alembik_tlo_autor_v2.webp")
FIELD = (1401, 1080)
AXIS_X = 839.5  # oś lady (px źródła)
COUNTER_Y, FLOOR_Y = 657, 888
# Wnęki z kamienną ramą [x0, y0, x1, y1) – px źródła
SLOT = {"l": (404, 697, 618, 883), "c": (734, 690, 944, 883), "r": (1062, 697, 1276, 883)}
# Otwór środkowej przegrody: w starej warstwie światła (px warstwy) i w nowej ilustracji
OPEN_OLD, OPEN_NEW = (43, 40, 228, 228), (744, 694, 935, 876)
GREEN = np.array([80, 150, 84], np.float32)  # zieleń ilustracji autora jako światło dodane do kamienia


def light(old: np.ndarray, size: tuple) -> np.ndarray:
	"""Moc zielonego światła 0…1 ze starej warstwy „działa” (nadmiar zieleni), w nowym rozmiarze."""
	a = old[..., :3].astype(np.float32)
	ex = np.clip(a[..., 1] - 0.9 * (a[..., 0] + a[..., 2]) * 0.5, 0, None) * (old[..., 3] / 255.0)
	return np.clip(cv2.resize(ex / 105.0, size, interpolation=cv2.INTER_CUBIC), 0, 1)


def lit(base: np.ndarray, power: np.ndarray) -> np.ndarray:
	return np.clip(base.astype(np.float32) + GREEN * power[..., None] * (1 - base / 255.0), 0, 255).astype(np.uint8)


def main() -> None:
	src = np.asarray(Image.open(SRC).convert("RGB"))
	h, w = src.shape[:2]
	k = FIELD[1] / h
	big = (round(w * k), FIELD[1])
	bg_x = round(FIELD[0] / 2 - AXIS_X * k)
	Image.fromarray(src).resize(big, Image.LANCZOS).save(os.path.join(v1.OUT, "alembic-room-bg.png"))
	old = v1.build()

	def save(name, arr):
		Image.fromarray(arr, "RGBA").save(os.path.join(v1.OUT, "alembic-slot-%s.png" % name))

	def rgba(rgb, alpha):
		return np.dstack([rgb, np.clip(alpha, 0, 255).astype(np.uint8)])

	# boczne „działa”: kamień lewej wnęki + światło (prawa ma ten sam rozmiar)
	x0, y0, x1, y1 = SLOT["l"]
	p = light(old["work_side"], (x1 - x0, y1 - y0))
	save("work-side", rgba(lit(src[y0:y1, x0:x1], p), np.full(p.shape, 255)))
	# środkowa: światło przesunięte tak, by otwór trafił w otwór; alfa = zanik ku kamieniowi
	oc = old["work_c"]
	sx = (OPEN_NEW[2] - OPEN_NEW[0]) / (OPEN_OLD[2] - OPEN_OLD[0])
	sy = (OPEN_NEW[3] - OPEN_NEW[1]) / (OPEN_OLD[3] - OPEN_OLD[1])
	cw, ch = round(oc.shape[1] * sx), round(oc.shape[0] * sy)
	cx, cy = round(OPEN_NEW[0] - OPEN_OLD[0] * sx), round(OPEN_NEW[1] - OPEN_OLD[1] * sy)
	al = cv2.resize(oc[..., 3], (cw, ch), interpolation=cv2.INTER_AREA)
	save("work-c", rgba(lit(src[cy:cy + ch, cx:cx + cw], light(oc, (cw, ch))), al))

	def field(x, y):
		return [round(x * k + bg_x, 2), round(y * k, 2)]

	geo = {"note": "px pola zakładki – pos/size; px plików warstw (= px źródła) – zaczepy; na ekranie × bg_scale. "
		"bg_x – przesunięcie tła. Kolejność slotów: lewy, środek, prawy (kocioł 0 = środek, 1 = lewy, 2 = prawy).",
		"bg_scale": k, "bg_x": bg_x, "counter_top_y": round(COUNTER_Y * k, 2), "floor_y": round(FLOOR_Y * k, 2),
		"slots": []}
	for key in ("l", "c", "r"):
		x0, y0, x1, y1 = SLOT[key]
		e = {"key": key, "box_src": list(SLOT[key]), "pos": field(x0, y0),
			"size": [round((x1 - x0) * k, 2), round((y1 - y0) * k, 2)]}
		if key == "c":
			e["work_pos"] = field(cx, cy)
		else:
			parts = old["doors"][key]
			oh, ow = parts["door"].shape[:2]
			for name, arr in parts.items():
				im = Image.fromarray(arr, "RGBA").resize((x1 - x0, y1 - y0), Image.LANCZOS)
				save("%s-%s" % (name.replace("_", "-"), key), np.asarray(im))
			og = next(s for s in old["geo"]["slots"] if s["key"] == key)
			for a in ("chain_anchor_a", "chain_anchor_b", "ring_center", "ring_top"):
				e[a] = [round(og[a][0] * (x1 - x0) / ow), round(og[a][1] * (y1 - y0) / oh)]
		geo["slots"].append(e)
	with open(os.path.join(v1.OUT, "alembic-room.json"), "w") as f:
		json.dump(geo, f, indent=1, ensure_ascii=False)
	print(big, "bg_x", bg_x, "k", k, "work_c", (cw, ch))


if __name__ == "__main__":
	main()
