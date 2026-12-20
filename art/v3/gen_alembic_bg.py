#!/usr/bin/env python3
"""Alembik – tło + kolba w stanach z grafiki autora (Grafik, 20.12.2026, ROBOCZE, podgląd do decyzji autora).

Źródło: art/v3/src/alembik_tlo_zrodlo.png (1649×954, od autora): kamienna lada z piecem, na niej wielka kolba ze
świecącą zieloną cieczą i rurką do fiolki, po bokach dwie szafki z kółkami na łańcuchach, świece, sztandary.
Wzór rozdziału na warstwy: art/v3/gen_shop_bg.py (Sklep). Tu:

1. tło `alembic_room_bg` – obraz bez kolby i fiolki i bez zielonej poświaty:
   - zieleń zdjęta z całego obrazu („nadmiar zieleni” G − max(R, B) odjęty od G, piksel lekko przygaszony) –
     zostaje fiolet/szarość mgły i kamienia; zdjęta zieleń to warstwa poświaty (pkt 3);
   - kolba, rurka i fiolka zamalowane (wypełnienie pull-push z otoczenia + ziarno przeniesione z mgły obok);
   - skala liniowa do pola zakładki 1401×1080 (1920 − panel 519, bez górnego paska – jak Sklep): pełna wysokość
     źródła (×1,132), boki przycięte do 1238 px źródła wokół osi lady (x 198…1436 źródła): ucięte ~198 px z lewej
     (skraj kolumny i kotary) i ~213 px z prawej (prawa nisza ze świecami i kolumna). Lada, piec, obie szafki,
     świece na ladzie, lewa nisza i oba sztandary zostają.
2. kolba (bańka + szyjka + rurka + fiolka, maska z kształtów zmierzonych w źródle, wygładzona) w 4 stanach:
   `work` (zielona ciecz – oryginał), `ready` (jaśniejsza, bielsza ciecz), `empty` (szkło bez cieczy: zieleń zdjęta,
   wnętrze półprzezroczyste, blik z lewej-góry), `locked` (ciemna szara sylwetka + łańcuch z kółkiem i kłódką
   w żelazie jak kółka na szafkach).
3. poświata (zdjęta zieleń, RGB = barwa, alfa = natężenie; w grze ADD): `glow` – wokół kolby i słup oparu nad nią
   (w pudełku kolby z marginesem), `furnace_glow` – palenisko i schodki pieca (tylko środkowe stanowisko).

Uruchom: python3 art/v3/gen_alembic_bg.py [--preview]
Wynik: assets/sprites/v3/alembic_room/*.png + alembic-room.json (geometria w px tła/plików)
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
SS = 4  # nadpróbkowanie masek
# Pudełko kolby w źródle [x0, y0, x1, y1) – bańka stoi na płycie pieca (górna krawędź płyty y 461).
FLASK_BOX = (708, 186, 1070, 506)
BULB_X1 = 985  # płyta pieca tnie maskę tylko pod bańką (fiolka wisi niżej obok płyty)
PLATE_Y = 461
GLOW_PAD = 150  # margines pudełka poświaty wokół kolby
SLAB_TOP = 588  # blat lady nad szafkami (źródło) – tu stoją mniejsze kolby boczne


def pull_push(img: np.ndarray, known: np.ndarray, levels: int = 9) -> np.ndarray:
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


def _p(x: float, y: float) -> tuple:
	return (int(round(x * SS)), int(round(y * SS)))


def flask_mask(h: int, w: int) -> np.ndarray:
	"""Sylwetka kolby (float 0..1, px źródła) z kształtów zmierzonych w obrazie (profil zieleni/jasności)."""
	big = np.zeros((h * SS, w * SS), np.uint8)
	# bańka: elipsa (838, 440), półosie 118 × 109 (obrys włącznie), ucięta płytą pieca
	cv2.ellipse(big, _p(838, 441), (118 * SS, 109 * SS), 0, 0, 360, 255, -1, cv2.LINE_AA)
	# szyjka i kołnierz
	cv2.rectangle(big, _p(801, 214), _p(877, 350), 255, -1)
	cv2.rectangle(big, _p(787, 195), _p(889, 223), 255, -1)
	# rurka: łuk od szyjki do kołpaka fiolki (linia środka, grubość 24)
	pts = np.array([_p(*q) for q in [(872, 266), (935, 268), (980, 281), (1008, 301), (1024, 324), (1029, 345)]],
		np.int32)
	cv2.polylines(big, [pts], False, 255, 33 * SS, cv2.LINE_AA)
	# fiolka: kołpak, szyjka, kołnierz, korpus z zaokrąglonym dnem
	cv2.rectangle(big, _p(995, 340), _p(1058, 362), 255, -1)
	cv2.rectangle(big, _p(1002, 360), _p(1050, 394), 255, -1)
	cv2.rectangle(big, _p(995, 391), _p(1058, 411), 255, -1)
	cv2.rectangle(big, _p(1007, 408), _p(1054, 478), 255, -1)
	cv2.circle(big, _p(1030.5, 476), int(23.5 * SS), 255, -1, cv2.LINE_AA)
	big[PLATE_Y * SS:, :BULB_X1 * SS] = 0
	m = cv2.resize(big, (w, h), interpolation=cv2.INTER_AREA).astype(np.float32) / 255.0
	return m


def degreen(src: np.ndarray) -> tuple:
	"""Zdejmuje zieloną poświatę (światło addytywne): nadmiar zieleni ponad ton mgły (0,9 · śr. R/B) odjęty od G,
	a jego domieszka w R i B (poświata rozjaśniała też te kanały) – odjęta proporcjonalnie."""
	r, g, b = src[..., 0], src[..., 1], src[..., 2]
	ex = np.clip(g - 0.9 * (r + b) * 0.5, 0, None)
	out = src.copy()
	r2 = np.clip(r - 0.2 * ex, 0, None)
	b2 = np.clip(b - 0.06 * ex, 0, None)
	g2 = np.minimum(g - ex, 0.9 * (r2 + b2) * 0.5)
	out[..., 0] = r2
	out[..., 1] = np.where(ex > 0, g2, g)
	out[..., 2] = b2
	glow = np.clip(src - out, 0, None)
	return out, glow


def chain_overlay(h: int, w: int, mask: np.ndarray) -> np.ndarray:
	"""Łańcuch w poprzek bańki z kółkiem i kłódką (RGBA float, px pudełka kolby) – żelazo jak kółka na szafkach."""
	H, W = h * SS, w * SS
	col = np.zeros((H, W, 3), np.float32)
	a = np.zeros((H, W), np.uint8)
	iron, rim, ink = (58, 52, 64), (104, 96, 112), (20, 17, 24)
	ox, oy = FLASK_BOX[0], FLASK_BOX[1]

	def q(x, y):
		return (int(round((x - ox) * SS)), int(round((y - oy) * SS)))

	def link(cx, cy, ang, lw, lh, th):
		for c, t in ((ink, th + 3), (iron, th), (rim, max(1, th // 3))):
			cv2.ellipse(col, q(cx, cy), (int(lw * SS), int(lh * SS)), ang, 0, 360, c, int(t * SS / 2), cv2.LINE_AA)
			cv2.ellipse(a, q(cx, cy), (int(lw * SS), int(lh * SS)), ang, 0, 360, 255, int(t * SS / 2) if c == ink
				else 1, cv2.LINE_AA)

	# dwie zwisające pętle łańcucha od brzegów bańki do kółka pośrodku (jak na szafkach)
	ring = (838, 392)
	for side in (-1, 1):
		x0, y0 = 838 + side * 96, 368
		n = 6
		for i in range(n + 1):
			t = i / n
			x = x0 + (ring[0] - x0) * t
			y = y0 + (ring[1] - 22 - y0) * t + 26 * np.sin(np.pi * t)
			ang = np.degrees(np.arctan2(ring[1] - 22 - y0 + 26 * np.pi * np.cos(np.pi * t), ring[0] - x0))
			link(x, y, ang + (90 if i % 2 else 0), 10, 6, 5)
	# kółko
	for c, t in ((ink, 13), (iron, 9), (rim, 3)):
		cv2.ellipse(col, q(*ring), (24 * SS, 30 * SS), 0, 0, 360, c, int(t * SS / 2) + 1, cv2.LINE_AA)
	cv2.ellipse(a, q(*ring), (24 * SS, 30 * SS), 0, 0, 360, 255, int(13 * SS / 2) + 1, cv2.LINE_AA)
	# kłódka pod kółkiem: kabłąk + korpus z dziurką
	body = [(820, 428), (856, 456)]
	cv2.ellipse(col, q(838, 428), (12 * SS, 14 * SS), 0, 180, 360, ink, 9 * SS, cv2.LINE_AA)
	cv2.ellipse(col, q(838, 428), (12 * SS, 14 * SS), 0, 180, 360, rim, 4 * SS, cv2.LINE_AA)
	cv2.ellipse(a, q(838, 428), (12 * SS, 14 * SS), 0, 180, 360, 255, 9 * SS, cv2.LINE_AA)
	p0, p1 = q(*body[0]), q(*body[1])
	cv2.rectangle(col, (p0[0] - 3 * SS, p0[1] - 3 * SS), (p1[0] + 3 * SS, p1[1] + 3 * SS), ink, -1)
	cv2.rectangle(a, (p0[0] - 3 * SS, p0[1] - 3 * SS), (p1[0] + 3 * SS, p1[1] + 3 * SS), 255, -1)
	cv2.rectangle(col, p0, p1, iron, -1)
	cv2.rectangle(col, p0, (p1[0], p0[1] + 4 * SS), rim, -1)
	cv2.circle(col, q(838, 440), 4 * SS, ink, -1, cv2.LINE_AA)
	cv2.rectangle(col, q(836, 440), q(840, 450), ink, -1)
	colr = cv2.resize(col, (w, h), interpolation=cv2.INTER_AREA)
	ar = cv2.resize(a, (w, h), interpolation=cv2.INTER_AREA).astype(np.float32) / 255.0
	# kłódka wystaje poniżej płyty – pudełko kolby kończy się na płycie, więc kłódka podniesiona w obrębie pudełka
	return np.dstack([colr, ar])


def build() -> dict:
	src = np.asarray(Image.open(SRC).convert("RGB")).astype(np.float32)
	h, w = src.shape[:2]
	clean, glow = degreen(src)
	m = flask_mask(h, w)
	hole = cv2.dilate((m > 0.02).astype(np.uint8), np.ones((9, 9), np.uint8))
	hole[PLATE_Y:, :BULB_X1] = 0
	hole[168:200, 800:878] = 1  # opar tuż nad kołnierzem (po zdjęciu zieleni zostaje brunatna plama)
	known = 1 - hole
	fill = pull_push(clean, known)
	fill = np.where(hole[..., None] == 1, cv2.GaussianBlur(fill, (0, 0), 5), clean)
	fill = np.where(hole[..., None] == 1, pull_push(fill, known), clean)
	# ziarno: wysokie częstotliwości mgły z lewej strony kolby (przesunięte w poziomie o szerokość kolby)
	hp = clean - cv2.GaussianBlur(clean, (0, 0), 3)
	shift = 380
	grain = np.zeros_like(clean)
	grain[:, shift:] = hp[:, :-shift]
	soft = cv2.GaussianBlur(hole.astype(np.float32), (0, 0), 2.5)[..., None]
	soft[PLATE_Y:, :BULB_X1] = 0
	patched = fill + grain * 0.6
	bg_src = np.clip(clean * (1 - soft) + patched * soft, 0, 255)
	bg_src = np.where(hole[..., None] == 1, np.clip(patched, 0, 255), bg_src)

	# --- kolba w stanach (pudełko FLASK_BOX) ---
	x0, y0, x1, y1 = FLASK_BOX
	mm = m[y0:y1, x0:x1]
	fs = src[y0:y1, x0:x1]
	fbg = bg_src[y0:y1, x0:x1]
	a3 = mm[..., None]
	# odjęcie domieszki tła na miękkiej krawędzi (kolor czysty pod alfą)
	part = (mm > 0.02) & (mm < 0.98)
	work = np.where(part[..., None], (fs - fbg * (1 - a3)) / np.maximum(a3, 0.05), fs)
	work = np.clip(work, 0, 255)
	ex = np.clip(work[..., 1] - np.maximum(work[..., 0], work[..., 2]), 0, None)
	kk = np.clip(ex / 90.0, 0, 1)[..., None]
	ready = np.clip(work * (1.0 + 0.45 * kk) + np.array([70, 60, 55]) * kk * 0.7, 0, 255)
	# szkło bez cieczy: szara rampa z luminancji (bez zieleni i brązu), jasny obrys szkła, wnętrze półprzezroczyste
	dg, _ = degreen(work)
	lum = dg.mean(axis=2, keepdims=True)
	bin_m = (mm > 0.5).astype(np.uint8)
	rim = (bin_m - cv2.erode(bin_m, np.ones((7, 7), np.uint8))).astype(np.float32)
	rim = np.clip(cv2.GaussianBlur(rim, (0, 0), 1.0) * 1.6, 0, 1) * mm
	glass = np.array([1.0, 0.97, 1.1])
	empty_rgb = np.clip(30 + lum * 0.9, 0, 255) * glass
	empty_rgb = empty_rgb * (1 - rim[..., None]) + np.array([118, 112, 130]) * rim[..., None]
	er = cv2.GaussianBlur(cv2.erode(bin_m, np.ones((9, 9), np.uint8)).astype(np.float32), (0, 0), 2.0)
	empty_a = mm * (1.0 - 0.55 * er)
	# blik z lewej-góry na bańce i szyjce
	hl = np.zeros(((y1 - y0) * SS, (x1 - x0) * SS), np.uint8)
	cv2.ellipse(hl, ((800 - x0) * SS, (430 - y0) * SS), (78 * SS, 70 * SS), 0, 190, 250, 255, 7 * SS, cv2.LINE_AA)
	cv2.line(hl, ((815 - x0) * SS, (232 - y0) * SS), ((815 - x0) * SS, (330 - y0) * SS), 255, 5 * SS, cv2.LINE_AA)
	hl = cv2.GaussianBlur(cv2.resize(hl, (x1 - x0, y1 - y0), interpolation=cv2.INTER_AREA).astype(np.float32) / 255.0,
		(0, 0), 1.5) * mm
	empty_rgb = empty_rgb * (1 - hl[..., None] * 0.6) + np.array([206, 200, 214]) * hl[..., None] * 0.6
	empty_a = np.maximum(empty_a, hl * 0.85)
	# zablokowana: ciemna sylwetka (bliżej `void` niż mgła tła) z szarym obrysem, bez połysku cieczy
	locked = np.clip(14 + lum * 0.25, 0, 255) * glass
	locked = locked * (1 - rim[..., None]) + np.array([66, 62, 74]) * rim[..., None]
	ch = chain_overlay(y1 - y0, x1 - x0, mm)
	locked = locked * (1 - ch[..., 3:4]) + ch[..., :3] * ch[..., 3:4]
	locked_a = np.maximum(mm, ch[..., 3])

	def rgba(rgb, al):
		return np.dstack([np.clip(rgb, 0, 255), np.clip(al, 0, 1) * 255]).astype(np.uint8)

	flasks = {"work": rgba(work, mm), "ready": rgba(ready, mm), "empty": rgba(empty_rgb, empty_a),
		"locked": rgba(locked, locked_a)}

	# --- poświata: zdjęta zieleń (barwa + natężenie). Pudełko kolby z marginesem (bez pieca: y < PLATE_Y + 20,
	# zanik w dół) oraz osobno piec (y ≥ PLATE_Y − 10, w obrysie lady) ---
	gl = cv2.GaussianBlur(glow, (0, 0), 2.0)
	inten = gl.max(axis=2)
	# barwa × alfa = dokładnie zdjęta zieleń (ADD przywraca obraz autora przy modulate 1)
	hue = gl / np.maximum(inten, 1e-3)[..., None] * 255.0
	al = np.clip(inten / 255.0, 0, 1)
	# wnętrze kolby – poświata przygaszona (ciecz niesie własny kolor)
	inner = cv2.GaussianBlur(m, (0, 0), 4)
	al_halo = al * (1 - 0.6 * inner)
	gx0, gy0 = max(0, x0 - GLOW_PAD), 0
	gx1, gy1 = min(w, x1 + GLOW_PAD), PLATE_Y + 40
	fade = np.clip((PLATE_Y + 40 - np.arange(gy0, gy1)) / 60.0, 0, 1)[:, None]
	halo = rgba(hue[gy0:gy1, gx0:gx1], al_halo[gy0:gy1, gx0:gx1] * fade)
	# miękki zanik do krawędzi pudełka (bez twardych brzegów przy skalowaniu)
	hh, hw = halo.shape[:2]
	ey = np.minimum(np.arange(hh), hh - 1 - np.arange(hh)) / 40.0
	exx = np.minimum(np.arange(hw), hw - 1 - np.arange(hw)) / 60.0
	edge = np.clip(np.minimum(ey[:, None], exx[None, :]), 0, 1)
	edge[: hh // 2] = np.clip(np.minimum(exx[None, :], 1.0), 0, 1).repeat(hh // 2, 0)  # góra: słup oparu do krawędzi
	halo[..., 3] = (halo[..., 3].astype(np.float32) * edge).astype(np.uint8)
	fx0, fy0, fx1, fy1 = 600, PLATE_Y - 10, 1080, 900
	fade2 = np.clip((np.arange(fy0, fy1) - (PLATE_Y - 10)) / 20.0, 0, 1)[:, None]
	furn = rgba(hue[fy0:fy1, fx0:fx1], al[fy0:fy1, fx0:fx1] * fade2)

	# --- tło: pełna wysokość → 1080, boki przycięte wokół osi lady ---
	sc = FIELD[1] / h
	src_w = round(FIELD[0] / sc)
	cx0 = AXIS_X - src_w // 2
	bg = np.clip(cv2.resize(bg_src[:, cx0:cx0 + src_w], FIELD, interpolation=cv2.INTER_CUBIC), 0, 255).astype(np.uint8)

	def to_bg(x, y):
		return [round((x - cx0) * sc, 1), round(y * sc, 1)]

	geo = {
		"note": "px tła alembic_room_bg (1401×1080); pliki kolby/poświaty w px źródła ×1 – na ekranie × bg_scale × skala stanowiska",
		"bg_scale": sc, "bg_crop_x_src": [int(cx0), int(cx0 + src_w)],
		"flask_size": [x1 - x0, y1 - y0],
		"flask_foot": [838 - x0, PLATE_Y - y0],  # punkt stania (środek dna bańki) w px pliku kolby
		"flask_bulb": [838 - x0, 441 - y0],  # środek bańki w px pliku kolby
		"glow_offset": [gx0 - x0, gy0 - y0],  # lewy górny róg poświaty względem pliku kolby (px źródła)
		"furnace_glow_pos": to_bg(fx0, fy0),
		"furnace_mouth": to_bg(838, 742),  # środek paleniska
		# stanowiska: punkt stania (px tła), skala kolby względem źródła, lustro (rurka na zewnątrz)
		"stations": [
			{"foot": to_bg(465, SLAB_TOP), "scale": 0.46, "mirror": True},
			{"foot": to_bg(838, PLATE_Y), "scale": 1.0, "mirror": False},
			{"foot": to_bg(1203, SLAB_TOP), "scale": 0.46, "mirror": False},
		],
	}
	return {"bg": bg, "flasks": flasks, "halo": halo, "furnace": furn, "geo": geo,
		"clean_src": bg_src.astype(np.uint8), "mask": m}


def main() -> None:
	r = build()
	os.makedirs(OUT, exist_ok=True)
	Image.fromarray(r["bg"]).save(os.path.join(OUT, "alembic-room-bg.png"))
	for k, v in r["flasks"].items():
		Image.fromarray(v, "RGBA").save(os.path.join(OUT, "alembic-flask-%s.png" % k))
	Image.fromarray(r["halo"], "RGBA").save(os.path.join(OUT, "alembic-flask-glow.png"))
	Image.fromarray(r["furnace"], "RGBA").save(os.path.join(OUT, "alembic-furnace-glow.png"))
	with open(os.path.join(OUT, "alembic-room.json"), "w") as f:
		json.dump(r["geo"], f, indent=1)
	print("bg", r["bg"].shape, "halo", r["halo"].shape, "furnace", r["furnace"].shape)
	print(json.dumps(r["geo"]))
	if "--preview" in sys.argv:
		os.makedirs(PREV, exist_ok=True)
		Image.fromarray(r["clean_src"]).save(os.path.join(PREV, "alembic_bg_clean_src.png"))


if __name__ == "__main__":
	main()
