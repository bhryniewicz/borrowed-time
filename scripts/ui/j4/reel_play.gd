# ReelPlay – oś czasu jednego pociągnięcia wajchy (prezentacja automatu v3, makieta zatwierdzona 16.12.2026:
# scratchpad mock/common.py – line_shows / total_window). Zbudowana z payloadu `reels_spun` (GameAPI.decide
# pull_lever → result). Czas `t` = sekundy od zdarzenia (start bębnów). Wszystkie czasy prezentacji automatu są TUTAJ
# (jedno miejsce; to nie balans – balans automatu jest w data/balance.json `reels`).
#
# Kolejność: bębny stają STOPS_S (od lewej) → po WIN_DELAY_S pokazy wygranych po kolei (wpis `wins` = jeden pokaz;
# 2,0 s przy jednej wygranej, 1,5 s przy kilku) → faza sumy TOTAL_S[tier] (licznik dolicza; tier 3 – Wielki Strzał).
# UI nic nie liczy: kwoty, linie, pola i tier są z payloadu.
# „Prawie trafione” (bonus o jeden symbol, `near`): ostatni bęben staje później – stałe w ReelNearMiss.
class_name ReelPlay
extends RefCounted

# --- wajcha (od kliknięcia) ---
const LEVER_DOWN_S := 0.20
const LEVER_HOLD_S := 0.14
const LEVER_UP_S := 0.70
## pliki reel_* zaczynają się 0,2 s przed chwilą zdarzenia (cięte z makiety od t − 0,2 s) – gramy je od tego miejsca
const SND_PREROLL_S := 0.20

# --- bębny (od zdarzenia reels_spun = dobicie wajchy) ---
const STOPS_S: Array[float] = [0.8, 1.1, 1.4]
const COL_STAGGER_S := 0.07
const T_ANT := 0.10  # cofnięcie w górę przed startem
const ANT_ROWS := 0.16
const T_ACC := 0.15
const T_DEC := 0.26
const VREF := 13.5  # wiersze/s – pełna prędkość
const V_END := 3.8  # prędkość w chwili uderzenia o zapadkę
const OVERSHOOT := 0.10  # przeskok w dół (wiersze)
const T_SETTLE := 0.13
const FLASH_S := 0.10  # błysk kolumny przy zatrzymaniu

# --- pokaz ---
const WIN_DELAY_S := 0.15
const SHOW_SINGLE_S := 2.0
const SHOW_MULTI_S := 1.5
## faza sumy wg tier (0 – brak)
const TOTAL_S: Array[float] = [0.0, 0.7, 1.1, 3.2]
const FADE_S := 0.22
## taśmy animatora trwają SHOW_SINGLE_S – przy kilku liniach przyspieszone
const STRIP_S := 2.0
## WIELKI STRZAŁ v2 (tier ≥ 3, zwykły spin; ReelBigShot; oś: art/anim_v3/reels_bonus_src/strzal_v2/README.md):
## pokaz zaczyna się big_s = zatrzymanie + WIN_DELAY_S (zalążek, klatki uderzeniowe, wbicie napisu), linie od
## big_s + BIG_SHOT_LEAD_S co BIG_LINE_S, finał (tw0) po ostatniej linii, koniec pociągnięcia (end_s) = przekazanie:
## dolot strug krwi do czaszki w łuku (start przemiany w bonus) / koniec topnienia napisu. Reszta osi – reel_bigshot.gd.
const BIG_SHOT_LEAD_S := 1.75
const BIG_LINE_S := 0.65
const BIG_SHOT_TOTAL_S := 1.20
## wejście w bonus: koniec pociągnięcia tuż po fazie sumy (kolejność punktów reżyserii „total” → „end”)
const ENTRY_END_EPS_S := 0.001
## Wygrane v2 (ReelWinFx.WIN_FX_V2): 2 linie naraz bez pełnego ekranu (autor 18.12.2026: „to już za dużo”) – mocny
## wariant w polu wygranych u góry (ReelWinBoard): linie co BIG_LINE_S od BOARD_BIG_LEAD_S, suma BOARD_BIG_TOTAL_S
## (całość krótsza od pełnego WIELKIEGO STRZAŁU – blokada wajchy nie rośnie)
const BOARD_BIG_LEAD_S := 0.35
const BOARD_BIG_TOTAL_S := 1.60
## przełącznik mocnego wariantu „WIELKI STRZAŁ! / N LINIE NARAZ” w polu wygranych (autor 18.12.2026: „usuńmy
## animację wielkiego strzału”) – false: wielka wygrana (tier ≥ 3) = linie po kolei jak każda inna; kod zostaje
const BOARD_BIG_ON := false
## wielka wygrana bez WIELKIEGO STRZAŁU (tier ≥ 3, ReelBigShot.BIG_SHOT_ON = false): kilka linii po HUGE_LINE_S
## (jedna – SHOW_SINGLE_S), faza sumy HUGE_TOTAL_S – blokada wajchy krótsza niż z pokazem (1 linia 4,15 s jak
## dotąd; 2 linie 4,35 s zamiast 4,80; 3 linie 5,45 s zamiast 6,45; od HUGE_MANY pokazów po HUGE_LINE_MANY_S –
## 4 pokazy 5,75 s zamiast 7,10, 6 pokazów 7,55 s zamiast 8,40)
const HUGE_LINE_S := 1.10
const HUGE_MANY := 4
const HUGE_LINE_MANY_S := 0.90
const HUGE_TOTAL_S := 0.60

