# Wspolny szkielet okien hazardu M7 (Ruletka, Gra z Demonem, Ostatnia Szansa) – nakladka CanvasLayer nad Piwnica,
# uklad jak ekran 08 (plansza 08): scena 462 px (pigulka CZAS STOI, tytul, pikselowe kolo z postaciami, tabela szans
# po prawej) + kolumna 178 px (ZAKLAD: opcje, stawka, podsumowanie szansy i wyplaty, przycisk potwierdzenia).
# Pauze &"gamble" robia systemy (open_* / close*); okno tylko czyta stan i wola intencje (API.md, gamble.md).
# Zasada uczciwosci: szansa i wyplata widoczne PRZED przyciskiem potwierdzenia – zawsze z *_odds().
# Specyfikacja: docs/grafika/ekrany/gamble.md.
class_name GambleWindow
extends CanvasLayer

const STAGE_W := 462
const SIDE_X := 462
const SIDE_W := 178
const DISC_RADIUS := 84
const DISC_POS := Vector2(36, 40)
const TABLE_X := 230
const TABLE_W := 220
const TENSION := 0.5      # s napiecia przed wynikiem (jak Proba)
const SHAKE_STEP := 0.04

var root: Control
var stage: Panel
var side: Control
var pill: PanelContainer
var title: Label
var result_label: Label
var disc: PixelDisc
var figures: Control
var table_panel: Panel
var table_title: Label
var table_box: VBoxContainer
var info_box: VBoxContainer
var side_box: VBoxContainer
var stake: StakeStepper
var summary: VBoxContainer
var block_label: Label
var confirm: Button
var close_button: Button
var x_button: Button
var odds_note: Label
var particles: CPUParticles2D


func _ready() -> void:
	layer = 10
	visible = false
	_build_frame()
	Events.sand_changed.connect(func(_s: float) -> void: _on_sand_changed())
	Settings.changed.connect(_on_settings_changed)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"ui_cancel"):
		_on_close()
		get_viewport().set_input_as_handled()


# --- Szkielet ---

func _build_frame() -> void:
	root = Control.new()
	root.name = "Root"
	root.size = Vector2(640, 360)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)
	var backdrop := ColorRect.new()
	backdrop.name = "Backdrop"
	backdrop.color = Pal.VOID
	backdrop.size = Vector2(640, 360)
	root.add_child(backdrop)

	stage = Panel.new()
	stage.name = "Stage"
	stage.size = Vector2(STAGE_W, 360)
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_theme_stylebox_override(&"panel", UiUtil.box(Pal.VOID_2, Pal.VOID, 2))
	root.add_child(stage)

	disc = PixelDisc.new()
	disc.name = "Disc"
	disc.setup(Pal.ASH, DISC_RADIUS)
	disc.position = DISC_POS
	stage.add_child(disc)

	pill = GambleUi.time_pill()
	pill.position = Vector2(14, 14)
	stage.add_child(pill)

	title = UiUtil.caption("", Pal.SAND)
	title.name = "Title"
	title.position = Vector2(DISC_POS.x, DISC_POS.y + 14)
	title.size = Vector2(DISC_RADIUS * 2, 8)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stage.add_child(title)

	result_label = GambleUi.big("", Pal.BONE)
	result_label.name = "Result"
	result_label.position = Vector2(DISC_POS.x - 20, DISC_POS.y + 8)
	result_label.size = Vector2(DISC_RADIUS * 2 + 40, 16)
	result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_label.visible = false
	stage.add_child(result_label)

	figures = Control.new()
	figures.name = "Figures"
	figures.mouse_filter = Control.MOUSE_FILTER_IGNORE
	figures.position = Vector2(DISC_POS.x, DISC_POS.y)
	figures.size = Vector2(DISC_RADIUS * 2, DISC_RADIUS * 2)
	stage.add_child(figures)

	info_box = VBoxContainer.new()
	info_box.name = "Info"
	info_box.position = Vector2(14, DISC_POS.y + DISC_RADIUS * 2 + 6)
	info_box.size = Vector2(DISC_RADIUS * 2 + 44, 0)
	info_box.add_theme_constant_override(&"separation", 4)
	info_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(info_box)

	table_panel = Panel.new()
	table_panel.name = "Table"
	table_panel.position = Vector2(TABLE_X, 40)
	table_panel.size = Vector2(TABLE_W, 300)
	table_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	table_panel.add_theme_stylebox_override(&"panel", UiUtil.box(Pal.VOID, Pal.ASH, 1))
	stage.add_child(table_panel)
	table_title = UiUtil.caption("", Pal.FLESH_DARK)
	table_title.position = Vector2(6, 5)
	table_panel.add_child(table_title)
	table_box = VBoxContainer.new()
	table_box.name = "Rows"
	table_box.position = Vector2(6, 18)
	table_box.size = Vector2(TABLE_W - 12, 0)
	table_box.add_theme_constant_override(&"separation", 3)
	table_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	table_panel.add_child(table_box)

	x_button = Button.new()
	x_button.name = "Close"
	x_button.text = "X"
	x_button.flat = true
	x_button.focus_mode = Control.FOCUS_NONE
	x_button.position = Vector2(STAGE_W - 22, 6)
	x_button.size = Vector2(14, 14)
	x_button.add_theme_font_override(&"font", UiUtil.SILK)
	x_button.add_theme_font_size_override(&"font_size", 8)
	for st: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color"]:
		x_button.add_theme_color_override(st, Pal.ALARM)
	x_button.add_theme_color_override(&"font_disabled_color", Pal.ASH_LIGHT)
	x_button.pressed.connect(_on_close)
	stage.add_child(x_button)

	side = Control.new()
	side.name = "Side"
	side.position = Vector2(SIDE_X, 0)
	side.size = Vector2(SIDE_W, 360)
	side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(side)
	side_box = VBoxContainer.new()
	side_box.name = "Bet"
	side_box.position = Vector2(10, 14)
	side_box.size = Vector2(SIDE_W - 20, 0)
	side_box.add_theme_constant_override(&"separation", 5)
	side_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side.add_child(side_box)

	stake = StakeStepper.new()
	stake.name = "Stake"
	stake.changed.connect(func(_v: float) -> void: refresh())

	summary = VBoxContainer.new()
	summary.name = "Summary"
	summary.add_theme_constant_override(&"separation", 2)
	summary.mouse_filter = Control.MOUSE_FILTER_IGNORE

	block_label = UiUtil.caption("", Pal.BONE_SHADE)
	block_label.name = "Block"
	block_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	block_label.custom_minimum_size = Vector2(SIDE_W - 20, 0)

	odds_note = UiUtil.caption(tr("TRIAL_ODDS_NOTE"), Pal.FLESH_DARK)
	odds_note.position = Vector2(10, 296)
	odds_note.size = Vector2(SIDE_W - 20, 8)
	odds_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	side.add_child(odds_note)

	confirm = GambleUi.button("", &"DangerButton")
	confirm.name = "Confirm"
	confirm.position = Vector2(11, 321)
	confirm.size = Vector2(157, 29)
	confirm.pressed.connect(_on_confirm)
	side.add_child(confirm)

	close_button = GambleUi.button(tr("TRIAL_DONE"))
	close_button.name = "Done"
	close_button.position = Vector2(11, 321)
	close_button.size = Vector2(157, 29)
	close_button.visible = false
	close_button.pressed.connect(_on_close)
	side.add_child(close_button)

	particles = CPUParticles2D.new()
	particles.name = "BloodBurst"
	particles.emitting = false
	particles.one_shot = true
	particles.amount = 28
	particles.lifetime = 0.6
	particles.explosiveness = 1.0
	particles.direction = Vector2(0, -1)
	particles.spread = 80.0
	particles.initial_velocity_min = 40.0
	particles.initial_velocity_max = 90.0
	particles.gravity = Vector2(0, 200)
	particles.scale_amount_min = 3.0
	particles.scale_amount_max = 3.0
	particles.color = Pal.BLOOD
	figures.add_child(particles)


# --- Do nadpisania ---

## Odswiezenie opcji, stawki, podsumowania i przyciskow (po zmianie stawki, opcji, piasku).
func refresh() -> void:
	pass


