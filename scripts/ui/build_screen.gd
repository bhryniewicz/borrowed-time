# Budowa Maszyny – Warsztat v3 (E6, D186; wzorce Screens/shop/shop-verdict|trial|penance, flow/03-build-verdict).
# Pełny ekran 1920×1080 na własnej warstwie (CanvasLayer 2 – nad prawym panelem Piwnicy, pod podpowiedziami samouczka):
# górny pasek (`BACK TO THE CELLAR`, okruszki, Krew / Dusze / Złom / Gniazda, piasek `m:ss` – D237), lewy panel ze
# sceną kuźni wg rodziny (`workshop_scene_<rodzina>`) z tytułem `BUILD A MACHINE` (nazwa zostaje – D186) i dymkiem
# Kowala (portret `smith_face`, kwestie ROBOCZE), zakładki rodzin VERDICT / TRIAL / PENANCE (miniatura, `×n`
# zbudowanych), linia rodziny (`n/m SCHEMATICS · n BUILT`), 4 karty Maszyn rodziny (romby gniazd kryształu, koszt
# liczbami – F9; bez schematu: `NO SCHEMATIC`), panel szczegółu (ilustracja HD, opis z `preview.desc_args`, gniazda,
# koszt, `BUILD`). Bez wyboru kryształu przy budowie (D186) – kryształ osadza się na Maszynie (popup).
# Dane: akcje `build_machine` z available_actions (cost, enabled, why_disabled, preview), definicje z DB (karty bez
# schematu), `run.machines` (liczniki). D237: ekran nie pauzuje piasku – licznik `m:ss` odświeżany w `_process`;
# ekran tylko pokazuje i woła decide. Nic nie liczy.
# Schematy (17.12.2026, „po coś te schematy są”): linia rodziny eksponuje postęp `SCHEMATICS n/m` + odnośnik
# `DRAFTING TABLE ›`; karta Maszyny bez schematu – stan schematu (`SchemBits.status_text` z `run.schematics.nodes[]`)
# i `GET SCHEMATIC ›`; panel szczegółu – cena schematu i przycisk `GET SCHEMATIC ›`. Przejście: `decide(close_screen)`
# → `decide(open_drafting {schematic})` (open_drafting wymaga pustego stosu ekranów); węzeł Maszyny zaznaczony na Stole
# z `screen_opened.schematic`.
class_name BuildScreen
extends Control

signal close_requested

const FAMS: Array[StringName] = [&"verdict", &"trial", &"penance"]
## Miniatura zakładki rodziny (jak wzorzec v3: Żelazna Dziewica, Obroża Zegarowa, Klatka Hańby).
const TAB_ART := {&"verdict": &"iron_maiden", &"trial": &"clock_collar", &"penance": &"cage_of_shame"}
const LEFT := Rect2(30, 116, 780, 936)
const TABS := Rect2(838, 110, 1052, 106)
const LINE_Y := 236
const LIST := Rect2(845, 288, 492, 764)
const CARD_H := 176
const DETAIL := Rect2(1365, 288, 525, 764)
const RHOMB := 28
const HD_ART := 288.0  # px ekranu ilustracji w panelu szczegółu

var focus := &""

var _family := &""
var _root: Control
var _scene: TextureRect
var _bar: TabTopBar
var _tabs: HBoxContainer
var _line: HBoxContainer
var _list: VBoxContainer
var _detail: PanelContainer
var _smith_text: Label
var _slots_tag: Label
var _built: Dictionary = {}
var _acts: Dictionary = {}  # machine id → akcja build_machine
var _schem: Dictionary = {}  # machine id → węzeł schematu (`run.schematics.nodes[]`)


func setup(args: Dictionary) -> void:
	focus = StringName(str(args.get("machine", "")))


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var layer := CanvasLayer.new()
	layer.layer = 2
	add_child(layer)
	var full := Control.new()
	full.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	full.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(full)
	var bg := ColorRect.new()
	bg.color = Pal.VOID
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	full.add_child(bg)
	_root = Control.new()  # treść 1920×1080; Z01: na cały ekran – ScreenFit rozkłada nadwyżkę (aspect expand)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	full.add_child(_root)
	_bar = TabTopBar.new(12)  # D237: piasek płynie – licznik `m:ss` w pasku odświeża się sam
	_bar.back_pressed.connect(func() -> void: close_requested.emit())
	_root.add_child(_bar)
	_root.add_child(_left_panel())
	_tabs = UiBits.hbox(16)
	_tabs.position = TABS.position
	_tabs.size = TABS.size
	_root.add_child(_tabs)
	_line = UiBits.hbox(14)
	_line.alignment = BoxContainer.ALIGNMENT_BEGIN
	_line.position = Vector2(TABS.position.x + 8, LINE_Y)
	_line.size = Vector2(TABS.size.x - 8, 32)
	_root.add_child(_line)
	_list = UiBits.vbox(20)
	_list.position = LIST.position
	_list.size = LIST.size
	_root.add_child(_list)
	TutorialHint.tag(_list, "build_list")  # samouczek modalny (D250)
	_detail = PanelContainer.new()
	_detail.position = DETAIL.position
	_detail.size = DETAIL.size
	_detail.custom_minimum_size = DETAIL.size
	_detail.clip_contents = true
	_detail.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(_detail)
	TutorialHint.tag(_detail, "build_detail")  # samouczek modalny (D250)
	EventBus.currency_changed.connect(_on_any)
	EventBus.machine_built.connect(_on_any)
	EventBus.machine_dismantled.connect(_on_any)
	EventBus.settings_changed.connect(_on_any)
	refresh()
	ScreenFit.attach(_root)  # Z01: projekt 1920×1080 na wyższym / szerszym ekranie (aspect=expand)


func _on_any(_p: Dictionary) -> void:
	refresh()


# --- dane ---------------------------------------------------------------------------------------------------------

func _read() -> void:
	_built.clear()
	var snap := Run.snapshot() if Run.is_alive else {}
	for m: Dictionary in snap.get("machines", []):
		_built[str(m["def"])] = int(_built.get(str(m["def"]), 0)) + 1
	_schem.clear()
	for n: Dictionary in (snap.get("schematics", {}) as Dictionary).get("nodes", []):
		if str(n.get("machine", "")) != "":
			_schem[StringName(str(n["machine"]))] = n
	_acts.clear()
	for a: Dictionary in GameAPI.available_actions():
		if a["id"] == &"build_machine":
			_acts[StringName(str(a["params"]["machine"]))] = a


## Definicje rodziny: tier rosnąco, potem id (stała kolejność kart).
func _defs(fam: StringName) -> Array:
	var out: Array = DB.machines_by_family(fam).duplicate()
	out.sort_custom(func(x: MachineDef, y: MachineDef) -> bool:
		return x.tier < y.tier if x.tier != y.tier else String(x.id) < String(y.id))
	return out


func _fam_built(fam: StringName) -> int:
	var n := 0
	for d: MachineDef in DB.machines_by_family(fam):
		n += int(_built.get(String(d.id), 0))
	return n


func refresh() -> void:
	_read()
	if focus != &"" and DB.machine(focus) != null:
		_family = (DB.machine(focus) as MachineDef).family
	if _family == &"":
		_family = &"verdict"
		for f: StringName in FAMS:
			if _fam_has_action(f):
				_family = f
				break
	var defs := _defs(_family)
	if focus == &"" or (DB.machine(focus) as MachineDef).family != _family:
		focus = &""
		for d: MachineDef in defs:
			if _acts.has(d.id):
				focus = d.id
				break
		if focus == &"" and not defs.is_empty():
			focus = (defs[0] as MachineDef).id
	_scene_art()
	_fill_top()
	_fill_tabs()
	_fill_line(defs)
	UiBits.clear(_list)
	for d: MachineDef in defs:
		var card := _card(d)
		TutorialHint.tag(card, "build_machine_card")  # samouczek modalny (D250): pierwsza karta Maszyny na liście
		_list.add_child(card)
	_fill_detail(DB.machine(focus) as MachineDef)
	_smith_text.text = _smith_line()


func _fam_has_action(f: StringName) -> bool:
	for id: StringName in _acts:
		var d := DB.machine(id) as MachineDef
		if d != null and d.family == f:
			return true
	return false


# --- górny pasek (TabTopBar) ---------------------------------------------------------------------------------------

func _fill_top() -> void:
	_bar.begin()
	_bar.note(tr("UI_BUILD_CRUMB_FMT").format({"fam": tr("UI_FAMILY_%s" % String(_family).to_upper())}), Pal.FLESH,
		true)
	_bar.spacer()
	var snap := Run.snapshot()
	_bar.res(&"icon_blood", int(snap.get("blood", 0)))
	_bar.res(&"icon_soul", int(snap.get("souls", 0)))
	_bar.res(&"icon_scrap", int(snap.get("scrap", 0)))
	_bar.slots(true)
	_bar.time_pill()


# --- lewy panel: kuźnia + Kowal -----------------------------------------------------------------------------------

func _left_panel() -> Control:
	var p := Panel.new()
	p.position = LEFT.position
	p.size = LEFT.size
	p.clip_contents = true
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override(&"panel", SchemBits.flat(Pal.VOID_2, 0))
	_scene = TextureRect.new()
	_scene.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(_scene)
	var frame := Panel.new()  # rama 4 px `ink` + wewnętrzna `panel` nad ilustracją
	frame.size = LEFT.size
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fsb := StyleBoxFlat.new()
	fsb.draw_center = false
	fsb.set_border_width_all(4)
	fsb.border_color = Pal.PANEL
	frame.add_theme_stylebox_override(&"panel", fsb)
	p.add_child(frame)
	var title := UiBits.label(tr("UI_BUILD_TITLE"), &"LabelTimer")
	title.position = Vector2(30, 26)
	p.add_child(title)
	var tags := UiBits.hbox(12)
	tags.position = Vector2(26, 100)
	var t1 := SchemBits.box(Pal.VOID, 0, Vector4(10, 4, 10, 4))
	t1.add_child(UiBits.label(tr("UI_BUILD_SUB"), &"LabelLabel"))
	tags.add_child(t1)
	var t2 := SchemBits.box(Pal.SCAB, 0, Vector4(10, 4, 10, 4))
	var t2r := UiBits.hbox(8)
	t2r.add_child(UiBits.icon(&"icon_slot", 1))
	_slots_tag = UiBits.label("", &"LabelLabel")
	t2r.add_child(_slots_tag)
	TutorialHint.tag(_slots_tag, "build_slots")  # samouczek modalny (D250)
	t2.add_child(t2r)
	tags.add_child(t2)
	p.add_child(tags)
	var say := SchemBits.box(Pal.VOID, 2, Vector4(16, 12, 16, 12), Pal.BLOOD)  # dymek Kowala (wzorzec: rama `blood`)
	say.position = Vector2(16, LEFT.size.y - 108)
	say.custom_minimum_size = Vector2(LEFT.size.x - 32, 92)
	say.size = say.custom_minimum_size
	var row := UiBits.hbox(16)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	var face := SchemBits.box(Pal.VOID_2, 2, Vector4.ZERO, Pal.PANEL)
	face.add_child(UiAssets.boxed(&"smith_face", Vector2(64, 64)))
	row.add_child(face)
	var col := UiBits.vbox(4)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(UiBits.label(tr("UI_SMITH_WHO"), &"LabelLabel", Pal.FLESH))
	_smith_text = UiBits.label("", &"LabelBody")
	_smith_text.autowrap_mode = TextServer.AUTOWRAP_WORD
	_smith_text.custom_minimum_size = Vector2(LEFT.size.x - 160, 0)
	col.add_child(_smith_text)
	row.add_child(col)
	say.add_child(row)
	p.add_child(say)
	return p


func _scene_art() -> void:
	var id := StringName("workshop_scene_%s" % _family)
	UiAssets.set_sprite(_scene, id)
	# kadr jak wzorzec: szerokość panelu, góra ilustracji (kuźnia i Kowal) – reszta przycięta
	var ts := Vector2(_scene.texture.get_size())
	var w := LEFT.size.x
	_scene.custom_minimum_size = (Vector2(w, w * ts.y / maxf(1.0, ts.x))).round()
	_scene.size = _scene.custom_minimum_size
	_scene.position = Vector2(0, roundf(LEFT.size.y - _scene.size.y) * 0.5)
	_slots_tag.text = tr("UI_BUILD_SLOTS_FMT").format({"used": Run.slots_used, "total": Run.slots_total})


