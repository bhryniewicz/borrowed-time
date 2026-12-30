# Sonda pokazów wygranych (Animator, 19.12.2026): prawdziwa gra (main.tscn), ale wygrane WSTRZYKNIĘTE – sonda emituje
# EventBus.reels_spun z ułożoną siatką i wpisami `wins` (tylko UI: ReelGrid, ReelWinFx, ReelHud; stan gry się nie
# zmienia). Do oglądania animacji symboli i linii (wiersze, kolumny, ukosy, kilka linii naraz) bez szukania seedów.
# Plan: `--plan=sym:linie[:etykieta],…` – linie to indeksy z balance.json `reels.lines` rozdzielone `+`
# (np. `blood:3+1`), `--plan=symbols` (każdy symbol), `--plan=lines`
# (każda linia po kolei), `--plan=all` (oba + 2 i 3 linie naraz). `--rm` – „Ogranicz ruch”, `--lang=pl|en`,
# `--entry` – wygrane jako wejście w bonus (tier 3, bonus_triggered: ReelBigShot + pokaz symboli ReelWinFx).
# Wild (20.12.2026): czwarty człon planu `w=<pola>` (np. `blood:1:wiersz z wildem:w=4`, pola rozdzielone `+`) kładzie
# Pieczęć (`seal`) na tych polach i dopisuje `wild_cells` do wpisów `wins`; `--plan=wild` – zestaw pokazów z wildem.
# Człon `t=2` – mocna wygrana (np. `hourglass:3:mocna:t=2`).
# Na stdout `PLAY <i> <etykieta> frame <klatka>` (start pokazu = klatka + ok. 93 przy 60 fps).
# Użycie: xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --path . \
#   res://tests/scenes/reel_win_probe.tscn --write-movie <out>.avi --fixed-fps 60 -- --plan=all
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
const SYMBOLS: Array[String] = ["blood", "soul", "skull", "scrap", "wanted", "hourglass", "survivor"]
const FIRST_WAIT_S := 1.5
const GAP_S := 0.5
## siatka tła: pola spoza wygranych (żadna linia z tych symboli)
const FILL: Array[String] = ["scrap", "blood", "wanted", "hourglass", "skull", "soul", "survivor", "seal", "blood"]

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
			spec = a.trim_prefix("--plan=")  # w planie bywa `w=`
		elif a.begins_with("--lang="):
			lang = v
		elif a == "--rm":
			Settings.reduce_motion = true
		elif a == "--entry":
			_entry = true
	TranslationServer.set_locale(lang)
	Save.enabled = false
	Settings.persist = false
	_plan = _parse(spec)
	add_child(MAIN.instantiate())
	_setup.call_deferred()


func _setup() -> void:
	GameAPI.start_life({"seed": 1})


static func _parse(spec: String) -> Array:
	var out: Array = []
	var n := (DB.balance.get_value("reels.lines", []) as Array).size()
	if spec == "wild":
		out.append(["blood", [1], "wild w wierszu (krew)", [4]])
		out.append(["scrap", [3], "wild na ukosie (Zawory)", [0]])
		out.append(["soul", [6], "2 wildy w kolumnie (dusza)", [1, 7]])
		out.append(["wanted", [1, 6], "wild na skrzyżowaniu 2 linii", [4]])
		out.append(["blood", [1], "same wildy (dane: reels.wild.all_wild_sym)", [3, 4, 5]])
		return out
	if spec == "symbols" or spec == "all":
		var ln := [1, 3, 1, 6, 0, 7, 4]  # wiersz, ukos, wiersz, kolumna, wiersz, kolumna, ukos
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
			var tier := 1
			for o in p.slice(3):
				if o.begins_with("w="):
					for x in o.substr(2).split("+", false):
						wc.append(int(x))
				elif o.begins_with("t="):
					tier = int(o.substr(2))
			out.append([p[0], ls, p[2] if p.size() > 2 else item, wc, tier])
	return out


func _process(delta: float) -> void:
	_t += delta
	if _grid == null:
		for n in find_children("Reels", "Control", true, false):
			if n is ReelGrid:
				_grid = n as ReelGrid
		return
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
	var def: Dictionary = (DB.balance.get_value("reels.symbols", []) as Array).filter(
		func(d: Dictionary) -> bool: return d["id"] == sym)[0]
	var total := {"blood": 0.0, "souls": 0.0, "sand": 0.0, "scrap": 0.0}
	for li: int in p[1]:
		var cells: Array = lines[li]
		var wc: Array = []
		for c: Variant in cells:
			g[int(c)] = "seal" if wild.has(int(c)) else sym
			if wild.has(int(c)):
				wc.append(int(c))
		wins.append({"sym": sym, "line": li, "cells": cells.duplicate(), "res": def["res"], "amount": def["amount"],
			"grade": def["grade"], "wild_cells": wc})
		if total.has(def["res"]):
			total[def["res"]] += float(def["amount"])
		if li >= 0:
			hit.append(li)
	print("PLAY %d %s frame %d" % [_i, p[2], Engine.get_frames_drawn()])
	var tier := 3 if _entry else (int(p[4]) if p.size() > 4 else 1)
	var payload := {"grid": g, "wins": wins, "tier": tier, "spin_n": 100 + _i,
		"mode": "normal", "total": total, "lines": hit, "bonus_triggered": _entry}
	if sym == "wanted":
		payload["wanted"] = Run.phase.wanted.add(wins.size())
	EventBus.reels_spun.emit(payload)
