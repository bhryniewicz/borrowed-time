# MachinesScreen – zakładka MASZYNY prawego panelu (17.12.2026; 21.12.2026 decyzja autora: stary układ w całości –
# półki z Maszynami, karta-pergamin z BUDUJ – na NOWYM tle hali Maszyn, bez górnego paska zasobów; schematów się nie
# kupuje – wypadają tylko z bonusu na automacie bębnowym).
# Pole gry (x 0 … 1920 − SidePanelJ4.frame_width(); prawy panel zostaje widoczny i klikalny, ikona MASZYN w nim
# w stanie aktywnym – PanelTabs) na warstwie zakładek PanelTabs (bez własnej CanvasLayer).
#
# Układ (px pola ≈ 1401×1080):
# - tło: `machines_room_bg` (mglista hala z kotłami, prasą i sztandarami; art/v3/gen_machines_bg.py) na całe pole,
#   pod półkami i kartą miękkie przyciemnienie (tarcze `void-deep`, bez płaskich paneli) – czytelność podpisów;
# - sztandar nazwy ekranu (ScreenBanner, lewy górny róg);
# - lewa kolumna (x 24…824): trzy kamienne półki-rodziny (VERDICT / TRIAL / PENANCE) – nagłówek rodziny z liczbą
#   schematów (`SCHEMATICS n/4` + 4 pipsy) i `BUILT ×n`; na półce 4 Maszyny jak eksponaty (TabBackdrop.Prop: obrys
#   `void`, światło krawędzi, cień rzucony i kontaktowy), pod nimi nazwa i stan (gotowa / powód blokady / zamknięta –
#   sylwetka + kłódka);
# - prawa kolumna (x 852…): wybrana Maszyna ×2 na postumencie w plamie światła i karta-pergamin (`schem_parchment`,
#   tusz: nazwa, linia rodziny, opis, stan schematu, koszt budowy liczbami – F9, przycisk BUILD). Bez schematu:
#   pieczęć `NO SCHEMATIC`, zdanie „schemat wypada z bonusu na automacie” i zablokowany przycisk – bez odesłania
#   do sklepu.
#
# Dane (tylko odczyt): `GameAPI.available_actions()` – `build_machine` (cost, enabled, why_disabled, preview),
# `Run.snapshot()` – `machines` (liczniki), `schematics.nodes[]` (stan schematu); definicje z DB. Akcje (decide):
# `build_machine`, `schematics_mark_seen`. Nic nie liczy.
# Odświeżanie: zdarzenia EventBus (`TabBits.EVENTS`) + rzadki zegar RARE_S, gdy któryś koszt jest w piasku.
# Nowy schemat (`nodes[].new`): biało-kościane światło z góry nad eksponatem z oddechem i romb `bone`; obejrzany
# (`schematics_mark_seen`) po najechaniu albo kliknięciu, pozostałe przy wyjściu; „Ogranicz ruch” – bez oddechu.
# API (kontrakt zakładki PanelTabs): `setup({"machine": id})` (opcjonalnie – ta Maszyna wybrana), sygnały
# `close_requested` (Esc / `close()`), `tab_requested(id, args)` (kontrakt PanelTabs; ten ekran go nie używa);
# dla sond i testów: `hover(id)`, `press(id)` (klik eksponatu = wybór), `can_build(id)`, `machine_rect(id)`.
class_name MachinesScreen
extends Control

signal close_requested
@warning_ignore("unused_signal")
signal tab_requested(id: StringName, args: Dictionary)

const FAMS: Array[StringName] = [&"verdict", &"trial", &"penance"]
const BG_ID := &"machines_room_bg"
const MARGIN := 24
const TOP_Y := 24  # tabliczki nad sceną wybranej Maszyny (bez górnego paska)
const SHELF := Rect2(24, 136, 800, 300)  # pierwsza półka (pod sztandarem); kolejne co ROW_STEP
const ROW_STEP := 304
const COL_STEP := 198
const EXHIBIT := 128.0  # Maszyna na półce (×1)
const FEET_Y := 212  # stopy Maszyny względem góry półki
const SINK := 12  # przezroczysty margines pod bryłą Maszyny – stopy wchodzą w wierzch półki
const PLINTH_H := 34
const DETAIL_X := 852
const BIG := 256.0  # wybrana Maszyna (×2)
const STAGE_FEET_Y := 392
const CARD_Y := 432
const CARD_PAD := Vector4(44, 34, 44, 30)
const RARE_S := 1.0
## przyciemnienie tła pod kolumnami (siła tarczy `void-deep`)
const DIM_A := 0.42
## światło nowego schematu: oddech (okres s, amplituda), gaśnięcie po obejrzeniu (s)
const NEW_BREATH := Vector2(2.4, 0.22)
const NEW_FADE_S := 0.6
## najechanie zaraz po wejściu (kursor już nad pozycją) nie oznacza obejrzenia – gracz ma najpierw zobaczyć światło
const NEW_GRACE_S := 1.0

var focus := &""

var _field: Control
var _props: Control
var _ui: Control
var _marks: _Marks
var _glow: _Glow
var _card: Control
var _card_body: VBoxContainer
var _hits: Dictionary = {}  # machine id → Rect2 (px pola)
var _stage: Array[Node] = []
var _built: Dictionary = {}
var _acts: Dictionary = {}  # machine id → akcja build_machine
var _schem: Dictionary = {}  # machine id → węzeł `run.schematics.nodes[]`
var _sig := ""
var _rare := 0.0
var _dirty := false
var _hover := &""
var _new: Dictionary = {}  # machine id → schematic id (nowy, nieobejrzany)
var _new_fade: Dictionary = {}  # machine id → s do zgaszenia światła (po oznaczeniu jako obejrzane)
var _nt := 0.0


func setup(args: Dictionary) -> void:
	var m := StringName(str(args.get("machine", "")))
	if DB.machine(m) != null:
		focus = m


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_field = Control.new()
	_field.name = "Field"
	_field.mouse_filter = Control.MOUSE_FILTER_STOP
	_field.clip_contents = true
	_field.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_field.offset_right = -float(SidePanelJ4.frame_width())  # prawy panel z zakładkami zostaje
	add_child(_field)
	var under := ColorRect.new()  # pod tłem (aspect expand – pas poza grafiką)
	under.color = Pal.VOID
	under.mouse_filter = Control.MOUSE_FILTER_IGNORE
	under.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_field.add_child(under)
	var bg := TextureRect.new()
	bg.name = "Room"
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.texture = UiAssets.texture(BG_ID, Vector2i(1401, 1080))
	UiAssets.apply_filter(bg, BG_ID)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_field.add_child(bg)
	var dim := _Dim.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_field.add_child(dim)
	_props = Control.new()
	_props.name = "Props"
	_props.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_props.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_field.add_child(_props)
	_ui = Control.new()
	_ui.name = "UI"
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_field.add_child(_ui)
	_marks = _Marks.new(self)
	_marks.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_field.add_child(_marks)
	_card = _make_card()
	_field.add_child(_card)
	TutorialHint.tag(_card, "build_detail")  # samouczek modalny (D250) – jak panel szczegółu Warsztatu
	ScreenBanner.attach(_field, "SCREEN_TITLE_MACHINES")  # sztandar nazwy ekranu (lewy górny róg)
	_field.resized.connect(func() -> void:
		_sig = ""
		_dirty = true)
	TabBits.watch(_on_event)
	refresh.call_deferred()


## Prośba o zamknięcie (Esc / ponowny klik w ikonę MASZYN) – zwalnia host (PanelTabs).
func close() -> void:
	close_requested.emit()


func _input(e: InputEvent) -> void:
	if e.is_action_pressed(&"ui_cancel") and not e.is_echo() and is_visible_in_tree():
		get_viewport().set_input_as_handled()
		close()


func _on_event(_p: Dictionary) -> void:
	_dirty = true


func _process(delta: float) -> void:
	_nt += delta
	for id: StringName in _new_fade.keys():
		_new_fade[id] = float(_new_fade[id]) - delta
		if float(_new_fade[id]) <= 0.0:
			_new_fade.erase(id)
	if _glow != null and (not _new_fade.is_empty() or (not _new.is_empty() and not Settings.reduce_motion)):
		_glow.queue_redraw()
	_rare -= delta
	if _rare <= 0.0:
		_rare = RARE_S
		if _sand_priced():
			_dirty = true
	if _dirty:
		_dirty = false
		refresh()


## Czy któryś pokazany koszt budowy jest w piasku – wtedy dostępność zmienia się z czasem.
func _sand_priced() -> bool:
	for a: Dictionary in _acts.values():
		if float((a.get("cost", {}) as Dictionary).get("sand_s", 0.0)) > 0.0:
			return true
	return false


# --- dane ---------------------------------------------------------------------------------------------------------

func _read() -> void:
	_built.clear()
	var snap := Run.snapshot() if Run.is_alive else {}
	for m: Dictionary in snap.get("machines", []):
		_built[StringName(str(m["def"]))] = int(_built.get(StringName(str(m["def"])), 0)) + 1
	_schem.clear()
	_new.clear()
	for n: Dictionary in (snap.get("schematics", {}) as Dictionary).get("nodes", []):
		if str(n.get("machine", "")) != "":
			_schem[StringName(str(n["machine"]))] = n
			if bool(n.get("new", false)):
				_new[StringName(str(n["machine"]))] = str(n.get("id", ""))
	_acts.clear()
	for a: Dictionary in GameAPI.available_actions():
		if a["id"] == &"build_machine":
			_acts[StringName(str(a["params"]["machine"]))] = a


## Definicje rodziny: tier rosnąco, potem id.
func _defs(fam: StringName) -> Array:
	var out: Array = DB.machines_by_family(fam).duplicate()
	out.sort_custom(func(x: MachineDef, y: MachineDef) -> bool:
		return x.tier < y.tier if x.tier != y.tier else String(x.id) < String(y.id))
	return out


func _fam_built(fam: StringName) -> int:
	var n := 0
	for d: MachineDef in DB.machines_by_family(fam):
		n += int(_built.get(d.id, 0))
	return n


func _fam_have(fam: StringName) -> int:
	var n := 0
	for d: MachineDef in DB.machines_by_family(fam):
		if _acts.has(d.id):
			n += 1
	return n


func _name_of(d: MachineDef) -> String:
	var n: Dictionary = _schem.get(d.id, {})
	if not _acts.has(d.id) and not n.is_empty():
		return SchemBits.name_of(n)
	return tr(d.name_key)


## Schemat w ręku i stać – BUILD na karcie jest aktywny.
func can_build(id: StringName) -> bool:
	return bool((_acts.get(id, {}) as Dictionary).get("enabled", false))


## Przebudowa, gdy zmieniły się akcje, waluty, wybór albo rozmiar pola (sonda/test może wołać wprost).
func refresh() -> void:
	if not Run.is_alive or _field == null or _field.size.x <= 0.0:
		return
	_read()
	if focus == &"" or DB.machine(focus) == null:
		_pick_default()
	var snap := Run.snapshot()
	var sig := "%s|%s|%d|%d|%d|%d|%d|%s|%s|%s|%s" % [focus, str(_field.size), int(snap.get("blood", 0)),
		int(snap.get("souls", 0)), int(snap.get("scrap", 0)), Run.slots_used, Run.slots_total, str(_built),
		str(_new.keys()),
		str(_acts.values().map(func(a: Dictionary) -> String:
			return "%s:%s:%s" % [str(a["params"]), str(a.get("cost", {})), str(a.get("why_disabled", ""))])),
		str(_schem.values().map(func(n: Dictionary) -> String:
			return "%s:%s" % [str(n.get("id", "")), str(n.get("state", ""))]))]
	if sig == _sig:
		return
	var shelf_sig := sig.substr(sig.find("|") + 1)
	var rebuild_shelf := _sig == "" or _sig.substr(_sig.find("|") + 1) != shelf_sig
	_sig = sig
	if rebuild_shelf or _props.get_child_count() == 0:
		_fill_shelves()
	_fill_stage()
	_fill_card()
	_marks.queue_redraw()
	_glow.queue_redraw()


## Domyślny wybór: pierwsza Maszyna gotowa do budowy, potem ze schematem, potem pierwsza.
func _pick_default() -> void:
	focus = &""
	for want_enabled: bool in [true, false]:
		for f: StringName in FAMS:
			for d: MachineDef in _defs(f):
				var a: Dictionary = _acts.get(d.id, {})
				if not a.is_empty() and (not want_enabled or bool(a.get("enabled", false))):
					focus = d.id
					return
	focus = (_defs(FAMS[0])[0] as MachineDef).id


## Oznacza schematy Maszyn `machines` jako obejrzane (akcja GameAPI); światło gaśnie przez NEW_FADE_S.
func mark_seen(machines: Array) -> void:
	var ids: Array = []
	for m: Variant in machines:
		var mid := StringName(str(m))
		if _new.has(mid):
			ids.append(str(_new[mid]))
			_new.erase(mid)
			_new_fade[mid] = 0.0 if Settings.reduce_motion else NEW_FADE_S
	if ids.is_empty() or not Run.is_alive:
		return
	GameAPI.decide({"id": "schematics_mark_seen", "params": {"ids": ids}})
	if _glow != null:
		_glow.queue_redraw()
	if _marks != null:
		_marks.queue_redraw()


func _exit_tree() -> void:
	if not _new.is_empty():
		mark_seen(_new.keys())


## Wskazanie eksponatu `id` (&"" – nic): narożniki `flesh-dark`; nowy schemat – obejrzany (po NEW_GRACE_S).
func hover(id: StringName) -> void:
	if id != &"" and not _hits.has(id):
		id = &""
	_hover = id
	if id != &"" and _nt >= NEW_GRACE_S:
		mark_seen([id])
	if _marks != null:
		_marks.queue_redraw()


## Klik eksponatu: wybór Maszyny – scena i karta pokazują ją (budowa przyciskiem BUILD na karcie).
func press(id: StringName) -> void:
	if DB.machine(id) == null:
		return
	mark_seen([id])
	if focus == id:
		return
	focus = id
	AudioHub.play("ui_click")
	refresh()


## Prostokąt pola kliku eksponatu (px ekranu; pusty, gdy brak).
func machine_rect(id: StringName) -> Rect2:
	var r: Rect2 = _hits.get(id, Rect2())
	if r.size.x <= 0.0:
		return r
	return Rect2(r.position + _field.global_position, r.size)


# --- półki z eksponatami ------------------------------------------------------------------------------------------

## Przedmiot pierwszego planu na warstwie Props (stopy w punkcie `at`, światło krawędzi `flesh`).
func _add_prop(item: Variant, at: Vector2, opts := {}) -> TabBackdrop.Prop:
	var o := opts.duplicate()
	if not o.has("rim_color"):
		o["rim_color"] = Pal.FLESH
	var p := TabBackdrop.make_prop(item, o)
	var sz := p.custom_minimum_size
	p.position = (at - Vector2(sz.x * 0.5, sz.y)).round()
	_props.add_child(p)
	return p


func _fill_shelves() -> void:
	UiBits.clear(_props)
	UiBits.clear(_ui)
	_stage.clear()
	_hits.clear()
	_glow = _Glow.new(self)
	_glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_props.add_child(_glow)
	for i in FAMS.size():
		var f := FAMS[i]
		var top := SHELF.position.y + ROW_STEP * i
		_shelf_header(f, Vector2(SHELF.position.x, top))
		var plinth_y := top + FEET_Y - 6
		_add_prop(TabBits.StonePlinth.new(Vector2(SHELF.size.x, PLINTH_H), _fam_color(f)),
			Vector2(SHELF.get_center().x, plinth_y + PLINTH_H),
			{"shadow": false, "pool": false, "drop": Vector2(0, 10)})
		var defs := _defs(f)
		for k in defs.size():
			var d := defs[k] as MachineDef
			var cx := SHELF.position.x + COL_STEP * 0.5 + 6 + COL_STEP * k
			_exhibit(d, Vector2(cx, top + FEET_Y))


## Nagłówek półki: kwadracik i nazwa rodziny, czym płaci, liczba schematów `n/4` + pipsy, `BUILT ×n`.
func _shelf_header(f: StringName, at: Vector2) -> void:
	var plate := J4Box.make([[Pal.INK, 3], [Pal.FAMILY_FRAME.get(f, Pal.PANEL), 2]], Pal.VOID_2, 6,
		Vector4(14, 4, 14, 4))
	plate.position = at
	plate.custom_minimum_size = Vector2(SHELF.size.x, 44)
	var row := UiBits.hbox(12)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	row.add_child(SchemBits.fam_dot(String(f), 14))
	var name_l := UiBits.label(tr("UI_FAMILY_%s" % String(f).to_upper()), &"LabelTitle", Pal.BONE)
	name_l.uppercase = true
	row.add_child(name_l)
	row.add_child(UiBits.label(tr("UI_BUILD_FAM_SUB_%s" % String(f).to_upper()), &"LabelLabel", Pal.FLESH))
	row.add_child(TabBits.spacer())
	var defs := _defs(f)
	row.add_child(UiBits.label(tr("UI_MACHINES_SCHEM_FMT").format({"have": _fam_have(f), "total": defs.size()}),
		&"LabelLabel", Pal.BONE_SHADE))
	var pips := UiBits.hbox(4)
	for d: MachineDef in defs:
		pips.add_child(_pip(d))
	row.add_child(pips)
	row.add_child(UiBits.label(tr("UI_MACHINES_BUILT_FMT").format({"n": _fam_built(f)}), &"LabelLabel", Pal.FLESH))
	plate.add_child(row)
	_ui.add_child(plate)


## Pips schematu: posiadany – `bone`, brak – pusty.
func _pip(d: MachineDef) -> Control:
	var p := Panel.new()
	p.custom_minimum_size = Vector2(14, 14)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override(&"panel",
		SchemBits.flat(Pal.BONE if _acts.has(d.id) else Pal.VOID, 2, Vector4.ZERO, Pal.INK))
	return p


