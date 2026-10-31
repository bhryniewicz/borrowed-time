# Okno Ruletki w gniezdzie (M7): Beben, Trzy Fiolki, Kolo Demona. Otwiera sie na Events.gamble_opened(&"roulette")
# (ResolveSystem.open_roulette – klik w gotowa Ruletke w Piwnicy). Liczby tylko z ResolveSystem.roulette_odds()
# i vials_survive_chance(); kwoty z GambleMath.sand_delta(). Intencje: roulette_spin, roulette_drink,
# roulette_cash_out, close_roulette. Piasek rozlicza system przy zamknieciu (wynik widac wczesniej).
# Specyfikacja: docs/grafika/ekrany/gamble.md.
extends GambleWindow

const VICTIM_SCALE := 3
const VIALS_SCALE := 5
const VIAL_W := 5
const VIAL_H := 8
const VIAL_X: Array[int] = [0, 6, 12]

var nest_id: int = -1
var _trap: TrapDef = null
var _mode: int = 0
var _options: Array[int] = []
var _option: int = 0
var _victim: Dictionary = {}
var _busy: bool = false      # animacja / napiecie – przyciski zablokowane
var _shown_done: bool = false

var _victim_rect: TextureRect
var _victim_overlay: TextureRect
var _visual: Control
var _drum: DrumView
var _wheel: RouletteWheel
var _vials: TextureRect
var _vial_marks: Array[TextureRect] = []
var _vial_labels: Array[Label] = []
var _option_buttons: Array[BetOption] = []
var _options_box: VBoxContainer
var _bet_caption: Label
var _drink: Button
var _cash: Button
var _tags: HBoxContainer
var _task: Label
var _outcomes: Label


func _ready() -> void:
	super._ready()
	name = "RouletteScreen"
	_victim_rect = TextureRect.new()
	_victim_rect.name = "Victim"
	_victim_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_victim_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	figures.add_child(_victim_rect)
	_victim_overlay = TextureRect.new()
	_victim_overlay.name = "VictimOverlay"
	_victim_overlay.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_victim_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_victim_overlay.visible = false
	figures.add_child(_victim_overlay)
	figures.move_child(particles, -1)
	_visual = Control.new()
	_visual.name = "Visual"
	_visual.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_visual.position = Vector2(66, 30)
	_visual.size = Vector2(100, 110)
	figures.add_child(_visual)

	_tags = HBoxContainer.new()
	_tags.name = "Tags"
	_tags.alignment = BoxContainer.ALIGNMENT_CENTER
	_tags.add_theme_constant_override(&"separation", 6)
	_tags.custom_minimum_size = Vector2(info_box.size.x, 10)
	_tags.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info_box.add_child(_tags)
	_task = UiUtil.body_native("", Pal.BONE)
	_task.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_task.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_task.custom_minimum_size = Vector2(info_box.size.x, 0)
	info_box.add_child(_task)
	_outcomes = UiUtil.body_native("", Pal.SAND)
	_outcomes.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_outcomes.custom_minimum_size = Vector2(TABLE_W - 12, 0)
	table_box.add_child(_outcomes)

	_bet_caption = UiUtil.caption(tr("GAMBLE_BET"), Pal.SAND)
	side_box.add_child(_bet_caption)
	_options_box = VBoxContainer.new()
	_options_box.add_theme_constant_override(&"separation", 3)
	_options_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side_box.add_child(_options_box)
	side_box.add_child(stake)
	side_box.add_child(summary)
	side_box.add_child(block_label)

	_drink = GambleUi.button("", &"DangerButton")
	_drink.name = "Drink"
	_drink.position = Vector2(11, 289)
	_drink.size = Vector2(157, 26)
	_drink.pressed.connect(_on_drink)
	side.add_child(_drink)
	_cash = GambleUi.button("")
	_cash.name = "CashOut"
	_cash.position = Vector2(11, 321)
	_cash.size = Vector2(157, 29)
	_cash.pressed.connect(_on_cash)
	side.add_child(_cash)

	Events.gamble_opened.connect(_on_gamble_opened)
	Events.gamble_closed.connect(_on_gamble_closed)
	Events.vial_drunk.connect(_on_vial_drunk)
	if ResolveSystem.is_roulette_open():
		_open(ResolveSystem.roulette_nest)


