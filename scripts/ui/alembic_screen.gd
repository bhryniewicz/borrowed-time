# Alembik – THE ALEMBIC v3 (pakiet E3, D178; wzorzec `Screens/reframed/room-alembic`, `Screens/full/alembic`;
# spec docs/grafika/ekrany/alembic.md). Czas PŁYNIE. Rama RoomFrameV3; z lewej `alembic_scene_demon` (Zawoalowany
# pilnuje kotłów), z prawej: karty kotłów wg `run.alembic.cauldrons[]` (`working` – kto, `1:35 LEFT`, pasek;
# `empty` – `EMPTY KETTLE · DROP A SURVIVOR IN`; `ready` – wynik nad kotłem i `COLLECT` → `alembic_collect`; następny
# do kupienia – `3RD KETTLE`, cena, `UNLOCK` → `alembic_buy_cauldron`), Próg (karta → wybór, `POUR HIM IN` =
# `survivor_alembic` – kocioł wybiera system: pierwszy wolny; `LEAVE` – odznaczenie), `WHAT COMES OUT` (tabela szans
# z `run.alembic.tables`, F9) i `YOUR CRYSTALS` (`run.crystals`). Taśmy kotła – Animator; „Ogranicz ruch” → klatka 0.
# Uwaga autora: Alembik dostanie „zupełnie inny koncept wyglądu” – tu tylko wzorzec v3, bez inwestycji ponad niego.
class_name AlembicScreen
extends Control

signal close_requested

const KETTLES := Rect2(648, 148, 1240, 292)
const KETTLE := Vector2(200, 180)
const THR := Rect2(648, 458, 718, 424)
const TABLE := Rect2(1382, 458, 506, 424)
const STOCK := Rect2(648, 898, 1240, 70)
const CARD_W := 336.0
const RESULT_SCALE := 4
const CRYSTALS: Array[String] = ["quartz", "garnet", "onyx", "opal"]
const KINDS: Array[String] = ["common", "special", "innocent"]

var _frame: RoomFrameV3
var _ui: Control
var _sub: Label
var _kettles: Control
var _thr: J4Box
var _table: J4Box
var _stock: J4Box
var _sel := -1
var _key := ""
var _thr_key := ""
var _clock := 0.0
var _bars: Dictionary = {}  # indeks kotła → [ProgressBar, Label LEFT]


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	size = RoomBits.FIELD
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame = RoomFrameV3.new()
	_frame.title_key = "UI_THE_ALEMBIC"
	_frame.crumb_key = "UI_NAV_ALEMBIC"
	_frame.hint_key = "UI_BR_HINT_ALEMBIC"
	_frame.say_key = "UI_DEMON_SAY_ALEMBIC"
	_frame.back_pressed.connect(_back_to_cellar)
	_frame.crumb_pressed.connect(func() -> void: close_requested.emit())
	add_child(_frame)
	_ui = _frame.content
	_ui.add_child(RoomFrameV3.illustration(&"alembic_scene_demon", "UI_BR_ALEMBIC_WHO", "UI_BR_ALEMBIC_CAP"))
	_sub = UiBits.label("", &"LabelLabel")
	_ui.add_child(RoomFrameV3.head(tr("UI_THE_ALEMBIC"), _sub))
	_kettles = Control.new()
	_kettles.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_kettles)
	TutorialHint.tag(_kettles, "alembic")  # samouczek modalny (D250)
	TutorialHint.tag(_kettles, "alembic_kettle")
	_thr = RoomFrameV3.section(THR)
	_ui.add_child(_thr)
	TutorialHint.tag(_thr, "alembic_threshold")  # samouczek modalny (D250)
	_table = RoomFrameV3.section(TABLE)
	_ui.add_child(_table)
	TutorialHint.tag(_table, "alembic_table")  # samouczek modalny (D250)
	_stock = RoomFrameV3.section(STOCK)
	_ui.add_child(_stock)
	TutorialHint.tag(_stock, "alembic_stock")  # samouczek modalny (D250)
	refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_key = ""
		_thr_key = ""


func _process(delta: float) -> void:
	_clock += delta
	if _clock >= 0.25:
		_clock = 0.0
		refresh()


func _back_to_cellar() -> void:
	close_requested.emit()
	if Run.screens.has(&"backroom"):
		GameAPI.decide({"id": "close_screen"})


