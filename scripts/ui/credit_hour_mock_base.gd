# CreditHourMockBase – wspólna część 3 makiet malowanego ekranu „Godzina na kredyt” (21.12.2026, DO DECYZJI AUTORA,
# niepodpięte do gry). Ilustracja na cały ekran malowana jak wszędzie (CharPaintStage.paint_art), po niej wchodzi UI:
# sztandar, licznik piasku i pozostałych pożyczek, oferty, BACK. Klik w ofertę = tylko podgląd efektu (bez GameAPI –
# zakup jest dziś zablokowany: why not_yet). Liczby: CreditHourMockTerms.
class_name CreditHourMockBase
extends Control

signal back_pressed

const MARGIN := 32
const UI_FADE_S := 0.25
const HOVER_S := 0.12
const SLAM_S := 0.14
const SHAKE_PX := 6.0
const HALO_PAD := 40.0  # px grafiki poświaty wokół sylwetki (gen_credit_hour_mock.py)
const HALO_A := 0.75

var hover := -1
var taken: Dictionary = {}  # indeks oferty → true
var stage: Control
var ui: Control
var _art: CharPaintStage
var _left: Label
var _offers: Array[Control] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var under := ColorRect.new()
	under.color = Pal.VOID_DEEP
	under.size = Vector2(1920, 1080)
	under.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(under)
	stage = _layer("Stage", self)
	_art = CharPaintStage.new()
	_art.size = Vector2(1920, 1080)
	stage.add_child(_art)
	ui = _layer("Ui", stage)
	ui.modulate.a = 0.0
	build()
	_build_hud()
	sync()
	_art.ui_cue.connect(func() -> void: create_tween().tween_property(ui, "modulate:a", 1.0, UI_FADE_S))
	_art.paint_art(art_id(), Vector2i(1920, 1080))
	ScreenFit.attach(self)


func _layer(n: String, parent: Node) -> Control:
	var c := Control.new()
	c.name = n
	c.size = Vector2(1920, 1080)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)
	return c


## Sonda: bez malowania, ekran od razu gotowy.
func skip() -> void:
	_art.skip()


# --- do nadpisania ---

func art_id() -> StringName:
	return &""


func title_key() -> String:
	return "UI_CREDITMOCK_TITLE"


func build() -> void:
	pass


## Odświeża wygląd ofert po najechaniu / wzięciu.
func sync() -> void:
	pass


## Podgląd efektu wzięcia oferty `i`.
func on_taken(_i: int) -> void:
	pass


# --- oferty ---

## Pole najechania i kliknięcia oferty (kolejne wywołania = kolejne indeksy).
func hot(rect: Rect2) -> Control:
	var i := _offers.size()
	var h := Control.new()
	h.name = "Offer%d" % i
	h.position = rect.position
	h.size = rect.size
	h.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	h.mouse_entered.connect(set_hover.bind(i))
	h.mouse_exited.connect(func() -> void:
		if hover == i:
			set_hover(-1))
	h.gui_input.connect(func(e: InputEvent) -> void:
		var mb := e as InputEventMouseButton
		if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			pick(i))
	_offers.append(h)
	ui.add_child(h)
	return h


func set_hover(i: int) -> void:
	if hover != i:
		hover = i
		sync()


func pick(i: int) -> void:
	take(i)


func cost_of(_i: int) -> int:
	return 1


func left() -> int:
	var n := CreditHourMockTerms.limit()
	for i: int in taken:
		n -= cost_of(i)
	return n


func take(i: int) -> void:
	if taken.has(i) or cost_of(i) > left():
		return
	taken[i] = true
	_left.text = _left_text()
	sync()
	on_taken(i)


## Środek oferty (sonda: kursor).
func spot(i: int) -> Vector2:
	return _offers[i].get_global_rect().get_center()


# --- wspólny HUD ---

func _left_text() -> String:
	return tr("UI_CREDITMOCK_LEFT_FMT").format({"n": left(), "max": CreditHourMockTerms.limit()})


