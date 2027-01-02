# Sonda planszy bossa (scripts/ui/boss_card.gd) w prawdziwej grze: droga do ostatniej sali piętra, zrzuty, wyjście.
#   GALLIUM_OVERRIDE_CPU_CAPS=avx xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3
#     --audio-driver Dummy --path . --fixed-fps 60 res://tests/scenes/boss_card_probe.tscn -- --boss=main --shots=<kat>
# Opcje: --boss=mini|main (mini = piętro 1 z 2, main = ostatnie); --id=<boss z data/bosses.json>; --no=<numer piętra>;
#   --s=<s> – ile trwa plansza (film ożywionej ilustracji dłuższy niż 6 s);
#   --click=<s> – klik po tylu s planszy (domyślnie 2);
#   --at=0,1.5 – chwile zrzutów planszy; --out=0.08,0.2,0.4 – chwile po kliknięciu; --mouse=<x> – mysz, 0…1;
#   --fight – jeszcze start walki i zapowiedź w sali; --rm – „Ogranicz ruch”; --lang=pl|en. Bez --shots gra zostaje.
extends "res://tests/scenes/phase_hud_probe.gd"

const CARD := preload("res://scripts/ui/boss_card.gd")
const CARD_PLAN: Array[Dictionary] = [{"kind": "wave", "count": 2}, {"kind": "horde", "count": 4}]

var _card: CARD
var _n := 0
var _clock := 0.0


func _setup() -> void:
	_arg.merge({"click": "2", "at": "0,1.5", "out": "0.08,0.2,0.4", "mouse": "0.5", "shots": ""}, false)
	var kind := str(_arg["boss"]) if _arg["boss"] != "" else "main"
	_arg["boss"] = ""
	_flags.append("--real")
	DB.floors = DB.floors.merged({"plans": [CARD_PLAN], "generator": false}, true)
	DB.balance.override("phase.route.random", false)
	await super._setup()
	DB.balance.override("phase.route.event.enabled", false)
	DB.balance.override("phase.route.shop_every_floors", 0)
	DB.balance.override("phase.boss_card.enabled", true)
	if _arg.has("s"):
		DB.balance.override("phase.boss_card.seconds", float(_arg["s"]))
	Run.phase.depths_total = 1 if kind == "main" else 2
	if _arg.has("no"):  # numer piętra na planszy
		Run.phase.depth = int(_arg["no"])
		Run.phase.depths_total = Run.phase.depth + int(kind != "main")
	_card = get_tree().root.find_child("BossCard", true, false) as CARD
	_hud.sign_view.clear()
	if _arg.has("id"):  # kto z data/bosses.json stoi na końcu piętra
		Run.phase.bosses.floor_id = str(_arg["id"])
	RenderingServer.render_loop_enabled = _arg["shots"] == ""
	while Run.phase.phase != PhaseSystem.BOSS_CARD:
		GameAPI.decide({"id": PhaseSystem.ACTION_DEBUG_SKIP})
		GameAPI.advance(1)
	print("karta: %s, plansza: %s" % [Run.phase.card.boss, _card.active()])
	if _arg["shots"] == "":
		return
	var e := InputEventMouseMotion.new()
	e.position = Vector2(1920 * float(_arg["mouse"]), 540)
	Input.parse_input_event(e)
	await _shoot(kind, _times("at"), float(_arg["click"]))
	var c := InputEventMouseButton.new()
	c.button_index = MOUSE_BUTTON_LEFT
	c.position = e.position
	c.pressed = true
	Input.parse_input_event(c)
	await get_tree().process_frame
	print("po kliku: %s" % Run.phase.phase)
	await _shoot(kind + "_po_kliku", _times("out"), 1.6)
	await _shot(kind + "_przygotowanie", _clock)
	if "--fight" in _flags:
		_hud.start()
		await _shoot(kind + "_walka", [0.8, 3.2], 3.4)
	get_tree().quit()


func _times(key: String) -> Array:
	return Array(str(_arg[key]).split(",", false)).map(func(x: String) -> float: return float(x))


func _shoot(tag: String, at: Array, until: float) -> void:
	_clock = 0.0
	while _clock < until or not at.is_empty():
		if not at.is_empty() and _clock >= float(at[0]):
			at.pop_front()
			await _shot(tag, _clock)
		await get_tree().process_frame
		_clock += get_process_delta_time()


func _shot(tag: String, t: float) -> void:
	RenderingServer.render_loop_enabled = true  # poza zrzutami nie rysuje: programowy OpenGL jest wolny
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s_%02d_%.2f.png" % [_arg["shots"], tag, _n, t])
	_n += 1
	RenderingServer.render_loop_enabled = false