## Kwestia Kowala (ROBOCZE): stan wybranej Maszyny, inaczej zdanie rodziny.
func _smith_line() -> String:
	if not _acts.has(focus):
		return tr("UI_SMITH_SAY_LOCKED")
	var why := str((_acts[focus] as Dictionary).get("why_disabled", ""))
	match why:
		"no_slots", "no_place":
			return tr("UI_SMITH_SAY_NO_SLOTS")
		"no_scrap":
			return tr("UI_SMITH_SAY_NO_SCRAP")
		"no_blood", "no_souls", "no_sand":
			return tr("UI_SMITH_SAY_POOR")
	return tr("UI_SMITH_SAY_%s" % String(_family).to_upper())


# --- zakładki rodzin ----------------------------------------------------------------------------------------------

func _fill_tabs() -> void:
	UiBits.clear(_tabs)
	for f: StringName in FAMS:
		_tabs.add_child(_tab(f))


func _tab(f: StringName) -> Control:
	var on := f == _family
	var col: Color = Pal.FAMILY_FRAME.get(f, Pal.PANEL)
	var p := SchemBits.box(Pal.VOID_2, 4 if on else 3, Vector4(12, 6, 12, 6) if on else Vector4(0, 6, 12, 6),
		col if on else Pal.INK)
	p.custom_minimum_size = Vector2(340, TABS.size.y)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := UiBits.hbox(18)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	if not on:  # nieaktywna: pasek koloru rodziny przy lewej krawędzi (wzorzec)
		var strip := ColorRect.new()
		strip.color = col
		strip.custom_minimum_size = Vector2(6, 0)
		strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(strip)
	var art := Control.new()
	art.custom_minimum_size = Vector2(96, 90)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var d := DB.machine(TAB_ART[f]) as MachineDef
	if d != null:
		var r := UiAssets.boxed(d.art_id, Vector2(96, 90))
		art.add_child(r)
	var badge := _badge("×%d" % _fam_built(f))
	badge.position = Vector2(60, 64)
	art.add_child(badge)
	row.add_child(art)
	var tc := UiBits.vbox(2)
	tc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tc.add_child(UiBits.label(tr("UI_FAMILY_%s" % String(f).to_upper()), &"LabelPlaque",
		Pal.BONE if on else Pal.BONE_SHADE))
	tc.add_child(UiBits.label(tr("UI_BUILD_FAM_SUB_%s" % String(f).to_upper()), &"LabelLabel",
		Pal.FLESH if on else Pal.FLESH_DARK))
	row.add_child(tc)
	p.add_child(row)
	RoomBits.clickable(p, func() -> void:
		_family = f
		focus = &""
		refresh())
	return p


## Plakietka `×n` (ramka `bone-shade`, tło `void`).
func _badge(text: String) -> PanelContainer:
	var b := SchemBits.box(Pal.VOID, 2, Vector4(6, 0, 6, 0), Pal.BONE_SHADE)
	b.add_child(UiBits.label(text, &"LabelLabel"))
	return b


func _fill_line(defs: Array) -> void:
	UiBits.clear(_line)
	var dot := SchemBits.fam_dot(String(_family), 10, 0)
	_line.add_child(dot)
	_line.add_child(UiBits.label(tr("UI_FAMILY_%s" % String(_family).to_upper()), &"LabelTitle"))
	_line.add_child(UiBits.label(tr("UI_BUILD_FAM_LINE_%s" % String(_family).to_upper()), &"LabelBody", Pal.BONE_SHADE))
	var rule := ColorRect.new()
	rule.color = Pal.PANEL
	rule.custom_minimum_size = Vector2(0, 2)
	rule.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rule.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_line.add_child(rule)
	var have := 0
	for d: MachineDef in defs:
		if _acts.has(d.id):
			have += 1
	# postęp schematów wyeksponowany: plakietka `SCHEMATICS n/m` (liczba 24 px), obok `· n BUILT` i odnośnik do Stołu
	var sb := SchemBits.box(Pal.VOID, 2, Vector4(10, 0, 10, 0), Pal.BONE_SHADE)
	var sr := UiBits.hbox(10)
	sr.add_child(UiBits.label(tr("UI_BUILD_SCHEM_WORD"), &"LabelLabel", Pal.FLESH))
	sr.add_child(UiBits.label("%d/%d" % [have, defs.size()], &"LabelTitle", Pal.BONE))
	sb.add_child(sr)
	sb.tooltip_text = tr("UI_BUILD_TO_DRAFTING_TIP")
	sb.mouse_filter = Control.MOUSE_FILTER_PASS
	_line.add_child(sb)
	_line.add_child(UiBits.label(tr("UI_BUILD_BUILT_FMT").format({"n": _fam_built(_family)}), &"LabelLabel",
		Pal.FLESH))
	_line.add_child(_link(tr("UI_BUILD_TO_DRAFTING"), {}))


