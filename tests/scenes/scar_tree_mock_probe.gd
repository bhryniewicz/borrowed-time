# Sonda makiet ekranu trwałych ulepszeń (Grafik, 21.12.2026 – 3 koncepcje do decyzji autora). Konto testowe tylko w tej
# scenie (Save.enabled = false); stany i ceny prawdziwe (GameAPI: open_scar_tree, buy_perk).
# Użycie: xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --path . \
#   res://tests/scenes/scar_tree_mock_probe.tscn --write-movie <out>.png --fixed-fps 5 --quit-after 10 -- \
#   --concept=a|b|c [--scars=N] [--hover=<perk>] [--buy=<perk>,<perk>] [--circle=N] [--shelf=N] [--tour=2,3,…] \
#   [--full=1] [--empty=1] [--locale=pl] [--motion=reduced]
#   --hover – kursor nad ulepszeniem; --buy – kolejne kliki (film zakupu); --tour – (C) zjazdy na Kręgi po --buy;
#   --circle – (C) najgłębszy osiągnięty Krąg; --shelf – (C) Krąg na starcie; --full – wszystko kupione
extends Node

const SCREEN := preload("res://scenes/screens/scar_tree_mock/scar_tree_mock.tscn")
const CARVED: Array[StringName] = [&"sand_reserve", &"slow_grains", &"borrowed_minute", &"fifth_slot", &"scrap_stash",
	&"quartz_seed", &"clockwork_heart", &"chalk_outline", &"torn_corner", &"longer_queue", &"ripe_sinners",
	&"quick_recruit", &"cheap_envelopes"]

var _opt: Dictionary = {}
var _screen: ScarTreeMockScreen


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		_opt[a.get_slice("=", 0).trim_prefix("--")] = a.get_slice("=", 1)
	if _opt.has("locale"):
		TranslationServer.set_locale(str(_opt["locale"]))
	Settings.persist = false
	Settings.reduce_motion = str(_opt.get("motion", "")) == "reduced"
	Save.enabled = false
	Meta.tutorial_flags = {"FIRST_SCAR_TREE": true, "FIRST_PERK": true}
	Meta.perks_owned.clear()
	Meta.perks_paid = {}
	var own: Array[StringName] = CARVED
	if _opt.has("full"):
		own = []
		for r: Resource in DB.all(&"perks"):
			own.append(r.get(&"id"))
	for i in (0 if _opt.has("empty") else own.size()):
		Meta.perks_owned.append(own[i])
		Meta.perks_paid[String(own[i])] = 5 + i
	Meta.scars = int(_opt.get("scars", 44))
	GameAPI.decide({"id": "open_scar_tree"})
	_screen = SCREEN.instantiate() as ScarTreeMockScreen
	_screen.setup({"concept": str(_opt.get("concept", "a")), "circle": int(_opt.get("circle", 4)),
		"shelf": int(_opt.get("shelf", 1))})
	add_child(_screen)
	_run.call_deferred()


func _run() -> void:
	await _wait(0.4)
	if _opt.has("hover"):
		_move(_screen.view.spot(str(_opt["hover"])))
	for id: String in str(_opt.get("buy", "")).split(",", false):
		await _wait(0.5)
		_move(_screen.view.spot(id))
		await _wait(0.5)
		_click(_screen.view.spot(id))
		await _wait(1.0)
	for n: String in str(_opt.get("tour", "")).split(",", false):
		var p := (_screen.view as ScarTreeMockC).rail_spot(int(n))
		_move(p)
		await _wait(0.2)
		_click(p)
		await _wait(1.0)


func _move(p: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = p
	e.global_position = p
	get_viewport().push_input(e)


func _click(p: Vector2) -> void:
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = p
		e.global_position = p
		get_viewport().push_input(e)


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout
