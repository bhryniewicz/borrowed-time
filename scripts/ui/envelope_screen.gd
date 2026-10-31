# Ekran otwierania Koperty (M4, STYL §7/§9, plansza 05) – nakladka CanvasLayer nad Piwnica.
# Pauze &"envelope" robi EnvelopeSystem (buy/open -> push_pause, close -> pop_pause); ekran tylko
# reaguje na Events.envelope_opened/closed/card_drawn/card_lost i wola intencje reveal_next()/close().
# Zapowiedz rzadkiej PRZED odkryciem: is_next_rare()/next_rarity() -> blysk ramki rewersu + drganie Koperty.
# M7 Koperta-hazard (Czarna, EnvelopeDef.gamble): panel HAZARD – DOBRA/ZLA (outcome_chances), sredni piasek
# (expected_sand), po odkryciu PRZYJMIJ / PRZELOSUJ (envelope_card_pending, accept_card, redraw_card, redraws_left).
# Specyfikacja: docs/grafika/ekrany/envelope_screen.md.
extends CanvasLayer

const CARD_GAP := 16
const FLIP_HALF := 0.08     # s: polowa obrotu karty (scale.x 1 -> 0 -> 1), STYL §9
const REVEAL_STEP := 0.25   # s miedzy kartami przy ODKRYJ WSZYSTKIE
const SHAKE_STEP := 0.12    # s: drganie Koperty o 1 px przy zapowiedzi rzadkiej
const ENVELOPE_SCALE := 3

var envelope_id: StringName = &""
var _views: Array[FateCardView] = []
var _results: Array[Label] = []
var _reveal_all: bool = false
var _reveal_timer: Timer
var _shake_timer: Timer
var _shake_on: bool = false
var _tweens: Array[Tween] = []
## M7: panel hazardu Czarnej Koperty (tworzony w kodzie, obok RECE).
var _gamble: Panel
var _good: Label
var _bad: Label
var _ev: Label
var _ev_redraw: Label
var _accept: Button
var _redraw: Button
var _gamble_note: Label
var _pending_card: StringName = &""

@onready var _header: Panel = $Root/Header
@onready var _envelope: TextureRect = %Envelope
@onready var _title: Label = %Title
@onready var _progress: Label = %Progress
@onready var _hint: Label = %Hint
@onready var _time_pill: PanelContainer = %TimePill
@onready var _time: Label = %Time
@onready var _cards: Control = %Cards
@onready var _detail: Panel = %Detail
@onready var _detail_title: Label = %DetailTitle
@onready var _detail_text: Label = %DetailText
@onready var _odds: RarityOdds = %Odds
@onready var _odds_note: Label = %OddsNote
@onready var _hand_title: Label = %HandTitle
@onready var _hand: HandView = %Hand
@onready var _lost: Label = %Lost
@onready var _reveal_btn: Button = %RevealAll
@onready var _close_btn: Button = %Close