func refresh() -> void:
	var al := SurvivorBits.alembic()
	var acts := SurvivorBits.actions()
	_sub.text = tr("UI_ALEMBIC_SUB_FMT").format({"t": RoomBits.mmss(float(al.get("time_s", 0.0)))})
	_build_threshold(acts)
	var buy := SurvivorBits.find(acts, ["alembic_buy_cauldron"])
	var collects: Array = []
	for a: Dictionary in acts:
		if a.get("id") == &"alembic_collect":
			collects.append(a)
	var stock: Dictionary = SurvivorBits.state().get("crystals", {})
	# klucz bez liczników czasu – taśma kotła nie startuje od nowa co 1/4 s; pasek i `LEFT` odświeża _tick_bars()
	var shape: Array = []
	for c: Variant in al.get("cauldrons", []):
		if c is Dictionary:
			var cd := c as Dictionary
			var sv: Variant = cd.get("survivor", {})
			shape.append([cd.get("state", ""), cd.get("result", ""),
				(sv as Dictionary).get("id", -1) if sv is Dictionary else -1])
	var key := "%s|%s|%s|%s|%s|%s|%s|%s" % [shape, al.get("max", 0), JSON.stringify(al.get("tables", {})),
		JSON.stringify(buy), JSON.stringify(collects), JSON.stringify(stock), Settings.blood_mode,
		TranslationServer.get_locale()]
	if key == _key:
		_tick_bars(al)
		return
	_key = key
	_build_kettles(al, buy, acts)
	_build_table(al.get("tables", {}))
	_build_stock(stock)


func _tick_bars(al: Dictionary) -> void:
	var list: Array = al.get("cauldrons", [])
	for i: int in _bars:
		if i < list.size() and list[i] is Dictionary:
			var c := list[i] as Dictionary
			(_bars[i][0] as ProgressBar).value = clampf(float(c.get("progress", 0.0)), 0.0, 1.0)
			(_bars[i][1] as Label).text = tr("UI_BR_LEFT_FMT").format({"t": RoomBits.mmss(float(c.get("left_s", 0.0)))})


# --- kotły ----------------------------------------------------------------------------------------------------------

func _build_kettles(al: Dictionary, buy: Dictionary, acts: Array) -> void:
	UiBits.clear(_kettles)
	_bars.clear()
	var list: Array = al.get("cauldrons", [])
	var total := mini(int(al.get("max", list.size() + (0 if buy.is_empty() else 1))), 4)
	var n := maxi(3, total)
	var w := floorf((KETTLES.size.x - 16.0 * (n - 1)) / n)
	for i in total:
		var r := Rect2(KETTLES.position.x + i * (w + 16), KETTLES.position.y, w, KETTLES.size.y)
		if i < list.size() and list[i] is Dictionary:
			_kettle(r, i, list[i], acts)
		elif i == list.size() and not buy.is_empty():
			_locked(r, i + 1, buy)
		else:
			_locked(r, i + 1, {})


func _card(r: Rect2, accent: Color) -> VBoxContainer:
	var b := J4Box.make([[Pal.INK, 3], [accent, 3]], Pal.VOID_2, 0, Vector4(10, 8, 10, 10))
	b.position = r.position
	b.size = r.size
	b.custom_minimum_size = r.size
	var col := UiBits.vbox(6)
	col.alignment = BoxContainer.ALIGNMENT_BEGIN
	b.add_child(col)
	_kettles.add_child(b)
	return col


func _kettle(r: Rect2, idx: int, c: Dictionary, acts: Array) -> void:
	var st := str(c.get("state", "idle"))
	var col := _card(r, Pal.BLOOD if st == "working" else (Pal.GRACE_DARK if st == "ready" else Pal.PANEL))
	var hold := Control.new()
	hold.custom_minimum_size = KETTLE
	hold.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var art := TextureRect.new()
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var anim := UiAnim.new()
	anim.target = art
	art.add_child(anim)
	# Q-123: taśmy Animatora – praca `alembic_work_anim`, gotowy `alembic_ready` (`_reduced` przy krwi ograniczonej)
	if st == "working":
		if not UiAssets.show_in(art, anim, UiAssets.blood_variant(&"alembic_work_anim"), KETTLE):
			UiAssets.fit(art, &"alembic_work", KETTLE)
	elif st == "ready":
		if not UiAssets.show_in(art, anim, UiAssets.blood_variant(&"alembic_ready"), KETTLE):
			UiAssets.fit(art, &"alembic_idle", KETTLE)
	else:
		UiAssets.fit(art, &"alembic_idle", KETTLE)
	hold.add_child(art)
	col.add_child(hold)
	var surv: Dictionary = c.get("survivor", {}) if c.get("survivor") is Dictionary else {}
	match st:
		"working":
			col.add_child(_c(J4Bits.label(_who(surv), &"LabelLabel", Pal.BONE)))
			var left := _c(J4Bits.label("", &"LabelLabel", Pal.BONE_SHADE))
			col.add_child(left)
			var bar := ProgressBar.new()
			bar.theme_type_variation = &"MeterBlood"
			bar.show_percentage = false
			bar.max_value = 1.0
			bar.custom_minimum_size = Vector2(r.size.x - 40, 14)
			bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
			col.add_child(bar)
			_bars[idx] = [bar, left]
			_tick_bars(SurvivorBits.alembic())
		"ready":
			var icon := _result_icon(str(c.get("result", "")))
			icon.position = Vector2(roundf((KETTLE.x - icon.size.x) * 0.5) - 30, 0)
			hold.add_child(icon)
			col.add_child(_c(J4Bits.label("%s · %s" % [tr("UI_READY"), SurvivorBits.result_text(str(c.get("result",
				"")))], &"LabelLabel", Pal.BONE)))
			var a := SurvivorBits.find(acts, ["alembic_collect"], {"cauldron": idx})
			var b := RoomBits.small_button(tr("UI_COLLECT"), true)
			b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			b.disabled = not bool(a.get("enabled", false))
			b.pressed.connect(func() -> void: SurvivorBits.decide(a))
			col.add_child(b)
		_:
			col.add_child(_c(J4Bits.label(tr("UI_EMPTY_KETTLE"), &"LabelLabel", Pal.BONE)))
			col.add_child(_c(J4Bits.label(tr("UI_DROP_SURVIVOR"), &"LabelLabel", Pal.FLESH_DARK)))


