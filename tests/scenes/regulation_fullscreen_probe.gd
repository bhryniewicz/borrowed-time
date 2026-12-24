# Sonda MAKIETY rozporządzeń na cały ekran (RegulationFullscreen, 24.12.2026) nad prawdziwą grą. Straty – liczby
# z DB.balance; opisy i zyski to PRZYKŁADY do oceny układu (dzisiejsze rozporządzenia mają same kary).
# Użycie: godot --path . res://tests/scenes/regulation_fullscreen_probe.tscn --write-movie <out>.png --fixed-fps 5 \
#   --quit-after 16 -- [--lang=pl|en] [--count=2|3] [--hover=0..2] [--pick=0..2] [--plain] [--rm]
#   --plain – dzisiejsze dane: krótki opis i brak zysku
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
const OPEN_AT := 1.0
const POINT_AT := 2.2
const PICK_AT := 2.6
const LAYER := 50
const IDS: Array[StringName] = [&"heavy_sand", &"usury", &"dull_blades"]
const LOSE := {&"heavy_sand": ["shackles.heavy_sand.value", "mult", "{v}"],
	&"usury": ["shackles.usury.value", "over_pct", "+{v}%"],
	&"dull_blades": ["shackles.dull_blades.value", "over_pct", "+{v}%"]}
const SAMPLE := {
	"pl": {
		&"heavy_sand": ["Do klepsydry wsypano cięższy piasek. Dniówka mija szybciej, więc nadzór dopuszcza wyższą premię "
			+ "za wyroki.", "Tyle szybciej sypie się piasek, aż do śmierci.", "+25%", "Krwi z każdego Wyroku."],
		&"usury": ["Dział zakupów podnosi wszystkie ceny. Żeby zakład nie stanął, po każdej fali wraca część opłat.",
			"Drożej w Sklepie. Maszyny kosztują więcej Krwi i Dusz.", "+0:20", "piasku na koniec każdej fali."],
		&"dull_blades": ["Ostrza zostają urzędowo stępione. Wyrok trwa dłużej, ale protokół zalicza go podwójnie "
			+ "starannie.", "Dłuższy cykl wszystkich Maszyn Wyroku.", "+40%", "Krwi za każdą ofiarę Maszyn Wyroku."]},
	"en": {
		&"heavy_sand": ["Heavier sand goes into the hourglass. The shift ends sooner, so oversight allows a higher "
			+ "bonus for verdicts.", "The sand falls this much faster, until death.", "+25%", "Blood from every Verdict."],
		&"usury": ["Procurement raises all prices. To keep the plant running, part of the fees returns after each wave.",
			"The Shop costs more. Machines cost more Blood and Souls.", "+0:20", "of sand at the end of every wave."],
		&"dull_blades": ["Blades are dulled by official order. A verdict takes longer, but it is recorded with twice "
			+ "the care.", "Longer cycle of all Verdict Machines.", "+40%", "Blood per victim of Verdict Machines."]}}

var _arg := {"lang": "pl", "count": "3", "hover": "-1", "pick": "-1"}
var _plain := false
var _t := 0.0
var _screen: RegulationFullscreen
var _moved := false
var _clicked := false


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "--rm":
			Settings.reduce_motion = true
		elif a == "--plain":
			_plain = true
		elif a.begins_with("--") and "=" in a:
			_arg[a.get_slice("=", 0).trim_prefix("--")] = a.get_slice("=", 1)
	Save.enabled = false
	Settings.persist = false
	TranslationServer.set_locale(str(_arg["lang"]))
	add_child(MAIN.instantiate())
	(func() -> void:
		GameAPI.start_life({"seed": 5, "overrides": {}})
		Run.souls = 400
		Run.blood = 900
		for def: StringName in [&"iron_maiden", &"key_chest"]:
			GameAPI.decide({"id": "build_machine", "params": {"machine": String(def)}})).call_deferred()


func _offers() -> Array:
	var out: Array = []
	for id: StringName in IDS.slice(0, int(_arg["count"])):
		var def := load("res://data/shackles/%s.tres" % id) as ShackleDef
		var l: Array = LOSE[id]
		var s: Array = SAMPLE[str(_arg["lang"])][id]
		var o := {"name": tr(def.name_key), "icon": def.icon, "desc": s[0], "lose": s[1],
			"lose_big": str(l[2]).format({"v": TextFmt.fmt(TextFmt.value(l[0]), l[1])})}
		if _plain:
			o["desc"] = TextFmt.text(def)
		else:
			o["gain_big"] = s[2]
			o["gain"] = s[3]
		out.append(o)
	return out


func _process(delta: float) -> void:
	_t += delta
	if _screen == null and _t >= OPEN_AT:
		var layer := CanvasLayer.new()
		layer.layer = LAYER
		add_child(layer)
		_screen = RegulationFullscreen.new()
		layer.add_child(_screen)
		_screen.open(_offers(), tr("UI_DECREE_SUB_FMT").format({"stage": ShackleBits.unrest_name(3), "n": 26}))
	var at := maxi(int(_arg["hover"]), int(_arg["pick"]))
	if at < 0:
		_aim(Vector2.ZERO)  # kursor sondy poza drukami
	if _screen == null or at < 0 or at >= _screen.forms().size():
		return
	if not _moved and _t >= POINT_AT:
		_moved = true
		_mouse(at, false)
	if not _clicked and int(_arg["pick"]) >= 0 and _t >= PICK_AT:
		_clicked = true
		_mouse(at, true)


func _mouse(i: int, click: bool) -> void:
	var f := _screen.forms()[i]
	var at := f.get_global_transform_with_canvas() * (f.size * 0.5)
	_aim(at)
	if not click:
		return
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = at
		e.global_position = at
		e.pressed = down
		Input.parse_input_event(e)


func _aim(at: Vector2) -> void:
	var m := InputEventMouseMotion.new()
	m.position = at
	m.global_position = at
	Input.parse_input_event(m)
