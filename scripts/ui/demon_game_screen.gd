# Okno Gry z Demonem – Kosc Demona k6 (M7, D-068). Otwiera sie na Events.gamble_opened(&"demon_game")
# (GambleSystem.open_demon_game z oferty – scenes/gamble/demon_offer.tscn). Tabela z GambleSystem.demon_game_odds()
# (szanse i mnozniki z marza), kwoty z GambleMath.sand_delta(). Intencje: play_demon_game(stake), close().
# Sciany kosci przypisane polom tabeli kolejno wg szansy × 6 (tylko obraz – rzut robi system).
# Specyfikacja: docs/grafika/ekrany/gamble.md.
extends GambleWindow

const DEMON := preload("res://assets/sprites/board/demon.png")
const DEMON_SCALE := 3
const DIE_SCALE := 4
const FACES := 6
const TUMBLE_STEP := 0.08
const TUMBLE_STEPS := 8

var _die: TextureRect
var _demon: TextureRect
var _busy: bool = false
var _shown: bool = false
## id wyniku -> [pierwsza, ostatnia] sciana k6.
var _faces: Dictionary = {}


func _ready() -> void:
	super._ready()
	name = "DemonGameScreen"
	_demon = UiUtil.sprite(DEMON, DEMON_SCALE)
	_demon.position = Vector2(20, 60)
	figures.add_child(_demon)
	_die = TextureRect.new()
	_die.name = "Die"
	_die.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_die.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_die.size = Vector2(GambleUi.DIE_FACE, GambleUi.DIE_FACE) * DIE_SCALE
	_die.position = Vector2(96, 58)
	_die.texture = GambleUi.die_face(FACES)
	figures.add_child(_die)
	var quote := UiUtil.body_native(tr("DEMON_GAME_QUOTE"), Pal.BONE)
	quote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	quote.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	quote.custom_minimum_size = Vector2(info_box.size.x, 0)
	info_box.add_child(quote)
	side_box.add_child(UiUtil.caption(tr("GAMBLE_BET"), Pal.SAND))
	side_box.add_child(stake)
	side_box.add_child(summary)
	side_box.add_child(block_label)
	confirm.text = tr("DEMON_GAME_CONFIRM")
	Events.gamble_opened.connect(_on_gamble_opened)
	Events.gamble_closed.connect(_on_gamble_closed)
	if GambleSystem.open_kind == GambleSystem.KIND_DEMON_GAME:
		_open()


func _on_gamble_opened(kind: StringName, _context: Dictionary) -> void:
	if kind == GambleSystem.KIND_DEMON_GAME:
		_open()


func _on_gamble_closed(kind: StringName) -> void:
	if kind == GambleSystem.KIND_DEMON_GAME:
		visible = false


func _open() -> void:
	_busy = false
	_shown = false
	reset_result()
	title.text = tr("DEMON_GAME_TITLE")
	_die.texture = GambleUi.die_face(FACES)
	_map_faces()
	stake.visible = true
	stake.set_value(GambleMath.stake_min() if stake.value <= 0.0 else stake.value)
	GambleUi.pill_text(pill)
	refresh()
	visible = true


## Sciany kosci kolejno wg szans tabeli (np. 1 PRZEKLENSTWO, 2–3 ODBICIE, 4–5 WYGRANA, 6 LAKOWA).
func _map_faces() -> void:
	_faces.clear()
	var face := 1
	for o: Dictionary in GambleSystem.demon_game_odds().get("outcomes", []):
		var n := roundi(float(o.chance) * FACES)
		if n <= 0:
			continue
		_faces[StringName(o.id)] = [face, mini(face + n - 1, FACES)]
		face += n


func _face_text(id: StringName) -> String:
	if not _faces.has(id):
		return ""
	var f: Array = _faces[id]
	return str(f[0]) if f[0] == f[1] else "%d-%d" % [f[0], f[1]]