func _on_confirm() -> void:
	pass


func _on_close() -> void:
	pass


func _on_settings_changed() -> void:
	pass


func _on_sand_changed() -> void:
	if visible:
		GambleUi.pill_text(pill)
		stake.refresh(stake.visible)
		refresh()


# --- Wspolne kawalki UI ---

## Wiersz tabeli szans: probka koloru 6×6, etykieta, szansa, kurs/kwota. Kolumny: x 0 / 10 / w-88 / w-44.
func table_row(swatch: Color, label: String, chance: String, payout: String, payout_color: Color = Pal.BONE,
		label_color: Color = Pal.BONE_SHADE, prefix: String = "", mult: String = "-", head: bool = false) -> Control:
	# Kolumny (od prawej, bez zawijania, 2 px odstepu): piasek 44 px | kurs 34 px | szansa 32 px | nazwa (reszta,
	# lamana po slowach). Liczby za szerokie na kolumne -> Silkscreen tight.
	var w := TABLE_W - 12
	var r := Control.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var x := 0
	if not prefix.is_empty():
		var pre := UiUtil.caption(prefix, Pal.FLESH_DARK if head else Pal.SAND)
		pre.position = Vector2(0, 0)
		r.add_child(pre)
		x = 18
	var sw := ColorRect.new()
	sw.color = swatch
	sw.position = Vector2(x, 1)
	sw.size = Vector2(6, 6)
	sw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_child(sw)
	var lw := w - 120 - (x + 9)
	# Za dluga nazwa: Silkscreen tight (bez odstepu 1 px), a gdy nadal za dluga – lamanie po slowach (cale linie).
	var font: Font = UiUtil.SILK
	if _text_w(label, font) > lw:
		font = GambleUi.SILK_TIGHT
	var text := _wrap(label, font, lw)
	var l := UiUtil.caption(text, label_color)
	l.position = Vector2(x + 9, 0)
	l.add_theme_constant_override(&"line_spacing", 1)
	if font != UiUtil.SILK:
		l.add_theme_font_override(&"font", font)
	r.add_child(l)
	var cols := [[chance, Pal.FLESH_DARK if head else Pal.BONE, w - 118, 32], [mult, Pal.FLESH_DARK if head else Pal.SAND, w - 82, 34],
		[payout, payout_color, w - 44, 44]]
	for col: Array in cols:
		var c := UiUtil.caption(String(col[0]), col[1])
		c.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		if head or _text_w(String(col[0]), UiUtil.SILK) > int(col[3]):
			c.add_theme_font_override(&"font", GambleUi.SILK_TIGHT)
		c.position = Vector2(int(col[2]), 0)
		c.size = Vector2(int(col[3]), 8)
		r.add_child(c)
	var lines := text.count("\n") + 1
	r.custom_minimum_size = Vector2(w, 9 + (lines - 1) * 11)
	return r


static func _text_w(text: String, font: Font) -> int:
	return int(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x)


## Lamanie po spacjach do szerokosci max_w (w px danego fontu).
static func _wrap(text: String, font: Font, max_w: int) -> String:
	if _text_w(text, font) <= max_w:
		return text
	var out: PackedStringArray = []
	var line := ""
	for word in text.split(" ", false):
		var cand := word if line.is_empty() else line + " " + word
		if _text_w(cand, font) > max_w and not line.is_empty():
			out.append(line)
			line = word
		else:
			line = cand
	if not line.is_empty():
		out.append(line)
	return "\n".join(out)


## Naglowek kolumn tabeli: „WYNIK · SZANSA · WYPLATA”.
func table_header(prefix: String = "", payout_head: String = "") -> Control:
	return table_row(Color(0, 0, 0, 0), tr("GAMBLE_COL_OUTCOME"), tr("GAMBLE_COL_CHANCE"),
		payout_head if not payout_head.is_empty() else tr("GAMBLE_COL_PAYOUT"), Pal.FLESH_DARK, Pal.FLESH_DARK, prefix,
		tr("GAMBLE_COL_MULT"), true)


## Panel tabeli dopasowany do wierszy (po zmianie tresci, w nastepnej klatce – minimum VBox jest juz policzone).
func fit_table() -> void:
	_fit_table.call_deferred()


