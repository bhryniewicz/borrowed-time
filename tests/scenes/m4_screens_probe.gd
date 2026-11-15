# Zrzuty kontrolne M4 (Grafik): Lada, Zaplecze, okno Klucza, Lombard (D249), kryształ w Maszynie, zakładki i
# żetony – w prawdziwej grze (main.tscn). Stan przez GameAPI (start_life, debug F8/F9, decide); waluty na start
# tylko w tej scenie (Run.earn – jak profil testowy). Bez zapisu Meta.
# Użycie: godot --path . res://tests/scenes/m4_screens_probe.tscn --write-movie <out>.png --fixed-fps 5 \
#   --quit-after 8 -- --state=counter|counter_sel|counter_frenzy|counter_years|backroom|backroom_open|key|pawnshop|
#   pawnshop_reduced|pawnshop_last|pawnshop_head|crystal|tab_crystals|tab_rooms|chips|cellar (sama Piwnica)
#   [--locale=pl]
extends Node

const MAIN := preload("res://scenes/main/main.tscn")

var _state := "counter"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--state="):
			_state = a.get_slice("=", 1)
		elif a.begins_with("--locale="):
			TranslationServer.set_locale(a.get_slice("=", 1))
	Save.enabled = false
	Meta.tutorial_flags = {}
	Settings.persist = false  # Q-266: sonda/test nie zapisuje pliku gracza
	Settings.tutorial_skip = true  # samouczek modalny (D250) nie zasłania ekranu sondy
	Settings.blood_mode = &"reduced" if _state == "pawnshop_reduced" else &"full"
	add_child(MAIN.instantiate())
	_setup.call_deferred()


func _setup() -> void:
	GameAPI.start_life({"seed": 3})
	Meta.tutorial_flags = {}
	Run.earn(&"blood", 260, &"probe")
	Run.earn(&"souls", 120, &"probe")
	_decide(&"debug_add_key")
	_decide(&"debug_add_crystals")
	await _frames(2)
	match _state:
		"counter":
			_decide(&"open_counter")
		"counter_sel", "counter_frenzy", "counter_years":
			_decide(&"buy_counter", {"item": "discount"})
			_decide(&"open_counter")
			await _frames(2)
			var c := _find(get_tree().root, "CounterScreen")
			if c != null:
				c.call(&"_select", {"counter_sel": &"quartz", "counter_years": &"seal"}.get(_state, &"frenzy"))
		"backroom":
			_decide(&"open_backroom")
		"key":
			_decide(&"open_backroom")
			await _frames(2)
			var kb := _find(get_tree().root, "BackroomScreen")
			if kb != null:
				kb.call(&"open_key_popup", "workshop")
		"backroom_open", "pawnshop", "pawnshop_reduced", "pawnshop_last", "pawnshop_head":
			_decide(&"use_key", {"target": "workshop"})
			_decide(&"build_room", {"room": "scrapyard"})
			GameAPI.advance(DB.balance.s_to_ticks(12.0))
			_decide(&"open_backroom")
			if _state != "backroom_open":
				_decide(&"open_room", {"room": "pawnshop"})  # D249: Lombard Ciała otwarty od startu
				_decide(&"sacrifice", {"part": "finger"})
				_decide(&"sacrifice", {"part": "finger"})
				_decide(&"sacrifice", {"part": "eye"})
				if _state == "pawnshop_last":  # wszystko poza Głową – Głowa jako ostatnia = śmierć (fatal)
					for part: String in ["finger", "finger", "ear", "ear", "eye", "hand", "hand", "leg", "leg"]:
						_decide(&"sacrifice", {"part": part})
				elif _state == "pawnshop_head":  # Głowa przed resztą – pozostałe części zamknięte
					_decide(&"sacrifice", {"part": "head"})
		"crystal":
			_decide(&"insert_crystal", {"crystal": "quartz", "machine": _first_machine()})
			_decide(&"buy_counter", {"item": "frenzy", "machine": _first_machine()})
			await _frames(3)
			var cellar := _find(get_tree().root, "Cellar")
			cellar.call(&"_open_popup", _first_machine())
		"tab_crystals", "tab_rooms", "chips":
			_decide(&"buy_counter", {"item": "frenzy", "machine": _first_machine()})
			_decide(&"buy_counter", {"item": "grace"})
			_decide(&"sacrifice", {"part": "ear"})
			_decide(&"sacrifice", {"part": "finger"})
			_decide(&"sacrifice", {"part": "finger"})
			await _frames(2)
			var rp := _find(get_tree().root, "SidePanel")  # v3 J4: kryształy w liście BUILD, pomieszczenia – drzwi
			if rp != null and _state != "chips":
				rp.call(&"open_category", &"build")


## Akcja z available_actions o tym id i pasujących params (debug: params z listy).
func _decide(id: StringName, params: Dictionary = {}) -> void:
	for a: Dictionary in GameAPI.available_actions():
		if a["id"] != id:
			continue
		var ok := true
		for k: String in params:
			if str(a["params"].get(k, "")) != str(params[k]):
				ok = false
		if ok:
			var r := GameAPI.decide({"id": id, "params": a["params"]})
			if not bool(r.get("ok", false)):
				push_warning("m4_screens_probe: %s %s – %s" % [id, params, r.get("reason", "")])
			return
	push_warning("m4_screens_probe: brak akcji %s %s" % [id, params])


func _first_machine() -> int:
	var ms: Array = Run.snapshot().get("machines", [])
	return int(ms[0]["id"]) if not ms.is_empty() else -1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _find(n: Node, name: String) -> Node:
	return n.find_child(name, true, false)