var payload: Dictionary
var grid: Array = []
var wins: Array = []
var tier := 0
var total: Dictionary = {}
## pokazy: {sym, cells:Array[int], line:int, res, amount, grade, wild_cells:Array (pola wildu), t0, t1, k}
var shows: Array[Dictionary] = []
var show_s := SHOW_SINGLE_S
var tw0 := 0.0  # faza sumy
var tw1 := 0.0
var end_s := 0.0  # koniec całego pociągnięcia (wajcha odblokowana)
var big_shot := false  # pokaz WIELKIEGO STRZAŁU
var big_s := 0.0  # start WIELKIEGO STRZAŁU
var board_big := false  # 2 linie naraz w polu wygranych (wygrane v2) – bez pełnego ekranu
## wejście w bonus (autor 19.12.2026: „wybuch 1 i 2 wybuch dla ostatecznej próby”): z pokazu zostaje tylko zalążek
## (wybuch 1) i klatki uderzeniowe (wybuch 2) – bez linii i podliczania; koniec pociągnięcia = wybuch 2
var bonus_entry := false
## chwile zatrzymania bębnów tego pociągnięcia (respin – ostatnia pozycja) i ustanie ostatniego
var stops: Array[float] = STOPS_S.duplicate()
var settle_s := T_SETTLE
## „prawie trafione” (ReelNearMiss.from_payload; {} – nie zachodzi); `near_slow` – z wydłużonym ostatnim bębnem
var near := {}
var near_slow := false


static func from_payload(p: Dictionary) -> ReelPlay:
	var r := ReelPlay.new()
	r.payload = p
	r.grid = (p.get("grid", []) as Array).duplicate()
	r.wins = (p.get("wins", []) as Array).duplicate(true)
	r.tier = int(p.get("tier", 0))
	r.total = (p.get("total", {}) as Dictionary).duplicate()
	r.big_shot = ReelBigShot._wants(p)  # wygrane v2: pełny ekran od ReelWinFx.FULLSCREEN_MIN_LINES linii
	r.board_big = BOARD_BIG_ON and not r.big_shot and r.tier >= 3 and str(p.get("mode", "normal")) != "bonus"
	r.bonus_entry = r.big_shot and bool(p.get("bonus_triggered", false))
	r.near = ReelNearMiss.from_payload(p)
	r.near_slow = not r.near.is_empty() and not Settings.reduce_motion
	if r.near_slow:
		r.stops[r.stops.size() - 1] += ReelNearMiss.EXTRA_S
		if not bool(r.near["hit"]):
			r.settle_s = ReelNearMiss.SIGH_S
	r._build()
	return r