## Eksponat: Maszyna (Prop) na półce, plakietka `×n`, kłódka gdy bez schematu, nazwa i stan pod półką, pole kliku.
func _exhibit(d: MachineDef, feet: Vector2) -> void:
	var a: Dictionary = _acts.get(d.id, {})
	var locked := a.is_empty()
	var r := UiAssets.boxed(d.art_id, Vector2(EXHIBIT, EXHIBIT))
	if locked:  # bez schematu: ciemna sylwetka (obrys i światło krawędzi zostają – bryła czytelna)
		r.self_modulate = Pal.VOID_2
	_add_prop(r, feet + Vector2(0, SINK), {"shadow_w": 0.7, "pool": not locked, "rim_alpha": 0.5 if locked else 0.8})
	var box := Rect2(feet.x - COL_STEP * 0.5 + 8, feet.y - EXHIBIT - 20, COL_STEP - 16, EXHIBIT + 96)
	_hits[d.id] = box
	if locked:
		var lock := UiAssets.boxed(&"icon_lock_closed", Vector2(36, 40))
		lock.position = Vector2(feet.x + 34, feet.y - 56)
		_ui.add_child(lock)
	var built := int(_built.get(d.id, 0))
	if built > 0:
		var badge := SchemBits.box(Pal.VOID, 2, Vector4(6, 0, 6, 0), Pal.BONE_SHADE)
		badge.add_child(UiBits.label("×%d" % built, &"LabelLabel", Pal.BONE))
		badge.position = Vector2(feet.x + 40, feet.y - 34)
		_ui.add_child(badge)
	var col := UiBits.vbox(0)
	col.position = Vector2(feet.x - COL_STEP * 0.5 + 4, feet.y + PLINTH_H)
	col.custom_minimum_size = Vector2(COL_STEP - 8, 0)
	col.size = col.custom_minimum_size
	var nm := UiBits.label(_name_of(d), &"LabelLabel", Pal.FLESH if locked else Pal.BONE)
	nm.uppercase = true
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nm.clip_text = true
	nm.custom_minimum_size = Vector2(COL_STEP - 8, 0)
	_outline(nm)
	col.add_child(nm)
	var st := _exhibit_status(a)
	var sl := UiBits.label(st[0], &"LabelLabel", st[1])
	sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sl.clip_text = true
	sl.custom_minimum_size = Vector2(COL_STEP - 8, 0)
	_outline(sl)
	col.add_child(sl)
	_ui.add_child(col)
	var hit := Control.new()
	hit.name = "Hit_%s" % String(d.id)
	hit.position = box.position
	hit.size = box.size
	hit.tooltip_text = "%s · %s" % [_name_of(d), st[0]]
	RoomBits.clickable(hit, press.bind(d.id))
	hit.mouse_entered.connect(hover.bind(d.id))
	hit.mouse_exited.connect(func() -> void:
		if _hover == d.id:
			hover(&""))
	_ui.add_child(hit)


## Podpis na ilustracji: twardy obrys `void-deep` – czytelny na każdym fragmencie tła.
func _outline(l: Label) -> void:
	l.add_theme_color_override(&"font_outline_color", Pal.VOID_DEEP)
	l.add_theme_constant_override(&"outline_size", 6)


## Stan eksponatu: [tekst, kolor] – gotowa do budowy / powód blokady / bez schematu (zamknięta).
func _exhibit_status(a: Dictionary) -> Array:
	if a.is_empty():
		return [tr("UI_NO_SCHEMATIC_SHORT"), Pal.FLESH_DARK]
	if bool(a.get("enabled", false)):
		return [tr("UI_MACHINES_READY"), Pal.BONE_SHADE]
	return [MachineRow.why_text(a), Pal.FLESH_DARK]


# --- scena wybranej Maszyny ---------------------------------------------------------------------------------------

