#!/usr/bin/env python3
"""Alembik – tło + warstwy trzech przegród w ladzie z grafiki autora (Grafik, 20.12.2026 v2, ROBOCZE; tło zastąpione 23.12.2026 przez gen_alembic_bg_v2.py).

Źródło: art/v3/src/alembik_tlo_zrodlo.png (1649×954, od autora): JEDNA kolba na piecu, pod nią kamienna lada z trzema
przegrodami: środkowa otwarta (palenisko świeci na zielono – działający slot), dwie boczne zamknięte (drzwiczki
z łańcuchem i kołatką – zablokowane sloty). Uwagi autora (20.12.2026): kolba i całe tło jak w źródle, BEZ dołożonych
efektów świetlnych i bez dodatkowych kolb; sloty = trzy przegrody, wycięte jak ramki w sklepie (gen_shop_bg.py).

Rozdział na warstwy (wszystko w px źródła; gra skaluje ×bg_scale):
1. tło `alembic_room_bg` – obraz autora (kolba, piec, świece, sztandary bez zmian), w którym przegrody są PUSTE
   i OTWARTE (ciemne wnętrze bez zieleni):
   - środkowa: zieleń zdjęta tylko z przegrody i jej kamiennej ramy (miękka maska) – stan „otwarta pusta”;
   - boczne: drzwiczki zastąpione otworem zbudowanym z materiału środkowej przegrody (wnętrze z ramą-uskokiem,
     zieleń zdjęta, przeskalowane do bocznego otworu);
   - skala liniowa do pola zakładki 1401×1080 (1920 − panel 519): pełna wysokość źródła, boki przycięte wokół osi lady.
2. stan „działa” (zielone wnętrze): `alembic_slot_work_c` – środek dokładnie jak w źródle (z zieloną poświatą na
   ramie; maska komplementarna do zdjęcia zieleni w tle), `alembic_slot_work_side` – wnętrze środkowej przegrody
   przeskalowane do bocznego otworu (lewa i prawa).
3. stan „zamknięta”: `alembic_slot_door_l/_r` – drzwiczki z obrazu (łańcuch i kołatka w pikselach autora) oraz
   części do animacji odblokowania: `..._door_plain_*` (drzwiczki bez łańcucha i kołatki – zamalowane),
   `..._chain_*_a/_b` (lewa / prawa połowa łańcucha), `..._ring_*` (kołatka z uchwytem). Części mają rozmiar pudełka
   drzwiczek (te same współrzędne), punkty zaczepienia w JSON.

Uruchom: python3 art/v3/gen_alembic_bg.py [--preview]
Wynik: assets/sprites/v3/alembic_room/{alembic-room-bg.png, alembic-slot-*.png, alembic-room.json}
"""
import json
import os
import sys

import cv2
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", ".."))
SRC = os.path.join(HERE, "src", "alembik_tlo_zrodlo.png")
OUT = os.path.join(REPO, "assets", "sprites", "v3", "alembic_room")
PREV = os.path.join(REPO, "art", "previews")

FIELD = (1401, 1080)
AXIS_X = 817  # oś lady w źródle (środek kadru)

# --- geometria lady (px źródła, zmierzona z siatki jasności) ---------------------------------------------------------
# Drzwiczki bocznych przegród [x0, y0, x1, y1) – wnęka między filarami, pod nadprożem.
DOOR = {"l": (418, 648, 631, 839), "r": (1050, 648, 1259, 839)}
# Środkowa przegroda: wnętrze z zielonym uskokiem (materiał otworów bocznych) i pudełko warstwy „działa”
# (rama z poświatą); rdzeń maski = rama kamienna, zanik FEATHER px.
C_INNER = (742, 640, 944, 839)
C_WORK = (690, 604, 996, 858)
C_CORE = (706, 618, 980, 846)
FEATHER = 8
# Łańcuch (linia środka, dwie połowy od zaczepu na drzwiczkach do uchwytu kołatki) i kołatka (środek, półosie
# zewnętrzne / otworu). Maska warstwy = jasne i ciemne odstępstwa od tła drzwiczek w pasie wokół tych kształtów.
CHAIN = {
	"l": {"a": [(426, 672), (445, 687), (470, 698), (500, 706), (521, 699)],
		"b": [(533, 699), (555, 702), (580, 698), (605, 690), (626, 679)],
		"ring": (527, 731), "hanger": (518, 686, 537, 708)},
	"r": {"a": [(1058, 669), (1080, 686), (1105, 698), (1130, 704), (1146, 698)],
		"b": [(1160, 698), (1182, 702), (1210, 695), (1235, 683), (1254, 672)],
		"ring": (1154, 729), "hanger": (1145, 684, 1165, 708)},
}
RING_OUT = (33, 40)
RING_IN = (15, 22)
CHAIN_W = 18