## Następny kocioł do kupienia (`3RD KETTLE`, cena w Duszach, `UNLOCK`) albo dalszy – `LOCKED`.
func _locked(r: Rect2, n: int, buy: Dictionary) -> void:
	var col := _card(r, Pal.PANEL)
	var art := UiAssets.boxed(&"alembic_locked", KETTLE)
	art.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	art.modulate = Color(1, 1, 1, 0.45)  # przygaszony zarys (ilustracja v3 – D175)
	col.add_child(art)
	col.add_child(_c(J4Bits.label(tr("UI_BR_NTH_KETTLE_FMT").format({"n": n}), &"LabelLabel",
		Pal.BONE if not buy.is_empty() else Pal.FLESH_DARK)))
	if buy.is_empty():
		col.add_child(_c(J4Bits.label(tr("UI_LOCKED"), &"LabelLabel", Pal.FLESH_DARK)))
		return
	var ok := bool(buy.get("enabled", false))
	var poor := not ok and str(buy.get("why_disabled", "")) == "no_souls"
	var price := RoomBits.price_row("souls", int((buy.get("cost", {}) as Dictionary).get("souls", 0)), &"LabelLabel",
		poor)
	price.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(price)
	var b := RoomBits.small_button(tr("UI_BR_UNLOCK"))
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.disabled = not ok
	if not ok:
		b.tooltip_text = SurvivorBits.why(buy)
	b.pressed.connect(func() -> void: SurvivorBits.decide(buy))
	col.add_child(b)


func _c(l: Label) -> Label:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _who(s: Dictionary) -> String:
	if s.is_empty():
		return ""
	var who := SurvivorBits.kind_text(s)
	var kind := tr("UI_KIND_%s" % str(s.get("kind", "common")).to_upper())
	return who if who == kind else "%s · %s" % [who, kind]


func _result_icon(res: String) -> TextureRect:
	if res in CRYSTALS:
		return UiBits.icon(StringName("icon_crystal_%s" % res), RESULT_SCALE)
	return UiBits.icon(&"icon_soul", RESULT_SCALE)


# --- Próg -----------------------------------------------------------------------------------------------------------

