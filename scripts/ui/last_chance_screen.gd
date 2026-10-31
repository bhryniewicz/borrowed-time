# Okno Ostatniej Szansy (M7, D-067): przy alarmie, raz na zycie. Stawka = Blizny tego zycia
# (GambleSystem.last_chance_odds().scars_now = LifeSystem.preview_scars). Gracz wybiera nagrode: ×2 Blizn albo
# +5:00 piasku (BetOption, D-072); przegrana: Blizny × loss_scar_mult (ALARM). Liczby tylko z last_chance_odds().
# Intencje: play_last_chance(reward), close(). Specyfikacja: docs/grafika/ekrany/gamble.md.
extends GambleWindow

const HOURGLASS_SCALE := 4

var _reward: StringName = &"scars"
var _tiles: Array[BetOption] = []
var _busy: bool = false
var _shown: bool = false
var _hourglass: TextureRect


func _ready() -> void:
	super._ready()
	name = "LastChanceScreen"
	_hourglass = UiUtil.sprite(GambleUi.HOURGLASS_ALARM, HOURGLASS_SCALE)
	_hourglass.position = Vector2(DISC_RADIUS - GambleUi.HOURGLASS_ALARM.get_width() * HOURGLASS_SCALE / 2.0, 40)
	figures.add_child(_hourglass)
	var desc := UiUtil.body_native(tr("LAST_CHANCE_DESC"), Pal.BONE)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.custom_minimum_size = Vector2(info_box.size.x, 0)
	info_box.add_child(desc)
	side_box.add_child(UiUtil.caption(tr("LAST_CHANCE_REWARD"), Pal.SAND))
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 4)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side_box.add_child(row)
	var group := ButtonGroup.new()
	for r: StringName in [GambleSystem.REWARD_SCARS, GambleSystem.REWARD_SAND]:
		var b := BetOption.new(BetOption.Layout.TILE)
		b.option = r
		b.button_group = group
		b.custom_minimum_size = Vector2(77, 42)
		b.button_pressed = r == _reward
		b.pressed.connect(_on_reward.bind(r))
		row.add_child(b)
		_tiles.append(b)
	side_box.add_child(summary)
	side_box.add_child(block_label)
	# Stawka = Blizny tego zycia (bez suwaka) – wezel w drzewie, ukryty.
	side_box.add_child(stake)
	stake.visible = false
	confirm.text = tr("LAST_CHANCE_CONFIRM")
	Events.gamble_opened.connect(_on_gamble_opened)
	Events.gamble_closed.connect(_on_gamble_closed)
	if GambleSystem.open_kind == GambleSystem.KIND_LAST_CHANCE:
		_open()


func _on_gamble_opened(kind: StringName, _context: Dictionary) -> void:
	if kind == GambleSystem.KIND_LAST_CHANCE:
		_open()


func _on_gamble_closed(kind: StringName) -> void:
	if kind == GambleSystem.KIND_LAST_CHANCE:
		visible = false


func _open() -> void:
	_busy = false
	_shown = false
	reset_result()
	title.text = tr("LAST_CHANCE_TITLE")
	_hourglass.visible = true
	GambleUi.pill_text(pill)
	refresh()
	visible = true


func _on_reward(r: StringName) -> void:
	if _busy or _shown:
		return
	_reward = r
	refresh()


