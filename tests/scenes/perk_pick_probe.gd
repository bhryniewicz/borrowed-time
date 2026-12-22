# Sonda ekranu wyboru perka (PerkPickScreen) nad prawdziwą Piwnicą. Perki z data/perks; logika nie zna jeszcze
# poziomów, więc wartości poziomu 2 i 3 są przykładowe (SAMPLE) – podmieniane w kopii definicji, teksty liczy TextFmt.
# Użycie: xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --path . \
#   res://tests/scenes/perk_pick_probe.tscn --write-movie <out>.png --fixed-fps 5 --quit-after 14 -- \
#   [--locale=pl] [--set=mix|upgrades|long] [--hover=1..3] [--motion=reduced] [--tour] [--all]
#   --tour – film: wejście druków, najechania 1–3, wybór ulepszenia pieczątką, wyjście; potem koniec
#   --all – kolejne trójki wszystkich perków z ikoną (co klatkę ALL_S), kolejność alfabetyczna; numer trójki w konsoli
#   --docs – propozycje oznaczeń na pasku (DOCS), każdy druk z innym
#   --field – kursor nad polem pieczątki druku --hover
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
const PICK := preload("res://scenes/screens/perk_pick/perk_pick.tscn")
## id → {klucz podpisu, szablon wartości, wartość efektu 0 na poziomach 1–3 (1. = z danych)}
const SAMPLE := {
	"sand_reserve": {"note": "UI_PERK_PICK_DEMO_SAND", "fmt": "+{s}", "values": [30, 60, 90]},
	"mercy_ledger": {"note": "UI_PERK_PICK_DEMO_SOULS", "fmt": "+{pct}%", "values": [1.15, 1.25, 1.4]},
	"prayer_bones": {"note": "UI_PERK_PICK_DEMO_TRIAL", "fmt": "+{pts}", "values": [10, 15, 20]},
}
## zestaw → [id, poziom teraz, liczba poziomów]; long – najdłuższe opisy i nazwy
const SETS := {
	"mix": [["quick_recruit", 0, 3], ["sand_reserve", 1, 3], ["third_hand", 0, 1]],
	"upgrades": [["sand_reserve", 1, 3], ["mercy_ledger", 2, 3], ["prayer_bones", 1, 2]],
	"long": [["turned_glass", 0, 3], ["masters_workshop", 0, 2], ["one_more_chance", 0, 1]],
}

const ALL_S := 1.0
const DOCS: Array[String] = ["PRZYWILEJ 7-{n}", "DODATEK SŁUŻBOWY 7-{n}", "KLAUZULA 7-{n}"]

var _set := "mix"
var _all := false
var _field := false
var _docs := false  # każdy druk z innym oznaczeniem na pasku
var _hover := 0
var _tour := false
var _screen: PerkPickScreen


func _ready() -> void:
	Settings.persist = false
	Save.enabled = false
	for a in OS.get_cmdline_user_args():
		var v := a.get_slice("=", 1)
		match a.get_slice("=", 0):
			"--locale":
				TranslationServer.set_locale(v)
			"--set":
				_set = v
			"--hover":
				_hover = int(v)
			"--motion":
				Settings.reduce_motion = v == "reduced"
			"--all":
				_all = true
			"--docs":
				_docs = true
			"--field":
				_field = true
			"--tour":
				_tour = true
	(load("res://scripts/systems/tutorial_system.gd") as GDScript).set(&"modal_enabled", false)
	add_child(MAIN.instantiate())
	_run.call_deferred()


func _run() -> void:
	GameAPI.start_life({"seed": 3})
	for l: Node in get_tree().root.find_children("*", "Label", true, false):
		if l.get_script() != null and str((l.get_script() as Script).resource_path).ends_with("debug_overlay.gd"):
			(l as Label).hide()
	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	_screen = PICK.instantiate() as PerkPickScreen
	layer.add_child(_screen)
	_screen.picked.connect(func(i: int) -> void: print("probe perk_pick: picked %d" % i))
	_screen.closed.connect(func() -> void: print("probe perk_pick: closed"))
	await _wait(0.8)
	_dismiss()
	await _wait(0.2)
	if _all:
		await _show_all()
		return
	var list: Array = []
	for o: Array in SETS[_set]:
		list.append(_offer(o[0], o[1], o[2]))
		if _docs:
			(list.back() as Dictionary)["doc"] = DOCS[list.size() - 1]
	_screen.open(list)
	await _wait(1.0)
	if _hover > 0:
		_move(_target(_hover) if _field else _center(_hover))
	if not _tour:
		return
	for n: int in [1, 3, 2]:
		await _glide(_center(n), 0.35)
		await _wait(0.75)
	var b := _target(2)
	await _glide(b, 0.35)
	await _wait(0.35)
	_click(b)
	await _screen.closed
	await _wait(0.7)
	get_tree().quit()


func _show_all() -> void:
	Settings.reduce_motion = true  # bez wjazdów – jedna klatka na trójkę
	var ids: Array[String] = []
	for d: Resource in DB.all(&"perks"):
		if UiAssets.has(StringName(str(d.get(&"icon_id")))):
			ids.append(str(d.get(&"id")))
	ids.sort()
	for i in range(0, ids.size(), 3):
		_screen.open(ids.slice(i, i + 3).map(func(id: String) -> Dictionary: return _offer(id, 0, 1)))
		await _wait(ALL_S * 0.6)
		print("probe perk_pick: all frame %d %s" % [Engine.get_frames_drawn(), ids.slice(i, i + 3)])
		await _wait(ALL_S * 0.4)
	get_tree().quit()


func _target(n: int) -> Vector2:
	return _screen.forms()[n - 1].field.get_global_rect().get_center()


## Oferta z definicji perka: `level` teraz (0 = nowy), `top` poziomów.
func _offer(id: String, level: int, top: int) -> Dictionary:
	var def := _at_level(id, level + 1)
	var it := PerkStrip.perk_item(def)
	it.merge({"level": level, "next_level": level + 1, "max_level": top}, true)
	if level > 0:
		var s: Dictionary = SAMPLE[id]
		var now := _at_level(id, level)
		it["was_text"] = str(s["fmt"]).format(TextFmt.args(now.desc_args, now))
		it["will_text"] = str(s["fmt"]).format(TextFmt.args(def.desc_args, def))
		it["delta_text"] = tr(str(s["note"]))
	return it


func _at_level(id: String, level: int) -> PerkDef:
	var def := (load("res://data/perks/%s.tres" % id) as PerkDef).duplicate(true) as PerkDef
	if SAMPLE.has(id):
		var e := def.effects.duplicate(true)
		e[0]["value"] = SAMPLE[id]["values"][level - 1]
		def.effects = e
	return def


func _dismiss() -> void:
	for a: Dictionary in GameAPI.available_actions():
		if a["id"] == &"dismiss_speech" and bool(a.get("enabled", false)):
			GameAPI.decide({"id": "dismiss_speech"})


func _center(n: int) -> Vector2:
	return _screen.forms()[n - 1].get_global_rect().get_center()


func _move(p: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = p
	e.global_position = p
	Input.parse_input_event(e)


func _glide(p: Vector2, s: float) -> void:
	var from := get_viewport().get_mouse_position()
	for i in range(1, 11):
		_move(from.lerp(p, i / 10.0))
		await _wait(s / 10.0)


func _click(p: Vector2) -> void:
	for pressed: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = p
		e.global_position = p
		e.pressed = pressed
		Input.parse_input_event(e)
		await _wait(0.1)


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout
