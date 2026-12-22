# Sonda paska ogólnych perków (PerkStrip) na Piwnicy – prawdziwa gra (main.tscn), stan przez GameAPI, bez zapisu.
# Wejście płytek; najechanie na płytkę (krótka podpowiedź), przytrzymanie → papirus PerkScroll;
# klik innej płytki (Kajdany, jeśli są w zestawie) przełącza papirus; zwinięcie; najechanie na kolejną płytkę.
# `--perks=real` – kilka perków Blizn w Meta (bez zapisu) zamiast zestawu demonstracyjnego.
# `--side` – układ boczny od startu; `--film=v2` – film porównawczy (17.12): dół z poziomami → ulepszenia (1→2, 2→3)
# → papirus z poziomem → przełączenie na bok → ulepszenie → najechanie → papirus obok kolumny.
# `--single` – jedna kropka na perku jednopoziomowym;
# `--film=still` – bez najechań; `--film=hover` – samo najechanie; `--film=v3` – wjazd, najechania, ulepszenia 1→2→3.
# Użycie: godot --path . res://tests/scenes/perk_strip_probe.tscn --write-movie <out>.avi --fixed-fps 60 \
#   --quit-after 600 [-- --perks=real] [--reduced] [--side] [--film=v2]
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
## [czas s, krok]: hover <i> / hold (najechanie trwa – papirus z HOLD_S) / click <i> / close / leave
const STEPS := [[2.2, "hover", 2], [5.4, "click", -1], [7.4, "close", 0], [7.9, "hover", 8], [9.0, "leave", 0]]
## up <-n> – pierwsza płytka na poziomie n dostaje +1; layout 0/1 – dół / bok
const STEPS_V2 := [[3.2, "up", -1], [4.0, "up", -2], [4.8, "hover", -3], [5.6, "click", -2], [7.6, "close", 0],
	[8.2, "leave", 0], [8.4, "layout", 1], [10.2, "up", -1], [11.0, "up", -2], [12.0, "hover", 3], [12.6, "click", 4],
	[15.2, "close", 0], [15.6, "leave", 0]]
const STEPS_HOVER := [[1.5, "hover", 3]]
const STEPS_V3 := [[2.4, "hover", 0], [2.8, "hover", 1], [3.2, "hover", 2], [3.6, "hover", 3], [4.2, "leave", 0],
	[4.8, "upi", 0], [5.8, "upi", 4], [6.8, "upi", 4], [7.8, "upi", 7], [8.8, "hover", 7], [9.4, "leave", 0]]
const DISMISS_EVERY_S := 0.5

var _t := 0.0
var _next := 0
var _dismiss_t := 0.0
var _real := false
var _side := false
var _steps: Array = STEPS
var _single := false


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "--perks=real":
			_real = true
		if a == "--side":
			_side = true
		if a == "--film=v2":
			_steps = STEPS_V2
		if a == "--film=still":
			_steps = []
		if a == "--film=hover":
			_steps = STEPS_HOVER
		if a == "--film=v3":
			_steps = STEPS_V3
		if a.begins_with("--locale="):
			TranslationServer.set_locale(a.trim_prefix("--locale="))
		if a == "--single":
			_single = true
		if a == "--reduced":
			Settings.persist = false
			Settings.reduce_motion = true
	(load("res://scripts/systems/tutorial_system.gd") as GDScript).set(&"modal_enabled", false)
	Save.enabled = false
	if _real:
		Meta.perks_owned = [&"sand_reserve", &"slow_grains", &"borrowed_minute", &"steady_hand", &"wax_seal",
			&"chalk_outline"]
	add_child(MAIN.instantiate())
	_setup.call_deferred()


func _setup() -> void:
	GameAPI.start_life({"seed": 3})
	for l: Node in get_tree().root.find_children("*", "Label", true, false):  # nakładka debug zasłania pasek
		if l.get_script() != null and str((l.get_script() as Script).resource_path).ends_with("debug_overlay.gd"):
			(l as Label).hide()


func _process(delta: float) -> void:
	_t += delta
	_dismiss_t += delta
	if _dismiss_t >= DISMISS_EVERY_S:  # dymek demona chowa pasek – w sondzie odprawiamy kwestie
		_dismiss_t = 0.0
		for a: Dictionary in GameAPI.available_actions():
			if a["id"] == &"dismiss_speech" and bool(a.get("enabled", false)):
				GameAPI.decide({"id": "dismiss_speech"})
	var strip := _strip()
	if strip != null and strip.single_dot != _single:
		strip.single_dot = _single
	if _side and strip != null and not strip.is_side():
		strip.set_layout(&"side")
	if _next < _steps.size() and _t >= float(_steps[_next][0]):
		if strip != null:
			_step(strip, str(_steps[_next][1]), int(_steps[_next][2]))
		_next += 1


func _step(strip: PerkStrip, what: String, i: int) -> void:
	if i < -1 or (i == -1 and what == "up"):  # -n: pierwsza płytka na poziomie n
		i = _first_at(strip, -i)
	match what:
		"up", "upi":
			strip.set_level(i, strip.level(i) + 1)
		"layout":
			strip.set_layout(&"side" if i == 1 else &"bottom")
		"hover":
			strip.hover_tile(i)
		"click":
			if i < 0:  # pierwsze Kajdany / Pakt w zestawie (inny rodzaj niż papirus z najechania), inaczej płytka 6
				i = 6
				var its := strip.items()
				for k in its.size():
					if str((its[k] as Dictionary).get("kind", "")) != "perk":
						i = k
						break
			strip.hover_tile(i)
			strip.toggle_scroll(i)
		"close":
			strip.scroll().close()
		"leave":
			strip.hover_tile(-1)


func _first_at(strip: PerkStrip, lvl: int) -> int:
	for k in strip.tiles().size():
		if strip.level(k) == lvl and PerkStrip.max_level(strip.items()[k]) > lvl:
			return k
	return 0


func _strip() -> PerkStrip:
	var found := get_tree().root.find_children("PerkStrip", "PerkStrip", true, false)
	return found[0] as PerkStrip if not found.is_empty() else null