func _fill_stage() -> void:
	for n: Node in _stage:
		if is_instance_valid(n):
			n.queue_free()
	_stage.clear()
	var d := DB.machine(focus) as MachineDef
	if d == null:
		return
	var cx := _detail_cx()
	var locked := not _acts.has(d.id)
	_stage.append(_add_prop(TabBits.StonePlinth.new(Vector2(380, 40), _fam_color(d.family)),
		Vector2(cx, STAGE_FEET_Y + 34),
		{"shadow": false, "pool": false, "drop": Vector2(0, 10)}))
	var r := UiAssets.boxed(d.art_id, Vector2(BIG, BIG))
	if locked:
		r.self_modulate = Pal.VOID_2
	_stage.append(_add_prop(r, Vector2(cx, STAGE_FEET_Y + SINK * 2), {"shadow_w": 0.65, "drop": Vector2(12, 12),
		"rim_alpha": 0.5 if locked else 0.9}))
	var tag := SchemBits.box(Pal.FAMILY_FRAME.get(d.family, Pal.PANEL), 2, Vector4(8, 2, 8, 2), Pal.INK)
	tag.add_child(UiBits.label("%s %s" % [tr("UI_FAMILY_%s" % String(d.family).to_upper()), tr("UI_TIER_%d" % d.tier)],
		&"LabelLabel", Pal.BONE if d.family == &"verdict" else Pal.VOID))
	tag.position = Vector2(DETAIL_X, TOP_Y)
	_ui.add_child(tag)
	_stage.append(tag)
	var own := SchemBits.box(Pal.VOID_2, 2, Vector4(10, 2, 10, 2), Pal.PANEL)
	own.add_child(UiBits.label(tr("UI_BUILD_OWNED_FMT").format({"n": int(_built.get(d.id, 0))}), &"LabelLabel"))
	_ui.add_child(own)
	own.reset_size()
	own.position = Vector2(_field.size.x - MARGIN - own.get_combined_minimum_size().x, TOP_Y)
	_stage.append(own)


func _fam_color(f: StringName) -> Color:
	return Pal.FAMILY_FRAME.get(f, Pal.PANEL)


func _detail_cx() -> float:
	return roundf((DETAIL_X + _field.size.x - MARGIN) * 0.5)


# --- karta-pergamin schematu --------------------------------------------------------------------------------------

func _make_card() -> Control:
	var c := Control.new()
	c.name = "Card"
	c.mouse_filter = Control.MOUSE_FILTER_PASS
	var sh := ColorRect.new()  # twardy cień karty (UI)
	sh.name = "Shadow"
	sh.color = Pal.INK
	sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(sh)
	var paper := UiAssets.boxed(&"schem_parchment", Vector2.ONE, false)
	paper.name = "Paper"
	c.add_child(paper)
	var m := MarginContainer.new()
	m.name = "Margin"
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_theme_constant_override(&"margin_left", int(CARD_PAD.x))
	m.add_theme_constant_override(&"margin_top", int(CARD_PAD.y))
	m.add_theme_constant_override(&"margin_right", int(CARD_PAD.z))
	m.add_theme_constant_override(&"margin_bottom", int(CARD_PAD.w))
	c.add_child(m)
	_card_body = UiBits.vbox(10)
	m.add_child(_card_body)
	return c


func _layout_card() -> void:
	var w := _field.size.x - MARGIN - DETAIL_X
	var h := _field.size.y - MARGIN - CARD_Y  # do dolnej krawędzi pola (z układu, nie 1080 na sztywno)
	_card.position = Vector2(DETAIL_X, CARD_Y)
	_card.size = Vector2(w, h)
	var sh := _card.get_node("Shadow") as ColorRect
	sh.position = Vector2(8, 8)
	sh.size = Vector2(w, h)
	var paper := _card.get_node("Paper") as TextureRect
	paper.position = Vector2.ZERO
	paper.custom_minimum_size = Vector2(w, h)
	paper.size = Vector2(w, h)
	var m := _card.get_node("Margin") as MarginContainer
	m.position = Vector2.ZERO
	m.size = Vector2(w, h)


func _fill_card() -> void:
	_layout_card()
	UiBits.clear(_card_body)
	var d := DB.machine(focus) as MachineDef
	if d == null:
		return
	var a: Dictionary = _acts.get(d.id, {})
	var n: Dictionary = _schem.get(d.id, {})
	var text_w := _card.size.x - CARD_PAD.x - CARD_PAD.z
	var name_l := UiBits.label(_name_of(d), &"LabelPlaque", Pal.VOID)
	name_l.uppercase = true
	_card_body.add_child(name_l)
	var bits: Array[String] = [SchemBits.line_text({"family": String(d.family), "tier": d.tier,
		"slot_size": d.slot_size}), tr("UI_CYCLE_FMT").format({"s": TextFmt.fmt(d.work_time_s, "num")})]
	if d.crystal_slots > 0:
		bits.append(tr("UI_BUILD_SOCKETS_FMT").format({"n": d.crystal_slots}))
	var line := UiBits.label(" · ".join(bits), &"LabelLabel", Pal.SCAB_DARK)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD
	line.custom_minimum_size = Vector2(text_w, 0)
	_card_body.add_child(line)
	_card_body.add_child(_rule())
	if not (n.is_empty() and a.is_empty()) and not (SchemBits.unknown(n) and a.is_empty()):
		var prev: Dictionary = a.get("preview", {})
		var text := tr(d.desc_key).format(prev["desc_args"]) if prev.has("desc_args") \
			else TextFmt.desc(d.desc_key, d.desc_args, d)
		if d.rule_key != "":
			text += " " + TextFmt.text(d, "rule_key")
		var desc := UiBits.label(text, &"LabelBody", Pal.INK)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD
		desc.custom_minimum_size = Vector2(text_w, 0)
		_card_body.add_child(desc)
	_card_body.add_child(_schem_block(a, n, text_w))
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_body.add_child(sp)
	_card_body.add_child(_build_block(a) if not a.is_empty() else _locked_block())


func _rule() -> ColorRect:
	var r := ColorRect.new()
	r.color = Pal.SCAB_DARK
	r.custom_minimum_size = Vector2(0, 2)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## Stan schematu na pergaminie: posiadany (pieczęć ze stanem) albo brak – pieczęć `NO SCHEMATIC` i zdanie, skąd
## schemat (tylko bonus na automacie bębnowym).
func _schem_block(a: Dictionary, n: Dictionary, text_w: float) -> Control:
	var col := UiBits.vbox(8)
	var head := UiBits.hbox(10)
	head.alignment = BoxContainer.ALIGNMENT_BEGIN
	head.add_child(UiBits.label(tr("UI_MACHINES_SCHEMATIC"), &"LabelLabel", Pal.SCAB_DARK))
	var seal_text := tr("UI_NO_SCHEMATIC")
	var seal_bg := Pal.VOID_2
	if not a.is_empty():
		seal_text = SchemBits.status_text(n) if not n.is_empty() else tr("UI_MACHINES_IN_HAND")
		seal_bg = Pal.SCAB
	var seal := SchemBits.box(seal_bg, 2, Vector4(8, 1, 8, 1), Pal.INK)
	seal.name = "Seal"
	seal.add_child(UiBits.label(seal_text, &"LabelLabel", Pal.BONE))
	head.add_child(seal)
	col.add_child(head)
	if a.is_empty():
		var hint := UiBits.label(tr("UI_MACHINES_SCHEM_FROM_BONUS"), &"LabelBody", Pal.INK)
		hint.name = "FromBonus"
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD
		hint.custom_minimum_size = Vector2(text_w, 0)
		col.add_child(hint)
	return col


## Budowa: `TO BUILD` + koszt liczbami (brak środków – `alarm`), Gniazda, przycisk BUILD / powód blokady.
func _build_block(a: Dictionary) -> Control:
	var col := UiBits.vbox(10)
	var row := UiBits.hbox(10)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	row.add_child(UiBits.label(tr("UI_MACHINES_TO_BUILD"), &"LabelLabel", Pal.SCAB_DARK))
	var chips := SchemBits.cost_chips(a.get("cost", {}), str(a.get("why_disabled", "")))
	if chips.get_child_count() == 0:
		chips.add_child(SchemBits.text_chip(tr("UI_PRICE_FREE")))
	row.add_child(chips)
	row.add_child(TabBits.spacer())
	row.add_child(UiBits.label(tr("HUD_LIST_SLOTS").format({"used": Run.slots_used, "total": Run.slots_total}),
		&"LabelLabel", Pal.SCAB_DARK))
	col.add_child(row)
	TutorialHint.tag(row, "build_cost")  # samouczek modalny (D250) – te same cele co w Warsztacie
	var ok := bool(a.get("enabled", false))
	var b := PlaqueButton.make(tr("UI_BUILD") if ok else MachineRow.why_text(a), Vector2(0, 64), ok)
	b.name = "Build"
	TutorialHint.tag(b, "build_confirm")
	b.focus_mode = Control.FOCUS_NONE
	b.disabled = not ok
	b.pressed.connect(_on_build.bind(a))
	col.add_child(b)
	return col


## Bez schematu: zablokowany przycisk `LOCKED` (bez przejścia do sklepu – schematów się nie kupuje).
func _locked_block() -> Control:
	var b := PlaqueButton.make(tr("UI_NO_SCHEMATIC_SHORT"), Vector2(0, 64), false)
	b.name = "Locked"
	b.focus_mode = Control.FOCUS_NONE
	b.disabled = true
	b.tooltip_text = tr("UI_MACHINES_SCHEM_FROM_BONUS")
	return b


func _on_build(a: Dictionary) -> void:
	if SchemBits.build_machine(a):
		close()  # 18.12 (autor): po zakupie od razu ekran główny – tam promień przywołania (MachineSummonFx)
		return
	_sig = ""
	refresh()


# --- rysowane kodem ------------------------------------------------------------------------------------------------

## Miękkie przyciemnienie ilustracji pod półkami i kartą (tarcze `void-deep`, bez krawędzi) – podpisy czytelne.
class _Dim:
	extends Control

	func _init() -> void:
		name = "Dim"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		resized.connect(queue_redraw)

	func _draw() -> void:
		var disc := TabBackdrop.soft_disc()
		var c := Pal.VOID_DEEP
		c.a = DIM_A
		var h := size.y
		draw_texture_rect(disc, Rect2(Vector2(-420, -0.35 * h), Vector2(1660, h * 1.9)), false, c)
		draw_texture_rect(disc, Rect2(Vector2(DETAIL_X - 260, CARD_Y - 380), Vector2(size.x - DETAIL_X + 520,
			h - CARD_Y + 760)), false, c)


## Wyróżnienie pod wybraną Maszyną na półce: plama światła (addytywnie, `flesh` / `bone-shade`) na warstwie
## przedmiotów, pod eksponatami.
class _Glow:
	extends Control

	var _s: MachinesScreen

	func _init(s: MachinesScreen) -> void:
		_s = s
		name = "Glow"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = m

	func _draw() -> void:
		var disc := TabBackdrop.soft_disc()
		_draw_new(disc)
		if _s._hits.has(_s.focus):
			var r: Rect2 = _s._hits[_s.focus]
			var c := Pal.FLESH
			c.a = 0.45
			var at := Vector2(r.get_center().x, r.position.y + 96)
			draw_texture_rect(disc, Rect2(at - Vector2(130, 120), Vector2(260, 240)), false, c)
		# światło nad postumentem wybranej Maszyny
		var sc := Pal.BONE_SHADE
		sc.a = 0.35
		var cx := _s._detail_cx()
		draw_texture_rect(disc, Rect2(Vector2(cx - 260, STAGE_FEET_Y - 300), Vector2(520, 380)), false, sc)

	## Nowy schemat: kolumna światła z góry, plama za eksponatem i na półce (bone / bone-shade, addytywnie).
	func _draw_new(disc: Texture2D) -> void:
		var ids: Array = _s._new.keys()
		for id: Variant in _s._new_fade.keys():
			if not ids.has(id):
				ids.append(id)
		for id: Variant in ids:
			if not _s._hits.has(id):
				continue
			var k := 1.0
			if _s._new_fade.has(id):
				k = clampf(float(_s._new_fade[id]) / NEW_FADE_S, 0.0, 1.0)
			elif not Settings.reduce_motion:
				k = 1.0 - NEW_BREATH.y * 0.5 + NEW_BREATH.y * 0.5 * sin(_s._nt * TAU / NEW_BREATH.x)
			if k <= 0.0:
				continue
			var r: Rect2 = _s._hits[id]
			var cx := r.get_center().x
			var feet := r.position.y + EXHIBIT + 20.0
			draw_texture_rect(disc, Rect2(Vector2(cx - 70, r.position.y - 150), Vector2(140, feet - r.position.y + 150)),
				false, Color(Pal.BONE, 0.55 * k))
			draw_texture_rect(disc, Rect2(Vector2(cx - 140, r.position.y - 20), Vector2(280, 230)), false,
				Color(Pal.BONE_SHADE, 0.65 * k))
			draw_texture_rect(disc, Rect2(Vector2(cx - 110, feet - 30), Vector2(220, 60)), false,
				Color(Pal.BONE, 0.6 * k))


## Narożniki zaznaczenia (UI, płaskie): wybrana – `bone` 4 px, wskazana – `flesh-dark` 3 px; romb „nowy schemat”.
class _Marks:
	extends Control

	var _s: MachinesScreen

	func _init(s: MachinesScreen) -> void:
		_s = s
		name = "Marks"
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		for id: Variant in _s._new.keys():  # romb „nowe” nad eksponatem
			if _s._hits.has(id):
				var r: Rect2 = _s._hits[id]
				var c := Vector2(r.get_center().x, r.position.y + 2)
				var big := PackedVector2Array([c + Vector2(0, -11), c + Vector2(11, 0), c + Vector2(0, 11),
					c + Vector2(-11, 0)])
				var pts := PackedVector2Array([c + Vector2(0, -8), c + Vector2(8, 0), c + Vector2(0, 8), c + Vector2(-8, 0)])
				draw_colored_polygon(big, Pal.INK)
				draw_colored_polygon(pts, Pal.BONE)
		if _s._hover != &"" and _s._hover != _s.focus and _s._hits.has(_s._hover):
			TabBits.corners(self, _s._hits[_s._hover], Pal.FLESH_DARK, 3.0)
		if _s._hits.has(_s.focus):
			TabBits.corners(self, _s._hits[_s.focus], Pal.BONE, 4.0)
