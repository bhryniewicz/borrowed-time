# BattleStakes – trzy stawki kręcenia automatu bitewnego (25.12.2026, autor: „stawka jako decyzja w walce”): trzy
# kamienne płytki na mostku między zegarem a zasobami. Na każdej numer, koszt kręcenia (ikona waluty i liczba) i mnożnik
# symboli; stawka z przeładowaniem ma błyskawicę. Wybrana płytka jest rozżarzona. Klik albo klawisz 1 / 2 / 3 =
# `battle_set_stake` (darmowe). Tylko czyta `run.battle_reels` (BattleSkin.sync) i woła GameAPI.
# `plain` (29.12.2026, autor: pod zegarem tylko duch): małe płytki z samym numerem – cena, mnożnik i przeładowanie
# zostają w dymku. Na co dzień schowane (pod czasem sam duch z liczbą): wychodzą, gdy kursor jest w kieszeni waluty,
# po klawiszu 1 / 2 / 3 i gdy wskazuje je samouczek (`wake`).
# `ui.battle_panel.stakes_visible` = false (29.12.2026, autor: na razie bez wartości, za które kupujemy) – płytek nie ma
# wcale, klawisze nic nie robią, a kręcenie idzie za stawkę domyślną.
class_name BattleStakes
extends Control

const VISIBLE_KEY := "ui.battle_panel.stakes_visible"
const BASE_LEVEL := 1
const PLATE := &"panel_battle_stake"
const CELL := Vector2(105, 39)
const STEP := 108.0
const OFF := 0
const HOT := 1
const ON := 2
const NUMERALS: Array[String] = ["I", "II", "III", "IV", "V"]
const NUM_X := 21.0  # środek numeru
const TEXT_X := 41.0  # lewa krawędź kosztu i mnożnika
const COST_Y := 13.0  # środki wierszy
const GAIN_Y := 27.0
const ICON_BOX := Vector2(12, 12)
const ICON_GAP := 4.0
const ICONS := {"blood": &"side_cur_v6_blood", "souls": &"side_cur_v6_soul", "scrap": &"icon_scrap"}
const NAMES := {"blood": CurrencySkin.NAME_KEY, "souls": "HUD_SOULS", "scrap": "HUD_SCRAP"}
const BOLT: Array[Vector2i] = [Vector2i(2, 0), Vector2i(3, 0), Vector2i(1, 1), Vector2i(2, 1), Vector2i(0, 2),
	Vector2i(1, 2), Vector2i(2, 2), Vector2i(3, 2), Vector2i(1, 3), Vector2i(2, 3), Vector2i(0, 4), Vector2i(1, 4)]
const BOLT_AT := Vector2(90, 21)  # za mnożnikiem
const BOLT_PX := 2.0
const PRESS_S := 0.1
const PLAIN_GAP := 2.0
const POCKET := Rect2(94, 696, 330, 100)  # kieszeń waluty (układ panelu)
const WAKE_S := 1.5
const SHOW_RATE := 6.0  # wychodzenie i chowanie (na s)

static var _crops := {}

var level := 0
var plain := false:  # ustawia skóra przy budowie panelu
	set(v):
		if plain != v:
			plain = v
			_small = _plate_id()
			_build(_plates.size())
var _small: StringName = &""
var _list: Array = []
var _sig := ""
var _plates: Array[Control] = []
var _hot := -1
var _press_t := PRESS_S
var _wake := 0.0  # s do schowania
var _shown := 0.0


func _init() -> void:
	name = "Stakes"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false


static func enabled() -> bool:
	return bool(DB.balance.get_value(VISIBLE_KEY, true))


## Stan z `run.battle_reels`; płytki budują się raz na liczbę stawek.
func sync(d: Dictionary) -> void:
	var list: Array = d.get("stakes", []) if enabled() else []
	if not enabled() and int(d.get("stake", BASE_LEVEL)) != BASE_LEVEL:  # wyższa stawka ze starego zapisu
		GameAPI.decide({"id": BattleReelSystem.ACTION_STAKE, "params": {"level": BASE_LEVEL}})
	if list.size() != _plates.size():
		_build(list.size())
	_list = list
	level = int(d.get("stake", 0))
	var sig := "%s|%d|%s|%s" % [list, level, range(list.size()).map(can_pay), TranslationServer.get_locale()]
	if sig == _sig:
		return
	_sig = sig
	for i in _plates.size():
		_plates[i].tooltip_text = tip(i)
		_plates[i].queue_redraw()


## Pokaż płytki na chwilę, także bez kursora.
func wake() -> void:
	_wake = WAKE_S


## Ile płytek widać, 0…1 (duch robi im miejsce).
func shown() -> float:
	return _shown if plain and visible else 0.0


func any() -> bool:
	return not _list.is_empty()


func count() -> int:
	return _list.size()


## Stać na jedno kręcenie na tej płytce.
func can_pay(i: int) -> bool:
	var cost: Dictionary = _list[i]["cost"]
	return cost.keys().all(func(k: String) -> bool: return Run.currency_value(StringName(k)) >= int(cost[k]))


## Co daje wybrana stawka: „×2,5” albo „×6 + PRZEŁADOWANIE”.
func effect_text() -> String:
	for s: Dictionary in _list:
		if int(s["level"]) == level:
			return tr("UI_STAKE_OVERLOAD_FMT" if bool(s["overload"]) else "UI_STAKE_GAIN_FMT") \
				.format({"n": gain_text(s)})
	return ""


func overloads() -> bool:
	return _list.any(func(s: Dictionary) -> bool: return int(s["level"]) == level and bool(s["overload"]))


static func gain_text(s: Dictionary) -> String:
	var t := TextFmt.fmt(float(s["gain_mult"]), "num")
	return t.replace(".", ",") if TranslationServer.get_locale().begins_with("pl") else t


func tip(i: int) -> String:
	var s: Dictionary = _list[i]
	var cost: Dictionary = s["cost"]
	var parts: Array = cost.keys().map(func(k: String) -> String:
		return "%s %d" % [tr(NAMES.get(k, k)), int(cost[k])])
	var t := tr("UI_STAKE_TIP_FMT").format({"level": int(s["level"]), "cost": ", ".join(parts), "gain": gain_text(s)})
	if bool(s["overload"]):
		t += "\n" + tr("UI_STAKE_TIP_OVERLOAD_FMT").format(
			{"n": 1 + int(DB.balance.get_value("battle_reels.overload_count", 0))})
	return t


func choose(i: int) -> void:
	if i < 0 or i >= _list.size() or int(_list[i]["level"]) == level:
		return
	var r := GameAPI.decide({"id": BattleReelSystem.ACTION_STAKE, "params": {"level": int(_list[i]["level"])}})
	if not bool(r.get("ok", false)):
		AudioHub.play("ui_error")
		return
	_press_t = 0.0
	sync(Run.battle.to_json())


func _build(n: int) -> void:
	for p in _plates:
		p.hide()  # bez rysunku w klatce usuwania
		p.queue_free()
	_plates.clear()
	var cell := _cell()
	var step := cell.x + PLAIN_GAP if plain else STEP
	size = Vector2(step * (n - 1) + cell.x, cell.y) if n > 0 else Vector2.ZERO
	for i in n:
		var p := Control.new()
		p.name = "Stake%d" % (i + 1)
		p.position.x = step * i
		p.size = cell
		p.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		p.draw.connect(_draw_plate.bind(i))
		p.mouse_entered.connect(_set_hot.bind(i))
		p.mouse_exited.connect(_set_hot.bind(-1))
		p.gui_input.connect(_on_plate_input.bind(i))
		add_child(p)
		_plates.append(p)


func _set_hot(i: int) -> void:
	_hot = i
	for p in _plates:
		p.queue_redraw()


func _on_plate_input(e: InputEvent, i: int) -> void:
	var b := e as InputEventMouseButton
	if b != null and b.pressed and b.button_index == MOUSE_BUTTON_LEFT:
		choose(i)
		_plates[i].accept_event()


