# Sonda pokazów wygranych (Animator, 19.12.2026): prawdziwa gra (main.tscn), ale wygrane WSTRZYKNIĘTE – sonda emituje
# EventBus.reels_spun z ułożoną siatką i wpisami `wins` (tylko UI: ReelGrid, ReelWinFx, ReelHud; stan gry się nie
# zmienia). Do oglądania animacji symboli i linii (wiersze, kolumny, ukosy, kilka linii naraz) bez szukania seedów.
# Plan: `--plan=sym:linie[:etykieta],…` – linie to indeksy z balance.json `reels.lines` rozdzielone `+`
# (np. `blood:3+1`), `-1` = pieczęcie bez linii (pola 1, 3, 8); `--plan=symbols` (każdy symbol), `--plan=lines`
# (każda linia po kolei), `--plan=all` (oba + 2 i 3 linie naraz). `--rm` – „Ogranicz ruch”, `--lang=pl|en`,
# `--entry` – wygrane jako wejście w bonus (tier 3, bonus_triggered: ReelBigShot + pokaz symboli ReelWinFx).
# Wild (20.12.2026): czwarty człon planu `w=<pola>` (np. `blood:1:wiersz z wildem:w=4`, pola rozdzielone `+`) kładzie
# `wild` na tych polach i dopisuje `wild_cells` do wpisów `wins`; `--plan=wild` – zestaw pokazów z wildem.
# Na stdout `PLAY <i> <etykieta> frame <klatka>` (start pokazu = klatka + ok. 93 przy 60 fps).
# Użycie: xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --path . \
#   res://tests/scenes/reel_win_probe.tscn --write-movie <out>.avi --fixed-fps 60 -- --plan=all
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
const SYMBOLS: Array[String] = ["blood", "soul", "skull", "key", "crown", "hourglass", "seal", "survivor"]
const SCATTER_CELLS: Array[int] = [1, 3, 8]
const FIRST_WAIT_S := 1.5
const GAP_S := 0.5
## siatka tła: pola spoza wygranych (żadna linia z tych symboli)
const FILL: Array[String] = ["key", "blood", "soul", "hourglass", "skull", "crown", "soul", "key", "blood"]

var _plan: Array = []  # [sym, [linie], etykieta]
var _i := -1
var _t := 0.0
var _grid: ReelGrid
var _entry := false


func _ready() -> void:
	var spec := "all"
	var lang := "pl"
	for a in OS.get_cmdline_user_args():
		var v := a.get_slice("=", 1)
		if a.begins_with("--plan="):
			spec = v
		elif a.begins_with("--lang="):
			lang = v
		elif a == "--rm":
			Settings.reduce_motion = true
		elif a == "--entry":
			_entry = true
	TranslationServer.set_locale(lang)
	(load("res://scripts/systems/tutorial_system.gd") as GDScript).set(&"modal_enabled", false)
	Save.enabled = false
	Settings.persist = false
	_plan = _parse(spec)
	add_child(MAIN.instantiate())
	_setup.call_deferred()


func _setup() -> void:
	GameAPI.start_life({"seed": 1})
	for a in GameAPI.available_actions():
		if a["id"] == &"skip_tutorial" and bool(a.get("enabled", false)):
			GameAPI.decide({"id": "skip_tutorial", "params": a.get("params", {})})


static func _parse(spec: String) -> Array:
	var out: Array = []
	var n := (DB.balance.get_value("reels.lines", []) as Array).size()
	if spec == "wild":
		out.append(["blood", [1], "wild w wierszu (krew)", [4]])
		out.append(["skull", [3], "wild na ukosie (czaszka)", [0]])
		out.append(["soul", [6], "2 wildy w kolumnie (dusza)", [1, 7]])
		out.append(["crown", [1, 6], "wild na skrzyżowaniu 2 linii", [4]])
		out.append(["crown", [1], "same wildy (dane: reels.wild.all_wild_sym)", [3, 4, 5]])
		return out
	if spec == "symbols" or spec == "all":
		var ln := [1, 3, 1, 6, 0, 7, -1, 4]  # wiersz, ukos, wiersz, kolumna, wiersz, kolumna, pieczęcie, ukos
		for k in SYMBOLS.size():
			out.append([SYMBOLS[k], [ln[k]], SYMBOLS[k]])
	if spec == "lines" or spec == "all":
		for li in n:
			out.append([SYMBOLS[li % 6], [li], "linia %d" % li])
	if spec == "all":
		out.append(["blood", [1, 4], "2 linie: wiersz+ukos"])
		out.append(["skull", [0, 6], "2 linie: wiersz+kolumna"])
		out.append(["soul", [3, 4, 6], "3 linie: ukosy+kolumna"])
	if out.is_empty():
		for item in spec.split(",", false):
			var p := item.split(":")
			var ls: Array = []
			for x in p[1].split("+", false):
				ls.append(int(x))
			var wc: Array = []
			if p.size() > 3 and p[3].begins_with("w="):
				for x in p[3].substr(2).split("+", false):
					wc.append(int(x))
			out.append([p[0], ls, p[2] if p.size() > 2 else item, wc])
	return out


func _process(delta: float) -> void:
	_t += delta
	if _grid == null:
		for n in find_children("Reels", "Control", true, false):
			if n is ReelGrid:
				_grid = n as ReelGrid
		return
	if Engine.get_process_frames() % 10 == 0:
		for n in find_children("*", "Control", true, false):
			if n is TutorialHint:
				(n as CanvasItem).visible = false
	if _grid.busy():
		_t = 0.0
		return
	if _t < (FIRST_WAIT_S if _i < 0 else GAP_S):
		return
	_i += 1
	if _i >= _plan.size():
		print("DONE")
		get_tree().quit()
		return
	_t = 0.0
	_emit(_plan[_i])


func _emit(p: Array) -> void:
	var lines: Array = DB.balance.get_value("reels.lines", [])
	var sym: String = p[0]
	var g: Array = FILL.duplicate()
	var wins: Array = []
	var hit: Array = []
	var wild: Array = p[3] if p.size() > 3 else []
	for li: int in p[1]:
		var cells: Array = SCATTER_CELLS if li < 0 else lines[li]
		var wc: Array = []
		for c: Variant in cells:
			g[int(c)] = "wild" if wild.has(int(c)) else sym
			if wild.has(int(c)):
				wc.append(int(c))
		wins.append({"sym": sym, "line": li, "cells": cells.duplicate(), "res": "blood", "amount": 6.0, "grade": 1,
			"wild_cells": wc})
		if li >= 0:
			hit.append(li)
	print("PLAY %d %s frame %d" % [_i, p[2], Engine.get_frames_drawn()])
	EventBus.reels_spun.emit({"grid": g, "wins": wins, "tier": 3 if _entry else 1, "spin_n": 100 + _i,
		"mode": "normal", "total": {"blood": 6.0}, "lines": hit, "bonus_triggered": _entry})