func _on_gamble_opened(kind: StringName, context: Dictionary) -> void:
	if kind == ResolveSystem.KIND_ROULETTE:
		_open(int(context.get("nest_id", ResolveSystem.roulette_nest)))


func _on_gamble_closed(kind: StringName) -> void:
	if kind == ResolveSystem.KIND_ROULETTE:
		visible = false
		nest_id = -1
		_victim = {}


func _open(for_nest: int) -> void:
	var n := Run.nest(for_nest)
	if n == null or n.trap() == null:
		return
	nest_id = for_nest
	_trap = n.trap()
	_mode = _trap.roulette_mode
	_victim = n.victim.duplicate()
	_options = ResolveSystem.roulette_options(nest_id)
	_option = _default_option()
	_busy = false
	_shown_done = false
	reset_result()
	title.text = tr("ROULETTE_TITLE") % tr(_trap.name_key)
	_task.text = tr(_trap.task_key) if not _trap.task_key.is_empty() else ""
	confirm.text = tr("ROULETTE_CONFIRM_%s" % TrapDef.RouletteMode.keys()[_mode])
	_set_victim()
	_build_visual()
	_build_options()
	_fill_tags()
	_fill_outcomes()
	stake.visible = true
	stake.set_value(GambleMath.stake_min() if stake.value <= 0.0 else stake.value)
	GambleUi.pill_text(pill)
	refresh()
	visible = true


## Beben: srodkowy tryb (3 naboje) – czytelna srednia ryzyka; reszta: pierwsza opcja.
func _default_option() -> int:
	if _options.is_empty():
		return 0
	if _mode == TrapDef.RouletteMode.DRUM and _options.size() >= 3:
		return _options[1]
	return _options[0]


# --- Postacie i wizualizacja gry ---

func _set_victim() -> void:
	var look := clampi(int(_victim.get("look", 0)), 0, NestView.LOOK_TEXTURES.size() - 1)
	var tex: Texture2D = NestView.LOOK_TEXTURES[look]
	_victim_rect.texture = tex
	_victim_rect.size = tex.get_size() * VICTIM_SCALE
	_victim_rect.position = Vector2(14, 92 - _victim_rect.size.y + 40)
	_victim_rect.visible = true
	_victim_overlay.visible = false


func _build_visual() -> void:
	for c in _visual.get_children():
		_visual.remove_child(c)
		c.queue_free()
	_drum = null
	_wheel = null
	_vials = null
	_vial_marks.clear()
	_vial_labels.clear()
	match _mode:
		TrapDef.RouletteMode.DRUM:
			_drum = DrumView.new()
			_drum.setup(_trap.roulette_slots)
			_drum.position = Vector2(16, 12)
			_drum.set_bullets(_option)
			_visual.add_child(_drum)
		TrapDef.RouletteMode.WHEEL:
			_wheel = RouletteWheel.new()
			var odds := ResolveSystem.roulette_odds(nest_id, _option)
			_wheel.setup(odds.get("outcomes", []), _trap.roulette_slots)
			_wheel.position = Vector2(4, 22)
			_visual.add_child(_wheel)
			var ptr := UiUtil.sprite(DrumView.POINTER, 2)
			ptr.position = Vector2(4 + _wheel.size.x / 2.0 - 7, 12)
			_visual.add_child(ptr)
		TrapDef.RouletteMode.VIALS:
			_vials = UiUtil.sprite(_trap.sprite_idle, VIALS_SCALE)
			_vials.position = Vector2(8, 34)
			_visual.add_child(_vials)
			for i in VIAL_X.size():
				var m := TextureRect.new()
				m.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				m.mouse_filter = Control.MOUSE_FILTER_IGNORE
				m.position = _vials.position + Vector2(VIAL_X[i], 0) * VIALS_SCALE
				m.size = Vector2(VIAL_W, VIAL_H) * VIALS_SCALE
				m.visible = false
				_visual.add_child(m)
				_vial_marks.append(m)
				var l := UiUtil.caption(str(i + 1), Pal.SAND)
				l.position = m.position + Vector2(0, -10)
				l.size = Vector2(m.size.x, 8)
				l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				_visual.add_child(l)
				_vial_labels.append(l)