def pull_push(img: np.ndarray, known: np.ndarray, levels: int = 8) -> np.ndarray:
	"""Wypełnienie dziur: piramida znormalizowanych średnich (jak w gen_shop_bg.py)."""
	w = known.astype(np.float32)
	pyr = [(img * w[..., None], w)]
	for _ in range(levels):
		c, ww = pyr[-1]
		pyr.append((cv2.pyrDown(c), cv2.pyrDown(ww)))
	c, ww = pyr[-1]
	est = c / np.maximum(ww, 1e-6)[..., None]
	for c, ww in reversed(pyr[:-1]):
		up = cv2.resize(est, (c.shape[1], c.shape[0]), interpolation=cv2.INTER_LINEAR)
		a = np.clip(ww * 4.0, 0.0, 1.0)[..., None]
		local = c / np.maximum(ww, 1e-6)[..., None]
		est = local * a + up * (1.0 - a)
	return est


def degreen(src: np.ndarray) -> np.ndarray:
	"""Zdejmuje zieloną poświatę: nadmiar zieleni ponad ton kamienia (0,9 · śr. R/B) odjęty od G, jego domieszka w R
	i B odjęta proporcjonalnie (światło addytywne)."""
	r, g, b = src[..., 0], src[..., 1], src[..., 2]
	ex = np.clip(g - 0.9 * (r + b) * 0.5, 0, None)
	out = src.copy()
	r2 = np.clip(r - 0.2 * ex, 0, None)
	b2 = np.clip(b - 0.06 * ex, 0, None)
	g2 = np.minimum(g - ex, 0.9 * (r2 + b2) * 0.5)
	out[..., 0] = r2
	out[..., 1] = np.where(ex > 0, g2, g)
	out[..., 2] = b2
	return out


def box_mask(h: int, w: int, core: tuple, feather: int) -> np.ndarray:
	m = np.zeros((h, w), np.float32)
	x0, y0, x1, y1 = core
	m[y0:y1, x0:x1] = 1.0
	return np.clip(cv2.GaussianBlur(m, (0, 0), feather / 2.0) * 1.0, 0, 1)


def shape_masks(side: str, box: tuple) -> dict:
	"""Pasy geometrii łańcucha (dwie połowy) i kołatki w px pudełka drzwiczek (uint8 0/1)."""
	x0, y0, x1, y1 = box
	h, w = y1 - y0, x1 - x0
	d = CHAIN[side]
	out = {}
	for k in ("a", "b"):
		m = np.zeros((h, w), np.uint8)
		pts = np.array([(x - x0, y - y0) for x, y in d[k]], np.int32)
		cv2.polylines(m, [pts], False, 1, CHAIN_W)
		out[k] = m
	m = np.zeros((h, w), np.uint8)
	cx, cy = d["ring"]
	cv2.ellipse(m, (cx - x0, cy - y0), RING_OUT, 0, 0, 360, 1, -1)
	cv2.ellipse(m, (cx - x0, cy - y0), RING_IN, 0, 0, 360, 0, -1)
	hx0, hy0, hx1, hy1 = d["hanger"]
	m[hy0 - y0:hy1 - y0, hx0 - x0:hx1 - x0] = 1
	out["ring"] = m
	return out


