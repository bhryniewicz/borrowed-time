# Makieta przejścia między piętrami (24.12.2026) nad prawdziwą grą – do obejrzenia i kliknięcia, bez logiki pięter:
# piętro się kończy → wybór zejścia (FloorChoiceScreen) → stempel → brama lochu (SceneTransition3D) → Piwnica z
# podpisem nowego piętra (FloorSign Piwnicy; gra toczy się pod nim).
# „Nowe piętro” to po prostu nowe życie z innym ziarnem; dodatki z kart nic nie dają.
# Gra ręczna: godot --path . res://tests/scenes/floor_choice_probe.tscn -- --loop=1
# Opcje: [--cards=1|2|3] – od ilu przejść zacząć; [--loop=1] – kolejne piętra (3 → 2 → 1 → od nowa)
#   [--rounds=n] – po tylu piętrach koniec; [--play=<s>] – ile trwa piętro; [--hover=0..2] – wskazany druk
#   [--only-title] – bez wyboru: samo wejście na −2
#   z --only-title: [--name=<klucz>] – inna nazwa; [--floor=n] – numer piętra; [--offer=1] – wisi kwit „na kredyt”
#   [--film] – kursor sam gra: ciągnie dźwignię i klika druk PICKS; [--lang=pl|en] [--rm]
extends Node

## DANE MAKIETY (nie z gry): miejsca, dodatki i układ kolejnych pięter. Teksty: UI_FLOOR_<MIEJSCE>_NAME/_RULE/_HOST.
const MOCK := {
	"places": {
		"hell": {"photo": "level_photo_3_2", "gain": "PERK", "n": "1", "icon": "perk_pick_icon_clockwork_heart"},
		"purgatory": {"photo": "level_photo_2_2", "gain": "TIME", "n": "2:00", "icon": "perk_pick_icon_borrowed_minute"},
		"crypt": {"photo": "level_photo_6_2", "gain": "CRYSTAL", "n": "1", "icon": "icon_crystal_garnet"},
		"archive": {"photo": "level_photo_4_1", "gain": "SCHEMATIC", "n": "1", "icon": "reel_drum_schematic"},
		"abyss": {"photo": "level_photo_8_2", "gain": "BLOOD", "n": "300", "icon": "side_cur_v6_blood"},
	},
	"rounds": [["hell", "purgatory", "crypt"], ["archive", "abyss"], ["abyss"]],
	"seed": 5,
}
const PICKS: Array[int] = [1, 0, 0]  # druk klikany na filmie
const MAIN := preload("res://scenes/main/main.tscn")
const CHOICE_LAYER := 50
const FIELD_X := 1401.0  # pole gry bez prawego panelu
const REST := Vector2(1180, 700)
const CURSOR_K := 9.0
const PAUSE := &"floor_mock"

var _arg := {"cards": "3", "loop": "0", "rounds": "0", "play": "6", "hover": "-1", "lang": "pl"}
var _film := false
var _only_title := false
var _floor := 1
var _screen: FloorChoiceScreen
var _cursor: ProbeCursor
var _target := REST


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "--rm":
			Settings.reduce_motion = true
		elif a == "--film":
			_film = true
		elif a == "--only-title":
			_only_title = true
		elif a.begins_with("--") and "=" in a:
			_arg[a.get_slice("=", 0).trim_prefix("--")] = a.get_slice("=", 1)
	Save.enabled = false
	Settings.persist = false
	TranslationServer.set_locale(str(_arg["lang"]))
	if _film:
		_cursor = ProbeCursor.add_to(self, REST)
	add_child(MAIN.instantiate())
	_screen = FloorChoiceScreen.new()
	_layer(CHOICE_LAYER).add_child(_screen)
	_run.call_deferred()


func _layer(at: int) -> CanvasLayer:
	var l := CanvasLayer.new()
	l.layer = at
	add_child(l)
	return l


func _run() -> void:
	var rounds: Array = MOCK["rounds"]
	var r := clampi(rounds.size() - int(_arg["cards"]), 0, rounds.size() - 1)
	_floor += r
	_new_life()
	if _only_title:
		if _arg.has("offer"):
			await _hang_offer()
		_sign().announce(int(_arg.get("floor", 2)),
			LevelPaper.circle_name(str(_arg.get("name", "UI_FLOOR_PURGATORY_NAME"))))
		await _sign().finished
		await _wait(0.5)
		get_tree().quit()
		return
	var done := 0
	while true:
		await _play_floor()
		var place := await _choose(rounds[r])
		await _descend(place)
		done += 1
		if str(_arg["loop"]) != "1" or done == int(_arg["rounds"]):
			break
		r = (r + 1) % rounds.size()
	await _sign().finished
	await _wait(1.0)
	get_tree().quit()


## Prawdziwa oferta „Godziny na kredyt” – sonda tylko przyspiesza jej warunki.
func _hang_offer() -> void:
	Run.sand_ticks = DB.balance.s_to_ticks(105.0)
	Run.chute.waves = maxi(Run.chute.waves, int(DB.balance.get_value("credit.offer.min_wave", 0)))
	while Run.credit.state != CreditSystem.ST_OFFERED:
		await get_tree().process_frame
	await _wait(0.6)


## Piętro trwa kilka sekund; na filmie kursor pociąga dźwignię.
func _play_floor() -> void:
	if _film:
		var lever := get_tree().root.find_children("*", "ReelLever", true, false)
		if not lever.is_empty():
			_target = (lever[0] as Control).get_global_rect().get_center()
			await _wait(0.8)
			GameAPI.decide({"id": "pull_lever"})
			_target = REST  # dymek dźwigni nie zasłania zegara
	await _wait(float(_arg["play"]))
	Hourglass.push_pause(PAUSE)


func _choose(places: Array) -> String:
	var line := tr("UI_FLOOR_LINE_ONE_FMT") if places.size() == 1 else tr("UI_FLOOR_LINE_FMT")
	_target = Vector2(FIELD_X * 0.5, 1020)
	_screen.open({"title": tr("UI_FLOOR_TITLE"), "line": line.format({"n": _no(_floor)})},
		places.map(func(p: String) -> Dictionary: return _offer(p)))
	if _film:
		_click_for_film(places.size())
	elif int(_arg["hover"]) >= 0:
		_hover_still(int(_arg["hover"]))
	return places[await _screen.leaving]


func _offer(id: String) -> Dictionary:
	var m: Dictionary = MOCK["places"][id]
	var key := "UI_FLOOR_%s_" % id.to_upper()
	return {"doc": tr("UI_FLOOR_DOC_FMT"), "name": tr(key + "NAME"), "photo": m["photo"],
		"floor": _floor_name(_floor + 1), "rule": tr(key + "RULE"), "gain_icon": m["icon"],
		"gain": tr("UI_FLOOR_GAIN_%s_FMT" % m["gain"]).format({"n": m["n"]}),
		"host": tr("UI_FLOOR_HOST_FMT").format({"name": tr(key + "HOST")})}


## Brama lochu; pod zakrytym obrazem znika wybór i staje nowe piętro.
func _descend(place: String) -> void:
	var gate := SceneTransition3D.arm(self, SceneTransition3D.PORTCULLIS)
	var swap := func() -> void:
		_screen.drop()
		_floor += 1
		_new_life()
		_sign().announce(_floor, tr("UI_FLOOR_%s_NAME" % place.to_upper()))
		Hourglass.push_pause(PAUSE)
	gate.play(SceneTransition3D.PORTCULLIS, swap)
	_target = REST
	await gate.finished
	Hourglass.pop_pause(PAUSE)


func _sign() -> FloorSign:
	return get_tree().root.find_children("*", "FloorSign", true, false)[0] as FloorSign


func _new_life() -> void:
	GameAPI.start_life({"seed": int(MOCK["seed"]) + _floor})
	for l: Node in get_tree().root.find_children("*", "Label", true, false):
		if l.get_script() != null and str((l.get_script() as Script).resource_path).ends_with("debug_overlay.gd"):
			(l as Label).hide()


static func _no(n: int) -> String:
	return "−%d" % n


func _floor_name(n: int) -> String:
	return tr("UI_FLOOR_NO_FMT").format({"n": _no(n)})


# --- kursor ---

func _click_for_film(n: int) -> void:
	var pick := PICKS[(MOCK["rounds"] as Array).size() - n]
	await _wait(1.4)
	for i: int in [0, n - 1, pick] if n > 1 else [0]:
		_target = _spot(i)
		await _wait(1.3)
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = _cursor.at()
		e.global_position = e.position
		e.pressed = down
		Input.parse_input_event(e)


func _hover_still(i: int) -> void:
	await _wait(1.0)
	_target = _spot(i)


func _spot(i: int) -> Vector2:
	var f := _screen.forms()[i]
	return f.get_global_transform_with_canvas() * (f.size * Vector2(0.66, 0.92))


func _process(delta: float) -> void:
	if not _film and int(_arg["hover"]) < 0:
		return  # gra ręczna – prawdziwa mysz
	var m := InputEventMouseMotion.new()
	m.position = _cursor.toward(_target, CURSOR_K, delta) if _film else _target
	m.global_position = m.position
	Input.parse_input_event(m)


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout
