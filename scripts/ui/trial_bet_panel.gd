# Panel ZAKLAD (PLACE A BET) na ekranie Proby 08 – prawa kolumna (plansza 08, komponent BetOption – D-072).
# PRZEZYJE / ZGINIE z kursem i szansa z ResolveSystem.trial_bet_odds (koncowa szansa Proby), stawka (StakeStepper),
# wygrana i przegrana przed potwierdzeniem. Intencje: place_trial_bet / cancel_trial_bet. Blokady: trial_bet_block_reason
# -> tr("GAMBLE_BLOCK_*"). Po zakladzie HELP/HINDER/Pakt blokuje system (szansa zamrozona). Wynik zakladu pokazuje
# dopiero reveal() – po napieciu ekranu Proby. Piasek rozlicza close_trial.
class_name TrialBetPanel
extends Control

const W := 158

var nest_id: int = -1
var _side: StringName = &"survives"
var _held: bool = false
var _after: bool = false   # Proba rozstrzygnieta (po rzucie)
var _tiles: Array[BetOption] = []
var _stake: StakeStepper
var _summary: VBoxContainer
var _block: Label
var _action: Button


func _init() -> void:
	name = "BetPanel"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(W, 136)
	var box := VBoxContainer.new()
	box.name = "Box"
	box.size = Vector2(W, 0)
	box.add_theme_constant_override(&"separation", 3)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	box.add_child(UiUtil.caption(TranslationServer.translate("TRIAL_BET_TITLE"), Pal.SAND))
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 4)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(row)
	var group := ButtonGroup.new()
	for s: StringName in [ResolveSystem.BET_SURVIVES, ResolveSystem.BET_DIES]:
		var b := BetOption.new(BetOption.Layout.TILE)
		b.option = s
		b.button_group = group
		b.custom_minimum_size = Vector2(77, 40)
		b.button_pressed = s == _side
		b.pressed.connect(_on_side.bind(s))
		row.add_child(b)
		_tiles.append(b)
	_stake = StakeStepper.new()
	_stake.custom_minimum_size = Vector2(W, 18)
	_stake.changed.connect(func(_v: float) -> void: refresh())
	box.add_child(_stake)
	_summary = VBoxContainer.new()
	_summary.add_theme_constant_override(&"separation", 2)
	_summary.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(_summary)
	_block = UiUtil.caption("", Pal.BONE_SHADE)
	_block.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_block.custom_minimum_size = Vector2(W, 0)
	box.add_child(_block)
	_action = GambleUi.button("")
	_action.custom_minimum_size = Vector2(W, 16)
	_action.pressed.connect(_on_action)
	box.add_child(_action)


func _ready() -> void:
	Events.trial_bet_changed.connect(func(_id: int) -> void: refresh())
	# HELP/HINDER/SIN MATCH zmieniaja koncowa szanse -> kurs (trial_bet_odds) musi sie odswiezyc od razu.
	Events.trial_changed.connect(func(_id: int) -> void: refresh())
	Events.blood_changed.connect(func(_b: int) -> void: refresh())
	Events.sand_changed.connect(func(_s: float) -> void: refresh())


## Nowe okno Proby: stawka od minimum, strona PRZEZYJE, wynik ukryty.
func open(for_nest: int) -> void:
	nest_id = for_nest
	_held = false
	_after = false
	_side = ResolveSystem.BET_SURVIVES
	for b in _tiles:
		b.button_pressed = StringName(b.option) == _side
	_stake.set_value(GambleMath.stake_min() if _stake.value <= 0.0 else _stake.value)
	refresh()


## Rzut Proby: wynik zakladu poczeka na reveal() (napiecie 0,5 s ekranu 08).
func hold() -> void:
	_held = true
	_after = true
	refresh()


func reveal() -> void:
	_held = false
	refresh()


func _on_side(s: StringName) -> void:
	if ResolveSystem.has_trial_bet() or not ResolveSystem.trial_bet.is_empty():
		return
	_side = s
	refresh()


func _on_action() -> void:
	if ResolveSystem.has_trial_bet():
		ResolveSystem.cancel_trial_bet()
	elif ResolveSystem.trial_bet.is_empty():
		ResolveSystem.place_trial_bet(nest_id, _side, _stake.value)


func refresh() -> void:
	if nest_id == -1 or not is_inside_tree():
		return
	var bet: Dictionary = ResolveSystem.trial_bet
	var placed := not bet.is_empty()
	var resolved := placed and bool(bet.get("resolved", false))
	var trial_done := not ResolveSystem.is_trial_open() or _after
	# Kafelki: kurs i szansa z trial_bet_odds (po zakladzie – liczby zamrozone w trial_bet).
	for b in _tiles:
		var s := StringName(b.option)
		var o := ResolveSystem.trial_bet_odds(nest_id, s)
		var c := float(o.get("chance", 0.0))
		var m := float(o.get("mult", 0.0))
		if placed and StringName(bet.side) == s:
			c = float(bet.chance)
			m = float(bet.mult)
		var label := tr("TRIAL_BET_SURVIVES") if s == ResolveSystem.BET_SURVIVES else tr("TRIAL_BET_DIES")
		b.set_data(label, GambleUi.mult(m) if m > 0.0 else "-", GambleUi.pct(c), 1.0 - c)
		if placed:
			b.button_pressed = StringName(bet.side) == s
		b.set_enabled(not placed and not trial_done)
	if placed:
		_stake.value = float(bet.stake)
	_stake.refresh(not placed and not trial_done)
	for c in _summary.get_children():
		_summary.remove_child(c)
		c.queue_free()
	var stake := float(bet.stake) if placed else _stake.value
	var mult := float(bet.mult) if placed else float(ResolveSystem.trial_bet_odds(nest_id, _side).get("mult", 0.0))
	if resolved and not _held:
		var won := bool(bet.won)
		var delta := GambleMath.sand_delta(stake, mult if won else 0.0)
		var key := "TRIAL_BET_WON" if won else "TRIAL_BET_LOST"
		_summary.add_child(UiUtil.caption(tr(key) % GambleUi.sand(delta), Pal.BONE if won else Pal.ALARM))
		var note := UiUtil.caption(tr("TRIAL_BET_SETTLE_NOTE"), Pal.FLESH_DARK)
		_summary.add_child(note)
		if not won and stake >= Hourglass.sand - 0.001:
			_summary.add_child(UiUtil.caption(tr("GAMBLE_RESULT_FATAL"), Pal.ALARM))
	else:
		_summary.add_child(_row(tr("GAMBLE_SUM_WIN"), "%s  %s" % [GambleUi.mult(mult),
			GambleUi.sand(GambleMath.sand_delta(stake, mult))], Pal.BONE))
		_summary.add_child(_row(tr("GAMBLE_SUM_LOSE"), GambleUi.sand(-stake), Pal.ALARM))
	var reason: StringName = &""
	if not placed and not trial_done:
		reason = ResolveSystem.trial_bet_block_reason(nest_id, _side, _stake.value)
	_block.text = tr("TRIAL_BET_FROZEN") if placed and not resolved else GambleUi.block_text(reason)
	_block.add_theme_color_override(&"font_color", Pal.SAND if placed else Pal.BONE_SHADE)
	_block.visible = not _block.text.is_empty()
	_action.visible = not resolved and not trial_done
	if placed:
		_action.text = tr("TRIAL_BET_CANCEL")
		GambleUi.style_plain(_action, 1)
		_action.disabled = not ResolveSystem.has_trial_bet()
	else:
		_action.text = tr("TRIAL_BET_PLACE") % UiUtil.format_time(_stake.value)
		for st: StringName in [&"normal", &"hover", &"pressed"]:
			_action.remove_theme_stylebox_override(st)
		for st: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color"]:
			_action.remove_theme_color_override(st)
		_action.disabled = reason != &""


func _row(label: String, value: String, color: Color) -> Control:
	var r := Control.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.custom_minimum_size = Vector2(W, 9)
	r.add_child(UiUtil.caption(label, Pal.SAND))
	var v := UiUtil.caption(value, color)
	v.size = Vector2(W, 8)
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	r.add_child(v)
	return r