def split_door(src: np.ndarray, side: str) -> dict:
	"""Drzwiczki → płyta bez łańcucha i kołatki + warstwy łańcucha (a, b) i kołatki (RGBA, px pudełka)."""
	x0, y0, x1, y1 = DOOR[side]
	door = src[y0:y1, x0:x1].copy()
	geo = shape_masks(side, DOOR[side])
	cand = np.clip(geo["a"] + geo["b"] + geo["ring"], 0, 1)
	# tło drzwiczek pod kształtami: pull-push z otoczenia (poza pasem) – baza do progu i łata płyty
	base = pull_push(door, 1 - cv2.dilate(cand, np.ones((9, 9), np.uint8)), levels=6)
	lum = door.mean(axis=2)
	blum = cv2.GaussianBlur(base.mean(axis=2), (0, 0), 2.0)
	# alfa łańcucha = kontrast względem tła drzwiczek (ogniwa jaśniejsze, obrys ciemniejszy), w pasie geometrii;
	# piksele podobne do drzwiczek przezroczyste – spadający łańcuch nie niesie „aureoli” z płyty
	con = np.clip((np.abs(lum - blum) - 2.0) / 7.0, 0, 1)
	con = cv2.GaussianBlur(cv2.dilate(con, np.ones((3, 3), np.uint8)), (0, 0), 0.8)
	ring = geo["ring"].astype(np.uint8)
	parts = {}
	soft = lambda m: cv2.GaussianBlur(m.astype(np.float32), (0, 0), 0.8)
	for k in ("a", "b"):
		a = con * soft(geo[k] & (1 - ring))
		parts["chain_" + k] = np.dstack([door, np.clip(a, 0, 1) * 255]).astype(np.uint8)
	# kołatka: pierścień bryłą (pełna alfa w pierścieniu), uchwyt i brzeg z kontrastu
	ra = np.maximum(soft(cv2.erode(ring, np.ones((3, 3), np.uint8))),
		con * soft(cv2.dilate(ring, np.ones((5, 5), np.uint8))))
	parts["ring"] = np.dstack([door, np.clip(ra, 0, 1) * 255]).astype(np.uint8)
	# płyta: łata z bazy + ziarno drzwiczek (górne częstotliwości przesunięte w poziomie) w całym pasie geometrii
	hole = cv2.dilate(cand, np.ones((7, 7), np.uint8))
	hp = door - cv2.GaussianBlur(door, (0, 0), 2.0)
	grain = np.roll(hp, 61, axis=1)
	plate = np.where(hole[..., None] == 1, base + grain * 0.8, door)
	sm = cv2.GaussianBlur(hole.astype(np.float32), (0, 0), 1.5)[..., None]
	plate = door * (1 - sm) + plate * sm
	parts["door"] = np.dstack([door, np.full(door.shape[:2], 255)]).astype(np.uint8)
	parts["door_plain"] = np.dstack([np.clip(plate, 0, 255), np.full(door.shape[:2], 255)]).astype(np.uint8)
	return parts


def build() -> dict:
	src = np.asarray(Image.open(SRC).convert("RGB")).astype(np.float32)
	h, w = src.shape[:2]
	bg = src.copy()

	# --- środek: zieleń zdjęta z przegrody i ramy (miękka maska); warstwa „działa” = obraz autora pod tą maską ---
	m = box_mask(h, w, C_CORE, FEATHER)
	dg = degreen(src)
	bg = bg * (1 - m[..., None]) + dg * m[..., None]
	cx0, cy0, cx1, cy1 = C_WORK
	mw = m[cy0:cy1, cx0:cx1]
	# kolor warstwy tak, by work·α + tło·(1−α) = źródło (dokładnie obraz autora w stanie „działa”)
	b0 = bg[cy0:cy1, cx0:cx1]
	s0 = src[cy0:cy1, cx0:cx1]
	col = np.where(mw[..., None] > 0.02, (s0 - b0 * (1 - mw[..., None])) / np.maximum(mw[..., None], 0.02), s0)
	work_c = np.dstack([np.clip(col, 0, 255), mw * 255]).astype(np.uint8)

	# --- boki: otwór z materiału środka (wnętrze z uskokiem), pusty (bez zieleni) w tle; zielony jako warstwa ---
	ix0, iy0, ix1, iy1 = C_INNER
	inner = src[iy0:iy1, ix0:ix1]
	inner_dg = dg[iy0:iy1, ix0:ix1]
	doors = {}
	work_side = None
	for side in ("l", "r"):
		x0, y0, x1, y1 = DOOR[side]
		sz = (x1 - x0, y1 - y0)
		e = cv2.resize(inner_dg, sz, interpolation=cv2.INTER_AREA)
		# brzeg otworu wtapia się w obramienie wnęki (1–2 px)
		edge = np.ones((sz[1], sz[0]), np.float32)
		edge[:2, :] = 0.5
		edge[-2:, :] = 0.5
		edge[:, :2] = 0.5
		edge[:, -2:] = 0.5
		bg[y0:y1, x0:x1] = bg[y0:y1, x0:x1] * (1 - edge[..., None]) + e * edge[..., None]
		if work_side is None:
			ws = cv2.resize(inner, sz, interpolation=cv2.INTER_AREA)
			wa = np.ones((sz[1], sz[0]), np.float32)
			wa[:1, :] = wa[-1:, :] = 0.6
			wa[:, :1] = wa[:, -1:] = 0.6
			work_side = np.dstack([np.clip(ws, 0, 255), wa * 255]).astype(np.uint8)
		doors[side] = split_door(src, side)

	# --- tło: pełna wysokość → 1080, boki przycięte wokół osi lady ---
	sc = FIELD[1] / h
	src_w = round(FIELD[0] / sc)
	crop0 = AXIS_X - src_w // 2
	bg_out = np.clip(cv2.resize(bg[:, crop0:crop0 + src_w], FIELD, interpolation=cv2.INTER_CUBIC), 0, 255)

	def to_bg(x, y):
		return [round((x - crop0) * sc, 2), round(y * sc, 2)]

	slots = []
	for key, box in (("l", DOOR["l"]), ("c", C_INNER), ("r", DOOR["r"])):
		x0, y0, x1, y1 = box
		s = {"key": key, "box_src": list(box), "pos": to_bg(x0, y0), "size": [round((x1 - x0) * sc, 2),
			round((y1 - y0) * sc, 2)]}
		if key == "c":
			s["work_pos"] = to_bg(C_WORK[0], C_WORK[1])
		else:
			d = CHAIN[key]
			s["chain_anchor_a"] = [d["a"][0][0] - x0, d["a"][0][1] - y0]
			s["chain_anchor_b"] = [d["b"][-1][0] - x0, d["b"][-1][1] - y0]
			s["ring_center"] = [d["ring"][0] - x0, d["ring"][1] - y0]
			s["ring_top"] = [d["ring"][0] - x0, d["hanger"][1] - y0]
		slots.append(s)
	geo = {
		"note": "px tła alembic_room_bg (1401×1080) – pos/size; px plików warstw (= px źródła) – zaczepy; na ekranie "
			"× bg_scale. Kolejność slotów: lewy, środek, prawy (kocioł 0 = środek, 1 = lewy, 2 = prawy).",
		"bg_scale": sc, "bg_crop_x_src": [int(crop0), int(crop0 + src_w)],
		"counter_top_y": round(604 * sc, 2),  # blat lady nad przegrodami (plakietki cen nad zamkniętymi)
		"floor_y": round(848 * sc, 2),
		"slots": slots,
	}
	return {"bg": bg_out.astype(np.uint8), "work_c": work_c, "work_side": work_side, "doors": doors, "geo": geo}


def main() -> None:
	r = build()
	os.makedirs(OUT, exist_ok=True)
	Image.fromarray(r["bg"]).save(os.path.join(OUT, "alembic-room-bg.png"))
	Image.fromarray(r["work_c"], "RGBA").save(os.path.join(OUT, "alembic-slot-work-c.png"))
	Image.fromarray(r["work_side"], "RGBA").save(os.path.join(OUT, "alembic-slot-work-side.png"))
	for side, parts in r["doors"].items():
		for k, v in parts.items():
			name = "alembic-slot-%s-%s.png" % (k.replace("_", "-"), side)
			Image.fromarray(v, "RGBA").save(os.path.join(OUT, name))
	with open(os.path.join(OUT, "alembic-room.json"), "w") as f:
		json.dump(r["geo"], f, indent=1)
	print(json.dumps(r["geo"]))
	if "--preview" in sys.argv:
		os.makedirs(PREV, exist_ok=True)
		d = r["doors"]["l"]
		row = np.concatenate([d[k][..., :3] * (d[k][..., 3:4] / 255.0) for k in
			("door", "door_plain", "chain_a", "chain_b", "ring")], axis=1)
		Image.fromarray(np.clip(row * 2.2, 0, 255).astype(np.uint8)).save(os.path.join(PREV, "alembic_door_parts.png"))


if __name__ == "__main__":
	main()