func _ready() -> void:
	visible = false
	_header.add_theme_stylebox_override(&"panel", UiUtil.box(Pal.VOID_2, Pal.VOID, 2))
	_time_pill.add_theme_stylebox_override(&"panel", UiUtil.box(Pal.SAND, Pal.VOID, 1, 2))
	_time.add_theme_color_override(&"font_color", Pal.VOID)
	_progress.add_theme_color_override(&"font_color", Pal.SAND)
	_detail_text.add_theme_color_override(&"font_color", Pal.SAND)
	UiUtil.use_native_body(_detail_text)
	_detail_text.max_lines_visible = 2
	_detail_text.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_odds_note.add_theme_color_override(&"font_color", Pal.FLESH_DARK)
	UiUtil.use_native_body(_odds_note)
	_odds_note.max_lines_visible = 2
	# Pixelify 11 (P-031): 2 wiersze w panelu – dluzszy opis Koperty konczy sie „…” (pelny w zakladce KOPERTY).
	_odds_note.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_lost.add_theme_color_override(&"font_color", Pal.BONE_SHADE)
	_lost.add_theme_constant_override(&"line_spacing", -1)
	# ODKRYJ WSZYSTKIE: przycisk bez kosztu (ASH, tekst BONE) – jak HELP na planszy 08.
	_reveal_btn.add_theme_stylebox_override(&"normal", UiUtil.box(Pal.ASH, Pal.VOID, 2, 2))
	_reveal_btn.add_theme_stylebox_override(&"hover", UiUtil.box(Pal.ASH_LIGHT, Pal.VOID, 2, 2))
	_reveal_btn.add_theme_stylebox_override(&"pressed", UiUtil.box(Pal.ASH, Pal.BONE, 2, 2))
	_reveal_btn.add_theme_stylebox_override(&"disabled", UiUtil.box(Pal.VOID, Pal.VOID_2, 2, 2))
	for st: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color"]:
		_reveal_btn.add_theme_color_override(st, Pal.BONE)
	_reveal_btn.add_theme_color_override(&"font_disabled_color", Pal.ASH_LIGHT)
	_reveal_btn.pressed.connect(_on_reveal_all)
	_close_btn.pressed.connect(func() -> void: EnvelopeSystem.close())

	_reveal_timer = Timer.new()
	_reveal_timer.wait_time = REVEAL_STEP
	_reveal_timer.timeout.connect(_on_reveal_tick)
	add_child(_reveal_timer)
	_shake_timer = Timer.new()
	_shake_timer.wait_time = SHAKE_STEP
	_shake_timer.timeout.connect(_on_shake)
	add_child(_shake_timer)

	_setup_gamble()
	Events.envelope_card_pending.connect(_on_card_pending)
	Events.black_redraw_used.connect(_on_redraw_used)
	Events.envelope_opened.connect(_on_opened)
	Events.envelope_closed.connect(_on_closed)
	Events.card_drawn.connect(_on_drawn)
	Events.card_lost.connect(_on_lost)
	Events.hand_changed.connect(_refresh_hand_title)
	Events.sand_changed.connect(func(_s: float) -> void: _refresh_time())
	if EnvelopeSystem.is_open():
		_on_opened(EnvelopeSystem.current_envelope, EnvelopeSystem.pending_count())


func _on_opened(id: StringName, card_count: int) -> void:
	envelope_id = id
	_reveal_all = false
	_clear_cards()
	var env := EnvelopeSystem.envelope_def(id)
	_title.text = tr(env.name_key) if env != null else String(id)
	_envelope.texture = env.sprite if env != null else null
	if env != null and env.sprite != null:
		_envelope.size = env.sprite.get_size() * ENVELOPE_SCALE
	_odds.set_chances(EnvelopeSystem.rarity_chances(id))
	_odds_note.text = tr(env.desc_key) if env != null else ""
	_lost.text = ""
	_detail_title.text = ""
	_detail_text.text = ""
	var already := EnvelopeSystem.revealed.size()
	var total := already + card_count
	var width := total * int(FateCardView.SIZE.x) + maxi(total - 1, 0) * CARD_GAP
	var x0 := floori((_cards.size.x - width) / 2.0)
	for i in total:
		var v := FateCardView.new()
		v.name = "Card%d" % i
		v.position = Vector2(x0 + i * (FateCardView.SIZE.x + CARD_GAP), 4)
		v.pressed.connect(_on_card_pressed.bind(i))
		_cards.add_child(v)
		if i < already:
			v.show_card(EnvelopeSystem.card_def(EnvelopeSystem.revealed[i]))
		else:
			v.show_back()
		_views.append(v)
		var res := UiUtil.caption("", Pal.SAND)
		res.position = Vector2(v.position.x - 8, 106)
		res.size = Vector2(FateCardView.SIZE.x + 16, 8)
		res.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_cards.add_child(res)
		_results.append(res)
	_refresh_hand_title()
	_refresh_time()
	_refresh_gamble()
	_update_state()
	visible = true


