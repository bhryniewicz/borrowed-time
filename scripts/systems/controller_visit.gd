# Wizyta kontrolera = Nieprawidlowosc (decyzje autora 23. i 25.12.2026): symbol z polem "visit" na siatce zwyklego spinu
# (takze w kolumnie po respinie) -> wybor rozporzadzenia ta sama oferta co przy progach (YearsSystem.open_visit_offer
# -> shackle_offer / pick_shackle). Liczba kontrolerow -> liczba drukow (choices: 1 -> 3, 2 -> 2, 3+ -> 1).
# Pula: dawne Kajdany i kary DecreeDef (DecreeOffer). Drugi wyzwalacz obok progow fal; Niepokoj bez zmian.
# Bezpieczniki petli pietra (allowed): kontroler wchodzi na bebny tylko, gdy wizyta jest dozwolona, wiec kazdy widoczny
# cos znaczy.
# Kolejnosc: reels_spun (visit_cells) -> wyplata spinu -> controller_visit -> delay_s -> shackle_offer + screen_opened.
#  - kilka symboli naraz albo wizyta w toku = jedna wizyta;
#  - bonus z tego samego spinu, jackpot, wybor Ocalonego, otwarta oferta i inne pauzy maja pierwszenstwo:
#    wizyta czeka (QUEUED);
#  - pusta pula: controller_visit {offer: false} i shackle_skipped, bez wyboru;
#  - spin bonusowy ma wlasny worek – kontrolera tam nie ma.
# Druga droga (31.12.2026): kara decree w Dziale umow wzywa Kontrole bez symbolu – call_in(). Ten sam pokaz i oferta jak
# od jednego kontrolera; bez delay_s, pauza spotkania jej nie wstrzymuje, bezpieczniki automatu sie nie licza.
# Piasek leci od spinu do otwarcia oferty (decyzja autora 23.12.2026: animacje kosztuja czas), potem pauza shackles.
# Umowy na boku (SideDealSystem): kazda wizyta uniewaznia jedna (on_controller) – tuz przed oferta, a przy pustej
# puli od razu; ich podejrzenie podnosi wage symbolu.
# UI: w handlerze controller_visit zglasza PAUSE_CONTROLLER_ANIM (push_pause; tylko znacznik – Hourglass.anim_running)
# i zdejmuje ja na forms_due – oferta czeka na to zamiast na delay_s. Bez UI (headless, boty) wystarcza delay_s
# w tickach, wiec gra nigdy nie staje.
# Stan = pole YearsSystem.visit (zapis zycia: SaveCodec). Liczby: reels.visit.*, waga symbolu w reels.symbols (ROBOCZE).
class_name ControllerVisit
extends RefCounted

const SOURCE := "controller"
const WHY_VISIT: StringName = &"controller_visit"
const FROM_REELS: StringName = &"reels"
const IDLE := "idle"
const QUEUED := "queued"
const SHOW := "show"

var phase: String = IDLE
## Pola siatki z symbolem kontrolera, numer spinu i ticki do otwarcia oferty.
var cells: Array[int] = []
var spin_n: int = 0
var wait: int = 0
## Kontrola wezwana umowa (call_in), a nie symbolem.
var called: bool = false
## Bezpieczniki: krecenie ostatniej wizyty (-1 = nie bylo), krecenia zrobione przed tym pietrem, wizyty na pietrze.
var last_spin: int = -1
var floor_spin: int = 0
var count_floor: int = 0


## Czy symbol wzywa kontrolera (reels.symbols[].visit).
static func is_visit_sym(id: String) -> bool:
	return id != "" and bool(ReelSystem.symbol_def(id).get("visit", false))


## Pola siatki z symbolem kontrolera; col >= 0 – tylko ta kolumna (respin).
static func cells_in(g: Array, cols: int, col: int = -1) -> Array[int]:
	var out: Array[int] = []
	for i in g.size():
		if is_visit_sym(str(g[i])) and (col < 0 or i % cols == col):
			out.append(i)
	return out


## Czy symbol jest teraz w worku.
func allowed() -> bool:
	if active() or Run.phase.is_fighting() or count_floor >= int(_cfg("max_per_floor")):
		return false
	var done := Run.reels.spins
	if last_spin >= 0 and done - last_spin < int(_cfg("min_spins_between")):
		return false
	return Run.phase.depth > 1 or done - floor_spin + 1 >= int(_cfg("first_floor_min_spins"))


func on_floor() -> void:
	floor_spin = Run.reels.spins
	count_floor = 0


