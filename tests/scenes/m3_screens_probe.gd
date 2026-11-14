# Zrzuty kontrolne M3 (Grafik): Koniec życia i Drzewo Blizn w prawdziwej grze (main.tscn). Stan przez GameAPI
# (start_life, advance do 0:00 → life_settled, open_scar_tree, buy_perk, reset_tree); konto testowe ustawiane w Meta
# tylko w tej scenie (jak profil `--meta` runnera). Bez zapisu Meta (Save.enabled = false).
# Użycie: godot --path . res://tests/scenes/m3_screens_probe.tscn --write-movie <out>.png --fixed-fps 5 \
#   --quit-after 12 -- --state=summary|tree_empty|tree_carved|tooltip|reset|carving|reduced|hold|poor|locked|flow
# Z04 (D209): `hold` – przytrzymanie w 60 % (ramka wypełnia się krwią) + tooltip; `poor` – za mało Blizn (miganie
# licznika, tooltip z ceną); `locked` – tooltip niedostępnego perka (`REQUIRES: <perk>`).
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
## Wyryte perki jak w makiecie ScreenScarTree (START) – 13 węzłów.
const CARVED: Array[StringName] = [&"sand_reserve", &"slow_grains", &"borrowed_minute", &"fifth_slot", &"scrap_stash",
	&"quartz_seed", &"clockwork_heart", &"chalk_outline", &"torn_corner", &"longer_queue", &"ripe_sinners",
	&"quick_recruit", &"cheap_envelopes"]

var _state := "summary"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--state="):
			_state = a.get_slice("=", 1)
	Save.enabled = false
	Meta.tutorial_flags = {"FIRST_SCAR_TREE": true, "FIRST_PERK": true}
	Meta.scars = 34
	Meta.lives_played = 11
	Meta.perks_owned.clear()
	Meta.perks_paid = {}
	if _state == "reduced":
		Settings.persist = false  # Q-266: sonda/test nie zapisuje pliku gracza
		Settings.blood_mode = &"reduced"
	add_child(MAIN.instantiate())
	_setup.call_deferred()


func _setup() -> void:
	GameAPI.advance(DB.balance.s_to_ticks(400.0))
	if _state == "summary":
		return
	if _state in ["tree_carved", "tooltip", "reset", "reduced", "carving", "hold", "poor", "locked", "flow"]:
		for i in CARVED.size():
			Meta.perks_owned.append(CARVED[i])
			Meta.perks_paid[String(CARVED[i])] = 5 + i
	Meta.scars = 3 if _state == "poor" else 140
	GameAPI.decide({"id": "open_scar_tree"})
	var tree := _find_tree(get_tree().root)
	if tree == null:
		push_error("m3_screens_probe: brak ekranu Drzewa")
		return
	tree.refresh()
	match _state:
		"tooltip", "reduced":
			tree.call(&"_set_hover", "clockwork_heart")
		"reset":
			tree.call(&"_open_modal")
		"carving":
			GameAPI.decide({"id": "buy_perk", "params": {"perk": "deep_reserve"}})
		"flow":  # Z19: klatka w trakcie przepływu krwi po zakupie (0,6 s z 0,8 s)
			GameAPI.decide({"id": "buy_perk", "params": {"perk": "deep_reserve"}})
			tree.set(&"_flow", {"id": "deep_reserve", "t": 0.6})
			tree.set_process(false)
			tree.call(&"_redraw")
		"hold":
			tree.call(&"_set_hover", "deep_reserve")
			tree.set(&"_hold", {"id": "deep_reserve", "t": tree.hold_seconds() * 0.6})
			tree.set_process(false)  # zamrożona klatka w połowie przytrzymania
			tree.call(&"_redraw")
		"poor":
			tree.call(&"_set_hover", "deep_reserve")
			tree.call(&"_press_node", "deep_reserve")
			tree.set_process(false)
			tree.tick_ui(0.0)  # klatka „licznik w kolorze alarm”
		"locked":
			for id: String in tree._nodes:
				var nd: Dictionary = tree._nodes[id]
				if nd["state"] == &"locked" and ScarTreeScreen.BRANCH_ORDER.has(nd["branch"]) \
						and (nd["pos"] as Vector2).distance_to(ScarTreeScreen.CENTER) < 170.0:
					tree.call(&"_set_hover", id)
					break


func _find_tree(n: Node) -> ScarTreeScreen:
	if n is ScarTreeScreen:
		return n
	for c in n.get_children():
		var t := _find_tree(c)
		if t != null:
			return t
	return null