func _on_closed(_id: StringName) -> void:
	visible = false
	envelope_id = &""
	_reveal_all = false
	_reveal_timer.stop()
	_shake_timer.stop()
	_hand.close_popup()
	_clear_cards()


func _on_card_pressed(index: int) -> void:
	# Klik w dowolna zakryta karte odkrywa nastepna z kolei (kolejnosc ustala EnvelopeSystem).
	if index >= EnvelopeSystem.revealed.size() and EnvelopeSystem.pending_count() > 0:
		EnvelopeSystem.reveal_next()


func _on_drawn(card_id: StringName, index: int) -> void:
	if not visible or index < 0 or index >= _views.size():
		return
	var def := EnvelopeSystem.card_def(card_id)
	_flip(_views[index], def)
	var res := _results[index]
	if def != null:
		var key := "FATE_RESULT_" + String(FateCardDef.Timing.keys()[def.timing])
		res.text = tr(key)
		res.add_theme_color_override(&"font_color", Pal.BONE_SHADE if def.timing != FateCardDef.Timing.INSTANT else Pal.SAND)
		_detail_title.text = "%s  ·  %s" % [tr(def.name_key), FateCardView.type_label(def)]
		_detail_title.add_theme_color_override(&"font_color", FateCardView.title_color(def))
		_detail_text.text = tr(def.desc_key)
	_update_state()


func _on_lost(card_id: StringName) -> void:
	var def := EnvelopeSystem.card_def(card_id)
	var index := EnvelopeSystem.revealed.rfind(card_id)
	if index >= 0 and index < _results.size():
		_results[index].text = tr("FATE_RESULT_LOST")
		_results[index].add_theme_color_override(&"font_color", Pal.FLESH_DARK)
	_lost.text = tr("FATE_LOST_MSG") % (tr(def.name_key) if def != null else String(card_id))


## Obrot w osi X (scale.x 1 -> 0, podmiana na awers, 0 -> 1); reduce_motion = od razu.
func _flip(view: FateCardView, def: FateCardDef) -> void:
	if Settings.reduce_motion or not is_inside_tree():
		view.show_card(def)
		return
	var tw := create_tween()
	_tweens.append(tw)
	tw.tween_property(view, "scale:x", 0.0, FLIP_HALF)
	tw.tween_callback(view.show_card.bind(def))
	tw.tween_property(view, "scale:x", 1.0, FLIP_HALF)


## Zapowiedz rzadkiej na nastepnej zakrytej karcie, napisy, przyciski.
func _update_state() -> void:
	var done := EnvelopeSystem.revealed.size()
	var pending := EnvelopeSystem.pending_count()
	_progress.text = tr("ENVELOPE_PROGRESS") % [done, done + pending]
	for i in _views.size():
		if i >= done and not _views[i].face_up:
			_views[i].set_rare_hint(0)
			_views[i].mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		else:
			_views[i].mouse_default_cursor_shape = Control.CURSOR_ARROW
	var rare := pending > 0 and EnvelopeSystem.is_next_rare()
	if pending > 0 and done < _views.size():
		_views[done].set_rare_hint(EnvelopeSystem.next_rarity() if rare else 0)
		if rare:
			_results[done].text = tr("FATE_RARE_HINT")
			_results[done].add_theme_color_override(&"font_color", FateCardView.frame_color(EnvelopeSystem.next_rarity()))
	_hint.text = tr("ENVELOPE_CLICK_HINT") if pending > 0 else ""
	if EnvelopeSystem.awaiting_card != &"":
		_hint.text = tr("ENVELOPE_GAMBLE_HINT")
	_hint.add_theme_color_override(&"font_color", Pal.BONE)
	_reveal_btn.disabled = pending == 0 or _reveal_all
	# Drganie Koperty przy zapowiedzi rzadkiej (cale piksele; reduce_motion – bez ruchu).
	if rare and not Settings.reduce_motion:
		if _shake_timer.is_stopped():
			_shake_timer.start()
	else:
		_shake_timer.stop()
		_shake_on = false
		_envelope.position.x = 8