## Odnośnik do Stołu kreślarskiego (plakietka `void`, ramka `bone-shade`, tekst `bone`); `n` – węzeł do zaznaczenia.
func _link(text: String, n: Dictionary) -> PanelContainer:
	var c := SchemBits.box(Pal.VOID, 2, Vector4(10, 2, 10, 2), Pal.BONE_SHADE)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	c.add_child(UiBits.label(text, &"LabelLabel", Pal.BONE))
	c.tooltip_text = tr("UI_BUILD_TO_DRAFTING_TIP")
	RoomBits.clickable(c, _go_schematic.bind(n))
	return c


## Węzeł schematu da się zdobyć na Stole (jest, niekupiony, nie legendarny).
func _can_get(n: Dictionary) -> bool:
	var st := str(n.get("state", ""))
	return not n.is_empty() and st != "bought" and st != "legendary_locked" and not bool(n.get("legendary", false))


## Warsztat → Stół kreślarski: zamknięcie Warsztatu i otwarcie Stołu akcjami gry (open_drafting wymaga pustego stosu).
func _go_schematic(n: Dictionary) -> void:
	var r := GameAPI.decide({"id": "close_screen", "params": {}})
	if bool(r.get("ok", false)):
		GameAPI.decide({"id": "open_drafting", "params": {"schematic": str(n.get("id", ""))}})


# --- karty Maszyn -------------------------------------------------------------------------------------------------

func _card(d: MachineDef) -> Control:
	var a: Dictionary = _acts.get(d.id, {})
	var locked := a.is_empty()
	var on := d.id == focus
	var fam_col: Color = Pal.FAMILY_FRAME.get(d.family, Pal.PANEL)
	var p := SchemBits.box(Pal.VOID_2, 4 if on else 3, Vector4(10, 10, 12, 10), fam_col if on else Pal.INK)
	p.custom_minimum_size = Vector2(LIST.size.x, CARD_H)
	var row := UiBits.hbox(16)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	var art := SchemBits.box(Pal.VOID, 2, Vector4.ZERO, Pal.PANEL)
	art.custom_minimum_size = Vector2(136, 150)
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(132, 146)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var r := UiAssets.boxed(d.art_id, Vector2(124, 124))
	r.position = Vector2(4, 8)
	if locked:  # bez schematu: sylwetka przygaszona (wzorzec – ciemna bryła)
		r.modulate = Color(Pal.PANEL, 1.0)
	holder.add_child(r)
	var badge := _badge("×%d" % int(_built.get(String(d.id), 0)))
	badge.position = Vector2(92, 116)
	holder.add_child(badge)
	art.add_child(holder)
	row.add_child(art)
	var col := UiBits.vbox(6)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var head := UiBits.hbox(8)
	head.alignment = BoxContainer.ALIGNMENT_BEGIN
	head.add_child(_tier_tag(d))
	if d.loot_bonus_pct > 0.0:  # Z09 (D218): stała premia Maszyny (0–1) zamiast grzechu
		var s := SchemBits.box(Pal.VOID, 2, Vector4(8, 2, 8, 2), Pal.BONE_SHADE)
		var pct := roundi(d.loot_bonus_pct * 100.0)
		s.add_child(UiBits.label(tr("UI_LOOT_BONUS_FMT").format({"n": pct}), &"LabelLabel"))
		head.add_child(s)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(sp)
	head.add_child(_rhombs(d.crystal_slots, locked))
	col.add_child(head)
	col.add_child(UiBits.label(tr(d.name_key), &"LabelTitle", Pal.FLESH_DARK if locked else Pal.BONE))
	var why := str(a.get("why_disabled", ""))
	var bits: Array[String] = [tr("UI_CYCLE_FMT").format({"s": TextFmt.fmt(d.work_time_s, "num")}),
		SchemBits.slots_text(d.slot_size)]
	if d.series_size > 1:
		bits.append(tr("UI_SCHEM_SERIES_FMT").format({"n": d.series_size}))
	var line := UiBits.hbox(0)
	line.alignment = BoxContainer.ALIGNMENT_BEGIN
	line.add_child(UiBits.label(" · ".join(bits), &"LabelLabel", Pal.FLESH))
	if why == "no_slots" or why == "no_place":
		line.add_child(UiBits.label(" · " + tr("UI_BUILD_NEEDS_SLOTS_FMT").format({"n": d.slot_size}), &"LabelAlarm"))
	col.add_child(line)
	var sp2 := Control.new()
	sp2.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sp2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(sp2)
	if locked:  # bez schematu: stan schematu ze Stołu + odnośnik `GET SCHEMATIC ›`
		var n: Dictionary = _schem.get(d.id, {})
		var st := tr("UI_NO_SCHEMATIC") if n.is_empty() \
			else tr("UI_BUILD_SCHEM_STATUS_FMT").format({"st": SchemBits.status_text(n)})
		col.add_child(UiBits.label(st, &"LabelLabel", Pal.FLESH))
		if _can_get(n):
			col.add_child(_link(tr("UI_BUILD_GET_SCHEM"), n))
	else:
		col.add_child(_cost_chips(a))
	row.add_child(col)
	p.add_child(row)
	RoomBits.clickable(p, func() -> void:
		focus = d.id
		refresh())
	return p


## Plakietka rodziny i tieru (`VERDICT II`): tło w kolorze rodziny, tekst `void` na jasnych, `bone` na Wyroku.
func _tier_tag(d: MachineDef) -> PanelContainer:
	var col: Color = Pal.FAMILY_FRAME.get(d.family, Pal.PANEL)
	var t := SchemBits.box(col, 2, Vector4(8, 2, 8, 2), Pal.INK)
	t.add_child(UiBits.label("%s %s" % [tr("UI_FAMILY_%s" % String(d.family).to_upper()), tr("UI_TIER_%d" % d.tier)],
		&"LabelLabel", Pal.BONE if d.family == &"verdict" else Pal.VOID))
	return t


## Romby gniazd kryształu (wzorzec v3): `n` gniazd Maszyny – obrys `bone-shade` na `void`; bez gniazda – brak rombu.
func _rhombs(n: int, dim: bool) -> Control:
	var row := UiBits.hbox(6)
	for i in n:
		var r := Rhomb.new()
		r.custom_minimum_size = Vector2(RHOMB, RHOMB)
		r.edge = Pal.FLESH_DARK if dim else Pal.BONE_SHADE
		r.tooltip_text = tr("UI_SCHEM_CRYSTAL_SLOT")
		row.add_child(r)
	return row


## Koszt na karcie: plakietki `SchemBits.cost_chips` (małe – ikona ×1, Silkscreen 16; brak środków → `alarm`, F9).
func _cost_chips(a: Dictionary) -> HBoxContainer:
	return SchemBits.cost_chips(a.get("cost", {}), str(a.get("why_disabled", "")), false)


# --- panel szczegółu ----------------------------------------------------------------------------------------------

