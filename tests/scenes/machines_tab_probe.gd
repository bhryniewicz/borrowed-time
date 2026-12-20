# Sonda ekranu MASZYNY (MachinesScreen, Grafik 20.12.2026): prawdziwa gra (main.tscn), zakładka otwarta przez
# PanelTabs (jak klik w ikonę MASZYN na prawym panelu – ikona w stanie aktywnym). Zasoby dosypane, żeby część Maszyn
# była do kupienia. Bez zapisu Meta, bez samouczka.
# Użycie: godot --path . res://tests/scenes/machines_tab_probe.tscn --write-movie <out>.png --fixed-fps 5 \
#   --quit-after 3 -- [--hover=<machine_id>] [--poor] [--sweep] [--locale=pl]
#   --hover – najechanie na Maszynę (biała poświata + papirus opisu); --poor – bez dosypanych zasobów;
#   --sweep (film): kursor po kilku Maszynach, kupno gotowej, powrót do Piwnicy.
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
const SWEEP := [[1.2, "hover", &"sand_cage"], [2.2, "hover", &"iron_maiden"], [3.2, "hover", &"great_wheel"],
	[4.2, "hover", &"blood_jar"], [5.2, "hover", &"breath_chamber"], [6.2, "hover", &"glass_walk"],
	[7.4, "hover", &"key_chest"], [8.6, "click", &"key_chest"], [12.0, "quit", &""]]

var _hover := &""
var _poor := false
var _sweep := false
var _locale := ""
var _t := 0.0
var _steps: Array = []
var _cursor: Control
var _target := Vector2(700, 1000)


func _ready() -> void:
	(load("res://scripts/systems/tutorial_system.gd") as GDScript).set(&"modal_enabled", false)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--hover="):
			_hover = StringName(a.get_slice("=", 1))
		elif a == "--poor":
			_poor = true
		elif a == "--sweep":
			_sweep = true
		elif a.begins_with("--locale="):
			_locale = a.get_slice("=", 1)
	Save.enabled = false
	Meta.tutorial_flags = {}
	Settings.persist = false
	if _locale != "":
		Settings.set_value(&"locale", _locale)
	Settings.set_value(&"tutorial_skip", true)
	add_child(MAIN.instantiate())
	_build.call_deferred()


func _build() -> void:
	GameAPI.start_life({"seed": 3})
	if not _poor:
		Run.earn(&"blood", 900, &"probe")
		Run.earn(&"souls", 100, &"probe")
		Run.scrap = 10
	var tabs := find_children("*", "PanelTabs", true, false)[0] as PanelTabs
	tabs.open(&"machines")
	if _sweep:
		_steps = SWEEP.duplicate()
		var layer := CanvasLayer.new()
		layer.layer = 10
		add_child(layer)
		_cursor = _Cursor.new()
		_cursor.position = _target
		layer.add_child(_cursor)
	elif _hover != &"":
		_hover_later.call_deferred()


func _hover_later() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var ms := _screen()
	if ms != null:
		ms.call(&"hover", _hover)


func _screen() -> Control:
	return get_tree().root.find_child("MachinesScreen", true, false) as Control


func _process(d: float) -> void:
	if not _sweep:
		return
	_t += d
	while not _steps.is_empty() and _t >= float(_steps[0][0]):
		var s: Array = _steps.pop_front()
		var ms := _screen()
		match String(s[1]):
			"hover":
				if ms != null:
					ms.call(&"hover", s[2])
			"click":
				if ms != null:
					ms.call(&"press", s[2])
			"quit":
				get_tree().quit()
	# kursor leci do następnej Maszyny trochę przed najechaniem
	var ms2 := _screen()
	if ms2 != null and not _steps.is_empty() and String(_steps[0][1]) != "quit" \
			and _t + 0.45 >= float(_steps[0][0]):
		var r: Rect2 = ms2.call(&"machine_rect", _steps[0][2])
		if r.size.x > 0.0:
			_target = r.position + r.size * Vector2(0.55, 0.5)
	if _cursor != null:
		_cursor.position = _cursor.position.lerp(_target, clampf(d * 9.0, 0.0, 1.0)).round()


## Pikselowa strzałka kursora (tylko film sondy): bone z obrysem void, ×3.
class _Cursor extends Control:
	const ROWS := ["X", "XX", "XOX", "XOOX", "XOOOX", "XOOOOX", "XOOOOOX", "XOOOXXXX", "XOXOX", "XX XOX", "X  XOX",
		"    XX"]

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		for y in ROWS.size():
			var r: String = ROWS[y]
			for x in r.length():
				if r[x] == "X":
					draw_rect(Rect2(x * 3, y * 3, 3, 3), Pal.VOID)
				elif r[x] == "O":
					draw_rect(Rect2(x * 3, y * 3, 3, 3), Pal.BONE)
