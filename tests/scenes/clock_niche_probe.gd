# Sonda makiety zegara (24.12.2026): prawdziwa gra (main.tscn), w prawym panelu ClockNiche zamiast HourglassNiche
# i czaszki mocy (podmiana tylko w drzewie sondy – pliki panelu bez zmian). Opcje po `--`:
#   --variant=A|B
#   --state=full|half|end|pause|gain|reduce|film|live   (live – prawdziwy piasek z Run)
#   --skull=1 – zostaw czaszkę mocy (kolizja z zegarem)
# Użycie: godot --path . res://tests/scenes/clock_niche_probe.tscn --write-movie <out>.png --fixed-fps 5
#   --quit-after 12 -- --variant=A --state=half
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
const TERM := 600.0
## stan → pozostały czas (s)
const LEFT := {"full": 600.0, "half": 300.0, "end": 31.0, "pause": 300.0, "gain": 252.0, "reduce": 252.0}
const COST := 5.0

var _args := {"variant": "A", "state": "half"}
var _clock: ClockNiche
var _t := 0.0
var _left := 0.0
var _gained := false
var _calm_before := false


func _ready() -> void:
	Save.enabled = false
	Settings.persist = false
	_calm_before = Settings.reduce_motion
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		if kv.size() == 2:
			_args[kv[0]] = kv[1]
	add_child(MAIN.instantiate())
	_setup.call_deferred()


func _exit_tree() -> void:
	Settings.reduce_motion = _calm_before


func _setup() -> void:
	GameAPI.start_life({"seed": 1})
	await get_tree().process_frame
	await get_tree().process_frame
	var old := get_tree().root.find_children("*", "HourglassNiche", true, false)[0] as Control
	var panel := old.get_parent()
	old.visible = false
	if str(_args.get("skull", "0")) != "1":
		var crest := panel.find_children("*", "PanelCrest", false, false)[0] as Control
		crest.modulate.a = 0.0  # `visible` ustawia sama
	var state := str(_args["state"])
	if state == "reduce":
		Settings.reduce_motion = true
	_clock = ClockNiche.new(StringName(str(_args["variant"])))
	_clock.follow_run = state == "live"
	_clock.z_index = 2  # nad żarem oczu czaszki (ReelHud)
	panel.add_child(_clock)
	panel.move_child(_clock, old.get_index() + 1)
	if state == "live":
		return
	_left = float(LEFT.get(state, 400.0))
	_clock.set_time(_left, TERM)
	_clock.show_cost(COST, true)
	_clock.set_paused(state == "pause")
	_t = 0.0


func _process(delta: float) -> void:
	if _clock == null or _clock.follow_run:
		return
	_t += delta
	var state := str(_args["state"])
	if state == "film":
		_film(delta)
		return
	if state != "pause":
		_left -= delta
		_clock.set_time(_left, TERM)
	if state in ["gain", "reduce"] and not _gained and _t >= 0.8:
		_give(30.0)


func _give(s: float) -> void:
	_gained = true
	_left += s
	_clock.set_time(_left, TERM)
	_clock.gain(s)


## 12 s: płynie → zysk +0:30 → przewinięcie (makieta) → końcówka → pauza.
func _film(delta: float) -> void:
	if _t >= 3.0 and not _gained:
		_give(30.0)
	if _t >= 5.5 and _t < 7.0:  # przewinięcie makiety do ostatnich 33 s
		_left = lerpf(_left, 33.0, clampf(delta / (7.0 - _t), 0.0, 1.0))
	else:
		_left -= delta
	if _t < 10.5:
		_clock.set_time(_left, TERM)
	else:
		_clock.set_paused(true)
