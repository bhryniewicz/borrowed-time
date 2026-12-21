# ReelBonusTime – wszystkie czasy prezentacji maszyny bonusowej w jednym miejscu (to nie balans – balans bonusu jest
# w data/balance.json `reels.bonus`) + oś czasu spinu bonusowego zbudowana z payloadu `reels_bonus_spun`.
# Źródła: kontrakty art/anim_v3/reels_bonus_src/{przemiana,komunikat,sym_*}/README.md, dźwięki – README audio
# (kulminacje: trigger 0,62 s; morph 1,72 s; banner 0,90 s; spin – stopy 1,20 / 1,70 / 2,40 s; wygrane 0,30 s).
#
# Kolejność (propozycja Grafika, 16.12.2026): zwykły pokaz czaszek kończy się → przemiana (2,5 s) → komunikat wchodzi
# w 1,3 s przemiany (pas i ciernie otwierają się, gdy kurtyna krwi spływa; litery wbijają się tuż po błysku złota
# w 2,15 s) → wajcha aktywna od klatki 60 komunikatu (3,3 s od startu przemiany), pętla oczekiwania.
# Spin bonusowy (3 wysokie bębny, życzenie autora 17.12.2026; t = 0 – zdarzenie reels_bonus_spun = dobicie wajchy):
# komunikat wychodzi 0,5 s, bębny stają 1,2 / 1,7 / 2,4 s (napięcie: dwa pierwsze takie same → trzeci zwalnia
# i staje w TENSE_STOP_S), pokaz: bębny po kolei co 1,0 s (taśmy 2,0 s nachodzą); trójka – jeden pokaz całej maszyny
# (bębny co 2 tiki, mnożnik i suma), suma 2,6 s, powrót maszyny 1,2 s.
class_name ReelBonusTime
extends RefCounted

# --- przemiana (s od startu przemiany) ---
const MORPH_S := 2.50
const EYES_STEP_S := 0.08
const EMBER_T0 := 0.30
const EMBER_STEP_S := 0.04
const EMBER_FLY_S := 0.20
const EMBER_TRAIL := 4
const ARCH_T := 0.50
const CRACK_T := 0.50
const FLASH_T := 2.15
const FLASH_S := 0.20
const GLOW_IN := Vector2(1.25, 2.05)  # łuna: liniowo 0 → GLOW_LVL
const GLOW_LVL := 0.55
const GLOW_FLASH_S := 0.35
const KNOB_IN_T := 2.25
const KNOB_IN_S := 0.25
## dźwięki przemiany: trigger od 0,12 s pliku (dzwon 0,62 s pliku = uderzenie czaszki w łuku 0,50 s); morph startuje
## tak, żeby jego rozbłysk (1,72 s pliku) padł na błysk medalionu (2,15 s)
const SND_TRIGGER_FROM := 0.12
const SND_MORPH_AT := 0.43
## wejście w bonus z wybuchu (autor 19.12.2026: „wybuch 1 i 2 wybuch dla ostatecznej próby”): pociągnięcie kończy
## się w wybuchu 2 (ReelPlay.bonus_entry) – przemiana startuje wtedy od ENTRY_MORPH_FROM (kurtyna w pół drogi; skok
## zasłaniają klatki uderzeniowe), a Karta Wyroku wyłania się z wybuchu (ReelBonusBanner.start_blast) – bez dzwonu
## trigger (huk wybuchu 2 gra ReelBigShot); dźwięk morph od miejsca pliku zgodnego z osią przemiany
const ENTRY_MORPH_FROM := 1.30
const RM_FADE_IN_S := 0.40  # „ogranicz ruch”: przenikanie ram
const RM_FADE_OUT_S := 0.30

# --- komunikat (s od startu komunikatu; taśmy 30 kl./s) ---
const BANNER_AT := 1.30  # start komunikatu w osi przemiany
const BANNER_READY_S := 1.40  # komunikat v6 (Karta Wyroku): tabliczka „CIĄGNIJ WAJCHĘ” wchodzi – można ciągnąć
## uderzenie dźwięku (0,92 s pliku) = uderzenie napisu v6 (T_TITLE 1,10 + hit-stop 0,05 = 1,15 s); tykanie przed
## uderzeniem idzie pod spadanie i drżenie karty
const BANNER_SND_AT := 0.23
## wbicie karty v6 (T_LAND 0,50 s): huk z ostrym atakiem (szczyt 0,30 s pliku; dźwięk v2 21.12.2026)
const BANNER_HIT_SND := "reel_bonus_card_hit"
const BANNER_HIT_SND_AT := 0.20
const BANNER_OUT_S := 0.60  # wyjście v6: zapadnięcie w punkt (README v6)
const BANNER_DIM := 90.0 / 255.0
const RM_BANNER_S := 0.20

# --- powrót ---
const BACK_S := 1.20
const SND_BACK_AT := 0.30

