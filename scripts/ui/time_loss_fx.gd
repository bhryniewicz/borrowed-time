# Zabrany czas (27.12.2026): przy stworze staje „−N s” z zegarkiem i leci do licznika w prawym panelu, a licznik miga na
# czerwono. Zdarzenia: `time_stolen` (Tykacz przy Maszynie), `time_bomb_exploded` z czasem. Leży nad panelem.
# „Ogranicz ruch”: napis stoi przy stworze, licznik i tak miga. Tylko obraz – czas zabrała już logika.
extends Control

const WATCH := &"reel_winfx_icon_sand"
const HOLD_S := 0.5
const FLY_S := 0.55
const ICON := 40.0
const GAP := 6.0
const LIFT := 62.0  # nad głową, ponad znaczkiem Tykacza
const RISE := 12.0
const BOW := 120.0  # px wygięcia toru w górę

var _wall: WallView
var _niche: HourglassNiche
var _items: Array[Dictionary] = []  # {from, text, t}


func _init() -> void:
	name = "TimeLossFx"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func setup(wall: WallView, niche: HourglassNiche) -> void:
	_wall = wall
	_niche = niche
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	EventBus.time_stolen.connect(_on_loss)
	EventBus.time_bomb_exploded.connect(_on_loss)
	for s: Signal in [EventBus.life_started, EventBus.life_ended, EventBus.run_loaded]:
		s.connect(func(_p: Dictionary) -> void: _clear())


## Ile strat jest w drodze (testy).
func count() -> int:
	return _items.size()


func _clear() -> void:
	_items.clear()
	queue_redraw()


func _on_loss(p: Dictionary) -> void:
	var box := _wall.victim_box(int(p["victim"]))
	if box.has_area() and float(p["lost_s"]) > 0.0:
		show_loss(_wall.get_global_transform() * box, float(p["lost_s"]))


## Strata znad obrysu `box` (układ globalny); woła też umiejętność bossa (boss_fx/overtime.gd).
func show_loss(box: Rect2, lost_s: float) -> void:
	var head := Vector2(box.get_center().x, box.position.y)
	_items.append({"from": get_global_transform().affine_inverse() * head, "t": 0.0,
		"text": tr("UI_BOMB_LOSS").format({"n": roundi(lost_s)})})


func _process(delta: float) -> void:
	if _items.is_empty():
		return
	for it in _items.duplicate():
		it["t"] = float(it["t"]) + delta
		if float(it["t"]) >= HOLD_S + FLY_S:
			_items.erase(it)
			_niche.lose()
	queue_redraw()


func _draw() -> void:
	var f := get_theme_font(&"font", &"LabelTitle")
	var px := get_theme_font_size(&"font_size", &"LabelTitle")
	var goal := get_global_transform().affine_inverse() * (_niche.get_global_transform() * _niche.timer_rect.get_center())
	for it in _items:
		var t := float(it["t"])
		var u := 0.0 if Settings.reduce_motion else smoothstep(0.0, 1.0, (t - HOLD_S) / FLY_S)
		var a: Vector2 = it["from"] - Vector2(0, LIFT + RISE * minf(t / HOLD_S, 1.0))
		var c := (a + goal) * 0.5 - Vector2(0, BOW)
		var at := a.lerp(c, u).lerp(c.lerp(goal, u), u)
		var tw := f.get_string_size(it["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		var box := Vector2(ICON + GAP * 3.0 + tw, ICON + GAP)
		var plate := Rect2((at - box * 0.5).round(), box.round())
		draw_rect(plate.grow(4.0), Pal.VOID)
		draw_rect(plate.grow(2.0), Pal.ALARM)
		draw_rect(plate, Pal.VOID_2)
		draw_texture_rect(UiAssets.texture(WATCH), Rect2(plate.position + Vector2(GAP, GAP) * 0.5,
			Vector2(ICON, ICON)), false)
		var base := plate.position + Vector2(ICON + GAP * 1.5,
			(box.y + f.get_ascent(px) - f.get_descent(px)) * 0.5).round()
		draw_string(f, base, it["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, px, Pal.BONE)
