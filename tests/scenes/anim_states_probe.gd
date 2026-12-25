# Z02 (Animator, 14.11.2026): scena testowa animacji świata – każdy sprite ofiar, pomocników (Kat, Spowiednik) i Maszyn
# w każdym stanie, na prawdziwych komponentach Piwnicy (Damned, HelperView, MachineView + UiAnim). Zastępuje relikt
# `scenes/game/anim_probe.tscn` (pixel art M0, AnimatedSprite2D bez komponentów).
# Stany: ofiary v4 `idle` (oddech) / `fall` (tween, ponawiany); pomocnicy `idle` (oddech); Maszyny `idle` i uderzenie
# (`strike`, ponawiane).
# „Ogranicz ruch” wyłączone niezależnie od user://settings.cfg (persist = false – nic nie zapisuje).
# Użycie: godot --path . res://tests/scenes/anim_states_probe.tscn --write-movie <out>.png --fixed-fps 10 \
#   --quit-after 30 -- [--motion=reduced] [--cellar] [--forge] [--user-settings]
# --user-settings: wczytuje user://settings.cfg gracza (tylko odczyt, jak boot.gd) – odtwarza ustawienia autora.
# --cellar: prawdziwa Piwnica (main.tscn) – start życia, Kat (fixture Run.helpers.add jak w testach M6) przypisany
#   przez GameAPI do Maszyny; --no-helper – bez Kata.
# --forge (z --cellar): Z08 – co 1,5 s kucie pierścienia w Ladzie (`buy_counter {item: crowd}`, Krew z fixture
#   Run.earn) → `ring_forged` → RingForgeFx gra taśmę `cellar_ring_forge_sparks` (Q-282).
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
const DAMNED := preload("res://scenes/ui/components/damned.tscn")
const HELPER := preload("res://scenes/ui/components/helper_view.tscn")
const MACHINE := preload("res://scenes/ui/components/machine_view.tscn")
const ONE_SHOT_S := 2.5  # co ile ponawiać akcje jednorazowe (fall, strike)

var _cellar := false
var _helper := true
var _forge := false
const FALL_FROM := Vector2(0, 160)  # ofiary v4: start spadku nad stopami
var _falls: Array[Damned] = []
var _strikers: Array[MachineView] = []
var _t := 0.0
var _forge_n := 0


func _ready() -> void:
	Settings.persist = false
	Settings.reduce_motion = false
	for a in OS.get_cmdline_user_args():
		if a == "--motion=reduced":
			Settings.reduce_motion = true
		elif a == "--cellar":
			_cellar = true
		elif a == "--no-helper":
			_helper = false
		elif a == "--forge":
			_forge = true
		elif a == "--user-settings":
			Settings.load_settings()
	Settings.persist = false
	if _cellar:
		Save.enabled = false
		add_child(MAIN.instantiate())
		_start_life.call_deferred()
		return
	_build()


func _build() -> void:
	var bg := ColorRect.new()
	bg.color = Pal.VOID_2
	bg.size = Vector2(1920, 1080)
	add_child(bg)
	var root := Control.new()
	add_child(root)
	_title(root, "Z02 · anim_states_probe · motion=%s" % [
		"reduced" if Settings.reduce_motion else "full"], Vector2(24, 8))
	# Rząd 1: ofiary zwykłe × idle / fall
	var x := 60.0
	for w: StringName in [&"light", &"medium", &"heavy", &"contrite", &"hardened"]:
		for st: String in ["idle", "fall"]:  # ofiary v4: bez taśm – oddech i spadek tweenem
			var d := _victim(root, w, Vector2(x, 250))
			if st == "fall":
				d.play_fall(d.position - FALL_FROM)
				_falls.append(d)
			_cap(root, "%s\n%s" % [w, st], Vector2(x - 40, 262))
			x += 120.0
	# Rząd 2: pomocnicy
	x = 60.0
	for cls: StringName in [&"executioner", &"confessor"]:
		var hv := HELPER.instantiate() as HelperView
		hv.helper = {"id": 1, "class": String(cls), "machine": -1, "state": "idle"}
		hv.position = Vector2(x - HelperView.SIZE.x * 0.5, 520 - HelperView.SIZE.y)
		root.add_child(hv)
		_cap(root, String(cls), Vector2(x - 40, 532))
		x += 124.0
	# Rzędy 3–4: Maszyny × idle / uderzenie
	var defs := DB.all(&"machines")
	defs.sort_custom(func(a: Resource, b: Resource) -> bool: return String(a.id) < String(b.id))
	for row in 2:
		var strikes := row == 1
		x = 24.0
		for i in defs.size():
			var def: Resource = defs[i]
			var mv := MACHINE.instantiate() as MachineView
			mv.position = Vector2(x + 10, 640 + row * 210)
			root.add_child(mv)
			mv.setup({"id": i, "def": String(def.id), "state": "idle", "working": false})
			if strikes:
				_strikers.append(mv)
				mv.strike()
			_cap(root, "%s\n%s" % [def.id, "strike" if strikes else "idle"], Vector2(x, 640 + row * 210 + 100))
			x += 116.0


func _victim(root: Control, weight: StringName, feet: Vector2) -> Damned:
	var d := DAMNED.instantiate() as Damned
	d.position = feet
	root.add_child(d)
	d.set_victim({"id": 1, "weight": String(weight)})
	return d


func _cap(root: Control, text: String, at: Vector2) -> void:
	var l := UiBits.label(text, &"LabelLabel", Pal.BONE_SHADE)
	l.position = at
	l.size = Vector2(120, 30)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(l)


func _title(root: Control, text: String, at: Vector2) -> void:
	var l := UiBits.label(text, &"LabelLabel", Pal.BONE)
	l.position = at
	root.add_child(l)


func _process(delta: float) -> void:
	if _cellar:
		_cellar_step(delta)
		return
	_t += delta
	if _t < ONE_SHOT_S:
		return
	_t = 0.0
	for d in _falls:
		d.play_fall(d.position - FALL_FROM)
	for mv in _strikers:
		mv.strike()


# --- --cellar: prawdziwa Piwnica --------------------------------------------------------------------------------

func _start_life() -> void:
	GameAPI.start_life({"seed": 1})
	if _forge:
		Run.earn(&"blood", 5000, &"probe")
	if not _helper:
		return
	var h: Variant = Run.helpers.add(&"executioner", HelperSystem.ORIGIN_RECRUIT)
	for a in GameAPI.available_actions():
		if a["id"] == &"helper_assign" and bool(a.get("enabled", true)) and int(a["params"].get("helper", -1)) == h.id:
			GameAPI.decide({"id": a["id"], "params": a["params"]})
			return


func _cellar_step(delta: float) -> void:
	_t += delta
	if _t < 0.5:
		return
	_t = 0.0
	if _forge:
		_forge_n += 1
		if _forge_n % 3 == 0:
			_decide_where(&"buy_counter", "item", "crowd")


func _decide_where(id: StringName, key: String, value: String) -> void:
	for a in GameAPI.available_actions():
		if a["id"] == id and str(a["params"].get(key, "")) == value:
			GameAPI.decide({"id": id, "params": a["params"]})
			return
