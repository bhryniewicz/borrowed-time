# LevelOrderForm – druk zlecenia jednego poziomu trudności (wybór poziomu, krok 2). Trzy druki leżą obok
# siebie i każdy od razu pokazuje wszystko: zdjęcie (kadr mini artu Kręgu, na trudniejszych poziomach coraz mocniej
# czerwony), nazwę, kwadraty trudności, tempo piasku i liczbę fal, najlepszy wynik i pole pieczątki (zamknięty
# poziom = odcisk `undevil_stamp` + CLOSED). Kadry: pole `crops` wpisu `circle_art_N` w data/assets.json.
# Stany: zwykły – lekko przygaszony; najechany – +6 px, obrys `bone-shade` 3; wybrany – pełne światło, +14 px, obrys
# `bone` 5; zablokowany – papier ściemniony, bez liczb i stopki, kłódka na środku,
# warunek w dymku po wskazaniu. Klik w zablokowany nie wybiera – szarpie kłódką. Dane: wpis `levels.circles[].levels[]`.
class_name LevelOrderForm
extends Control

signal picked(level: int)

const SIZE := Vector2(540, 780)
const PAD := 38.0
const W := SIZE.x - PAD * 2.0
const MOVE_S := 0.12
const DIM_IDLE := 0.22
const DIM_HOVER := 0.09
const MOD_H := 76.0  # odstęp wierszy liczb
const PHOTO := Rect2(PAD, 34, W, 170)
const ACCENT: Array[float] = [0.0, 0.42, 0.85]  # zabarwienie zdjęcia na poziomach 1–3
const ACCENT_SHADER := preload("res://shaders/level_photo_accent.gdshader")
const LOCK := 84.0
const LOCK_DY := Vector2(0, 60)  # środek wolnego pola pod opisem
const TIP_S := 1.8  # dymek po odmowie z klawiatury
const DIM_LOCKED := 0.67
const FIELD := Rect2(PAD + W - 270, 574, 270, 168)  # pole pieczątki (odcisk ok. 2:1)

var level := 1
var locked := false
var closed := false
var _body: Control
var _sheet: Control
var _edge: Control
var _lock: TextureRect
var _tip: Control
var _tip_tw: Tween
var _selected := false
var _hover := false
var _tw: Tween


## `lv` – {level, name_key, desc_key, state, unlock_why, sand_mult, waves, best}; `base` – wpis poziomu 1 (liczby
## trudniejsze niż na nim są czerwone).
func setup(circle: int, art_id: StringName, lv: Dictionary, base: Dictionary) -> void:
	level = int(lv.get("level", 1))
	var state := str(lv.get("state", "locked"))
	locked = state == "locked"
	closed = state == "closed"
	name = "Order_%d" % level
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_ARROW if locked else Control.CURSOR_POINTING_HAND
	_body = _layer(self)
	_sheet = _layer(_body)
	_sheet.add_child(LevelPaper.backing(&"level_order_sheet", SIZE))
	_fill_photo(art_id)
	_fill_head(circle, lv)
	if locked:
		_fill_lock(lv.get("unlock_why", {}))
	else:
		_fill_mods(lv, base)
		_fill_foot(lv.get("best"))
	_edge = _layer(_body)
	_edge.draw.connect(_draw_edge)
	mouse_entered.connect(_set_hover.bind(true))
	mouse_exited.connect(_set_hover.bind(false))
	_apply(false)


func select(on: bool) -> void:
	if on != _selected:
		_selected = on
		_apply(true)


func _layer(parent: Node) -> Control:
	var c := Control.new()
	c.size = SIZE
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)
	return c


# --- treść druku ---

func _fill_photo(art_id: StringName) -> void:
	_sheet.add_child(LevelPaper.rect(PHOTO.grow(4), Pal.VOID))
	var tex := UiAssets.texture(art_id, Vector2i(960, 540))
	var crop: Array = [0.5, 0.5, 1.0]  # środek (ułamek obrazu) i zbliżenie
	var crops: Array = UiAssets.entry(art_id).get("crops", [])
	if level <= crops.size():
		crop = crops[level - 1]
	var src := Vector2(tex.get_size())
	var part := Vector2(src.x, src.x * PHOTO.size.y / PHOTO.size.x) / maxf(1.0, float(crop[2]))
	var at := (Vector2(crop[0], crop[1]) * src - part * 0.5).clamp(Vector2.ZERO, src - part)
	var cut := AtlasTexture.new()
	cut.atlas = tex
	cut.region = Rect2(at.round(), part.round())
	var photo := LevelPaper.art(cut, PHOTO)
	photo.name = "Photo"
	var mat := ShaderMaterial.new()
	mat.shader = ACCENT_SHADER
	mat.set_shader_parameter(&"amount", ACCENT[clampi(level - 1, 0, ACCENT.size() - 1)])
	mat.set_shader_parameter(&"tint", Pal.BLOOD)
	photo.material = mat
	_sheet.add_child(photo)


func _fill_head(circle: int, lv: Dictionary) -> void:
	_put("%s %03d-%d" % [tr("UI_LEVEL_ORDER"), circle, level], 16, Pal.PANEL, 224)
	for k in 3:
		var r := Rect2(PAD + W - (3 - k) * 28 + 6, 221, 22, 22)
		_sheet.add_child(LevelPaper.rect(r, Pal.VOID))
		if k >= level:
			_sheet.add_child(LevelPaper.rect(r.grow(-3), Pal.BONE_SHADE))
		elif level == 3:
			_sheet.add_child(LevelPaper.rect(r.grow(-3), Pal.BLOOD))
	_put(tr(str(lv.get("name_key", ""))), 48, Pal.INK, 248)
	_sheet.add_child(LevelPaper.body(tr(str(lv.get("desc_key", ""))), Pal.PANEL, Rect2(PAD, 310, W, 60)))


## Dwie liczby zlecenia; to, co trudniejsze niż na poziomie 1, ma pasek `blood` i liczbę `scab`.
func _fill_mods(lv: Dictionary, base: Dictionary) -> void:
	var rows: Array = [
		["×%s" % DB.whole_num(float(lv.get("sand_mult", 1.0))), "UI_LEVEL_SAND", "sand_mult"],
		[str(int(lv.get("waves", 0))), "UI_LEVEL_WAVES", "waves"],
	]
	_rule(382, 2, Pal.FLESH_DARK)
	for k in rows.size():
		var y := 400.0 + k * MOD_H
		var harder := float(lv.get(rows[k][2], 0.0)) > float(base.get(rows[k][2], 0.0))
		var key := String(rows[k][1])
		_sheet.add_child(LevelPaper.rect(Rect2(PAD, y, 6, 60), Pal.BLOOD if harder else Pal.FLESH))
		_sheet.add_child(LevelPaper.ink(String(rows[k][0]), 48, Pal.SCAB if harder else Pal.VOID,
			Rect2(PAD + 20, y, 160, 60)))
		_sheet.add_child(LevelPaper.ink(tr(key + "_LBL"), 16, Pal.VOID, Rect2(PAD + 194, y + 8, W - 194, 20)))
		_sheet.add_child(LevelPaper.body(tr(key + "_SUB"), Pal.ASH_LIGHT, Rect2(PAD + 194, y + 27, W - 194, 28)))
	_rule(552, 2, Pal.FLESH_DARK)


## Stopka: rekord ({wave, time_s} albo null) po lewej, pole pieczątki po prawej.
func _fill_foot(best: Variant) -> void:
	_put(tr("UI_LEVEL_BEST"), 16, Pal.PANEL, 578)
	if best is Dictionary and not (best as Dictionary).is_empty():
		_put(Hourglass.format_seconds(int(best.get("time_s", 0))), 40, Pal.VOID, 602)
		_put(tr("UI_LEVEL_BEST_FMT").format({"n": int(best.get("wave", 0))}), 16, Pal.PANEL, 654)
	else:
		_put(tr("UI_LEVEL_BEST_NONE"), 16, Pal.FLESH_DARK, 606)
	_dashes(FIELD)
	if not closed:
		var hint := LevelPaper.ink(tr("UI_LEVEL_STAMP_HERE"), 16, Pal.FLESH_DARK,
			FIELD.grow(-14), HORIZONTAL_ALIGNMENT_CENTER)
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_sheet.add_child(hint)
		return
	_sheet.add_child(LevelPaper.stamp(FIELD.grow(-8), -6.0))
	_put(tr("UI_LEVEL_CLOSED"), 24, Pal.BLOOD, 712)


## Zablokowany: kłódka na środku druku i dymek z warunkiem – w pełnym świetle nad ściemnionym papierem.
func _fill_lock(why: Dictionary) -> void:
	_lock = LevelPaper.art(UiAssets.texture(&"level_glyph_locked", Vector2i(84, 84)),
		Rect2((SIZE - Vector2.ONE * LOCK) * 0.5 + LOCK_DY, Vector2.ONE * LOCK))
	_lock.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_body.add_child(_lock)
	_tip = LevelPaper.tip(LevelPaper.why(why), 380.0)
	_tip.position = Vector2((SIZE.x - 380.0) * 0.5, (SIZE.y + LOCK) * 0.5 + LOCK_DY.y + 16)
	_body.add_child(_tip)


func _put(text: String, px: int, col: Color, y: float, right := false) -> void:
	_sheet.add_child(LevelPaper.ink(text, px, col, Rect2(PAD, y, W, px * 1.25),
		HORIZONTAL_ALIGNMENT_RIGHT if right else HORIZONTAL_ALIGNMENT_LEFT))


func _rule(y: float, h: float, col: Color) -> void:
	_sheet.add_child(LevelPaper.rect(Rect2(PAD, y, W, h), col))


## Kreskowana ramka pola pieczątki.
func _dashes(r: Rect2) -> void:
	var c := _layer(_sheet)
	c.draw.connect(func() -> void:
		var p: Array[Vector2] = [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
		for k in 4:
			c.draw_dashed_line(p[k], p[(k + 1) % 4], Pal.FLESH_DARK, 2.0, 10.0, false))


# --- stany ---

func _apply(animate: bool) -> void:
	var hov := _hover and not locked
	var y := -14.0 if _selected else (-6.0 if hov else 0.0)
	var col := LevelPaper.shade(DIM_LOCKED if locked else (0.0 if _selected else (DIM_HOVER if hov else DIM_IDLE)))
	if _tw != null:
		_tw.kill()
	if animate and not Settings.reduce_motion and is_inside_tree():
		_tw = create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_tw.tween_property(_body, "position:y", y, MOVE_S)
		_tw.tween_property(_sheet, "modulate", col, MOVE_S)
	else:
		_body.position.y = y
		_sheet.modulate = col
	_edge.queue_redraw()


func _draw_edge() -> void:
	if _selected:
		LevelPaper.outline(_edge, Rect2(Vector2.ZERO, SIZE).grow(5), Pal.BONE, 5.0)
	elif _hover and not locked:
		LevelPaper.outline(_edge, Rect2(Vector2.ZERO, SIZE).grow(5), Pal.BONE_SHADE, 3.0)


func _set_hover(on: bool) -> void:
	_hover = on
	if _tip != null:
		_tip.visible = on
	if on and not locked:
		AudioHub.play("ui_hover")
	_apply(true)


func _gui_input(e: InputEvent) -> void:
	var mb := e as InputEventMouseButton
	if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	accept_event()
	if locked:
		refuse()
		return
	AudioHub.play("ui_click")
	picked.emit(level)


## Odmowa: zablokowany druk szarpie kłódką i pokazuje warunek (z klawiatury – na chwilę).
func refuse() -> void:
	LevelPaper.jolt(_lock)
	if _hover:
		return
	_tip.visible = true
	if _tip_tw != null:
		_tip_tw.kill()
	_tip_tw = create_tween()
	_tip_tw.tween_callback(func() -> void: _tip.visible = _hover).set_delay(TIP_S)