func _fill_detail(d: MachineDef) -> void:
	UiBits.clear(_detail)
	if d == null:
		return
	var a: Dictionary = _acts.get(d.id, {})
	var fam_col: Color = Pal.FAMILY_FRAME.get(d.family, Pal.PANEL)
	_detail.add_theme_stylebox_override(&"panel", SchemBits.flat(Pal.VOID_2, 4, Vector4(16, 16, 16, 16), fam_col))
	var col := UiBits.vbox(12)
	_detail.add_child(col)
	var stage := Panel.new()  # ilustracja Maszyny na ciemnym tle z plakietkami
	stage.custom_minimum_size = Vector2(0, 304)
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_theme_stylebox_override(&"panel", SchemBits.flat(Pal.VOID, 3, Vector4.ZERO, Pal.INK))
	var art := _hd_art(d)
	art.position = Vector2(roundf((DETAIL.size.x - 32 - art.size.x) * 0.5), roundf((304 - art.size.y) * 0.5) + 6)
	if a.is_empty():
		art.modulate = Color(Pal.PANEL, 1.0)
	stage.add_child(art)
	var tt := _tier_tag(d)
	tt.position = Vector2(14, 14)
	stage.add_child(tt)
	var own := SchemBits.box(Pal.VOID_2, 2, Vector4(10, 4, 10, 4), Pal.PANEL)
	own.add_child(UiBits.label(tr("UI_BUILD_OWNED_FMT").format({"n": int(_built.get(String(d.id), 0))}), &"LabelLabel"))
	stage.add_child(own)
	own.reset_size()
	own.position = Vector2(DETAIL.size.x - 32 - 14 - own.get_combined_minimum_size().x, 14)
	col.add_child(stage)
	var name_l := UiBits.label(tr(d.name_key), &"LabelPlaque")
	name_l.add_theme_font_size_override(&"font_size", 40)
	name_l.uppercase = true
	col.add_child(name_l)
	var prev: Dictionary = a.get("preview", {})
	# bez `preview.desc_args` – liczby ze specyfikacji Maszyny przez TextFmt (nie surowe `["@loot_mult", "mult"]`)
	var text := tr(d.desc_key).format(prev["desc_args"]) if prev.has("desc_args") \
		else TextFmt.desc(d.desc_key, d.desc_args, d)
	if d.rule_key != "":
		text += " " + TextFmt.text(d, "rule_key")
	var desc := UiBits.label(text, &"LabelBody", Pal.BONE_SHADE)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD
	desc.custom_minimum_size = Vector2(DETAIL.size.x - 40, 0)
	col.add_child(desc)
	var chips := HFlowContainer.new()
	chips.add_theme_constant_override(&"h_separation", 8)
	chips.add_theme_constant_override(&"v_separation", 8)
	chips.add_child(SchemBits.text_chip(tr("UI_BUILD_FAM_SUB_%s" % String(d.family).to_upper()), fam_col, null))
	chips.add_child(SchemBits.text_chip(tr("UI_CYCLE_FMT").format({"s": TextFmt.fmt(d.work_time_s, "num")}),
		Pal.PANEL, null))
	chips.add_child(SchemBits.text_chip(SchemBits.slots_text(d.slot_size), Pal.PANEL, null))
	if d.series_size > 1:
		chips.add_child(SchemBits.text_chip(tr("UI_SCHEM_SERIES_FMT").format({"n": d.series_size}), Pal.PANEL, null))
	col.add_child(chips)
	var sock := UiBits.hbox(10)
	sock.alignment = BoxContainer.ALIGNMENT_BEGIN
	if d.crystal_slots > 0:
		sock.add_child(UiBits.label(tr("UI_BUILD_SOCKETS_FMT").format({"n": d.crystal_slots}), &"LabelLabel", Pal.FLESH))
		sock.add_child(_rhombs(d.crystal_slots, a.is_empty()))
		col.add_child(sock)
		if not a.is_empty():  # bez schematu miejsce na cenę schematu i `GET SCHEMATIC ›` (po co schemat – mówi Kowal)
			var hint := UiBits.label(tr("UI_BUILD_SOCKET_HINT"), &"LabelLabel", Pal.FLESH_DARK)
			hint.autowrap_mode = TextServer.AUTOWRAP_WORD
			hint.custom_minimum_size = Vector2(DETAIL.size.x - 40, 0)
			col.add_child(hint)
	else:
		sock.add_child(UiBits.label(tr("UI_NO_CRYSTAL_SLOT"), &"LabelLabel", Pal.FLESH_DARK))
		col.add_child(sock)
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(sp)
	col.add_child(_buy_row(a, _schem.get(d.id, {})))


## Ilustracja w panelu: HD 576 (`machine_hd_<id>`, gdy jest) albo `machine_*` w kadrze 288 px.
func _hd_art(d: MachineDef) -> TextureRect:
	var hd := StringName("machine_hd_%s" % d.id)
	if UiAssets.has_file(hd):
		return UiAssets.boxed(hd, Vector2(HD_ART, HD_ART))
	return UiAssets.boxed(d.art_id, Vector2(HD_ART, HD_ART))


func _buy_row(a: Dictionary, n: Dictionary = {}) -> Control:
	if a.is_empty():
		return _schem_row(n)
	var row := UiBits.hbox(16)
	var box := SchemBits.box(Pal.VOID, 3, Vector4(10, 10, 10, 10), Pal.INK)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var bc := UiBits.vbox(8)
	var hd := UiBits.hbox(12)
	var c := UiBits.label(tr("UI_COST"), &"LabelLabel", Pal.FLESH)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hd.add_child(c)
	hd.add_child(UiBits.label(tr("HUD_LIST_SLOTS").format({"used": Run.slots_used, "total": Run.slots_total}),
		&"LabelLabel", Pal.FLESH))
	bc.add_child(hd)
	if a.is_empty():
		bc.add_child(UiBits.label(tr("UI_NO_SCHEMATIC"), &"LabelLabel", Pal.FLESH_DARK))
	else:
		bc.add_child(_cost_chips(a))
	box.add_child(bc)
	row.add_child(box)
	TutorialHint.tag(box, "build_cost")  # samouczek modalny (D250)
	var ok := not a.is_empty() and bool(a.get("enabled", false))
	var b := PlaqueButton.make(tr("UI_BUILD") if ok else (tr("UI_NO_SCHEMATIC_SHORT") if a.is_empty()
		else MachineRow.why_text(a)), Vector2(150, 64), ok)
	TutorialHint.tag(b, "build_confirm")
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.disabled = not ok
	b.pressed.connect(_on_build.bind(a))
	row.add_child(b)
	return row


## Maszyna bez schematu: `SCHEMATIC COST` (cena węzła – liczby ze snapshotu, F9; poza tierem I – stan: cel / zamknięty)
## i `GET SCHEMATIC ›` → Stół kreślarski z zaznaczonym węzłem.
func _schem_row(n: Dictionary) -> Control:
	var out := UiBits.vbox(10)
	var box := SchemBits.box(Pal.VOID, 3, Vector4(10, 6, 10, 6), Pal.INK)
	var bc := UiBits.hbox(12)
	bc.alignment = BoxContainer.ALIGNMENT_BEGIN
	var avail := str(n.get("state", "")) == "available"
	bc.add_child(UiBits.label(tr("UI_SCHEM_COST" if avail else "UI_SCHEM_SCHEMATIC"), &"LabelLabel", Pal.FLESH))
	if avail:
		var price: Dictionary = (n.get("price", {}) as Dictionary).duplicate()
		price["crystal_any"] = int(price.get("crystals", 0))
		var chips := _cost_chips({"cost": price, "why_disabled": str(n.get("why", ""))})
		if chips.get_child_count() == 0:
			chips.add_child(SchemBits.text_chip(tr("UI_PRICE_FREE"), Pal.PANEL, null))
		bc.add_child(chips)
	else:
		bc.add_child(UiBits.label(tr("UI_NO_SCHEMATIC") if n.is_empty() else SchemBits.status_text(n), &"LabelLabel",
			Pal.BONE_SHADE))
	box.add_child(bc)
	out.add_child(box)
	TutorialHint.tag(box, "build_cost")  # samouczek modalny (D250)
	var ok := _can_get(n)
	var b := PlaqueButton.make(tr("UI_BUILD_GET_SCHEM") if ok else tr("UI_NO_SCHEMATIC_SHORT"), Vector2(0, 64), ok)
	TutorialHint.tag(b, "build_confirm")
	b.focus_mode = Control.FOCUS_NONE
	b.disabled = not ok
	b.tooltip_text = tr("UI_BUILD_TO_DRAFTING_TIP")
	b.pressed.connect(_go_schematic.bind(n))
	out.add_child(b)
	return out


func _on_build(a: Dictionary) -> void:
	if SchemBits.build_machine(a):
		close_requested.emit()
	else:
		refresh()


## Romb gniazda kryształu: kwadrat obrócony o 45° rysowany wielokątem (krawędź 2 px, bez AA).
class Rhomb extends Control:
	var edge: Color = Pal.BONE_SHADE
	var fill: Color = Pal.VOID

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_PASS

	func _draw() -> void:
		var s := size
		var c := s * 0.5
		var outer := PackedVector2Array([Vector2(c.x, 0), Vector2(s.x, c.y), Vector2(c.x, s.y), Vector2(0, c.y)])
		draw_colored_polygon(outer, Pal.INK)
		var k := 3.0
		var mid := PackedVector2Array([Vector2(c.x, k), Vector2(s.x - k, c.y), Vector2(c.x, s.y - k), Vector2(k, c.y)])
		draw_colored_polygon(mid, edge)
		var j := 6.0
		var inner := PackedVector2Array([Vector2(c.x, j), Vector2(s.x - j, c.y), Vector2(c.x, s.y - j), Vector2(j, c.y)])
		draw_colored_polygon(inner, fill)