func _fit_table() -> void:
	if table_panel != null:
		table_panel.size.y = minf(table_box.get_combined_minimum_size().y + 24.0, 300.0)


func clear_box(box: Node) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()


## Wiersz podsumowania w kolumnie ZAKLAD: etykieta po lewej, wartosc po prawej.
func summary_row(label: String, value: String, value_color: Color = Pal.BONE) -> Control:
	var r := Control.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.custom_minimum_size = Vector2(SIDE_W - 20, 9)
	var l := UiUtil.caption(label, Pal.SAND)
	r.add_child(l)
	var v := UiUtil.caption(value, value_color)
	v.position = Vector2(0, 0)
	v.size = Vector2(SIDE_W - 20, 8)
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	r.add_child(v)
	return r


## Kolor probki pola: KILL SCAB (D-069), BACKFIRE ALARM (D-070), CURSE SCAB, ENVELOPE BLOOD, PAY wg mnoznika.
static func outcome_color(kind: int, mult: float) -> Color:
	match kind:
		GambleOutcome.Kind.KILL:
			return Pal.SCAB
		GambleOutcome.Kind.BACKFIRE:
			return Pal.ALARM
		GambleOutcome.Kind.CURSE:
			return Pal.SCAB
		GambleOutcome.Kind.ENVELOPE:
			return Pal.BLOOD
	if mult >= 3.0:
		return Pal.BONE
	if mult >= 1.5:
		return Pal.SAND
	return Pal.ASH_LIGHT


## Pokazuje wynik w miejscu tytulu (napiecie 0,5 s robi wywolujacy).
func show_result(text: String, color: Color) -> void:
	title.visible = false
	result_label.text = text
	# Silkscreen 16 = 2× szerokosc 8; za dlugi wynik -> Silkscreen 8 (bez skalowania ulamkowego).
	result_label.theme_type_variation = &"Heading" if UiUtil.caption_width(text) * 2 <= result_label.size.x else &"Caption"
	result_label.add_theme_color_override(&"font_color", color)
	result_label.visible = true


func reset_result() -> void:
	title.visible = true
	result_label.visible = false
	confirm.visible = true
	close_button.visible = false
	x_button.disabled = false


## Wstrzas o cale piksele (bez przy reduce_motion). Odbicie: 3 px, smierc: 2 px.
func shake(node: Control, px: int) -> void:
	if Settings.reduce_motion or node == null:
		return
	var base := node.position
	var tw := create_tween()
	for offset: Vector2 in [Vector2(px, 0), Vector2(-px, 0), Vector2(px - 1, 1), Vector2(-1, 0), Vector2.ZERO]:
		tw.tween_callback(node.set_position.bind(base + offset))
		tw.tween_interval(SHAKE_STEP)


## Smierc ofiary: krew pelna – rozbryzg BLOOD, postac znika; ograniczona – sylwetka VOID (wyciemnienie).
func play_death(victim: TextureRect, overlay: TextureRect) -> void:
	if Settings.blood_full:
		particles.position = Rect2(victim.position, victim.size).get_center()
		particles.restart()
		victim.visible = false
		overlay.visible = false
	else:
		overlay.texture = UiUtil.silhouette(victim.texture, Pal.VOID, Pal.VOID)
		overlay.size = victim.size
		overlay.position = victim.position
		overlay.visible = true
	shake(figures, 2)


## Ofiara odchodzi wolna: dwa rozblyski BONE, potem znika (krok 0,1 s; reduce_motion – od razu).
func play_release(victim: TextureRect, overlay: TextureRect) -> void:
	overlay.texture = UiUtil.silhouette(victim.texture, Pal.BONE, Pal.BONE)
	overlay.size = victim.size
	overlay.position = victim.position
	if Settings.reduce_motion:
		victim.visible = false
		overlay.visible = false
		return
	var tw := create_tween()
	for on: bool in [true, false, true, false]:
		tw.tween_callback(overlay.set_visible.bind(on))
		tw.tween_interval(0.1)
	tw.tween_callback(victim.set_visible.bind(false))
