# Zrzuty kontrolne M3 (Grafik): Koniec życia i Drzewo Blizn w prawdziwej grze (main.tscn). Stan przez GameAPI
# (start_life, advance do 0:00 → life_settled, open_scar_tree, buy_perk, reset_tree); konto testowe ustawiane w Meta
# tylko w tej scenie (jak profil `--meta` runnera). Bez zapisu Meta (Save.enabled = false).
# Użycie: godot --path . res://tests/scenes/m3_screens_probe.tscn --write-movie <out>.png --fixed-fps 5 \
#   --quit-after 12 -- --state=summary|tree_empty|tree_carved|tooltip|reset|carving|reduced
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
		Settings.blood_mode = &"reduced"
	add_child(MAIN.instantiate())
	_setup.call_deferred()


func _setup() -> void:
	GameAPI.advance(DB.balance.s_to_ticks(400.0))
	if _state == "summary":
		return
	if _state in ["tree_carved", "tooltip", "reset", "reduced", "carving"]:
		for i in CARVED.size():
			Meta.perks_owned.append(CARVED[i])
			Meta.perks_paid[String(CARVED[i])] = 5 + i
	Meta.scars = 140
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


func _find_tree(n: Node) -> ScarTreeScreen:
	if n is ScarTreeScreen:
		return n
	for c in n.get_children():
		var t := _find_tree(c)
		if t != null:
			return t
	return null