func _build() -> void:
	var t_stop := last_stop()
	if wins.is_empty():
		end_s = rest_s()
		tw0 = end_s
		tw1 = end_s
		return
	var huge := _huge()
	show_s = BIG_LINE_S if big_shot or board_big else (SHOW_SINGLE_S if wins.size() == 1
		else (SHOW_MULTI_S if not huge else (HUGE_LINE_MANY_S if wins.size() >= HUGE_MANY else HUGE_LINE_S)))
	var t := t_stop + (WIN_DELAY_S if settle_s <= T_SETTLE else settle_s)
	big_s = t
	if bonus_entry:
		_build_entry(t + ReelBigShot.IMPACT_AT)
		return
	if big_shot:
		t += BIG_SHOT_LEAD_S
	elif board_big:
		t += BOARD_BIG_LEAD_S
	for k in wins.size():
		var w: Dictionary = wins[k]
		var cells: Array[int] = []
		for c: Variant in w.get("cells", []):
			cells.append(int(c))
		shows.append({"sym": str(w.get("sym", "")), "cells": cells, "line": int(w.get("line", -1)),
			"res": str(w.get("res", "")), "amount": float(w.get("amount", 0.0)), "grade": int(w.get("grade", 1)),
			"wild_cells": (w.get("wild_cells", []) as Array).duplicate(), "t0": t, "t1": t + show_s, "k": k})
		t += show_s
	tw0 = t
	tw1 = t + (BIG_SHOT_TOTAL_S if big_shot else (BOARD_BIG_TOTAL_S if board_big
		else (HUGE_TOTAL_S if huge else TOTAL_S[clampi(tier, 0, TOTAL_S.size() - 1)])))
	end_s = tw1


## Wejście w bonus: pokazy linii zerowej długości w chwili wybuchu 2 (`th`) – nagrody i dane zostają w `shows`,
## nic się nie podlicza; koniec pociągnięcia (przemiana + Karta Wyroku z wybuchu) tuż po fazie sumy.
func _build_entry(th: float) -> void:
	for k in wins.size():
		var w: Dictionary = wins[k]
		var cells: Array[int] = []
		for c: Variant in w.get("cells", []):
			cells.append(int(c))
		shows.append({"sym": str(w.get("sym", "")), "cells": cells, "line": int(w.get("line", -1)),
			"res": str(w.get("res", "")), "amount": float(w.get("amount", 0.0)), "grade": int(w.get("grade", 1)),
			"wild_cells": (w.get("wild_cells", []) as Array).duplicate(), "t0": th, "t1": th, "k": k})
	tw0 = th
	tw1 = th + ENTRY_END_EPS_S
	end_s = tw1


## Zatrzymanie ostatniego bębna.
func last_stop() -> float:
	return stops[stops.size() - 1]


## Wszystkie bębny ustały (po odbiciu od zapadki).
func rest_s() -> float:
	return last_stop() + settle_s


## Wielka wygrana zwykłego spinu pokazywana bez WIELKIEGO STRZAŁU (linie po kolei, krótsza oś).
func _huge() -> bool:
	return tier >= 3 and not big_shot and not board_big and str(payload.get("mode", "normal")) != "bonus"


## Prędkość odtwarzania taśm pokazu (2,0 s taśmy w show_s).
func strip_speed() -> float:
	return STRIP_S / show_s


## Pokaz trwający w chwili t (pusty słownik – żaden).
func show_at(t: float) -> Dictionary:
	for sh in shows:
		if t >= float(sh["t0"]) and t < float(sh["t1"]):
			return sh
	return {}


func has_wins() -> bool:
	return not shows.is_empty()


## Suma wygranej jednego zasobu (z payloadu `total`).
func total_of(res: String) -> float:
	return float(total.get(res, 0.0))
