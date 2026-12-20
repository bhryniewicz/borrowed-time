#!/usr/bin/env python3
"""Ekran MASZYNY – tło z grafiki autora (Grafik, 20.12.2026, ROBOCZE).

Źródło: art/v3/src/maszyny_tlo_zrodlo.jpg (1344×756, od autora): ciemna, mglista hala z kotłami, rurami, prasą
z kolcami i bordowymi sztandarami z krzyżem. Ten sam rodzaj obrazu co tło Sklepu (gen_shop_bg.py) i Alembiku
(gen_alembic_bg.py) – malowana piwnica w niskiej rozdzielczości, mgła, bordowy żar.

Skala liniowa do CAŁEGO pola gry zakładki 1401×1080 (1920 − SidePanelJ4.frame_width() 519; bez górnego paska):
pełna wysokość źródła → 1080, boki przycięte do proporcji pola (kadr CROP_X0 – zostaje prasa, główny kocioł
i zbiornik z żarem po prawej). Bez dokładanych świateł, mgły i winiety – obraz autora 1:1 (tylko skala i kadr).
Linie posadzki (y na ekranie) zapisane w machines-room.json – kod stawia na nich Maszyny.

Uruchom: python3 art/v3/gen_machines_bg.py
Wynik: assets/sprites/v3/machines_room/{machines-room-bg.png, machines-room.json}
"""
import json
import os

import cv2
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", ".."))
SRC = os.path.join(HERE, "src", "maszyny_tlo_zrodlo.jpg")
OUT = os.path.join(REPO, "assets", "sprites", "v3", "machines_room")

FIELD = (1401, 1080)  # pole gry zakładki (1920 − panel 519) × 1080
CROP_X0 = 170  # lewa krawędź kadru w px źródła (środek obrazu ≈ 181; lekko w lewo – cała prasa w kadrze)
# Poziomy w źródle (px), zmierzone na obrazie: pomost z balustradą nad halą i linia stóp maszyn w tle (posadzka).
PLATFORM_Y_SRC = 392
FLOOR_Y_SRC = 600


def build() -> dict:
	src = np.asarray(Image.open(SRC).convert("RGB")).astype(np.float32)
	h, w = src.shape[:2]
	sc = FIELD[1] / h
	src_w = round(FIELD[0] / sc)
	x0 = max(0, min(CROP_X0, w - src_w))
	img = src[:, x0:x0 + src_w]
	# JPEG: lekkie wygładzenie bloków 8×8 (bilateral – krawędzie zostają), potem skala liniowa
	img = cv2.bilateralFilter(img, 5, 12, 3)
	bg = np.clip(cv2.resize(img, FIELD, interpolation=cv2.INTER_CUBIC), 0, 255).astype(np.uint8)
	geo = {"size": list(FIELD), "bg_scale": sc, "crop_x_src": [int(x0), int(x0 + src_w)],
		"platform_y": round(PLATFORM_Y_SRC * sc), "floor_y": round(FLOOR_Y_SRC * sc),
		"note": "linie y w px pola (1401×1080): pomost (platform_y) i posadzka pod maszynami w tle (floor_y)"}
	return {"bg": bg, "geo": geo}


def main() -> None:
	r = build()
	os.makedirs(OUT, exist_ok=True)
	Image.fromarray(r["bg"]).save(os.path.join(OUT, "machines-room-bg.png"))
	with open(os.path.join(OUT, "machines-room.json"), "w") as f:
		json.dump(r["geo"], f, indent=1)
	print("bg", r["bg"].shape, r["geo"])


if __name__ == "__main__":
	main()
