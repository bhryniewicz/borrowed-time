#!/usr/bin/env python3
"""Sklep Demona – tło + ramka slotu z grafiki autora (Grafik, 20.12.2026, ROBOCZE, podgląd do decyzji autora).

Źródło: art/v3/src/sklep_tlo_zrodlo.png (1329×954, od autora): sprzedawca w kapturze za ladą, półki, świece,
a na dole 6 kamiennych ramek-slotów wpieczonych w obraz. Rozdzielamy na DWIE warstwy:

1. tło `shop_bg` – obraz bez ramek: ramki zamalowane mgłą (wypełnienie pull-push z otoczenia – każda kolumna bierze
   barwę z mgły nad i pod ramką oraz z wąskich przerw między ramkami – plus drobne ziarno przeniesione z mgły pod
   rzędem, żeby łata nie była gładsza od reszty obrazu). Odcięty pasek śmieci po prawej (x ≥ 1317, kawałek ramy
   panelu wklejony w obraz). Skala liniowa do całego pola gry sklepu 1401×1080 (1920 − SidePanelJ4.frame_width()
   519; sklep bez górnego paska od 20.12.2026): pełna wysokość źródła, boki przycięte symetrycznie (~40 px źródła).
2. ramka `shop_slot_frame` – jedna kamienna ramka (okno na ikonę + plakietka na cenę) wycięta z obrazu: alfa
   z różnicy względem zamalowanego tła (sylwetka, wypełnione wnętrze), wygładzona krawędź 1 px. Kod rozkłada ją sam
   w rzędzie (dowolna liczba slotów). Do tego geometria okna i plakietki w `shop-slot-frame.json`.

Uruchom: python3 art/v3/gen_shop_bg.py [--preview]
Wynik: assets/sprites/v3/shop/{shop-bg.png, shop-slot-frame.png, shop-slot-frame.json}
"""
import json
import os
import sys

import cv2
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", ".."))
SRC = os.path.join(HERE, "src", "sklep_tlo_zrodlo.png")
OUT = os.path.join(REPO, "assets", "sprites", "v3", "shop")
PREV = os.path.join(REPO, "art", "previews")

CROP_RIGHT = 1317  # x ≥ 1317 – pasek ramy panelu wklejony w obraz (nie należy do sceny)
FIELD = (1401, 1080)  # całe pole gry sklepu (1920 − panel 519; bez górnego paska od 20.12.2026)
# Ramki w źródle [x0, x1] (włącznie), wspólne y – zmierzone z profilu jasności.
FRAMES_X = [(154, 297), (320, 457), (484, 625), (653, 793), (819, 958), (986, 1129)]
FRAME_Y = (601, 765)
PAD = 5  # margines maski (ciemny obrys + cień pod ramką)
# Ramka na zasób: druga od lewej (najmniej czerwonego odblasku świec). Prostokąt kamienia z obrysem [x0, y0, x1, y1]
# (włącznie) i geometria wnętrza względem jego lewego górnego rogu – z profilu jasności.
FRAME_BOX = (318, 601, 459, 766)
CORNER = 4
WINDOW = [21, 15, 101, 87]
PLAQUE = [22, 114, 98, 37]
PITCH = 166


def pull_push(img: np.ndarray, known: np.ndarray, levels: int = 9) -> np.ndarray:
	"""Wypełnienie dziur: piramida znormalizowanych średnich (gładko, bez smug kierunkowych jak Telea/NS)."""
	w = known.astype(np.float32)
	pyr = [(img * w[..., None], w)]
	for _ in range(levels):
		c, ww = pyr[-1]
		c2 = cv2.pyrDown(c)
		w2 = cv2.pyrDown(ww)
		pyr.append((c2, w2))
	# od najgrubszego poziomu w górę: tam gdzie waga mała – bierz z poziomu niżej (rozmytego)
	c, ww = pyr[-1]
	est = c / np.maximum(ww, 1e-6)[..., None]
	for c, ww in reversed(pyr[:-1]):
		up = cv2.resize(est, (c.shape[1], c.shape[0]), interpolation=cv2.INTER_LINEAR)
		a = np.clip(ww * 4.0, 0.0, 1.0)[..., None]
		local = c / np.maximum(ww, 1e-6)[..., None]
		est = local * a + up * (1.0 - a)
	return est


def frame_mask(h: int, w: int) -> np.ndarray:
	# cały rząd jednym prostokątem – wąskie przerwy między ramkami niosą odblask krawędzi kamienia (jasne pionowe
	# kreski po zamalowaniu), więc też idą do zamalowania
	m = np.zeros((h, w), np.uint8)
	m[FRAME_Y[0] - PAD:FRAME_Y[1] + PAD + 4, FRAMES_X[0][0] - PAD:FRAMES_X[-1][1] + PAD + 1] = 1
	return m