func _on_shake() -> void:
	_shake_on = not _shake_on
	_envelope.position.x = 9 if _shake_on else 8


func _on_reveal_all() -> void:
	if EnvelopeSystem.pending_count() <= 0:
		return
	if Settings.reduce_motion:
		while EnvelopeSystem.is_open() and EnvelopeSystem.pending_count() > 0:
			EnvelopeSystem.reveal_next()
		return
	_reveal_all = true
	EnvelopeSystem.reveal_next()
	if EnvelopeSystem.pending_count() > 0:
		_reveal_timer.start()
	else:
		_reveal_all = false
	_update_state()


func _on_reveal_tick() -> void:
	if not EnvelopeSystem.is_open() or EnvelopeSystem.pending_count() <= 0:
		_reveal_timer.stop()
		_reveal_all = false
		_update_state()
		return
	EnvelopeSystem.reveal_next()
	if EnvelopeSystem.pending_count() <= 0:
		_reveal_timer.stop()
		_reveal_all = false
		_update_state()


func _refresh_hand_title() -> void:
	_hand_title.text = tr("HAND") % [Run.hand.size(), EnvelopeSystem.hand_capacity()]


func _refresh_time() -> void:
	if visible or envelope_id != &"":
		_time.text = tr("BUILD_TIME_PAUSED") % UiUtil.format_time(Hourglass.sand)


func _clear_cards() -> void:
	for tw in _tweens:
		if tw != null and tw.is_valid():
			tw.kill()
	_tweens.clear()
	for c in _cards.get_children():
		_cards.remove_child(c)
		c.queue_free()
	_views.clear()
	_results.clear()


# --- M7: Koperta-hazard (Czarna) – szanse DOBRA/ZLA, sredni piasek, PRZYJMIJ / PRZELOSUJ ---

func _setup_gamble() -> void:
	_gamble = Panel.new()
	_gamble.name = "GamblePanel"
	_gamble.position = Vector2(348, 270)
	_gamble.size = Vector2(124, 82)
	_gamble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gamble.add_theme_stylebox_override(&"panel", UiUtil.box(Pal.VOID_2, Pal.BLOOD, 1))
	_gamble.visible = false
	$Root.add_child(_gamble)
	var cap := UiUtil.caption(tr("ENVELOPE_GAMBLE_TITLE"), Pal.FLESH_DARK)
	cap.position = Vector2(6, 5)
	cap.add_theme_font_override(&"font", GambleUi.SILK_TIGHT)
	_gamble.add_child(cap)
	_good = _gamble_row(16)
	_good.add_theme_font_override(&"font", GambleUi.SILK_TIGHT)
	_bad = _gamble_row(16)
	_bad.add_theme_font_override(&"font", GambleUi.SILK_TIGHT)
	_bad.position.x = 66
	_ev = _gamble_row(26)
	_ev_redraw = _gamble_row(36)
	_accept = Button.new()
	_accept.name = "Accept"
	_accept.focus_mode = Control.FOCUS_NONE
	_accept.text = tr("ENVELOPE_ACCEPT")
	_accept.position = Vector2(4, 47)
	_accept.size = Vector2(116, 15)
	GambleUi.style_plain(_accept, 1)
	_accept.add_theme_font_override(&"font", GambleUi.SILK_TIGHT)
	_accept.pressed.connect(_on_accept)
	_gamble.add_child(_accept)
	# PRZELOSUJ (pozostale) · koszt redraw_cost(); wylaczony – powod z redraw_block_reason() na przycisku.
	_redraw = GambleUi.button("")
	_redraw.add_theme_font_override(&"font", GambleUi.SILK_TIGHT)
	_redraw.name = "Redraw"
	_redraw.tooltip_text = tr("ENVELOPE_REDRAW_SAME_ODDS")
	_redraw.position = Vector2(4, 64)
	_redraw.size = Vector2(116, 15)
	_redraw.pressed.connect(_on_redraw)
	_gamble.add_child(_redraw)
	_gamble_note = UiUtil.caption("", Pal.FLESH_DARK)
	_gamble_note.position = Vector2(6, 50)
	_gamble_note.size = Vector2(114, 8)
	_gamble.add_child(_gamble_note)


