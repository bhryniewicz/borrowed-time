# Zabrany czas (27.12.2026): pod stopami stwora staje „−N s” z zegarkiem i leci do licznika w prawym panelu, a licznik
# miga na czerwono. Zdarzenia: `time_stolen` (Tykacz przy Maszynie), `time_bomb_exploded` z czasem. Leży nad panelem.
# Gdy pod stopami stoi inny stwór, napis staje obok albo nad głową – tam, gdzie zasłania najmniej (28.12.2026).
# „Ogranicz ruch”: napis stoi przy stworze, licznik i tak miga. Tylko obraz – czas zabrała już logika.
extends Control

const WATCH := &"reel_winfx_icon_sand"
const HOLD_S := 0.5
const FLY_S := 0.55
const ICON := 28.0
const GAP := 5.0
const OFF := 6.0  # od obrysu stwora
const ABOVE := 34.0  # nad głową: ponad paskiem życia i znakami
const RISE := 6.0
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


## Strata przy obrysie `box` (układ globalny); woła też umiejętność bossa (boss_fx/overtime.gd).
func show_loss(box: Rect2, lost_s: float) -> void:
	var text := tr("UI_BOMB_LOSS").format({"n": roundi(lost_s)})
	_items.append({"from": get_global_transform().affine_inverse() * _spot(box, _plate(text)), "t": 0.0, "text": text})


## Środek płytki: pod stopami, z boku albo nad głową – pierwsze miejsce, na którym nie stoi żaden stwór.
func _spot(box: Rect2, plate: Vector2) -> Vector2:
	var mid := box.get_center()
	var others: Array[Rect2] = []
	for d in _wall.figures():
		var r := _wall.get_global_transform() * _wall.victim_box(d.victim_id)
		if r.has_area() and not r.is_equal_approx(box):
			others.append(r)
	var best := mid
	var least := INF
	for at: Vector2 in [Vector2(mid.x, box.end.y + OFF + plate.y * 0.5),
			Vector2(box.end.x + OFF + plate.x * 0.5, mid.y), Vector2(box.position.x - OFF - plate.x * 0.5, mid.y),
			Vector2(mid.x, box.position.y - ABOVE - plate.y * 0.5)]:
		var over := 0.0
		for r in others:
			over += r.intersection(Rect2(at - plate * 0.5, plate)).get_area()
		if over < least:
			least = over
			best = at
	return best


func _plate(text: String) -> Vector2:
	var tw := get_theme_font(&"font", &"LabelTitle").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1,
		get_theme_font_size(&"font_size", &"LabelTitle")).x
	return Vector2(ICON + GAP * 3.0 + tw, ICON + GAP).round()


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
		var a: Vector2 = it["from"] - Vector2(0, RISE * minf(t / HOLD_S, 1.0))
		var c := (a + goal) * 0.5 - Vector2(0, BOW)
		var at := a.lerp(c, u).lerp(c.lerp(goal, u), u)
		var box := _plate(it["text"])
		var plate := Rect2((at - box * 0.5).round(), box)
		draw_rect(plate.grow(3.0), Pal.VOID)
		draw_rect(plate.grow(2.0), Pal.ALARM)
		draw_rect(plate, Pal.VOID_2)
		draw_texture_rect(UiAssets.texture(WATCH), Rect2(plate.position + Vector2(GAP, GAP) * 0.5,
			Vector2(ICON, ICON)), false)
		var base := plate.position + Vector2(ICON + GAP * 1.5,
			(box.y + f.get_ascent(px) - f.get_descent(px)) * 0.5).round()
		draw_string(f, base, it["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, px, Pal.BONE)