# --- spin bonusowy (s od zdarzenia) ---
const STOPS_S: Array[float] = [1.2, 1.7, 2.4]
const COL_STAGGER_S := 0.10
const T_ANT := 0.16  # cięższe cofnięcie
const ANT_ROWS := 0.22
const T_ACC := 0.28
const T_DEC := 0.42
const VREF := 5.5  # symbole/s (podziałka bębna ReelBonusReels.PITCH) – ciężej niż zwykłe bębny
const V_END := 2.6
const OVERSHOOT := 0.14
const T_SETTLE := 0.22
const SND_SPIN_FROM := 0.20  # lever gra dźwięk przy kliknięciu; zdarzenie po LEVER_DOWN_S → plik od tej chwili
const SHOW0_DELAY_S := 0.25
const SINGLE_STEP_S := 1.0
const STRIP_S := 2.0  # taśmy win_* (60 tików @ 30 fps)
const LINE_S := 2.6  # pokaz trójki (cała maszyna)
## napięcie (dwa pierwsze bębny takie same): trzeci bęben hamuje dłużej i staje później; dźwięk spinu cichnie
## w TENSE_HUSH_S i wraca od TENSE_SND_FROM pliku tuż przed zatrzymaniem (jego stuk 2,4 s = stop)
const TENSE_STOP_S := 3.5
const TENSE_DEC := 1.35
const TENSE_V_END := 1.2
const TENSE_HUSH_S := 2.05
const TENSE_SND_FROM := 2.30
const LINE_CELL_STAGGER_S := 2.0 / 30.0  # 3 jackpoty w linii – pola startują co 2 tiki
const SUM_S := 2.6
const FLY_S := 0.45
const PLAQUE_FLY_S := 0.28
const RM_SUM_S := 1.6

var payload: Dictionary
var grid: Array = []
## chwile zatrzymania bębnów (s) i napięcie na trzecim
var stops: Array[float] = []
var tension := false
## pokazy: {sym, cells, line (0 – trójka, −1 – bęben), res, amount, mult, ids, t0, t1, k}
var shows: Array[Dictionary] = []
var t_sum := 0.0
var end_s := 0.0
## ogłoszenie najlepszej nagrody na środku pola gry (ReelBonusPrize.pick; {} – brak) i jego start (−1 – brak)
var prize: Dictionary = {}
var prize_t0 := -1.0


static func spin(p: Dictionary) -> ReelBonusTime:
	var r := ReelBonusTime.new()
	r.payload = p
	r.grid = (p.get("grid", []) as Array).duplicate()
	r.stops = STOPS_S.duplicate()
	r.tension = r.grid.size() >= 3 and str(r.grid[0]) != "" and str(r.grid[0]) == str(r.grid[1])
	if r.tension:
		r.stops[2] = TENSE_STOP_S
	var t := r.stops[r.stops.size() - 1] + T_SETTLE + SHOW0_DELAY_S
	var prizes: Array = (p.get("prizes", []) as Array).duplicate()
	prizes.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("reel", 0)) < int(b.get("reel", 0)))
	if bool(p.get("triple", false)) and not prizes.is_empty():
		# trójka: jeden pokaz całej maszyny – suma nagród bębnów (UI nie liczy reguł: kwoty z payloadu, tylko suma)
		var d0 := prizes[0] as Dictionary
		var cells: Array[int] = []
		var amt := 0.0
		var ids: Array = []
		for pr: Variant in prizes:
			var d := pr as Dictionary
			cells.append(int(d.get("reel", cells.size())))
			amt += float(d.get("amount", 0.0))
			ids.append_array(d.get("ids", []))
		r.shows.append({"sym": str(d0.get("sym", "")), "cells": cells, "line": 0, "res": str(d0.get("res", "")),
			"amount": amt, "mult": float(d0.get("mult", 1.0)), "ids": ids, "k": 0, "t0": t, "t1": t + LINE_S,
			"strip_end": t + STRIP_S + LINE_CELL_STAGGER_S * 2.0})
		t += LINE_S
	else:
		var last := t
		for pr: Variant in prizes:
			var d := pr as Dictionary
			var reel := int(d.get("reel", (d.get("cells", [0]) as Array)[0]))
			var cells1: Array[int] = [reel]
			var t0 := t + SINGLE_STEP_S * r.shows.size()
			r.shows.append({"sym": str(d.get("sym", "")), "cells": cells1, "line": -1, "res": str(d.get("res", "")),
				"amount": float(d.get("amount", 0.0)), "mult": float(d.get("mult", 1.0)),
				"ids": (d.get("ids", []) as Array).duplicate(), "k": r.shows.size(), "t0": t0,
				"t1": t0 + SINGLE_STEP_S, "strip_end": t0 + STRIP_S})
			last = t0 + STRIP_S
		t = last
	# po pokazach na bębnach – ogłoszenie wygranej na środku pola gry, potem plakietka sumy
	r.prize = ReelBonusPrize.pick(p)
	if Settings.reduce_motion:  # wynik od razu – ogłoszenie statyczne i plakietka sumy
		t = 0.0
		r.shows.clear()
	if not r.prize.is_empty():
		r.prize_t0 = t
		t += ReelBonusPrize.length_s(r.prize)
	r.t_sum = t
	r.end_s = t + (RM_SUM_S if Settings.reduce_motion else SUM_S)
	return r


## Pokaz, którego plakietka trwa w chwili t (bęben: do startu następnego; trójka: cały pokaz).
func show_at(t: float) -> Dictionary:
	var out := {}
	for sh in shows:
		if t >= float(sh["t0"]) and t < float(sh["t1"]):
			out = sh
	return out


## Trójka jackpotów (pokaz całej maszyny z wariantem `_big`).
func is_jackpot_line(sh: Dictionary) -> bool:
	return int(sh["line"]) >= 0 and (bool(payload.get("jackpot", false))
		or str(sh["sym"]) == str(DB.balance.get_value("reels.bonus.jackpot_sym", "")))
