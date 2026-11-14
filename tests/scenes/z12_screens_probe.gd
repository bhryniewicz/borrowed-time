# Zrzuty kontrolne fali 3 Piwnicy (Grafik, przegląd 13.11 – Z08-UI, Z11-UI, Z12): prawdziwa gra (main.tscn), stan
# przez GameAPI. Stany: `select` (klik Maszyny – obrys i strzałki nad pasującymi ofiarami), `detail` (podwójny klik –
# panel szczegółów na środku), `counter` (Lada: WYKUJ PIERŚCIEŃ wybrany, SITO na półce Dusz), `forge` (wbicie
# pierścienia – zrzut w trakcie efektu, `--wait=0.1`), `tip` (tooltip Zsypu tylko z poziomami). Bez zapisu.
# Użycie: godot --path . --resolution 1920x1080 res://tests/scenes/z01_capture.tscn -- --probe=z12 --state=detail
#   --out=<plik>.png
extends Node

const MAIN := preload("res://scenes/main/main.tscn")

var _state := "select"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--state="):
			_state = a.get_slice("=", 1)
	Save.enabled = false
	Settings.persist = false
	Meta.tutorial_flags = {}
	Settings.reduce_motion = false
	Settings.blood_mode = &"full"
	add_child(MAIN.instantiate())
	_setup.call_deferred()


func _setup() -> void:
	GameAPI.start_life({"seed": 3})
	Meta.tutorial_flags = {}
	Run.earn(&"blood", 485, &"probe")
	Run.earn(&"souls", 120, &"probe")
	GameAPI.advance(DB.balance.s_to_ticks(10.0))
	await get_tree().process_frame
	await get_tree().process_frame
	var cellar := get_tree().root.find_child("Cellar", true, false)
	var mid := _first_machine()
	match _state:
		"select":
			cellar.call(&"_on_machine_pressed", mid)
		"detail":
			cellar.call(&"_open_detail", mid)
		"counter":
			_decide(&"open_counter")
			await get_tree().process_frame
			var c := get_tree().root.find_child("CounterScreen", true, false)
			if c != null:
				c.call(&"_select", &"crowd")
		"forge":
			_decide(&"buy_counter", {"item": "crowd"})
		"tip":
			var wall := cellar.find_child("Wall", true, false)
			if wall != null:
				wall.call(&"_toggle_tip")


func _first_machine() -> int:
	var ms: Array = Run.snapshot().get("machines", [])
	return int(ms[0]["id"]) if not ms.is_empty() else -1


func _decide(id: StringName, params: Dictionary = {}) -> void:
	for a: Dictionary in GameAPI.available_actions():
		if a["id"] != id:
			continue
		var ok := true
		for k: String in params:
			if str(a["params"].get(k, "")) != str(params[k]):
				ok = false
		if ok:
			GameAPI.decide({"id": id, "params": a["params"]})
			return
	push_warning("z12_screens_probe: brak akcji %s %s" % [id, params])
