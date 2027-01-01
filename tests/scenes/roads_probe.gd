# Sonda dróg i zapowiedzi fali (27.12.2026): wszystkie sale piętro po piętrze, plan fali z zapowiedzią i ta sama fala
# w walce. godot --path . res://tests/scenes/roads_probe.tscn --write-movie X.avi --fixed-fps 10 --
#   --shots=<katalog> [--only=plan|fight] [--rooms=cellar,abyss] [--machines=12] [--lang=pl|en] [--kind=main] [--rm]
#   [--full]  każdym wejściem idą wszystkie rodzaje
#   [--layouts=ring,eight,…]  kolejne sale w kolejnych układach (domyślnie układ wylosowany na piętro)
# Zapisuje `<sala>_plan.png`, `<sala>_fight.png` (i `<sala>_fight2.png` po kilku sekundach) i kończy.
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
const WAVES := preload("res://scripts/systems/wave_paths.gd")
const ROOMS_HUB := preload("res://scripts/ui/transitions/_hub.gd")
const TRAPS: Array[StringName] = [&"horn_crusher", &"fear_condenser", &"salt_pump", &"sacred_light", &"exorcism_bell",
	&"penance_clock"]
const COUNT := 14

var _arg := {"shots": "", "only": "",
	"rooms": "cellar,archive,boiler,crypt,chapel,abyss", "machines": "12",
	"lang": "pl", "kind": "main", "layouts": ""}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		_arg[a.trim_prefix("--").get_slice("=", 0)] = a.get_slice("=", 1)
	Save.enabled = false
	Settings.persist = false
	Settings.reduce_motion = _arg.has("rm")
	TranslationServer.set_locale(str(_arg["lang"]))
	add_child(MAIN.instantiate())
	_run.call_deferred()


func _run() -> void:
	GameAPI.start_life({"seed": 5, "overrides": {"phase.enabled": true, "phase.transitions.start_title": false}})
	Run.slots_total = 99
	for m in Run.machines.instances.duplicate():
		Run.machines.dismantle(m.id, &"debug")
	for i in int(_arg["machines"]):
		Run.machines.build(TRAPS[i % TRAPS.size()], true)
	await _idle()
	for id: String in str(_arg["rooms"]).split(","):
		await _room(id)
	get_tree().quit()


## Sala `id` na bieżącym piętrze: podmiana nazwy piętra, tło i świeżo wylosowana fala wszystkimi wejściami.
func _room(id: String) -> void:
	var layouts := str(_arg["layouts"]).split(",", false)
	if not layouts.is_empty():
		Run.phase.layout = layouts[str(_arg["rooms"]).split(",").find(id) % layouts.size()]
	for key: String in DB.rooms["by_floor_name"]:
		DB.rooms["by_floor_name"][key] = id
	for t in ["floor", "wall"]:
		var node := get_tree().root.find_child(str(t).capitalize(), true, false)
		if node == null:
			node = get_tree().root.find_child("Floor", true, false).find_child(str(t).capitalize(), true, false)
		node.call("set_art", ROOMS_HUB.board(t, id))
	var e := Run.phase.entry()
	var full: bool = _arg.has("full")
	var count := 18 if full else COUNT
	e["count"] = count
	for k in ["spawns", "paths", "boss_path"]:
		e.erase(k)
	WAVES.ensure(e, str(_arg["kind"]), false)
	var kinds := ["light", "medium", "heavy", "contrite", "hardened", "timebomb"]
	for i in count:
		e["spawns"][i] = {"weight": kinds[i % kinds.size()], "path_id": e["paths"][i / 6 if full \
			else (i / 2 + i % 2 * int(i > 9)) % 3]}
	if str(_arg["only"]) != "fight":
		await _wait(0.8)
		await _shot(id + "_plan")
	if str(_arg["only"]) != "plan":
		if not _start():
			push_warning("roads_probe: fala nie ruszyła (%s)" % Run.phase.phase)
		await _wait(1.6)
		await _shot(id + "_fight")
		await _wait(4.0)
		await _shot(id + "_fight2")


func _start() -> bool:
	for a: Dictionary in GameAPI.available_actions():
		if String(a["id"]) in ["start_wave", "start_horde"] and a["enabled"]:
			return bool(GameAPI.decide({"id": a["id"], "params": a.get("params", {})}).get("ok", false))
	return false


func _idle() -> void:
	var hud := get_tree().root.find_child("PhaseHud", true, false) as PhaseHud
	while not hud.visible or SceneTransition3D.covering(get_tree()) \
			or Hourglass.is_paused_by(Hourglass.PAUSE_CLOCK_START):
		await get_tree().process_frame
	hud.sign_view.clear()


func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_arg["shots"], n])


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout
