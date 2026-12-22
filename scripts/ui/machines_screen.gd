# MachinesScreen – zakładka MASZYNY prawego panelu (wejście: zębatka). Układ od 22.12.2026 (autor: „musimy zrobić
# sloty, żeby to wyglądało lepiej, i żeby papirus się pojawiał i dawał informacje, co dana Maszyna robi”).
# Pole gry (x 0 … 1920 − SidePanelJ4.frame_width(); prawy panel zostaje klikalny) na warstwie zakładek PanelTabs.
#
# Lewa kolumna – gniazda (MachineSlot):
# - u góry WSZYSTKIE gniazda Piwnicy naraz (floor.max_slots): stojące Maszyny (tyle miejsc, ile zajmują), wolne,
#   zamurowane (jeszcze niedostępne – +1 GNIAZDO ze Sklepu); na belce liczba wolnych;
# - niżej 12 wnęk rodzajów Maszyn, po jednym rzędzie na rodzinę (Wyrok / Próba / Pokuta).
# Prawa kolumna – druk KARTA MASZYNY M-nn (MachineSheet): najechanie na gniazdo pokazuje jego kartę i zostawia ją na
# wierzchu; klik wybiera na stałe – potem najechanie na inne tylko podgląda i karta wraca do wybranej. Pieczątka w polu karty = `build_machine`, po niej
# zakładka się zamyka i w Piwnicy rusza przywołanie (MachineSummonFx).
# Wskazana Maszyna zaznacza u góry gniazda, które by zajęła; wolne gniazdo zaznacza Maszyny gotowe do budowy.
#
# Dane (tylko odczyt): `GameAPI.available_actions()` – `build_machine` (cost, enabled, why_disabled, preview),
# `Run.snapshot()` – `machines`, `schematics.nodes[]`; definicje z DB. Akcje: `build_machine`, `schematics_mark_seen`.
# Odświeżanie: zdarzenia EventBus (`TabBits.EVENTS`) + rzadki zegar RARE_S, gdy któryś koszt jest w piasku.
# Nowy schemat (`nodes[].new`): światło z oddechem i romb; obejrzany po najechaniu albo kliknięciu, reszta przy
# wyjściu; „Ogranicz ruch” – bez oddechu i jazdy karty.
# API (kontrakt PanelTabs): `setup({"machine": id})`, sygnały `close_requested`, `tab_requested`; dla sond i testów:
# `hover(id)`, `press(id)`, `can_build(id)`, `machine_rect(id)`, `sheet()`.
class_name MachinesScreen
extends Control

signal close_requested
@warning_ignore("unused_signal")
signal tab_requested(id: StringName, args: Dictionary)

const FAMS: Array[StringName] = [&"verdict", &"trial", &"penance"]
const BG_ID := &"machines_room_bg"
const X0 := 24.0
const COL_W := 780.0
const LINTEL_H := 30.0
const FLOOR_Y := 124.0  # belka gniazd Piwnicy (pod sztandarem)
const FLOOR_CELLS_Y := 160.0
const KINDS_Y := 384.0
const KINDS_STEP := 230.0
const KIND_STEP := 198.0
const SHEET_RIGHT := 28.0  # odstęp karty od prawego panelu
const RARE_S := 1.0
const DWELL_S := 0.1  # kursor przelatujący nad gniazdami nie zmienia karty
const DIM_A := 0.5
const NEW_FADE_S := 0.6
## najechanie zaraz po wejściu (kursor już nad pozycją) nie oznacza obejrzenia – gracz ma najpierw zobaczyć światło
const NEW_GRACE_S := 1.0
const LACK := {"no_slots": &"slot", "no_place": &"slot", "no_blood": &"icon_blood", "no_souls": &"icon_soul",
	"no_scrap": &"icon_scrap", "no_sand": &"ui_hourglass_small"}

## wybrany rodzaj Maszyny i – gdy wybrano stojącą – numer sztuki (-1: karta rodzaju)
var focus := &""
var focus_inst := -1

var _field: Control
var _slots: Control
var _deck: Control  # karty: wierzchnia i poprzednia
var _sheet: MachineSheet
var _sheet_key := ""
var _kinds: Dictionary = {}  # machine id → MachineSlot
var _floor: Dictionary = {}  # id sztuki → MachineSlot
var _empty: Array[MachineSlot] = []
var _built: Dictionary = {}
var _insts: Dictionary = {}  # id sztuki → wpis snapshotu
var _acts: Dictionary = {}  # machine id → akcja build_machine
var _schem: Dictionary = {}  # machine id → węzeł `run.schematics.nodes[]`
var _new: Dictionary = {}  # machine id → schematic id (nowy, nieobejrzany)
var _new_fade: Dictionary = {}  # machine id → s do zgaszenia światła
var _hover := &""
var _hover_inst := -1
var _pinned := false  # wybrana klikiem – najechanie na inne tylko podgląda
var _dwell: SceneTreeTimer
var _sig := ""
var _rare := 0.0
var _dirty := false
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
	var dim := ColorRect.new()  # hala przygaszona – gniazda i karta na pierwszym planie
	dim.color = Color(Pal.VOID_DEEP, DIM_A)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_field.add_child(dim)
	_slots = _layer("Slots")
	_deck = _layer("Deck")
	ScreenBanner.attach(_field, "SCREEN_TITLE_MACHINES")  # sztandar nazwy ekranu (lewy górny róg)
	_field.resized.connect(func() -> void:
		_sig = ""
		_dirty = true)
	TabBits.watch(_on_event)
	refresh.call_deferred()


func _layer(id: String) -> Control:
	var c := Control.new()
	c.name = id
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_field.add_child(c)
	return c


## Prośba o zamknięcie (Esc / ponowny klik w ikonę MASZYN) – zwalnia host (PanelTabs).
func close() -> void:
	close_requested.emit()


func _input(e: InputEvent) -> void:
	if e.is_action_pressed(&"ui_cancel") and not e.is_echo() and is_visible_in_tree():
		get_viewport().set_input_as_handled()
		if not _stamping():
			close()


func _on_event(_p: Dictionary) -> void:
	_dirty = true


func _process(delta: float) -> void:
	_nt += delta
	for id: StringName in _new_fade.keys():
		_new_fade[id] = float(_new_fade[id]) - delta
		if float(_new_fade[id]) <= 0.0:
			_new_fade.erase(id)
			if _kinds.has(id):
				(_kinds[id] as MachineSlot).fresh = 0.0
	_apply_fresh()
	_rare -= delta
	if _rare <= 0.0:
		_rare = RARE_S
		if _sand_priced():
			_dirty = true
	if _dirty and not _stamping():
		_dirty = false
		refresh()


## Czy któryś pokazany koszt budowy jest w piasku – wtedy dostępność zmienia się z czasem.
func _sand_priced() -> bool:
	for a: Dictionary in _acts.values():
		if float((a.get("cost", {}) as Dictionary).get("sand_s", 0.0)) > 0.0:
			return true
	return false


func _stamping() -> bool:
	return is_instance_valid(_sheet) and _sheet.stamping


# --- dane ---------------------------------------------------------------------------------------------------------

func _read() -> void:
	_built.clear()
	_insts.clear()
	var snap := Run.snapshot() if Run.is_alive else {}
	for m: Dictionary in snap.get("machines", []):
		var d := StringName(str(m["def"]))
		_built[d] = int(_built.get(d, 0)) + 1
		_insts[int(m["id"])] = m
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
static func _defs(fam: StringName) -> Array:
	var out: Array = DB.machines_by_family(fam).duplicate()
	out.sort_custom(func(x: MachineDef, y: MachineDef) -> bool:
		return x.tier < y.tier if x.tier != y.tier else String(x.id) < String(y.id))
	return out


## Numer karty M-nn: kolejność wnęk na ekranie.
static func number_of(id: StringName) -> int:
	var n := 0
	for f: StringName in FAMS:
		for d: MachineDef in _defs(f):
			n += 1
			if d.id == id:
				return n
	return 0


func _fam_have(fam: StringName) -> int:
	var n := 0
	for d: MachineDef in DB.machines_by_family(fam):
		if _acts.has(d.id):
			n += 1
	return n


## Czy gracz zna tę Maszynę (nazwa i opis na karcie); nieznana bez schematu – `???`.
func _known(id: StringName) -> bool:
	return _acts.has(id) or _built.has(id) or not SchemBits.unknown(_schem.get(id, {}))


## Schemat w ręku i stać – kartę można podbić.
func can_build(id: StringName) -> bool:
	return bool((_acts.get(id, {}) as Dictionary).get("enabled", false))


func sheet() -> MachineSheet:
	return _sheet


## Przebudowa gniazd, gdy zmieniły się akcje, waluty, Maszyny albo rozmiar pola (sonda/test może wołać wprost).
func refresh() -> void:
	if not Run.is_alive or _field == null or _field.size.x <= 0.0 or _stamping():
		return
	_read()
	if focus_inst >= 0 and not _insts.has(focus_inst):
		focus_inst = -1
	if focus == &"" or DB.machine(focus) == null:
		focus = _default_pick()
	var sig := "%s|%d|%d|%s|%s|%s|%s" % [str(_field.size), Run.slots_used, Run.slots_total,
		str(_insts.values().map(func(m: Dictionary) -> String:
			return "%s:%s:%s:%s" % [str(m["id"]), str(m.get("crystal", "")), str(m.get("cycles", 0)),
				str(m.get("last_loot", {}))])),
		str(_new.keys()),
		str(_acts.values().map(func(a: Dictionary) -> String:
			return "%s:%s:%s" % [str(a["params"]), str(a.get("cost", {})), str(a.get("why_disabled", ""))])),
		str(_schem.values().map(func(n: Dictionary) -> String:
			return "%s:%s" % [str(n.get("id", "")), str(n.get("state", ""))]))]
	if sig == _sig:
		return
	_sig = sig
	_fill_slots()
	_show_sheet(true)
	_apply_marks()


## Domyślny wybór: pierwsza Maszyna gotowa do budowy, potem ze schematem, potem pierwsza.
func _default_pick() -> StringName:
	for want_enabled: bool in [true, false]:
		for f: StringName in FAMS:
			for d: MachineDef in _defs(f):
				var a: Dictionary = _acts.get(d.id, {})
				if not a.is_empty() and (not want_enabled or bool(a.get("enabled", false))):
					return d.id
	return (_defs(FAMS[0])[0] as MachineDef).id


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


func _apply_fresh() -> void:
	for id: Variant in _new_fade:
		if _kinds.has(id):
			(_kinds[id] as MachineSlot).fresh = clampf(float(_new_fade[id]) / NEW_FADE_S, 0.0, 1.0)
	for id: Variant in _new:
		if _kinds.has(id):
			var b := MachineSlot.BREATH
			(_kinds[id] as MachineSlot).fresh = 1.0 if Settings.reduce_motion \
				else 1.0 - b.y * 0.5 + b.y * 0.5 * sin(_nt * TAU / b.x)


func _exit_tree() -> void:
	if _stamping():  # zamknięte w pół stempla – decyzja już zapadła
		_sheet.stamping = false
		SchemBits.build_machine(_acts.get(_sheet.def.id, {}))
	if not _new.is_empty():
		mark_seen(_new.keys())


# --- wskazanie i wybór ---------------------------------------------------------------------------------------------

## Wskazanie Maszyny `id` (&"" – nic): jej karta na wierzchu, nowy schemat – obejrzany (po NEW_GRACE_S).
func hover(id: StringName, inst := -1) -> void:
	if _stamping():
		return
	if id != &"" and DB.machine(id) == null:
		id = &""
	if id == &"" and _hover != &"" and not _pinned:  # bez wyboru klikiem zostaje ostatnio wskazana
		focus = _hover
		focus_inst = _hover_inst
	_hover = id
	_hover_inst = inst if id != &"" else -1
	if id != &"" and _nt >= NEW_GRACE_S:
		mark_seen([id])
	_show_sheet()
	_apply_marks()


## Klik gniazda: wybór Maszyny – jej karta zostaje na wierzchu.
func press(id: StringName, inst := -1) -> void:
	if DB.machine(id) == null or _stamping():
		return
	mark_seen([id])
	if focus != id or focus_inst != inst:
		AudioHub.play("ui_click")
	focus = id
	focus_inst = inst
	_pinned = true
	_hover = &""
	_hover_inst = -1
	_show_sheet()
	_apply_marks()


## Prostokąt wnęki rodzaju (px ekranu; pusty, gdy brak).
func machine_rect(id: StringName) -> Rect2:
	var s := _kinds.get(id, null) as MachineSlot
	return s.get_global_rect() if s != null else Rect2()


## Mysz: karta zmienia się dopiero, gdy kursor chwilę postoi – przelot nad gniazdami do pola pieczątki nic nie zmienia.
func _pointed(id: StringName, inst: int) -> void:
	_dwell = get_tree().create_timer(DWELL_S)
	_dwell.timeout.connect(_dwelt.bind(_dwell, id, inst))


func _dwelt(t: SceneTreeTimer, id: StringName, inst: int) -> void:
	if t == _dwell and is_inside_tree() and (id != _hover or inst != _hover_inst):
		hover(id, inst)


func _apply_marks() -> void:
	var sel_kind := focus if focus_inst < 0 else &""
	var on_empty := _hover == &"" and _empty.any(func(s: MachineSlot) -> bool: return s.hot)
	for id: StringName in _kinds:
		var s := _kinds[id] as MachineSlot
		s.selected = id == sel_kind
		s.hint = 1 if on_empty and can_build(id) else 0
	for i: int in _floor:
		(_floor[i] as MachineSlot).selected = i == focus_inst
	# gniazda, które zajęłaby wskazana (albo wybrana) Maszyna
	var kind := _hover if _hover != &"" and _hover_inst < 0 else (sel_kind if _hover == &"" else &"")
	var d := DB.machine(kind) as MachineDef if _acts.has(kind) else null
	var need := d.slot_size if d != null and not on_empty else 0
	for k in _empty.size():
		_empty[k].hint = 0 if k >= need else (1 if need <= _empty.size() else 2)


# --- gniazda --------------------------------------------------------------------------------------------------------

func _fill_slots() -> void:
	UiBits.clear(_slots)
	_kinds.clear()
	_floor.clear()
	_empty.clear()
	var free := maxi(0, Run.slots_total - Run.slots_used)
	_lintel(FLOOR_Y, tr("UI_MACHINES_FLOOR"), tr("UI_MACHINES_FREE_FMT").format({"n": free, "total": Run.slots_total}))
	_fill_floor(free)
	for i in FAMS.size():
		var y := KINDS_Y + KINDS_STEP * i
		_fam_lintel(FAMS[i], y)
		var defs := _defs(FAMS[i])
		for k in defs.size():
			_kind_slot(defs[k], Vector2(X0 + KIND_STEP * k, y + LINTEL_H + 4))


func _lintel(y: float, title: String, right: String, dot := &"") -> HBoxContainer:
	var bar := LevelPaper.art(UiAssets.texture(&"slot_lintel", Vector2i(int(COL_W), int(LINTEL_H))),
		Rect2(X0, y, COL_W, LINTEL_H))
	bar.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_slots.add_child(bar)
	var row := UiBits.hbox(10)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	row.position = Vector2(X0 + 34, y)
	row.custom_minimum_size = Vector2(COL_W - 68, LINTEL_H)
	if dot != &"":
		row.add_child(SchemBits.fam_dot(String(dot), 14))
	var t := UiBits.label(title, &"LabelTitle", Pal.BONE)
	t.uppercase = true
	row.add_child(t)
	row.add_child(TabBits.spacer())
	row.add_child(UiBits.label(right, &"LabelTitle" if dot == &"" else &"LabelLabel", Pal.BONE_SHADE))
	_slots.add_child(row)
	return row


func _fam_lintel(f: StringName, y: float) -> void:
	var row := _lintel(y, tr("UI_FAMILY_%s" % String(f).to_upper()),
		tr("UI_MACHINES_SCHEM_FMT").format({"have": _fam_have(f), "total": _defs(f).size()}), f)
	var sub := UiBits.label(tr("UI_BUILD_FAM_SUB_%s" % String(f).to_upper()), &"LabelLabel", Pal.FLESH)
	row.add_child(sub)
	row.move_child(sub, 2)


## Wszystkie gniazda Piwnicy w dwóch rzędach: Maszyny od największej (rząd zawsze się domyka), wolne, zamurowane.
func _fill_floor(free: int) -> void:
	var insts := _insts.values()
	insts.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var sa := (DB.machine(StringName(str(a["def"]))) as MachineDef).slot_size
		var sb := (DB.machine(StringName(str(b["def"]))) as MachineDef).slot_size
		return sa > sb if sa != sb else int(a["id"]) < int(b["id"]))
	var most := maxi(Run.slots_total, Run.floor_sys.max_slots())
	var in_row := ceili(most / 2.0)
	var at := 0
	for m: Dictionary in insts:
		var d := DB.machine(StringName(str(m["def"]))) as MachineDef
		var s := MachineSlot.new(d.slot_size)
		s.name = "Cell_%d" % int(m["id"])
		s.def = d
		s.state = &"used"
		s.crystal = StringName(str(m.get("crystal", "")))
		s.tooltip_text = tr(d.name_key)
		_wire(s, d.id, int(m["id"]))
		_floor[int(m["id"])] = s
		_place_cell(s, at, in_row, most)
		at += d.slot_size
	for i in free:
		var s := MachineSlot.new(1)
		s.name = "Free_%d" % i
		s.tooltip_text = tr("UI_MACHINES_SLOT_FREE")
		_empty.append(s)
		s.mouse_entered.connect(_on_empty.bind(s, true))
		s.mouse_exited.connect(_on_empty.bind(s, false))
		s.gui_input.connect(_on_click.bind(func() -> void: press(_default_pick())))
		_place_cell(s, at, in_row, most)
		at += 1
	while at < most:
		var s := MachineSlot.new(1)
		s.name = "Sealed_%d" % at
		s.state = &"sealed"
		s.tooltip_text = tr("UI_MACHINES_SLOT_SEALED")
		s.mouse_default_cursor_shape = Control.CURSOR_FORBIDDEN
		_place_cell(s, at, in_row, most)
		at += 1


## Miejsce gniazda nr `at`; krótszy drugi rząd stoi na środku.
func _place_cell(s: MachineSlot, at: int, in_row: int, most: int) -> void:
	@warning_ignore("integer_division")
	var row := at / in_row
	var step := MachineSlot.CELL.x + MachineSlot.CELL_GAP
	var n := mini(in_row, most - row * in_row)
	var x := X0 + roundf((COL_W - (step * n - MachineSlot.CELL_GAP)) * 0.5)
	s.position = Vector2(x + step * (at % in_row), FLOOR_CELLS_Y + (MachineSlot.CELL.y + 8.0) * row)
	_slots.add_child(s)


func _on_empty(s: MachineSlot, on: bool) -> void:
	s.hot = on
	_apply_marks()


func _kind_slot(d: MachineDef, at: Vector2) -> void:
	var a: Dictionary = _acts.get(d.id, {})
	var s := MachineSlot.new()
	s.name = "Hit_%s" % String(d.id)
	s.def = d
	s.count = int(_built.get(d.id, 0))
	s.position = at
	if a.is_empty():
		s.state = &"locked"
	elif bool(a.get("enabled", false)):
		s.state = &"ready"
	else:
		s.state = &"blocked"
		s.lack = LACK.get(str(a.get("why_disabled", "")), &"")
	var nm := tr(d.name_key) if _known(d.id) else "???"
	s.tooltip_text = "%s · %s" % [nm, _status(a)]
	_wire(s, d.id, -1)
	_kinds[d.id] = s
	_slots.add_child(s)
	var l := UiBits.label(nm, &"LabelLabel", {&"ready": Pal.BONE, &"blocked": Pal.FLESH}.get(s.state, Pal.FLESH_DARK))
	l.uppercase = true
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.clip_text = true
	l.position = at + Vector2(-6, MachineSlot.KIND.y + 5)
	l.size = Vector2(KIND_STEP, 22)
	l.add_theme_color_override(&"font_outline_color", Pal.VOID_DEEP)
	l.add_theme_constant_override(&"outline_size", 6)
	_slots.add_child(l)


func _status(a: Dictionary) -> String:
	if a.is_empty():
		return tr("UI_NO_SCHEMATIC_SHORT")
	return tr("UI_MACHINES_READY") if bool(a.get("enabled", false)) else MachineRow.why_text(a)


func _wire(s: MachineSlot, id: StringName, inst: int) -> void:
	s.mouse_entered.connect(func() -> void:
		s.hot = true
		_pointed(id, inst))
	s.mouse_exited.connect(func() -> void:
		s.hot = false
		_pointed(&"", -1))
	s.gui_input.connect(_on_click.bind(press.bind(id, inst)))


func _on_click(ev: InputEvent, action: Callable) -> void:
	var mb := ev as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		action.call()


# --- karta Maszyny --------------------------------------------------------------------------------------------------

## Karta wskazanej (albo wybranej) Maszyny; `rebuild` – te same dane, bez ruchu.
func _show_sheet(rebuild := false) -> void:
	var id := _hover if _hover != &"" else focus
	var inst := _hover_inst if _hover != &"" else focus_inst
	var d := DB.machine(id) as MachineDef
	if d == null or _stamping():
		return
	var key := "%s#%d" % [id, inst]
	var same := key == _sheet_key and is_instance_valid(_sheet)
	if same and not rebuild:
		return
	var first := not is_instance_valid(_sheet)
	for old: Node in _deck.get_children():
		if old != _sheet or same:
			_deck.remove_child(old)
			old.queue_free()
		else:
			(old as MachineSheet).retire()
	_sheet_key = key
	_sheet = MachineSheet.new()
	_deck.add_child(_sheet)
	_sheet.setup(d, number_of(id), _acts.get(id, {}), _insts.get(inst, {}), _known(id))
	_sheet.position = Vector2(_field.size.x - SHEET_RIGHT - MachineSheet.SIZE.x,
		roundf((_field.size.y - MachineSheet.SIZE.y) * 0.5) - 4)
	_sheet.stamped.connect(_on_stamped)
	if not same:
		_sheet.enter(first)


func _on_stamped() -> void:
	_sheet.stamping = false
	if SchemBits.build_machine(_acts.get(_sheet.def.id, {})):
		close()  # 18.12 (autor): po zakupie od razu ekran główny – tam promień przywołania (MachineSummonFx)
		return
	_sig = ""
	refresh()
