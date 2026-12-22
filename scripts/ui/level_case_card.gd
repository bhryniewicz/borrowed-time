# LevelCaseCard – teczka jednego Kręgu na tablicy Kręgów (wybór poziomu, krok 1).
# Dane: wpis `levels.circles[]` ze snapshotu.
# Otwarta: numer na zakładce, zdjęcie (mini art Kręgu), nazwa i jedno zdanie opisu. Krąg zrobiony (`done`): zdjęcie
# przygasa, a na nim sam odcisk `undevil_stamp`. Stan trzech poziomów widać dopiero w środku (LevelOrderForm).
# Zamknięty Krąg: ciemna teczka przewiązana sznurem z kłódką na środku; warunek w dymku po wskazaniu.
# Wskazana (`point` – klawiatura, pad, mysz): z teczki u góry po prawej wysuwa się dokument, nic więcej.
# `paint` – pierwsze wejście po odblokowaniu Kręgu: zdjęcie maluje się pędzlem (CharPaintStage).
# Klik / `activate`: `picked` albo szarpnięcie kłódki.
class_name LevelCaseCard
extends Control

signal picked(circle: int)
signal hovered(circle: int)

const SIZE := Vector2(340, 388)
const ART := Rect2(20, 52, 300, 169)
const DOC := Rect2(174, 20, 154, 150)  # dokument w teczce; wystaje 12 px nad okładkę
const DOC_OUT := 34.0
const DOC_S := 0.16
const TITLE_Y := 250.0
const DESC_Y := 294.0
const STAMP_DEG := -7.0
const STAMP_SHADE := 0.62  # zdjęcie pod pieczątką
const LOCK := 84.0
const LOCK_C := Vector2(170, 210)  # skrzyżowanie sznurów (gen_level_orders.py)
const SEALED_DIM := 0.31  # zaplombowane w cieniu – otwarta teczka świeci jako jedyna

var circle := 1
var open := false
var art_id: StringName = &""
var _doc: Control
var _photo: Control
var _lock: TextureRect
var _tip: Control
var _pointed := false
var _tw: Tween


## `c` – {circle, name_key, desc_key?, art_id, unlocked, done, levels:[{level, state, unlock_why}]}.
func setup(c: Dictionary) -> void:
	circle = int(c.get("circle", 1))
	open = bool(c.get("unlocked", false))
	art_id = StringName(str(c.get("art_id", "")))
	name = "Case_%d" % circle
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if open else Control.CURSOR_ARROW
	if open:
		_doc = LevelPaper.backing(&"level_folder_doc", DOC.size)
		_doc.name = "Doc"
		_doc.position += DOC.position
		add_child(_doc)
	var back := LevelPaper.backing(&"level_folder" if open else &"level_folder_sealed", SIZE)
	if not open:
		back.modulate = LevelPaper.shade(SEALED_DIM)
	add_child(back)
	var tab := tr("UI_CIRCLE_FMT").format({"n": CharBits.to_roman(circle)})
	add_child(LevelPaper.ink(tab, 16, Pal.FLESH if open else Pal.FLESH_DARK, Rect2(26, 10, 126, 20)))
	if open:
		_build_open(c)
	else:
		_build_sealed(c)
	mouse_entered.connect(func() -> void: hovered.emit(circle))


func _build_open(c: Dictionary) -> void:
	add_child(LevelPaper.rect(Rect2(ART.position + Vector2(3, 5), ART.size).grow(4), Color(Pal.INK, 0.5)))
	add_child(LevelPaper.rect(ART.grow(4), Pal.FLESH_DARK))
	add_child(LevelPaper.rect(ART.grow(1), Pal.INK))
	_photo = LevelPaper.art(LevelPaper.scaled(art_id, Vector2i(ART.size)), ART)
	add_child(_photo)
	add_child(LevelPaper.ink(LevelPaper.circle_name(str(c.get("name_key", ""))), 32, Pal.BONE,
		Rect2(20, TITLE_Y, 300, 36)))
	add_child(LevelPaper.body(tr(str(c.get("desc_key", "UI_CIRCLE_DESC_%d" % circle))), Pal.FLESH,
		Rect2(20, DESC_Y, 304, 84)))
	if bool(c.get("done", false)):  # cała teczka zrobiona
		add_child(LevelPaper.rect(ART, Color(Pal.INK, STAMP_SHADE)))
		var stamp := LevelPaper.stamp(ART.grow_individual(-24, -12, -24, -12), STAMP_DEG)
		stamp.name = "Done"
		add_child(stamp)


func _build_sealed(c: Dictionary) -> void:
	_lock = LevelPaper.art(UiAssets.texture(&"level_glyph_locked", Vector2i(84, 84)),
		Rect2(LOCK_C - Vector2.ONE * LOCK * 0.5, Vector2.ONE * LOCK))
	_lock.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_lock)
	var levels: Array = c.get("levels", [])
	if not levels.is_empty():
		_tip = LevelPaper.tip(LevelPaper.why((levels[0] as Dictionary).get("unlock_why", {})), 300.0)
		_tip.position = Vector2(20, LOCK_C.y + LOCK * 0.5 + 14)
		add_child(_tip)


## Zdjęcie maluje się od pustego gruntu; na końcu zostaje zwykłe zdjęcie.
func paint() -> void:
	if _photo == null:
		return
	var stage := CharPaintStage.new()
	stage.name = "Paint"
	stage.position = ART.position
	stage.size = ART.size
	_photo.add_sibling(stage)
	stage.finished.connect(stage.queue_free)
	stage.paint_art(art_id, Vector2i(ART.size))


func point(on: bool) -> void:
	if on == _pointed:
		return
	_pointed = on
	if on:
		AudioHub.play("ui_hover")
	if _tip != null:
		_tip.visible = on
	if _doc == null:
		return
	var y := DOC.position.y - LevelPaper.TEX_M - (DOC_OUT if on else 0.0)
	if _tw != null:
		_tw.kill()
	if Settings.reduce_motion or not is_inside_tree():
		_doc.position.y = y
		return
	_tw = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tw.tween_property(_doc, "position:y", y, DOC_S)


## Otwiera teczkę; zamknięta – odmowa.
func activate() -> void:
	if open:
		AudioHub.play("ui_click")
		picked.emit(circle)
	else:
		LevelPaper.jolt(_lock)


func _gui_input(e: InputEvent) -> void:
	var mb := e as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		activate()