def build() -> dict:
	src = np.asarray(Image.open(SRC).convert("RGB")).astype(np.float32)
	h, w = src.shape[:2]
	hole = frame_mask(h, w)
	known = 1 - hole
	fill = pull_push(src, known)
	# druga runda na wypełnionym (wygładza schodki poziomów piramidy) – tylko w dziurze
	fill = np.where(hole[..., None] == 1, cv2.GaussianBlur(fill, (0, 0), 6), src)
	fill = np.where(hole[..., None] == 1, pull_push(fill, known), src)
	# ziarno: górne częstotliwości mgły tuż pod rzędem ramek (ten sam x), lekko przygaszone
	hp = src - cv2.GaussianBlur(src, (0, 0), 3)
	band_h = FRAME_Y[1] - FRAME_Y[0] + 2 * PAD + 5
	donor_y0 = FRAME_Y[1] + PAD + 4
	grain = np.zeros_like(src)
	y0 = FRAME_Y[0] - PAD
	donor = hp[donor_y0:donor_y0 + band_h][::-1]  # odbicie – brzeg łaty ciągnie ziarno z sąsiedztwa
	grain[y0:y0 + band_h] = donor[:min(band_h, h - y0)]
	soft = cv2.GaussianBlur(hole.astype(np.float32), (0, 0), 3)[..., None]
	out = src * (1 - soft) + (fill + grain * 0.55) * soft
	out = np.where(hole[..., None] == 1, fill + grain * 0.55, out)
	out = np.clip(out, 0, 255)

	# --- ramka: sylwetka = zmierzony prostokąt kamienia (ramka CUT, z obrysem 1 px), zaokrąglone narożniki,
	# krawędź wygładzona 1 px; na częściowej alfie odjęta domieszka mgły (kolor z zamalowanego tła) ---
	bx0, by0, bx1, by1 = FRAME_BOX
	s = src[by0:by1 + 1, bx0:bx1 + 1]
	b = out[by0:by1 + 1, bx0:bx1 + 1]
	fh, fw = s.shape[:2]
	ss = 4  # nadpróbkowanie maski (gładki łuk narożnika)
	big = np.zeros((fh * ss, fw * ss), np.uint8)
	r = CORNER * ss
	cv2.rectangle(big, (r, 0), (fw * ss - 1 - r, fh * ss - 1), 255, -1)
	cv2.rectangle(big, (0, r), (fw * ss - 1, fh * ss - 1 - r), 255, -1)
	for cx, cy in ((r, r), (fw * ss - 1 - r, r), (r, fh * ss - 1 - r), (fw * ss - 1 - r, fh * ss - 1 - r)):
		cv2.circle(big, (cx, cy), r, 255, -1)
	alpha = cv2.resize(big, (fw, fh), interpolation=cv2.INTER_AREA).astype(np.float32) / 255.0
	a3 = alpha[..., None]
	part = (alpha > 0.02) & (alpha < 0.98)
	col = np.where(part[..., None], (s - b * (1 - a3)) / np.maximum(a3, 0.05), s)
	rgba = np.dstack([np.clip(col, 0, 255), alpha * 255]).astype(np.uint8)
	geo = {"size": [int(fw), int(fh)],
		"window": WINDOW,  # [x, y, w, h] px pliku – ciemne okno na ikonę
		"plaque": PLAQUE,  # [x, y, w, h] px pliku – plakietka na cenę (wnętrze)
		"pitch": PITCH, "note": "zmierzone w źródle 1329×954 (art/v3/src/sklep_tlo_zrodlo.png); pitch = odstęp ramek"}

	# --- tło: pełna wysokość źródła → 1080; boki przycięte symetrycznie do proporcji pola (po ok. 40 px źródła
	# z każdej strony: skraj kolumny/drzewa po lewej i beczki/kotary po prawej) ---
	sc = FIELD[1] / h
	src_w = round(FIELD[0] / sc)
	cx0 = (CROP_RIGHT - src_w) // 2
	img = out[:, cx0:cx0 + src_w]
	bg = np.clip(cv2.resize(img, FIELD, interpolation=cv2.INTER_CUBIC), 0, 255).astype(np.uint8)
	geo["bg_scale"] = sc
	geo["bg_crop_x_src"] = [int(cx0), int(cx0 + src_w)]
	geo["row_y_bg"] = round(FRAME_Y[0] * sc)
	geo["row_x_bg"] = [round(((a + b) / 2 + 0.5 - cx0) * sc) for a, b in FRAMES_X]
	geo["row_cx_bg"] = round(((FRAMES_X[0][0] + FRAMES_X[-1][1]) / 2 + 0.5 - cx0) * sc)  # oś rzędu = oś lady
	return {"bg": bg, "frame": rgba, "geo": geo, "clean_src": out.astype(np.uint8)}


def main() -> None:
	r = build()
	os.makedirs(OUT, exist_ok=True)
	Image.fromarray(r["bg"]).save(os.path.join(OUT, "shop-bg.png"))
	Image.fromarray(r["frame"], "RGBA").save(os.path.join(OUT, "shop-slot-frame.png"))
	with open(os.path.join(OUT, "shop-slot-frame.json"), "w") as f:
		json.dump(r["geo"], f, indent=1)
	print("bg", r["bg"].shape, "frame", r["frame"].shape, r["geo"])
	if "--preview" in sys.argv:
		os.makedirs(PREV, exist_ok=True)
		Image.fromarray(r["clean_src"]).save(os.path.join(PREV, "shop_bg_clean_src.png"))


if __name__ == "__main__":
	main()
