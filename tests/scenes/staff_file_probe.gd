# Sonda AKT PRACOWNIKA (scar_tree_screen.gd). Konto testowe tylko w tej scenie (Save.enabled = false); stany, ceny
# i zakupy prawdziwe (GameAPI: open_scar_tree, buy_perk, reset_tree); klik i ruch myszy przez viewport.
# Użycie: xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --path . \
#   res://tests/scenes/staff_file_probe.tscn --write-movie <out>.png --fixed-fps 5 --quit-after 10 -- \
#   [--tab=<gałąź>] [--hover=<perk>] [--scars=N] [--full=1] [--empty=1] [--locale=pl] [--motion=reduced] \
#   [--steps=tab:machines,wheel:3,buy:quartz_seed,reset]
#   --steps – kolejne czynności (film): `tab:` klik w zakładkę, `wheel:` ząbki kółka nad arkuszem (minus = w górę),
#   `buy:` klik w wiersz, `hover:` najechanie (oba przewijają, gdy wiersza nie
#   widać), `reset` – RESET i potwierdzenie; --full – wszystko kupione; --empty – nic; po ostatnim kroku film
#   kończy się sam.
extends Node

const SCREEN := preload("res://scenes/screens/scar_tree/scar_tree.tscn")
const OWNED: Array[StringName] = [&"sand_reserve", &"slow_grains", &"borrowed_minute", &"fifth_slot", &"scrap_stash",
	&"chalk_outline", &"longer_queue", &"ripe_sinners", &"quick_recruit", &"cheap_envelopes"]

var _opt: Dictionary = {}
var _screen: ScarTreeScreen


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
	var own: Array[StringName] = OWNED
	if _opt.has("full"):
		own = []
		for r: Resource in DB.all(&"perks"):
			own.append(r.get(&"id"))
	for i in (0 if _opt.has("empty") else own.size()):
		Meta.perks_owned.append(own[i])
		Meta.perks_paid[String(own[i])] = 5 + i
	Meta.scars = int(_opt.get("scars", 44))
	GameAPI.decide({"id": "open_scar_tree"})
	_screen = SCREEN.instantiate() as ScarTreeScreen
	add_child(_screen)
	if _opt.has("tab"):
		_screen.open_tab(str(_opt["tab"]), false)
	_run.call_deferred()


func _run() -> void:
	await _wait(1.6 if _opt.has("steps") else 0.4)
	if _opt.has("hover"):
		_screen._page.reveal(str(_opt["hover"]), false)
		_move(_at(_screen.find_child("Row_" + str(_opt["hover"]), true, false)))
	if not _opt.has("steps"):
		return
	for st: String in str(_opt["steps"]).split(",", false):
		var arg := st.get_slice(":", 1)
		match st.get_slice(":", 0):
			"tab":
				await _press("Tab_" + arg)
			"wheel":
				await _wheel(int(arg))
			"buy":
				_screen._page.reveal(arg)
				await _wait(0.4)
				await _press("Row_" + arg)
			"hover":
				_screen._page.reveal(arg)
				await _wait(0.4)
				_move(_at(_screen.find_child("Row_" + arg, true, false)))
			"reset":
				await _press("Reset")
				await _press("Go")
		await _wait(0.8)
	await _wait(0.6)
	get_tree().quit()


func _wheel(n: int) -> void:
	_move(Vector2(1000, 560))
	for k in absi(n):
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_WHEEL_DOWN if n > 0 else MOUSE_BUTTON_WHEEL_UP
		e.pressed = true
		e.position = Vector2(1000, 560)
		e.global_position = e.position
		get_viewport().push_input(e)
		var up := e.duplicate() as InputEventMouseButton  # bez puszczenia viewport trzyma fokus myszy na arkuszu
		up.pressed = false
		get_viewport().push_input(up)
		await _wait(0.12)


func _press(node: String) -> void:
	var p := _at(_screen.find_child(node, true, false))
	_move(p)
	await _wait(0.45)
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = p
		e.global_position = p
		get_viewport().push_input(e)
		await _wait(0.08)
	await _wait(0.35)


func _at(n: Node) -> Vector2:
	return (n as Control).get_global_rect().get_center() if n is Control else Vector2.ZERO


func _move(p: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = p
	e.global_position = p
	get_viewport().push_input(e)


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout
