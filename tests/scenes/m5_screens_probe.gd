# Zrzuty kontrolne M5 (Grafik): pułapka obszarowa w fali (series), dymek odjętego czasu (jar), żetony bez surowych
# `{…}` – w prawdziwej grze (main.tscn). 21.12.2026: Stół kreślarski, oferta schematu i Lada usunięte z gry. Stan przez
# GameAPI (start_life, decide, debug); postęp celów, waluty i Złom wpisane tylko w tej scenie (fixture jak Run.earn).
# Bez zapisu Meta.
# Użycie: godot --path . res://tests/scenes/m5_screens_probe.tscn --write-movie <out>.png --fixed-fps 5 \
#   --quit-after 8 -- --state=series|jar|
#   chips|tab [--locale=pl] [--character=<id>]
extends Node

const MAIN := preload("res://scenes/main/main.tscn")

var _state := "series"
var _character := ""  # M11 (Q-211): --character=<id> – Maszyna startowa postaci (STARTING)


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--character="):
			_character = a.get_slice("=", 1)
		elif a.begins_with("--state="):
			_state = a.get_slice("=", 1)
		elif a.begins_with("--locale="):
			TranslationServer.set_locale(a.get_slice("=", 1))  # zrzut wersji PL (np. dymek oferty)
	Save.enabled = false
	Settings.persist = false  # Q-266: sonda/test nie zapisuje pliku gracza
	add_child(MAIN.instantiate())
	_setup.call_deferred()


func _setup() -> void:
	GameAPI.start_life({"seed": 3, "character": _character} if _character != "" else {"seed": 3})
	Run.earn(&"blood", 260, &"probe")
	Run.earn(&"souls", 120, &"probe")
	Run.scrap = 9
	if _state in ["series", "jar", "chips", "tab"]:
		Run.earn(&"blood", 600, &"probe")
		Run.earn(&"souls", 600, &"probe")
		Run.scrap = 40
		for i in 8:
			_decide(&"debug_add_sand")
	_decide(&"debug_add_crystals")
	await _frames(2)
	match _state:
		"series", "jar":
			_decide(&"debug_buy_schematics")
			_decide(&"build_machine", {"machine": "soul_separator"})
			_decide(&"build_machine", {"machine": "resonance_cage"})
			await _wave(5.0)
			if _state == "jar":  # dymek odjętego czasu: logika już go nie wysyła, komponent został
				for m: Dictionary in Run.snapshot().get("machines", []):
					if str(m["def"]) == "resonance_cage":
						var v: MachineView = _find(get_tree().root, "Cellar").get(&"_floor").view(int(m["id"]))
						v.show_backfire(15.0)
		"chips", "tab":
			_decide(&"debug_buy_schematics")
			_decide(&"build_machine", {"machine": "sigil_projector"})
			await _wave(15.0)


func _wave(s: float) -> void:
	await _frames(2)
	_decide(PhaseSystem.ACTION_START_WAVE)
	for i in ceili(s):
		GameAPI.advance(DB.balance.s_to_ticks(1.0))
		await get_tree().process_frame
	await _frames(2)


## Akcja z available_actions o tym id i pasujących params.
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
				push_warning("m5_screens_probe: %s %s – %s" % [id, params, r.get("reason", "")])
			return
	push_warning("m5_screens_probe: brak akcji %s %s" % [id, params])


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _find(n: Node, name: String) -> Node:
	return n.find_child(name, true, false)