func _gamble_row(y: int) -> Label:
	var l := UiUtil.caption("", Pal.BONE)
	l.position = Vector2(6, y)
	l.size = Vector2(112, 8)
	_gamble.add_child(l)
	return l


## Szanse jednego losowania z EnvelopeSystem (te same liczby co losowanie) + przyciski decyzji.
func _refresh_gamble() -> void:
	var env := EnvelopeSystem.envelope_def(envelope_id)
	_gamble.visible = env != null and env.gamble
	if not _gamble.visible:
		return
	var oc := EnvelopeSystem.outcome_chances(envelope_id)
	_good.text = tr("ENVELOPE_GOOD") % GambleUi.pct(float(oc.get("good", 0.0)))
	_bad.text = tr("ENVELOPE_BAD") % GambleUi.pct(float(oc.get("bad", 0.0)))
	_bad.add_theme_color_override(&"font_color", Pal.ALARM)
	_ev.text = tr("ENVELOPE_EV_SAND") % GambleUi.sand(EnvelopeSystem.expected_sand(envelope_id))
	_ev.add_theme_color_override(&"font_color", Pal.SAND)
	var waiting := EnvelopeSystem.awaiting_card != &""
	var left := EnvelopeSystem.redraws_left()
	# Uczciwa wartosc opcji PRZELOSUJ (optymalna strategia, koszty wliczone) – tylko gdy jest przelosowanie.
	_ev_redraw.visible = left > 0
	_ev_redraw.text = tr("ENVELOPE_EV_REDRAW") % GambleUi.sand(EnvelopeSystem.expected_sand_with_redraw(envelope_id))
	_ev_redraw.add_theme_color_override(&"font_color", Pal.FLESH_DARK)
	_accept.visible = waiting
	_redraw.visible = waiting
	_accept.disabled = not waiting
	var reason := EnvelopeSystem.redraw_block_reason()
	_redraw.disabled = reason != &""
	if reason == &"":
		_redraw.text = tr("ENVELOPE_REDRAW_COST") % [left, UiUtil.format_time(EnvelopeSystem.redraw_cost())]
	else:
		_redraw.text = tr("ENVELOPE_BLOCK_" + String(reason).to_upper())
	_gamble_note.visible = not waiting
	_gamble_note.text = tr("ENVELOPE_REDRAWS_LEFT") % left
	_close_btn.disabled = false


func _on_card_pending(card_id: StringName, _left: int) -> void:
	_pending_card = card_id
	var index := EnvelopeSystem.revealed.size() - 1
	if index >= 0 and index < _results.size():
		_results[index].text = tr("FATE_RESULT_PENDING")
		_results[index].add_theme_color_override(&"font_color", Pal.BONE)
	_refresh_gamble()
	_update_state()


func _on_accept() -> void:
	var index := EnvelopeSystem.revealed.size() - 1
	if not EnvelopeSystem.accept_card():
		return
	var def := EnvelopeSystem.card_def(_pending_card)
	if def != null and index >= 0 and index < _results.size() and _results[index].text == tr("FATE_RESULT_PENDING"):
		_results[index].text = tr("FATE_RESULT_" + String(FateCardDef.Timing.keys()[def.timing]))
		_results[index].add_theme_color_override(&"font_color", Pal.SAND)
	_pending_card = &""
	_refresh_gamble()
	_update_state()


func _on_redraw() -> void:
	var old := _pending_card
	if not EnvelopeSystem.redraw_card():
		return
	var def := EnvelopeSystem.card_def(old)
	_lost.text = tr("ENVELOPE_REDRAWN_MSG") % (tr(def.name_key) if def != null else String(old))


func _on_redraw_used(_left: int) -> void:
	_refresh_gamble()
