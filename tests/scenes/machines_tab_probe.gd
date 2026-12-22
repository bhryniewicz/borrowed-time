# Sonda ekranu MASZYNY (MachinesScreen, Grafik 20.12.2026): prawdziwa gra (main.tscn), zakładka otwarta przez
# PanelTabs (jak klik w ikonę MASZYN na prawym panelu – ikona w stanie aktywnym). Zasoby dosypane, żeby część Maszyn
# była do kupienia. Bez zapisu Meta, bez samouczka.
# Użycie: godot --path . res://tests/scenes/machines_tab_probe.tscn --write-movie <out>.png --fixed-fps 5 \
#   --quit-after 3 -- [--hover=<machine_id>] [--poor] [--sweep] [--all] [--locale=pl]
#   --hover – najechanie i klik w eksponat (wybór: scena + karta-pergamin z BUILD albo stanem bez schematu);
#   --build=a,b – te Maszyny stoją już w Piwnicy; --slots=n – tyle odblokowanych gniazd;
#   --inst=<machine_id> – karta stojącej sztuki; --four=<machine_id> – jej koszt dostaje czwarty składnik (Złom);
#   --hot – samo najechanie, bez kliku;
#   --all – wszystkie schematy odblokowane (komplet ikon Maszyn);
#   --poor – bez dosypanych zasobów; --sweep (film): kursor po kilku Maszynach (najechanie, wybór), BUILD na karcie
#   gotowej, powrót do Piwnicy.
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
const SWEEP := [[1.2, "hover", &"sand_cage"], [1.7, "click", &"sand_cage"], [2.9, "hover", &"iron_maiden"],
	[3.4, "click", &"iron_maiden"], [4.6, "hover", &"great_wheel"], [5.6, "hover", &"glass_walk"],
	[6.1, "click", &"glass_walk"], [7.4, "hover", &"key_chest"], [7.9, "click", &"key_chest"],
	[9.2, "build", &"key_chest"], [12.0, "quit", &""]]

var _hover := &""
var _poor := false
var _sweep := false
var _all := false
var _locale := ""
var _stand: PackedStringArray = []
var _slots := 0
var _inst := &""
var _four := &""
var _hot := false
var _t := 0.0
var _steps: Array = []
var _cursor: Control
var _target := Vector2(700, 1000)


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--hover="):
			_hover = StringName(a.get_slice("=", 1))
		elif a.begins_with("--build="):
			_stand = a.get_slice("=", 1).split(",")
		elif a.begins_with("--slots="):
			_slots = int(a.get_slice("=", 1))
		elif a.begins_with("--inst="):
			_inst = StringName(a.get_slice("=", 1))
		elif a.begins_with("--four="):
			_four = StringName(a.get_slice("=", 1))
		elif a == "--hot":
			_hot = true
		elif a == "--poor":
			_poor = true
		elif a == "--all":
			_all = true
		elif a == "--sweep":
			_sweep = true
		elif a.begins_with("--locale="):
			_locale = a.get_slice("=", 1)
	Save.enabled = false
	Settings.persist = false
	if _locale != "":
		Settings.set_value(&"locale", _locale)
	var main := MAIN.instantiate()
	(main.get_node("Debug") as CanvasLayer).visible = false  # tick/fps zasłania nazwy na zrzutach
	add_child(main)
	_build.call_deferred()


func _build() -> void:
	GameAPI.start_life({"seed": 3})
	if not _poor:
		Run.earn(&"blood", 900, &"probe")
		Run.earn(&"souls", 100, &"probe")
		Run.scrap = 10
	if _all:
		GameAPI.decide({"id": "debug_buy_schematics"})
	if _slots > 0:
		Run.slots_total = _slots
	for id in _stand:
		Run.schematics.grant(StringName(id), &"debug")
		Run.machines.build(StringName(id), true)
	if _four != &"":
		(DB.machine(_four) as MachineDef).cost_scrap = 6  # dziś Złom jest wyzerowany w danych – próba miejsca
	var seen: Array = []
	for n: Dictionary in (Run.snapshot().get("schematics", {}) as Dictionary).get("nodes", []):
		seen.append(str(n.get("id", "")))
	GameAPI.decide({"id": "schematics_mark_seen", "params": {"ids": seen}})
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
	elif _hover != &"" or _inst != &"":
		_hover_later.call_deferred()


func _hover_later() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var ms := _screen()
	if ms == null:
		return
	if _inst != &"":
		for m in Run.machines.instances:
			if m.def_id == _inst:
				ms.call(&"press", _inst, m.id)
		return
	ms.call(&"hover", _hover)
	if not _hot:
		ms.call(&"press", _hover)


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
			"build":
				var b := _build_button()
				if b != null and not b.disabled:
					b.pressed.emit()
			"quit":
				get_tree().quit()
	# kursor leci do następnej Maszyny trochę przed najechaniem
	var ms2 := _screen()
	if ms2 != null and not _steps.is_empty() and String(_steps[0][1]) != "quit" \
			and _t + 0.45 >= float(_steps[0][0]):
		var r: Rect2 = ms2.call(&"machine_rect", _steps[0][2])
		if String(_steps[0][1]) == "build" and _build_button() != null:
			r = _build_button().get_global_rect()
		if r.size.x > 0.0:
			_target = r.position + r.size * Vector2(0.55, 0.5)
	if _cursor != null:
		_cursor.position = _cursor.position.lerp(_target, clampf(d * 9.0, 0.0, 1.0)).round()


func _build_button() -> BaseButton:
	var ms := _screen()
	return ms.find_child("Build", true, false) as BaseButton if ms != null else null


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