## Wypita fiolka: przezyta – pusta (sylwetka VOID-2 / linia ASH), trucizna – SCAB (bez ALARM, to nie krew gracza).
func _mark_vial(step: int, alive: bool) -> void:
	var i := step - 1
	if i < 0 or i >= _vial_marks.size() or _trap.sprite_idle == null:
		return
	var at := AtlasTexture.new()
	at.atlas = _trap.sprite_idle
	at.region = Rect2(VIAL_X[i], 0, VIAL_W, VIAL_H)
	var m := _vial_marks[i]
	m.texture = UiUtil.silhouette(at, Pal.VOID_2 if alive else Pal.SCAB, Pal.ASH_LIGHT if alive else Pal.VOID)
	m.visible = true
	_vial_labels[i].add_theme_color_override(&"font_color", Pal.BONE if alive else Pal.ALARM)


func _fill_tags() -> void:
	clear_box(_tags)
	var plate := UiUtil.sin_plate(UiUtil.sin_name(_victim), ResolveSystem.is_sin_match(nest_id))
	if plate != null:
		_tags.add_child(plate)
	var kind := UiUtil.sin_plate(tr("KIND_ROULETTE"), false)
	var sb := UiUtil.box(Pal.VOID_2, Pal.BLOOD, 1)
	sb.content_margin_left = 3
	sb.content_margin_right = 2
	kind.add_theme_stylebox_override(&"panel", sb)
	_tags.add_child(kind)


## WYNIKI pod opisem: smierc = Dusza + Krew (verdict_yield, ten sam wzor co Wyrok) i stawka przepada;
## przezycie = ofiara odchodzi wolna (bez Ocalalego) + wyplata.
func _fill_outcomes() -> void:
	var y := ResolveSystem.verdict_yield(nest_id)
	_outcomes.text = tr("ROULETTE_OUTCOMES") % [int(y.get("souls", 0)), int(y.get("blood", 0))]


# --- Opcje, stawka, podsumowanie ---

func _build_options() -> void:
	clear_box(_options_box)
	_option_buttons.clear()
	_bet_caption.visible = true
	if _mode != TrapDef.RouletteMode.DRUM:
		_options_box.visible = false
		return
	_options_box.visible = true
	var group := ButtonGroup.new()
	for opt in _options:
		var b := BetOption.new(BetOption.Layout.ROW)
		b.option = opt
		b.button_group = group
		b.custom_minimum_size = Vector2(SIDE_W - 20, 16)
		b.button_pressed = opt == _option
		b.pressed.connect(_on_option.bind(opt))
		_options_box.add_child(b)
		_option_buttons.append(b)


func _on_option(opt: int) -> void:
	if _busy or not ResolveSystem.roulette.is_empty():
		return
	_option = opt
	if _drum != null:
		_drum.set_bullets(opt)
	refresh()


func refresh() -> void:
	if nest_id == -1 or _shown_done:
		return
	var spun := not ResolveSystem.roulette.is_empty()
	var r: Dictionary = ResolveSystem.roulette
	# Opcje Bebna: szansa wygranej i kurs z roulette_odds (ta sama liczba co rzut).
	for b in _option_buttons:
		var o := ResolveSystem.roulette_odds(nest_id, int(b.option))
		var c := float(o.get("chance", 0.0))
		b.set_data(tr("ROULETTE_DRUM_OPTION") % int(b.option), GambleUi.mult(float(o.get("mult", 0.0))),
			GambleUi.pct(c), 1.0 - c)
		b.set_enabled(not spun and not _busy)
	stake.refresh(not spun and not _busy)
	_fill_table()
	_fill_summary()
	var reason := ResolveSystem.roulette_block_reason(_option, stake.value) if not spun else &""
	block_label.text = GambleUi.block_text(reason)
	confirm.disabled = _busy or spun or reason != &""
	var series := spun and not bool(r.get("done", false))
	confirm.visible = not spun
	_drink.visible = series and not _busy
	_cash.visible = series and not _busy
	if series:
		_drink.disabled = not ResolveSystem.can_roulette_drink()
		_cash.disabled = not ResolveSystem.can_roulette_cash_out()
		# Q-053: szansa przezycia WSZYSTKICH fiolek do nastepnego punktu wyplaty i mnoznik w tym punkcie.
		_drink.text = tr("ROULETTE_DRINK") % [ResolveSystem.vials_next_round(_trap, int(r.drunk)),
			GambleUi.pct(ResolveSystem.vials_next_chance(nest_id)), GambleUi.mult(ResolveSystem.vials_next_mult(nest_id))]
		_cash.text = tr("ROULETTE_CASH_OUT") % GambleUi.sand(GambleMath.sand_delta(float(r.stake),
			ResolveSystem.vials_mult(int(r.drunk))))
	close_button.visible = spun and bool(r.get("done", false)) and _shown_done
	x_button.disabled = _busy


## Tabela szans w scenie: kazdy wynik z szansa i kwota przy biezacej stawce (przed potwierdzeniem – AC M7).
func _fill_table() -> void:
	if _outcomes.get_parent() == table_box:
		table_box.remove_child(_outcomes)
	clear_box(table_box)
	var s := stake.value
	table_box.add_child(table_header())
	match _mode:
		TrapDef.RouletteMode.VIALS:
			table_title.text = tr("ROULETTE_TABLE_VIALS")
			# Wiersz na punkt wyplaty (szansa od startu, kurs, kwota); fiolki ponad najwyzszy punkt nie da sie podac –
			# zamiast wiersza z 0% notka pod tabela (ROULETTE_VIALS_NOTE).
			for i in _options:
				var c := ResolveSystem.vials_survive_chance(_trap, i)
				var o := ResolveSystem.roulette_odds(nest_id, i)
				var m := float(o.get("mult", 0.0))
				table_box.add_child(table_row(outcome_color(GambleOutcome.Kind.PAY, m), tr("ROULETTE_VIALS_ROW") % i,
					GambleUi.pct(c), GambleUi.sand(GambleMath.sand_delta(s, m)), Pal.BONE, Pal.BONE_SHADE, "",
					GambleUi.mult(m)))
			var first := ResolveSystem.roulette_odds(nest_id, _options[0] if not _options.is_empty() else 1)
			var outs: Array = first.get("outcomes", [])
			if outs.size() > 1:
				table_box.add_child(table_row(Pal.SCAB, tr("ROULETTE_VIALS_POISON"), GambleUi.pct(float(outs[1].chance)),
					GambleUi.sand(-s), Pal.ALARM))
			var vnote := UiUtil.caption(tr("ROULETTE_VIALS_NOTE") % (VIAL_X.size()), Pal.FLESH_DARK)
			vnote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			vnote.custom_minimum_size = Vector2(TABLE_W - 12, 0)
			table_box.add_child(vnote)
		_:
			table_title.text = tr("ROULETTE_TABLE")
			var odds := ResolveSystem.roulette_odds(nest_id, _option)
			for o: Dictionary in odds.get("outcomes", []):
				var m := float(o.mult)
				var delta := GambleMath.sand_delta(s, m)
				table_box.add_child(table_row(outcome_color(int(o.kind), m), GambleUi.outcome_label(String(o.label_key)),
					GambleUi.pct(float(o.chance)), GambleUi.sand(delta),
					Pal.BONE if delta >= 0.0 else (Pal.ALARM if m <= 0.0 else Pal.SAND), Pal.BONE_SHADE, "",
					GambleUi.mult(m) if m > 0.0 else "-"))
	var ev := UiUtil.caption("", Pal.FLESH_DARK)
	var o0 := ResolveSystem.roulette_odds(nest_id, _option)
	ev.text = tr("GAMBLE_EV") % GambleUi.mult(float(o0.get("ev", 0.0)))
	ev.custom_minimum_size = Vector2(TABLE_W - 12, 12)
	ev.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	table_box.add_child(ev)
	# WYNIKI pod tabela (Dusza i Krew przy smierci, ofiara wolna przy przezyciu).
	var cap := UiUtil.caption(tr("TRIAL_OUTCOMES"), Pal.FLESH_DARK)
	cap.custom_minimum_size = Vector2(TABLE_W - 12, 14)
	cap.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	table_box.add_child(cap)
	if _outcomes.get_parent() != null:
		_outcomes.get_parent().remove_child(_outcomes)
	table_box.add_child(_outcomes)
	fit_table()


## Podsumowanie nad przyciskiem: szansa wygranej, wyplata (mnoznik + kwota), odbicie (ALARM, D-070).
## Fiolki: osobny wiersz na kazdy punkt wyplaty (szansa od startu, mnoznik, kwota).
func _fill_summary() -> void:
	clear_box(summary)
	var s := stake.value
	if _mode == TrapDef.RouletteMode.VIALS:
		for i in _options:
			var o := ResolveSystem.roulette_odds(nest_id, i)
			var c := float(o.get("chance", 0.0))
			var m := float(o.get("mult", 0.0))
			summary.add_child(summary_row(tr("ROULETTE_VIALS_SUM") % i, "%s %s %s" % [GambleUi.pct(c),
				GambleUi.mult(m), GambleUi.sand(GambleMath.sand_delta(s, m))], GambleUi.risk_color(1.0 - c)))
	else:
		var odds := ResolveSystem.roulette_odds(nest_id, _option)
		var c := float(odds.get("chance", 0.0))
		var m := float(odds.get("mult", 0.0))
		summary.add_child(summary_row(tr("GAMBLE_SUM_CHANCE"), GambleUi.pct(c), GambleUi.risk_color(1.0 - c)))
		var key := "GAMBLE_SUM_WIN_BEST" if _mode == TrapDef.RouletteMode.WHEEL else "GAMBLE_SUM_WIN"
		summary.add_child(summary_row(tr(key), "%s  %s" % [GambleUi.mult(m), GambleUi.sand(GambleMath.sand_delta(s, m))]))
	summary.add_child(summary_row(tr("GAMBLE_SUM_BACKFIRE"), GambleUi.sand(-s), Pal.ALARM))
	if s >= Hourglass.sand - 0.001 and s > 0.0:
		summary.add_child(UiUtil.caption(tr("GAMBLE_ALL_IN"), Pal.ALARM))
	var r: Dictionary = ResolveSystem.roulette
	if not r.is_empty() and _mode == TrapDef.RouletteMode.VIALS:
		summary.add_child(summary_row(tr("ROULETTE_DRUNK"), "%d / %d" % [int(r.drunk), VIAL_X.size()]))


# --- Rzut i wynik ---

func _on_confirm() -> void:
	if _busy or not ResolveSystem.can_roulette_spin(_option, stake.value):
		return
	if not ResolveSystem.roulette_spin(_option, stake.value):
		return
	_animate_spin()


func _animate_spin() -> void:
	var r: Dictionary = ResolveSystem.roulette
	_busy = true
	title.text = tr("ROULETTE_ROLLING_%s" % TrapDef.RouletteMode.keys()[_mode])
	refresh()
	match _mode:
		TrapDef.RouletteMode.DRUM:
			_drum.stopped.connect(_after_spin, CONNECT_ONE_SHOT)
			_drum.spin_to(StringName(r.outcome) == ResolveSystem.OUT_BULLET)
		TrapDef.RouletteMode.WHEEL:
			_wheel.stopped.connect(_after_spin, CONNECT_ONE_SHOT)
			_wheel.spin_to(_wheel.field_for(StringName(r.outcome)))
		_:
			_after_spin()