func _build_hud() -> void:
	ScreenBanner.attach(ui, title_key())
	var box := CharBits.box(Color(Pal.VOID, 0.86), Pal.INK, 3, 12)
	var row := UiBits.hbox(14)
	row.add_child(UiAssets.boxed(&"ui_hourglass_small", Vector2(32, 36)))
	row.add_child(silk(Hourglass.format_mmss(Run.sand_ticks), 32, Pal.BONE))
	_left = silk(_left_text(), 16, Pal.FLESH)
	row.add_child(_left)
	box.add_child(row)
	ui.add_child(box)
	box.size = box.get_combined_minimum_size()
	box.position = Vector2(1920 - MARGIN - box.size.x, 28)
	ScreenFit.mark(box, &"end", &"start")
	var back := plaque(tr("UI_BACK"), Vector2(240, 75), Vector2(MARGIN, 1080 - MARGIN - 81))
	back.pressed.connect(func() -> void: back_pressed.emit())
	ScreenFit.mark(back, &"start", &"end")
	var foot := put(silk(tr("UI_CREDITMOCK_FOOT"), 16, Pal.FLESH, true), Rect2(MARGIN, 120, 700, 26), ui)
	ScreenFit.mark(foot, &"start", &"start")


# --- klocki ---

func plaque(text: String, box: Vector2, at: Vector2, primary := false) -> PlaqueButton:
	var b := PlaqueButton.make(text, box, primary)
	b.seal = primary
	b.focus_mode = Control.FOCUS_NONE
	ui.add_child(b)
	b.size = b.get_combined_minimum_size().max(box)
	b.position = at
	return b


static func art(id: StringName, box: Vector2, at: Vector2, parent: Node) -> TextureRect:
	var r := TextureRect.new()
	r.texture = UiAssets.texture(id)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiAssets.apply_filter(r, id)
	parent.add_child(r)
	r.size = box
	r.position = at
	return r


## Grafika `id` z poświatą najechania pod spodem (zgaszoną): zwraca poświatę.
static func halo(id: StringName, box: Vector2, parent: Node) -> TextureRect:
	var native := Vector2(UiAssets.frame_size(id))
	var pad := HALO_PAD * box / native
	var h := art(StringName(String(id) + "_halo"), box + pad * 2.0, -pad, parent)
	h.modulate.a = 0.0
	return h


static func silk(text: String, px: int, col: Color, shadow := false) -> Label:
	var l := UiBits.label(text, &"LabelPlaque", col)
	l.add_theme_font_size_override(&"font_size", px)
	l.uppercase = true
	if shadow:
		CharBits.text_shadow(l, Pal.INK, 3 if px >= 24 else 2)
	return l


static func body(text: String, col: Color, w: float) -> Label:
	var l := UiBits.label(text, &"LabelBody", col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	l.custom_minimum_size = Vector2(w, 0)
	return l


## Etykieta w prostokącie (położenie bezwzględne w rodzicu).
static func put(l: Label, r: Rect2, parent: Node, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	parent.add_child(l)
	l.position = r.position
	l.size = r.size
	return l


static func rule(at: Vector2, w: float, col: Color, parent: Node, h := 2.0) -> ColorRect:
	var r := ColorRect.new()
	r.color = col
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.position = at
	r.size = Vector2(w, h)
	parent.add_child(r)
	return r


func glow(h: CanvasItem, on: bool) -> void:
	var a := HALO_A if on else 0.0
	if Settings.reduce_motion or not is_inside_tree():
		h.modulate.a = a
	else:
		h.create_tween().tween_property(h, "modulate:a", a, HOVER_S)


## Uderzenie pieczątki: spada z powiększenia, ekran drgnie.
func slam(r: Control) -> void:
	r.show()
	r.pivot_offset = r.size * 0.5
	if Settings.reduce_motion:
		return
	r.scale = Vector2.ONE * 2.6
	r.modulate.a = 0.0
	var tw := r.create_tween().set_parallel()
	tw.tween_property(r, "scale", Vector2.ONE, SLAM_S).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(r, "modulate:a", 1.0, SLAM_S * 0.6)
	tw.chain().tween_callback(shake)


func shake() -> void:
	if Settings.reduce_motion:
		return
	var tw := stage.create_tween()
	for v: Vector2 in [Vector2(0, 1), Vector2(-0.6, -0.5), Vector2(0.3, 0.2), Vector2.ZERO]:
		tw.tween_property(stage, "position", v * SHAKE_PX, 0.035)