## Próg: 2 karty; klik → wybór, `POUR HIM IN` = `survivor_alembic` (pierwszy wolny kocioł), `LEAVE` = odznaczenie.
func _build_threshold(acts: Array) -> void:
	var list := RoomFrameV3.threshold_sorted()
	if _sel >= 0 and list.filter(func(s: Variant) -> bool: return int((s as Dictionary).get("id", -1)) == _sel) \
			.is_empty():
		_sel = -1
	var pour := SurvivorBits.survivor_action(acts, _sel, "alembic") if _sel >= 0 else {}
	var k := "%s|%d|%s|%s" % [JSON.stringify(list), _sel, JSON.stringify(pour), TranslationServer.get_locale()]
	if k == _thr_key:
		return
	_thr_key = k
	UiBits.clear(_thr)
	var col := UiBits.vbox(16)
	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t := J4Bits.label(tr("UI_THRESHOLD"), &"LabelTitle", Pal.BONE)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	head.add_child(J4Bits.label(tr("UI_BR_THR_SUB_FMT").format({"n": list.size()}), &"LabelLabel", Pal.FLESH_DARK))
	col.add_child(head)
	var cards := UiBits.hbox(14)
	cards.alignment = BoxContainer.ALIGNMENT_BEGIN
	if list.is_empty():
		cards.add_child(UiBits.label(tr("UI_THRESHOLD_EMPTY"), &"LabelBody", Pal.FLESH_DARK))
	for i in mini(list.size(), 2):
		var s: Dictionary = list[i]
		var sid := int(s.get("id", -1))
		var c := RoomFrameV3.threshold_card(s, sid == _sel, CARD_W)
		RoomBits.clickable(c, func() -> void:
			_sel = -1 if _sel == sid else sid
			_thr_key = ""
			refresh())
		cards.add_child(c)
	col.add_child(cards)
	var btns := UiBits.hbox(16)
	btns.alignment = BoxContainer.ALIGNMENT_BEGIN
	var p := Button.new()
	p.theme_type_variation = &"Button"
	p.text = tr("UI_BR_POUR")
	p.focus_mode = Control.FOCUS_NONE
	p.disabled = not bool(pour.get("enabled", false))
	if _sel >= 0 and p.disabled:
		p.tooltip_text = SurvivorBits.why(pour)
	p.pressed.connect(func() -> void:
		SurvivorBits.decide(pour)
		_sel = -1
		_thr_key = "")
	btns.add_child(p)
	var lv := Button.new()
	lv.theme_type_variation = &"ButtonSecondary"
	lv.text = tr("UI_BR_LEAVE")
	lv.focus_mode = Control.FOCUS_NONE
	lv.disabled = _sel < 0
	lv.pressed.connect(func() -> void:
		_sel = -1
		_thr_key = "")
	btns.add_child(lv)
	col.add_child(btns)
	_thr.add_child(col)


# --- WHAT COMES OUT, YOUR CRYSTALS ----------------------------------------------------------------------------------

## Rodzaj → pozycje tabeli (ikona + %), kolejność z danych; wagi 0 pomijane (Q-126).
func _build_table(table: Dictionary) -> void:
	UiBits.clear(_table)
	var col := UiBits.vbox(12)
	col.add_child(J4Bits.label(tr("UI_WHAT_COMES_OUT"), &"LabelTitle", Pal.BONE))
	for kind: String in KINDS:
		if not table.has(kind):
			continue
		var box := J4Box.make([[Pal.INK, 3], [Pal.PANEL, 2]], Pal.VOID, 0, Vector4(12, 8, 12, 8))
		var c := UiBits.vbox(8)
		c.add_child(J4Bits.label(tr("UI_KIND_%s" % kind.to_upper()), &"LabelLabel", Pal.BONE_SHADE))
		var flow := HFlowContainer.new()
		flow.add_theme_constant_override(&"h_separation", 16)
		flow.add_theme_constant_override(&"v_separation", 6)
		flow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var t: Dictionary = table[kind]
		for res: String in t:
			if roundi(float(t[res])) <= 0:
				continue
			var cell := UiBits.hbox(6)
			var ic := StringName("icon_crystal_%s" % res) if res in CRYSTALS else &"icon_soul"
			cell.add_child(UiBits.icon(ic, 2))
			cell.add_child(UiBits.label("%d%%" % roundi(float(t[res]))))
			cell.tooltip_text = tr("ALEMBIC_TABLE_ROW_FMT").format({"result": SurvivorBits.result_text(res),
				"pct": roundi(float(t[res]))})
			cell.mouse_filter = Control.MOUSE_FILTER_PASS
			flow.add_child(cell)
		c.add_child(flow)
		box.add_child(c)
		col.add_child(box)
	var note := J4Bits.label(tr("UI_ALEMBIC_NOTE"), &"LabelLabel", Pal.FLESH_DARK)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size = Vector2(TABLE.size.x - 40, 0)
	col.add_child(note)
	_table.add_child(col)


func _build_stock(stock: Dictionary) -> void:
	UiBits.clear(_stock)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 30)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t := J4Bits.label(tr("UI_YOUR_CRYSTALS"), &"LabelTitle", Pal.BONE)
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(t)
	for c: String in CRYSTALS:
		var cell := UiBits.hbox(10)
		cell.add_child(UiBits.icon(StringName("icon_crystal_%s" % c), 2))
		cell.add_child(UiBits.label(str(int(stock.get(c, 0))), &"LabelTitle"))
		row.add_child(cell)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(sp)
	var note := UiBits.label(tr("UI_ALEMBIC_CRYSTALS_NOTE"), &"LabelBody", Pal.BONE_SHADE)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size = Vector2(320, 0)
	row.add_child(note)
	_stock.add_child(row)


func has_popup() -> bool:
	return _sel >= 0


func close_popup() -> void:
	_sel = -1
	_thr_key = ""