## Kontroler na siatce sprowadza kolejnych: kazda kolumna bez niego z szansa extra_chance.
static func bring_more(g: Array[String], cols: int) -> void:
	var at := cells_in(g, cols)
	if at.is_empty():
		return
	var sym := g[at[0]]
	for c in cols:
		if cells_in(g, cols, c).is_empty() and Rng.roll(DecreeOffer.STREAM, _cfg("extra_chance")):
			g[Rng.randi_range(DecreeOffer.STREAM, 0, floori(g.size() / float(cols)) - 1) * cols + c] = sym


## Liczba drukow w ofercie dla n kontrolerow.
static func choices_for(n: int) -> int:
	var table: Array = DB.balance.get_value("reels.visit.choices", [])
	return int(table[clampi(n, 1, table.size()) - 1]) if not table.is_empty() else 0


static func _cfg(key: String) -> float:
	return float(DB.balance.get_value("reels.visit." + key, 0.0))


func active() -> bool:
	return phase != IDLE


## Po wyplacie spinu: zglasza wizyte (visit_cells z reels_spun). Pusta lista albo wizyta w toku = nic.
func request(at: Array[int], spin: int) -> void:
	if at.is_empty() or active():
		return
	cells = at.duplicate()
	spin_n = spin
	last_spin = spin
	count_floor += 1
	phase = QUEUED
	_try_begin()


## Kontrola wezwana poza automatem (`from` = zrodlo w controller_visit). Bez animacji UI oferta otwiera sie od razu.
## Wolajacy sprawdza active() i YearsSystem.has_visit_offer().
func call_in(from: StringName) -> void:
	cells = []
	spin_n = Run.reels.spins
	called = true
	phase = SHOW
	wait = 0
	_announce(true, 0.0, from)
	if not Hourglass.anim_running(Hourglass.PAUSE_CONTROLLER_ANIM):
		_finish()


func _announce(offer: bool, delay: float, from: StringName) -> void:
	EventBus.emit(&"controller_visit", {"cells": cells.duplicate(), "spin_n": spin_n, "offer": offer,
		"delay_s": delay, "source": String(from)})


## Wolane z YearsSystem.tick (takze w pauzie).
func tick() -> void:
	if phase == QUEUED:
		_try_begin()
	elif phase == SHOW:
		if Hourglass.anim_running(Hourglass.PAUSE_CONTROLLER_ANIM):
			wait = 0  # animacja UI zastepuje delay_s: oferta zaraz po jej koncu
		elif not _blocked():
			wait -= 1
			if wait <= 0:
				_finish()


## Pauza (inna decyzja, menu; nie czekanie na PLAY), bonus (takze jego animacja) i Ocalony maja pierwszenstwo.
## Ocalony bez dostepnej opcji nie blokuje (nie ma czego wybrac).
## Wezwana umowa trwa w spotkaniu, wiec jego pauza jej nie wstrzymuje (menu tak).
func _blocked() -> bool:
	if called:
		return Hourglass.pause_reasons().any(func(r: StringName) -> bool:
			return r != Hourglass.PAUSE_ENCOUNTER and r != Hourglass.PAUSE_WAVE_READY)
	if Hourglass.is_blocked() or Hourglass.anim_running(Hourglass.PAUSE_REELS_BONUS_ANIM) \
			or Run.jackpot.active():
		return true
	return Run.reels != null and (Run.reels.mode == ReelSystem.MODE_BONUS or Run.reels.survivor_waiting())


func _try_begin() -> void:
	if _blocked():
		return
	var delay := maxf(0.0, float(DB.balance.get_value("reels.visit.delay_s", 0.0)))
	var offer := Run.years_sys.has_visit_offer()
	phase = SHOW if offer else IDLE
	wait = DB.balance.s_to_ticks(delay)
	_announce(offer, delay if offer else 0.0, FROM_REELS)
	if not offer:
		Run.side_deals.on_controller()
		EventBus.emit(&"shackle_skipped", {"stage": 0, "n": 1, "reason": "pool_empty", "source": SOURCE})


func _finish() -> void:
	phase = IDLE
	called = false
	Run.side_deals.on_controller()
	Run.years_sys.open_visit_offer(maxi(1, cells.size()))  # od tej chwili pauza shackles


## Snapshot reels.visit.
func to_json() -> Dictionary:
	return {"phase": phase, "cells": cells.duplicate() if active() else [], "left_s": DB.balance.ticks_to_s(wait)
		if phase == SHOW else 0.0}