func _unhandled_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if k == null or not k.pressed or k.echo or not is_visible_in_tree() or not BattleReelSystem.active():
		return
	var i := k.keycode - KEY_1
	if i >= 0 and i < _list.size():
		wake()
		choose(i)
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if plain:
		_reveal(delta)
	if _press_t < PRESS_S:
		_press_t += delta
		for p in _plates:
			p.queue_redraw()


func _reveal(delta: float) -> void:
	_wake = maxf(0.0, _wake - delta)
	var near := Rect2(POCKET.position - position, POCKET.size).has_point(get_local_mouse_position())
	var goal := 1.0 if near or _wake > 0.0 else 0.0
	_shown = goal if Settings.reduce_motion else move_toward(_shown, goal, SHOW_RATE * delta)
	modulate.a = _shown


func _draw_plate(i: int) -> void:
	var p := _plates[i]
	var s: Dictionary = _list[i]
	var on := int(s["level"]) == level
	var cell := ON if on else (HOT if i == _hot else OFF)
	var dy := 1.0 if on and _press_t < PRESS_S and not Settings.reduce_motion else 0.0
	var box := _cell()
	p.draw_texture_rect_region(UiAssets.texture(_plate()), Rect2(Vector2(0, dy), box),
		Rect2(Vector2(box.x * cell, 0), box))
	var f := get_theme_font(&"font", &"LabelLabel")
	var px := get_theme_font_size(&"font_size", &"LabelLabel")
	var big := get_theme_font_size(&"font_size", &"LabelTitle")
	var ink := Pal.BONE if on or i == _hot else Pal.BONE_SHADE
	if plain:
		var num := (Pal.BONE if on else Pal.FLESH) if can_pay(i) else Pal.ALARM
		PhaseBossBar.say(p, f, px, NUMERALS[i % NUMERALS.size()], box * 0.5 + Vector2(0, dy), num)
		return
	PhaseBossBar.say(p, f, big, NUMERALS[i % NUMERALS.size()], Vector2(NUM_X, CELL.y * 0.5 + dy), ink)
	var x := TEXT_X
	var cost: Dictionary = s["cost"]
	for k: String in cost:
		var tex := UiAssets.texture(CurrencySkin.tiny(ICONS.get(k, ICONS["blood"])))
		var src := _used(tex)
		var w := roundf(ICON_BOX.y * src.size.x / src.size.y)
		p.draw_texture_rect_region(tex, Rect2(x, COST_Y - ICON_BOX.y * 0.5 + dy, w, ICON_BOX.y), src)
		x += w + ICON_GAP
		x += _left(p, f, px, str(int(cost[k])), Vector2(x, COST_Y + dy), ink if can_pay(i) else Pal.ALARM) + ICON_GAP
	_left(p, f, px, "×" + gain_text(s), Vector2(TEXT_X, GAIN_Y + dy), ink)
	if bool(s["overload"]):
		for c in BOLT:
			p.draw_rect(Rect2(BOLT_AT + Vector2(c) * BOLT_PX + Vector2(0, dy), Vector2.ONE * BOLT_PX),
				Pal.BONE if on else Pal.ALARM)


func _plate() -> StringName:
	return _small if plain else _plate_id()


func _cell() -> Vector2:
	if not plain:
		return CELL
	var a: Array = UiAssets.entry(_small)["cell_size"]
	return Vector2(float(a[0]), float(a[1]))


## Płytka wariantu panelu (`battle_<wariant>_stake`), gdy go ma.
static func _plate_id() -> StringName:
	var own := StringName("battle_%s_stake" % BattleSkin.variant)
	return own if UiAssets.has(own) else PLATE


## Rysunek ikony bez pustego marginesu pliku.
static func _used(tex: Texture2D) -> Rect2:
	if not _crops.has(tex):
		_crops[tex] = Rect2(tex.get_image().get_used_rect())
	return _crops[tex]


## Napis od lewej, wyśrodkowany w pionie; zwraca szerokość.
static func _left(c: CanvasItem, f: Font, px: int, s: String, at: Vector2, col: Color) -> float:
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	PhaseBossBar.say(c, f, px, s, at + Vector2(w * 0.5, 0), col)
	return w
