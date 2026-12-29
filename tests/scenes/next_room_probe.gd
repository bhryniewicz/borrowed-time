# Sonda przejścia do następnego przystanku (Settings.next_room) w prawdziwej grze (main.tscn).
#   xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --audio-driver Dummy --path .
#     --fixed-fps 10 res://tests/scenes/next_room_probe.tscn -- --shots=<katalog> [--way=route|arrow] [--lang=pl|en]
#     [--only=shop,doors,papers,battle,tints,settings] [--firm=nimbus|sulphur] [--rm]
#     [--mystery=gold|violet]
# shop – Sklep; doors, papers – oferta firmy; battle – po wygranej fali; tints – ramka każdego rodzaju przystanku;
# looks – „?” obok Sklepu ×3 w każdym stanie;
# settings – przełącznik. --film (z --write-movie): Sklep, najazd kursora, klik i następny pokój.
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
const BAR := preload("res://scenes/ui/route/route_bar.tscn")
const FLOW := preload("res://tests/fixtures/phase_flow.gd")
const BAR_CODE := preload("res://scripts/ui/route/route_bar.gd")
const KINDS := [["battle"], ["mini_boss"], ["boss"], ["shop"], ["choice"], ["mystery"], ["event", "nimbus"],
	["event", "sulphur"]]
const MAX_STEPS := 4000
## Zrzut → stany trzech przystanków i ten, w którym stoi „?” albo Sklep.
const LOOKS := {"przyszly": ["current", "next", "locked", 2], "nastepny": ["current", "next", "locked", 1],
	"kursor": ["current", "next", "locked", 1], "biezacy": ["done", "current", "next", 1],
	"zaliczony": ["done", "done", "current", 1]}

var _arg := {"shots": "", "way": "route", "lang": "pl", "only": "shop,doors,papers,battle", "firm": "nimbus",
	"mystery": "gold"}
var _film := false
var _panel: SidePanelJ4


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and "=" in a:
			_arg[a.get_slice("=", 0).trim_prefix("--")] = a.get_slice("=", 1)
	_film = "--film" in OS.get_cmdline_user_args()
	BAR_CODE.GATE.mystery_look = str(_arg["mystery"])
	Save.enabled = false
	Settings.persist = false
	Settings.reduce_motion = "--rm" in OS.get_cmdline_user_args()
	Settings.next_room = StringName(str(_arg["way"]))
	TranslationServer.set_locale(str(_arg["lang"]))
	add_child(MAIN.instantiate())
	_run.call_deferred()


func _run() -> void:
	if _film:
		await _life(PhaseSystem.SHOP)
		await _step_film()
		get_tree().quit()
		return
	DirAccess.make_dir_recursive_absolute(str(_arg["shots"]))
	for step: String in str(_arg["only"]).split(","):
		await call("_step_" + step)
	get_tree().quit()


func _life(phase: StringName) -> void:
	GameAPI.start_life({"seed": 5, "overrides": {"phase.transitions.start_title": false, "phase.route.random": false,
		"phase.route.shop_before": [2] if phase == PhaseSystem.SHOP else [],
		"phase.route.event.enabled": true, "phase.route.firms.from_floor": 1, "phase.route.firms.min_chance": 0.0,
		"phase.route.firms.good_chance": float(_arg["firm"] == "nimbus")}})
	_panel = find_children("*", "SidePanelJ4", true, false)[0] as SidePanelJ4
	for cur: StringName in [&"blood", &"souls", &"scrap"]:
		Run.earn(cur, 4000, &"probe")
	for i in MAX_STEPS:
		if Run.phase.phase == phase and Run.phase.wave_idx > 0:
			break
		if Run.phase.phase == PhaseSystem.EVENT:
			GameAPI.decide({"id": "side_deal_decline"})
		FLOW.take_reward()
		GameAPI.decide({"id": PhaseSystem.ACTION_DEBUG_SKIP})
		GameAPI.advance(1)
	await _wait(5.0)


func _step_shop() -> void:
	await _life(PhaseSystem.SHOP)
	await _shot("shop")


func _step_battle() -> void:
	await _life(PhaseSystem.BREAK)
	await _shot("battle")


func _step_doors() -> void:
	await _life(PhaseSystem.EVENT)
	await _shot("doors")


func _step_papers() -> void:
	if Run.phase == null or Run.phase.phase != PhaseSystem.EVENT:
		await _life(PhaseSystem.EVENT)
	GameAPI.decide({"id": "choose_event_door", "params": {"door": str(_arg["firm"])}})
	await _wait(1.5)
	await _shot("papers")


func _step_settings() -> void:
	SettingsScreen.last_tab = &"controls"
	get_tree().call_group(&"main", &"show_screen", &"settings")
	await _wait(1.0)
	(find_child("Row_next_room", true, false) as Control).grab_focus()
	await _wait(0.4)
	await _shot("settings")


## Ramka przy każdym rodzaju: sama trasa na ciemnym tle, w Sklepie (wtedy da się iść dalej).
func _step_tints() -> void:
	await _life(PhaseSystem.SHOP)
	var top := CanvasLayer.new()
	top.layer = 120
	add_child(top)
	var bg := ColorRect.new()
	bg.color = Pal.VOID_DEEP
	bg.size = get_viewport().get_visible_rect().size
	top.add_child(bg)
	for i in KINDS.size():
		for hot: bool in [false, true]:
			var bar := BAR.instantiate()
			top.add_child(bar)
			bar.visible = true
			bar.position = Vector2(60 + 460 * int(hot), 30 + i * 125)
			var firm: String = KINDS[i][1] if KINDS[i].size() > 1 else ""
			var route: Array = []
			for n: Array in [["battle", "done"], ["shop", "current"], [KINDS[i][0], "next"], ["battle", "locked"]]:
				route.append({"index": route.size(), "kind": n[0], "state": n[1], "firm": firm, "door": "", "room": n[0],
					"mystery": n[0] == "mystery"})
			bar.gate._t = 0.65
			bar.gate._hover = hot
			bar.sync({"depth": 1, "route": route}, 0.0, 0.0)
			bar.gate._hover = hot
			bar.sync({"depth": 1, "route": route}, 0.0, 1.0)
			bar.gate._t = 0.65
	await _wait(0.3)
	await _shot("tints")


func _step_looks() -> void:
	await _life(PhaseSystem.SHOP)
	for look: String in LOOKS:
		var top := CanvasLayer.new()
		top.layer = 120
		add_child(top)
		var bg := ColorRect.new()
		bg.color = Pal.VOID_DEEP
		bg.size = get_viewport().get_visible_rect().size
		top.add_child(bg)
		for kind: String in ["mystery", "shop"]:
			var zoom := Node2D.new()
			zoom.scale = Vector2.ONE * 3.0
			zoom.position = Vector2(40 + 800 * int(kind == "shop"), 60)
			top.add_child(zoom)
			var bar := BAR.instantiate()
			zoom.add_child(bar)
			bar.visible = true
			var route: Array = []
			for i in 3:
				var own: bool = i == LOOKS[look][3]
				route.append({"index": i, "kind": kind if own else "battle", "state": LOOKS[look][i],
					"mystery": own and kind == "mystery"})
			for delta: float in [0.0, 1.0]:
				bar.gate._hover = look == "kursor"
				bar.sync({"depth": 1, "route": route}, 0.0, delta)
			bar.gate._t = 0.65
		await _wait(0.3)
		await _shot("looks_" + look)
		top.queue_free()


func _step_film() -> void:
	var cur := ProbeCursor.add_to(self, Vector2(900, 700))
	await _wait(1.5)
	var target: Control = _panel.play_button().button()
	if _arg["way"] == "route":
		target = _panel.tabs().find_child("Gate", true, false)
	var to := target.get_global_rect().get_center()
	var from := cur.at()
	for i in 31:
		var k := smoothstep(0.0, 1.0, i / 30.0)
		_mouse(InputEventMouseMotion.new(), from.lerp(to, k).round())
		await get_tree().process_frame
	await _wait(0.8)
	for down: bool in [true, false]:
		var b := InputEventMouseButton.new()
		b.button_index = MOUSE_BUTTON_LEFT
		b.pressed = down
		_mouse(b, to.round())
		await _wait(0.1)
	await _wait(4.0)
	print("FILM ", _arg["way"], " ", Run.phase.phase)


func _mouse(e: InputEventMouse, at: Vector2) -> void:
	e.position = at
	e.global_position = at
	Input.parse_input_event(e)


func _shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(
		str(_arg["shots"]).path_join("%s_%s.png" % [_arg["way"], file]))
	print("SHOT ", file, " ", Run.phase.phase if Run.phase != null else &"")


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout
