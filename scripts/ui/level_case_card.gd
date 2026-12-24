# LevelCaseCard – teczka jednego Kręgu na tablicy Kręgów (wybór poziomu, krok 1; wybór i uwagi autora 22.12.2026).
# Dane: wpis `levels.circles[]` ze snapshotu. Każdy Krąg ma swój znak (gen_level_cases.py: GLYPHS).
# Otwarta: ciemne pole z dużym znakiem Kręgu, nazwa ze znakiem odbitym tuszem i zdanie; bez numeru Kręgu, nazwy firmy
# i stanu poziomów. Krąg zrobiony (`done`): pole przygasa, a na nim odcisk `undevil_stamp`.
# Zamknięta: w cieniu, związana sznurkiem, na węźle lakowa pieczęć z tym samym znakiem; warunek w dymku po wskazaniu.
# Wskazanie (`point` – klawiatura, pad, mysz): otwarta unosi się i wysuwa dokument, zamknięta trochę się rozjaśnia.
# Klik / `activate`: `picked` albo szarpnięcie zamkniętej teczki. Grafiki: `level_case_*` (art/v3/gen_level_cases.py).
class_name LevelCaseCard
extends Control

signal picked(circle: int)
signal hovered(circle: int, on: bool)

const SIZE := Vector2(340, 388)
const BODY_Y := 32.0  # nad okładką wystaje tylko zakładka
const ART := Rect2(20, 50, 300, 170)  # = ART w gen_level_cases.py
const SIGN_PX := 132.0  # znak Kręgu na polu zdjęcia
const DOC := Rect2(165, 40, 160, 330)  # obok zakładki
const DOC_OUT := 34.0
const SHADOW_M := 32.0
const TITLE_Y := 246.0  # wersaliki na wysokości środka znaku (MARK)
const TITLE_PX := 34
const TITLE_MIN_PX := 24
const DESC_Y := 298.0
const DESC_PX := 18
const TEXT_W := 296.0
const MARK := Rect2(267, 232, 50, 50)  # znak Kręgu obok nazwy
const MARK_DEG := -8.0
const MARK_GAP := 10.0
const STAMP_DEG := -7.0
const STAMP_SHADE := 0.62  # pole pod pieczątką
const SEAL := 128.0  # grafika z marginesem, sama pieczęć ok. 92 px
const SEAL_C := Vector2(170, 200)  # węzeł (gen_level_cases.py: KNOT)
const SEAL_DIM := 0.6  # pieczęć przygasa słabiej niż teczka
const DIM: Array[float] = [0.56, 0.38]  # zamknięta: spoczynek, wskazana
const LIFT := 12.0
const MOVE_S := 0.2
const SHADOW_A := 0.75

var circle := 1
var open := false
var _body: Control
var _shadow: TextureRect
var _doc: Control
var _cover: Control
var _dark: Control  # to, co przyciemnia zamknięcie (bez pieczęci)
var _seal: TextureRect
var _tip: Control
var _pointed := false
var _tw: Tween


## `c` – {circle, name_key, desc_key?, unlocked, done, levels:[{level, state, unlock_why}]}.
func setup(c: Dictionary) -> void:
	circle = int(c.get("circle", 1))
	open = bool(c.get("unlocked", false))
	name = "Case_%d" % circle
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if open else Control.CURSOR_ARROW
	_shadow = LevelPaper.art(UiAssets.texture(&"level_case_shadow", Vector2i(404, 452)),
		Rect2(Vector2.ONE * -SHADOW_M, SIZE + Vector2.ONE * SHADOW_M * 2.0))
	_shadow.modulate.a = SHADOW_A
	add_child(_shadow)
	_body = _layer(self)
	if open:
		_build_open(c)
	else:
		_build_sealed(c)
	mouse_entered.connect(func() -> void: hovered.emit(circle, true))
	mouse_exited.connect(func() -> void: hovered.emit(circle, false))
	_apply(false)


# --- otwarta ---

func _build_open(c: Dictionary) -> void:
	_add_board(_body, "back")
	_doc = LevelPaper.backing(&"level_case_doc", DOC.size)
	_doc.name = "Doc"
	_doc.position += DOC.position
	_body.add_child(_doc)
	_cover = _layer(_body)
	_add_board(_cover, "cover")
	_cover.add_child(LevelPaper.rect(ART.grow(1), Pal.INK))
	_cover.add_child(LevelPaper.rect(ART, Pal.VOID_2))
	var sign_px := Vector2.ONE * SIGN_PX
	var big := LevelPaper.art(UiAssets.texture(StringName("level_case_mark_%d" % circle), Vector2i(100, 100)),
		Rect2((ART.get_center() - sign_px * 0.5).round(), sign_px))
	big.modulate = Pal.FLESH_DARK
	_cover.add_child(big)
	var x := (SIZE.x - TEXT_W) * 0.5
	var title := _type(LevelPaper.circle_name(str(c.get("name_key", ""))), TITLE_PX, true, Pal.INK,
		Rect2(x, TITLE_Y, MARK.position.x - MARK_GAP - x, 40))
	title.name = "Title"
	_cover.add_child(title)
	_add_mark()
	var desc := LevelPaper.body(tr(str(c.get("desc_key", "UI_CIRCLE_DESC_%d" % circle))), Pal.SCAB_DEEP,
		Rect2(x, DESC_Y, TEXT_W, 78))
	desc.name = "Desc"
	DocFont.apply(desc, DESC_PX)
	desc.add_theme_constant_override(&"line_spacing", 0)
	_cover.add_child(desc)
	if bool(c.get("done", false)):  # cała teczka zrobiona
		_cover.add_child(LevelPaper.rect(ART, Color(Pal.INK, STAMP_SHADE)))
		var stamp := LevelPaper.stamp(ART.grow_individual(-24, -10, -24, -10), STAMP_DEG)
		stamp.name = "Done"
		_cover.add_child(stamp)


## Znak Kręgu odbity bordowym tuszem.
func _add_mark() -> void:
	var m := LevelPaper.art(UiAssets.texture(StringName("level_case_mark_%d" % circle), Vector2i(100, 100)), MARK)
	m.name = "Mark"
	m.modulate = Pal.SCAB
	m.pivot_offset = MARK.size * 0.5
	m.rotation_degrees = MARK_DEG
	_cover.add_child(m)


# --- zamknięta ---

func _build_sealed(c: Dictionary) -> void:
	_dark = _layer(_body)
	_add_board(_dark, "sealed")
	_seal = LevelPaper.art(UiAssets.texture(StringName("level_case_seal_%d" % circle), Vector2i(128, 128)),
		Rect2(SEAL_C - Vector2.ONE * SEAL * 0.5, Vector2.ONE * SEAL))
	_seal.name = "Seal"
	_body.add_child(_seal)
	var levels: Array = c.get("levels", [])
	if not levels.is_empty():
		_tip = LevelPaper.tip(LevelPaper.why((levels[0] as Dictionary).get("unlock_why", {})), 300.0)
		_tip.position = Vector2(20, SEAL_C.y + SEAL * 0.5 + 4)
		_body.add_child(_tip)


# --- klocki ---

func _layer(parent: Node) -> Control:
	var c := Control.new()
	c.size = SIZE
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)
	return c


func _add_board(parent: Control, part: String) -> void:
	parent.add_child(LevelPaper.backing(StringName("level_case_" + part), SIZE))


## Jeden wiersz krojem dokumentów, zwężany do pola.
func _type(text: String, px: int, bold: bool, col: Color, r: Rect2) -> Label:
	var l := LevelPaper.ink(text, px, col, r)
	var f := DocFont.apply(l, px, bold)
	while px > TITLE_MIN_PX and f.get_string_size(text.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > r.size.x:
		px -= 2
		l.add_theme_font_size_override(&"font_size", px)
	return l


# --- stany ---

func point(on: bool) -> void:
	if on == _pointed:
		return
	_pointed = on
	if on:
		AudioHub.play("ui_hover")
	if _tip != null:
		_tip.visible = on
	_apply(true)


## „Ogranicz ruch”: bez unoszenia, dokument od razu w miejscu.
func _apply(animate: bool) -> void:
	var calm := Settings.reduce_motion
	var move := _pointed and not calm
	var goal := {}
	if open:
		goal = {
			"_body:position:y": -LIFT if move else 0.0,
			"_shadow:position": Vector2(5, 8) * (2.2 if move else 1.0) - Vector2.ONE * SHADOW_M,
			"_doc:position:y": DOC.position.y - LevelPaper.TEX_M - (DOC_OUT if _pointed else 0.0),
		}
	else:
		var dim := DIM[1 if _pointed else 0]
		goal = {
			"_shadow:position": Vector2(5, 8) - Vector2.ONE * SHADOW_M,
			"_dark:modulate": LevelPaper.shade(dim),
			"_seal:modulate": LevelPaper.shade(dim * SEAL_DIM),
		}
	if _tw != null:
		_tw.kill()
	var tween := animate and not calm and is_inside_tree()
	if tween:
		_tw = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	for key: String in goal:
		var node: Control = get(key.get_slice(":", 0))
		var prop := key.substr(key.find(":") + 1)
		if tween:
			_tw.tween_property(node, prop, goal[key], MOVE_S)
		else:
			node.set_indexed(prop, goal[key])


## Otwiera teczkę; zamknięta – odmowa.
func activate() -> void:
	if open:
		AudioHub.play("ui_click")
		picked.emit(circle)
	else:
		LevelPaper.jolt(_body)


func _gui_input(e: InputEvent) -> void:
	var mb := e as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		activate()