func _after_spin() -> void:
	if nest_id == -1:
		return
	var tw := create_tween()
	tw.tween_interval(0.0 if Settings.reduce_motion else TENSION)
	tw.tween_callback(_after_tension)


func _after_tension() -> void:
	_busy = false
	var r: Dictionary = ResolveSystem.roulette
	if bool(r.get("done", false)):
		_show_done()
	else:
		title.text = tr("ROULETTE_TITLE") % tr(_trap.name_key)
		refresh()


func _on_vial_drunk(id: int, step: int, alive: bool) -> void:
	if id != nest_id:
		return
	_mark_vial(step, alive)


func _on_drink() -> void:
	if _busy or not ResolveSystem.roulette_drink():
		return
	_animate_spin()


func _on_cash() -> void:
	if _busy or not ResolveSystem.roulette_cash_out():
		return
	_show_done()


## Wynik: ofiara zyje (wyplata, odchodzi wolna) albo ginie / odbicie (ALARM, wstrzas 3 px – juice odbicia).
func _show_done() -> void:
	var r: Dictionary = ResolveSystem.roulette
	_shown_done = true
	var stake_v := float(r.stake)
	var delta := GambleMath.sand_delta(stake_v, float(r.paid_mult))
	var died := StringName(r.victim) == &"died"
	var won := bool(r.won)
	var key := "ROULETTE_RESULT_WIN"
	if died:
		key = "ROULETTE_RESULT_DIED"
	elif not won:
		key = "ROULETTE_RESULT_BACKFIRE"
	show_result(tr(key) % GambleUi.sand(delta), Pal.BONE if delta >= 0.0 else Pal.ALARM)
	if died:
		play_death(_victim_rect, _victim_overlay)
	else:
		play_release(_victim_rect, _victim_overlay)
	if delta < 0.0 and not won:
		shake(stage, 3)
	clear_box(summary)
	var info := UiUtil.body_native("", Pal.SAND)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.custom_minimum_size = Vector2(SIDE_W - 20, 0)
	var outcome_text := tr(_outcome_label(StringName(r.outcome)))
	if died:
		info.text = tr("ROULETTE_INFO_DIED") % [outcome_text, GambleUi.sand(delta)]
	elif won:
		info.text = tr("ROULETTE_INFO_WON") % [outcome_text, GambleUi.mult(float(r.paid_mult)), GambleUi.sand(delta)]
	else:
		info.text = tr("ROULETTE_INFO_BACKFIRE") % [outcome_text, GambleUi.sand(delta)]
	summary.add_child(info)
	if delta < 0.0 and -delta >= Hourglass.sand - 0.001:
		var fatal := UiUtil.caption(tr("GAMBLE_RESULT_FATAL"), Pal.ALARM)
		fatal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		fatal.custom_minimum_size = Vector2(SIDE_W - 20, 0)
		summary.add_child(fatal)
	for b in _option_buttons:
		b.set_enabled(false)
	stake.refresh(false)
	block_label.text = ""
	confirm.visible = false
	_drink.visible = false
	_cash.visible = false
	close_button.visible = true
	close_button.text = tr("GAMBLE_SETTLE_CLOSE")


func _outcome_label(id: StringName) -> String:
	var odds := ResolveSystem.roulette_odds(nest_id, _option) if nest_id != -1 else {}
	for o: Dictionary in odds.get("outcomes", []):
		if StringName(o.id) == id:
			return String(o.label_key)
	return "GAMBLE_OUT_" + String(id).to_upper()


func _on_close() -> void:
	if _busy:
		return
	ResolveSystem.close_roulette()


func _on_settings_changed() -> void:
	if nest_id == -1 or not _shown_done:
		return
	var r: Dictionary = ResolveSystem.roulette
	if StringName(r.get("victim", &"")) == &"died":
		_victim_rect.visible = not Settings.blood_full
		if not Settings.blood_full:
			_victim_overlay.texture = UiUtil.silhouette(_victim_rect.texture, Pal.VOID, Pal.VOID)
			_victim_overlay.visible = true
		else:
			_victim_overlay.visible = false
