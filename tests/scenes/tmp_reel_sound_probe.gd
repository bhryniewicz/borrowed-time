# TYMCZASOWA sonda dźwięków automatu (Reżyser, 23.12.2026) – do usunięcia po nagraniu. Prawdziwa gra (main.tscn),
# prawdziwe pociągnięcia wajchy (ReelLever.pull → GameAPI.decide), ale WYNIK na ekranie podmieniony w payloadzie
# reels_spun (tylko pokaz – jak reel_bonus_probe --inject). `--set=v3|old` – zestaw dźwięków (ReelSfx reel_set).
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
const FILL: Array[String] = ["key", "blood", "soul", "hourglass", "crown", "key", "soul", "key", "blood"]
const GAP_S := 0.9
## [etykieta, symbol, linie, tier, res, kwota, pola wilda, tryb: "" | "empty" | "near" | "bonus"]
const STEPS := [
	["KREW (mała wygrana)", "blood", [1], 1, "blood", 6, [], ""],
	["DUSZE", "soul", [0], 1, "souls", 6, [], ""],
	["KLUCZ", "key", [1], 1, "souls", 9, [], ""],
	["CZASZKA (bez bonusu) + zapowiedź 1-2-3", "skull", [1], 1, "blood", 9, [], ""],
	["KLEPSYDRA", "hourglass", [1], 1, "sand", 30, [], ""],
	["KORONA (średnia wygrana – warstwa 2)", "crown", [1], 2, "blood", 15, [], ""],
	["OCALONY (średnia – warstwa 2)", "survivor", [1], 2, "survivor", 1, [], ""],
	["KREW z PIECZĘCIĄ (wild)", "blood", [1], 1, "blood", 6, [4], ""],
	["DWIE LINIE (duża wygrana – warstwa 3)", "crown", [1, 2], 3, "blood", 15, [], ""],
	["PUSTY SPIN", "", [], 0, "", 0, [], "empty"],
	["PRAWIE TRAFIONE (pudło)", "skull", [], 0, "", 0, [], "near"],
	["WEJŚCIE W BONUS", "skull", [1], 1, "blood", 9, [], "bonus"],
]

var _i := -1
var _t := 0.0
var _all := 0.0
var _phase := 0  # 0 czeka na wolną maszynę, 1 po wejściu w bonus – czeka na gotowość, 2 po spinie bonusu, 3 koniec
var _lever: ReelLever
var _reels: ReelGrid
var _bonus: ReelBonus
var _inject: Array = []
var _label: Label


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--set="):
			DB.audio["reel_set"] = "" if a.get_slice("=", 1) == "old" else a.get_slice("=", 1)
	TranslationServer.set_locale("pl")
	Save.enabled = false
	Settings.persist = false
	DB.audio["triggers"] = {}  # bez dźwięków Piwnicy – słychać sam automat
	EventBus.reels_spun.connect(_on_spun)
	add_child(MAIN.instantiate())
	var layer := CanvasLayer.new()
	layer.layer = 120
	add_child(layer)
	_label = Label.new()
	_label.position = Vector2(40, 30)
	_label.add_theme_font_size_override(&"font_size", 40)
	layer.add_child(_label)
	_setup.call_deferred()


func _setup() -> void:
	GameAPI.start_life({"seed": 1})
	for bus: String in ["Music", "Clock"]:
		AudioServer.set_bus_mute(AudioServer.get_bus_index(bus), true)


func _on_spun(p: Dictionary) -> void:
	if _inject.is_empty():
		return
	var st := _inject
	_inject = []
	var lines: Array = DB.balance.get_value("reels.lines", [])
	var g: Array = FILL.duplicate()
	var wins: Array = []
	var total := {"blood": 0.0, "souls": 0.0, "sand": 0.0}
	for li: int in st[2]:
		var wc: Array = []
		for c: int in lines[li]:
			g[c] = "seal" if (st[6] as Array).has(c) else st[1]
			if (st[6] as Array).has(c):
				wc.append(c)
		wins.append({"sym": st[1], "line": li, "cells": (lines[li] as Array).duplicate(), "res": st[4],
			"amount": float(st[5]), "grade": 1, "wild_cells": wc})
		if total.has(st[4]):
			total[st[4]] += float(st[5])
	if st[7] == "near":
		g[3] = "skull"
		g[4] = "skull"
	p["grid"] = g
	p["wins"] = wins
	p["lines"] = (st[2] as Array).duplicate()
	p["tier"] = st[3]
	p["total"] = total
	p["bonus_triggered"] = st[7] == "bonus"
	p["bonus_spins"] = 1 if st[7] == "bonus" else 0
	p["trigger_sym"] = "skull" if st[7] == "bonus" else ""
	p["survivor_pending"] = 0
	for key: String in ["survivor_routed", "visit_cells", "wild_cells"]:  # w miejscu – logika ma tablice typowane
		if p.get(key) is Array:
			(p[key] as Array).clear()
	if p.get("wild_cells") is Array:
		(p["wild_cells"] as Array).append_array(st[6])
	p["shout_tier"] = 0
	p["shout_mult"] = 0
	p["shout_streak"] = false
	p["mode"] = "normal"
	if st[7] == "bonus":  # prawdziwy tryb bonusu na jeden spin – nagroda bonusu z logiki
		Run.reels.mode = ReelSystem.MODE_BONUS
		Run.reels.bonus_spins_left = 1


func _process(delta: float) -> void:
	_all += delta
	if _all > 170.0:
		print("TIMEOUT")
		get_tree().quit()
	if _lever == null:
		for n in get_tree().root.find_children("*", "ReelLever", true, false):
			_lever = n as ReelLever
		if _lever != null:
			_reels = _lever.get_parent().find_child("Reels", false, false) as ReelGrid
			_bonus = _lever.get_parent().find_child("ReelBonus", false, false) as ReelBonus
		return
	_t += delta
	match _phase:
		0:
			if _lever.busy or _reels.busy():
				_t = 0.0
			elif _t >= (1.5 if _i < 0 else GAP_S):
				_pull_next()
		1:
			if _bonus.state == ReelBonus.St.WAIT and not _lever.busy:
				if _t >= 2.0:
					_mark("SPIN BONUSOWY (prawdziwy wynik) + nagroda")
					_lever.pull()
					_phase = 2
					_t = 0.0
			else:
				_t = 0.0
		2:
			if _bonus.state == ReelBonus.St.IDLE and _t > 1.0:
				_phase = 3
				_t = 0.0
		3:
			if _t >= 1.5:
				print("DONE")
				get_tree().quit()


func _pull_next() -> void:
	_i += 1
	_t = 0.0
	if _i >= STEPS.size():
		_phase = 3
		return
	Run.reels.survivor_pending = 0
	Run.reels.mode = ReelSystem.MODE_NORMAL
	Run.years_sys.visit = ControllerVisit.new()
	Run.sand_ticks = DB.balance.s_to_ticks(100000.0)
	_inject = STEPS[_i]
	_mark(str(STEPS[_i][0]))
	if not _lever.pull():
		print("PULL FAILED %d" % _i)
	if STEPS[_i][7] == "bonus":
		_phase = 1


func _mark(text: String) -> void:
	_label.text = "%s  [%s]" % [text, "NOWE v3" if str(DB.audio.get("reel_set", "")) != "" else "STARE"]
	print("MARK %.2f %s" % [Engine.get_frames_drawn() / 60.0, text])
