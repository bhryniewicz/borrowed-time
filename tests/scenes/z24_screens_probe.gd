# Zrzuty kontrolne Daniny (Grafik, Z24-UI, D225, D228): prawdziwa gra (main.tscn), stan przez GameAPI. Stany:
# `announced` (zapowiedź `TRIBUTE IN 0:0n`), `demanded` (żądanie: PAY · N ×2 + pasek), `poor` (żądanie bez środków –
# przyciski wyłączone), `paid` (spłata Krwią – `+2 YEARS` nad Latami), `missed` (kara – `−0:20` przy tabliczce czasu),
# `detail` (żądanie nad panelem szczegółów Maszyny – D228). Bez zapisu Meta i ustawień.
# Użycie: godot --path . --resolution 1920x1080 res://tests/scenes/z01_capture.tscn -- --probe=z24 --state=demanded
#   --out=<plik>.png [--wait=0.4]
extends Node

const MAIN := preload("res://scenes/main/main.tscn")

var _state := "demanded"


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
	var t: Dictionary = Run.snapshot().get("tribute", {})
	var every := float(t.get("interval_s", DB.balance.get_value("tribute.every_s", 90)))
	var announce := float(DB.balance.get_value("tribute.announce_s", 10))
	if _state == "announced":
		GameAPI.advance(DB.balance.s_to_ticks(every - announce + 4.0))
		return
	GameAPI.advance(DB.balance.s_to_ticks(every + 3.0))
	match _state:
		"poor":
			Run.spend(&"blood", Run.blood, &"probe")
			Run.spend(&"souls", Run.souls, &"probe")
		"paid":
			GameAPI.decide({"id": &"pay_tribute", "params": {"currency": "blood"}})
		"missed":
			GameAPI.advance(DB.balance.s_to_ticks(float(DB.balance.get_value("tribute.decide_s", 15)) + 1.0))
		"detail":
			for i in 3:  # widoki Maszyn powstają w _process Piwnicy
				await get_tree().process_frame
			var cellar := get_tree().root.find_child("Cellar", true, false)
			var ms: Array = Run.snapshot().get("machines", [])
			if cellar != null and not ms.is_empty():
				cellar.call(&"_open_detail", int(ms[0]["id"]))