func refresh() -> void:
	if _shown:
		return
	var o := GambleSystem.last_chance_odds()
	var c := float(o.get("chance", 0.0))
	var now := int(o.get("scars_now", 0))
	var win := int(o.get("scars_win", 0))
	var lose := int(o.get("scars_lose", 0))
	var sand_win := float(o.get("sand_win", 0.0))
	for b in _tiles:
		if StringName(b.option) == GambleSystem.REWARD_SCARS:
			b.set_data(tr("LAST_CHANCE_TILE_SCARS") % GambleUi.mult(float(o.get("win_scar_mult", 0.0))),
				str(win), GambleUi.pct(c), 1.0 - c)
		else:
			b.set_data(tr("LAST_CHANCE_TILE_SAND"), UiUtil.format_time(sand_win), GambleUi.pct(c), 1.0 - c)
		b.set_enabled(not _busy)
	# Tabela: teraz / wygrana (obie nagrody) / przegrana.
	clear_box(table_box)
	table_title.text = tr("LAST_CHANCE_TABLE")
	table_box.add_child(table_header("", tr("LAST_CHANCE_COL_SCARS")))
	table_box.add_child(table_row(Pal.ASH_LIGHT, tr("LAST_CHANCE_ROW_NOW"), "-", str(now), Pal.BONE))
	table_box.add_child(table_row(Pal.BONE, tr("LAST_CHANCE_ROW_WIN_SCARS"), GambleUi.pct(c), str(win), Pal.BONE,
		Pal.BONE if _reward == GambleSystem.REWARD_SCARS else Pal.FLESH_DARK, "",
		GambleUi.mult(float(o.get("win_scar_mult", 0.0)))))
	table_box.add_child(table_row(Pal.SAND, tr("LAST_CHANCE_ROW_WIN_SAND") % UiUtil.format_time(sand_win),
		GambleUi.pct(c), str(now), Pal.BONE,
		Pal.BONE if _reward == GambleSystem.REWARD_SAND else Pal.FLESH_DARK, "", GambleUi.mult(1.0)))
	table_box.add_child(table_row(Pal.ALARM, tr("LAST_CHANCE_ROW_LOSE"), GambleUi.pct(1.0 - c), str(lose), Pal.ALARM,
		Pal.ALARM, "", GambleUi.mult(float(o.get("loss_scar_mult", 0.0)))))
	var note := UiUtil.body_native(tr("LAST_CHANCE_NOTE"), Pal.SAND)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size = Vector2(TABLE_W - 12, 0)
	table_box.add_child(note)
	var ev := UiUtil.caption(tr("LAST_CHANCE_EV") % GambleUi.mult(float(o.get("ev", 0.0))), Pal.FLESH_DARK)
	ev.custom_minimum_size = Vector2(TABLE_W - 12, 12)
	ev.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	table_box.add_child(ev)
	fit_table()
	# Podsumowanie przed potwierdzeniem.
	clear_box(summary)
	summary.add_child(summary_row(tr("GAMBLE_SUM_CHANCE"), GambleUi.pct(c), GambleUi.risk_color(1.0 - c)))
	if _reward == GambleSystem.REWARD_SCARS:
		summary.add_child(summary_row(tr("LAST_CHANCE_SUM_WIN"), tr("LAST_CHANCE_SCARS_ARROW") % [now, win]))
	else:
		summary.add_child(summary_row(tr("LAST_CHANCE_SUM_WIN"), "+" + UiUtil.format_time(sand_win)))
	summary.add_child(summary_row(tr("LAST_CHANCE_SUM_LOSE"), tr("LAST_CHANCE_SCARS_ARROW") % [now, lose], Pal.ALARM))
	var reason := GambleSystem.last_chance_block_reason() if GambleSystem.open_kind != GambleSystem.KIND_LAST_CHANCE \
		else &""
	block_label.text = GambleUi.block_text(reason)
	confirm.disabled = _busy or GambleSystem.open_kind != GambleSystem.KIND_LAST_CHANCE \
		or not GambleSystem.result.is_empty()
	x_button.disabled = _busy


func _on_confirm() -> void:
	if _busy or not GambleSystem.play_last_chance(_reward):
		return
	_busy = true
	title.text = tr("LAST_CHANCE_ROLLING")
	refresh()
	var tw := create_tween()
	tw.tween_interval(0.0 if Settings.reduce_motion else TENSION * 2.0)
	tw.tween_callback(_after_roll)


func _after_roll() -> void:
	_busy = false
	_shown = true
	var r := GambleSystem.result
	var won := bool(r.get("won", false))
	var o := GambleSystem.last_chance_odds()
	var after := int(o.get("scars_win", 0)) if won else int(o.get("scars_lose", 0))
	if won and StringName(r.get("reward", &"")) == GambleSystem.REWARD_SAND:
		show_result(tr("LAST_CHANCE_RESULT_SAND") % UiUtil.format_time(float(o.get("sand_win", 0.0))), Pal.BONE)
	elif won:
		show_result(tr("LAST_CHANCE_RESULT_SCARS") % after, Pal.BONE)
	else:
		show_result(tr("LAST_CHANCE_RESULT_LOST") % after, Pal.ALARM)
		shake(stage, 3)
	clear_box(summary)
	var info := UiUtil.body_native(tr("LAST_CHANCE_INFO_WON") if won else tr("LAST_CHANCE_INFO_LOST"), Pal.SAND)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.custom_minimum_size = Vector2(SIDE_W - 20, 0)
	summary.add_child(info)
	for b in _tiles:
		b.set_enabled(false)
	confirm.visible = false
	close_button.visible = true
	close_button.text = tr("GAMBLE_SETTLE_CLOSE")
	x_button.disabled = false


func _on_close() -> void:
	if _busy:
		return
	GambleSystem.close()