func refresh() -> void:
	if _shown or not visible and GambleSystem.open_kind != GambleSystem.KIND_DEMON_GAME:
		return
	var odds := GambleSystem.demon_game_odds()
	var s := stake.value
	stake.refresh(not _busy)
	# Tabela: sciana, wynik, szansa, kwota przy biezacej stawce.
	clear_box(table_box)
	table_title.text = tr("DEMON_GAME_TABLE")
	table_box.add_child(table_header(tr("DEMON_GAME_COL_FACE")))
	for o: Dictionary in odds.get("outcomes", []):
		var m := float(o.mult)
		var label := GambleUi.outcome_label(String(o.label_key))
		var delta := GambleMath.sand_delta(s, m)
		var curse := int(o.kind) == GambleOutcome.Kind.CURSE
		table_box.add_child(table_row(outcome_color(int(o.kind), m), label, GambleUi.pct(float(o.chance)),
			GambleUi.sand(delta), Pal.BONE if delta >= 0.0 else Pal.ALARM, Pal.ALARM if curse else Pal.BONE_SHADE,
			_face_text(StringName(o.id)), GambleUi.mult(m) if m > 0.0 else "-"))
	var ev := UiUtil.caption(tr("GAMBLE_EV") % GambleUi.mult(float(odds.get("ev", 0.0))), Pal.FLESH_DARK)
	ev.custom_minimum_size = Vector2(TABLE_W - 12, 12)
	ev.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	table_box.add_child(ev)
	# Koperta Lakowa to dodatek poza ŚREDNIM ZWROTEM (ev liczy tylko piasek) – propozycja Rezysera.
	var note := UiUtil.body_native(tr("DEMON_GAME_NOTE") + " " + tr("DEMON_GAME_WAX_EXTRA"), Pal.SAND)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size = Vector2(TABLE_W - 12, 0)
	table_box.add_child(note)
	fit_table()
	# Podsumowanie przed potwierdzeniem.
	clear_box(summary)
	var c := float(odds.get("chance", 0.0))
	var m_best := float(odds.get("mult", 0.0))
	summary.add_child(summary_row(tr("GAMBLE_SUM_CHANCE"), GambleUi.pct(c), GambleUi.risk_color(1.0 - c)))
	summary.add_child(summary_row(tr("GAMBLE_SUM_WIN"), "%s  %s" % [GambleUi.mult(m_best),
		GambleUi.sand(GambleMath.sand_delta(s, m_best))]))
	summary.add_child(summary_row(tr("GAMBLE_SUM_BACKFIRE"), GambleUi.sand(-s), Pal.ALARM))
	if s >= Hourglass.sand - 0.001 and s > 0.0:
		summary.add_child(UiUtil.caption(tr("GAMBLE_ALL_IN"), Pal.ALARM))
	var reason := GambleSystem.demon_game_block_reason(s)
	block_label.text = GambleUi.block_text(reason)
	confirm.disabled = _busy or reason != &""
	x_button.disabled = _busy


func _on_confirm() -> void:
	if _busy or not GambleSystem.play_demon_game(stake.value):
		return
	_busy = true
	title.text = tr("DEMON_GAME_ROLLING")
	refresh()
	var r := GambleSystem.result
	var f: Array = _faces.get(StringName(r.get("outcome", &"")), [1, 1])
	var final_face := int(f[0])
	if Settings.reduce_motion:
		_die.texture = GambleUi.die_face(final_face)
		_after_roll()
		return
	var tw := create_tween()
	for i in TUMBLE_STEPS:
		tw.tween_callback(_die.set_texture.bind(GambleUi.die_face((final_face + i * 2) % FACES + 1)))
		tw.tween_interval(TUMBLE_STEP)
	tw.tween_callback(_die.set_texture.bind(GambleUi.die_face(final_face)))
	tw.tween_interval(TENSION)
	tw.tween_callback(_after_roll)


func _after_roll() -> void:
	_busy = false
	_shown = true
	var r := GambleSystem.result
	var s := float(r.get("stake", 0.0))
	var m := float(r.get("mult", 0.0))
	var delta := GambleMath.sand_delta(s, m)
	var kind := int(r.get("kind", GambleOutcome.Kind.PAY))
	var key := "DEMON_GAME_RESULT_WIN"
	match kind:
		GambleOutcome.Kind.BACKFIRE:
			key = "DEMON_GAME_RESULT_BACKFIRE"
		GambleOutcome.Kind.CURSE:
			key = "DEMON_GAME_RESULT_CURSE"
		GambleOutcome.Kind.ENVELOPE:
			key = "DEMON_GAME_RESULT_WAX"
	show_result(tr(key) % GambleUi.sand(delta), Pal.BONE if delta >= 0.0 else Pal.ALARM)
	if delta < 0.0:
		shake(stage, 3)
	clear_box(summary)
	var info := UiUtil.body_native("", Pal.SAND)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.custom_minimum_size = Vector2(SIDE_W - 20, 0)
	var curse_id := StringName(r.get("curse_card", &""))
	var curse_def := EnvelopeSystem.card_def(curse_id) if curse_id != &"" else null
	match kind:
		GambleOutcome.Kind.CURSE:
			info.text = tr("DEMON_GAME_INFO_CURSE") % [GambleUi.sand(delta),
				tr(curse_def.name_key) if curse_def != null else "-"]
		GambleOutcome.Kind.ENVELOPE:
			info.text = (tr("DEMON_GAME_INFO_WAX") % [GambleUi.mult(m), GambleUi.sand(delta)]) + " " + tr("DEMON_GAME_WAX_EXTRA")
		GambleOutcome.Kind.BACKFIRE:
			info.text = tr("DEMON_GAME_INFO_BACKFIRE") % GambleUi.sand(delta)
		_:
			info.text = tr("DEMON_GAME_INFO_WIN") % [GambleUi.mult(m), GambleUi.sand(delta)]
	summary.add_child(info)
	if delta < 0.0 and -delta >= Hourglass.sand - 0.001:
		var fatal := UiUtil.caption(tr("GAMBLE_RESULT_FATAL"), Pal.ALARM)
		fatal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		fatal.custom_minimum_size = Vector2(SIDE_W - 20, 0)
		summary.add_child(fatal)
	stake.refresh(false)
	block_label.text = ""
	confirm.visible = false
	close_button.visible = true
	close_button.text = tr("GAMBLE_SETTLE_CLOSE")
	x_button.disabled = false


func _on_close() -> void:
	if _busy:
		return
	GambleSystem.close()
