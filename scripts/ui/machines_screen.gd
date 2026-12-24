# MachinesScreen – zakładka MASZYNY prawego panelu (wejście: zębatka) = SPIS Maszyn; szczegóły i budowa są w PANELU
# MASZYNY (MachinePanel, 23.12.2026) na całe pole. Pole gry (x 0 … 1920 − SidePanelJ4.frame_width(); prawy panel
# zostaje klikalny) na warstwie zakładek PanelTabs.
#
# Spis: u góry WSZYSTKIE gniazda Piwnicy naraz (floor.max_slots): stojące Maszyny (tyle miejsc, ile zajmują), wolne,
# zamurowane (+1 GNIAZDO ze Sklepu); niżej 12 dużych wnęk rodzajów Maszyn, rząd na rodzinę (Wyrok / Próba / Pokuta) z
# tabliczką rodziny z lewej. Najechanie – ramka i krótka etykieta (nazwa, stan); wskazana Maszyna zaznacza u góry
# gniazda, które by zajęła, wolne gniazdo – Maszyny gotowe do budowy. Klik wnęki albo stojącej sztuki otwiera panel.
# Panel: strzałki na sąsiednią (rodzaje po kolei; stojące – po stojących), Esc / powrót do spisu, stempel na karcie =
# `build_machine`, po nim zakładka się zamyka i w Piwnicy rusza przywołanie (MachineSummonFx).
#
# Dane (tylko odczyt): `GameAPI.available_actions()` – `build_machine`, `insert_crystal`, `dismantle`;
# `Run.snapshot()` – `machines`, `crystals`, `schematics.nodes[]`; definicje z DB. Akcje: `build_machine`,
# `schematics_mark_seen` (kryształy i rozbiórka – MachinePanel). Piasek nie staje.
# Odświeżanie: zdarzenia EventBus (`TabBits.EVENTS`) + rzadki zegar RARE_S, gdy któryś koszt jest w piasku.
# Nowy schemat (`nodes[].new`): światło z oddechem i romb; obejrzany po najechaniu albo kliknięciu, reszta przy
# wyjściu; „Ogranicz ruch” – bez oddechu.
# API (kontrakt PanelTabs): `setup({"machine": id, "inst": n, "from": Rect2})` – od razu panel tej Maszyny; sygnały
# `close_requested`, `tab_requested`; dla sond i testów: `hover(id)`, `press(id)`, `can_build(id)`, `machine_rect(id)`,
# `panel()`, `sheet()`, `step(dir)`, `close_panel()`.
class_name MachinesScreen
extends Control

signal close_requested
@warning_ignore("unused_signal")
signal tab_requested(id: StringName, args: Dictionary)

const FAMS: Array[StringName] = [&"verdict", &"trial", &"penance"]
const BG_ID := &"machines_room_bg"
const X0 := 14.0
const COL_W := 1373.0  # 16 gniazd Piwnicy w jednym rzędzie
const LINTEL_H := 30.0
const FLOOR_Y := 124.0  # belka gniazd Piwnicy (pod sztandarem)
const FLOOR_CELLS_Y := 160.0
const KINDS_Y := 288.0
const KINDS_STEP := 262.0
const KIND_X := 275.0
const KIND_STEP := 288.0
const FAM_PAYS := {&"verdict": [&"icon_blood"], &"trial": [&"icon_blood", &"icon_soul"], &"penance": [&"icon_soul"]}
const FAM_SIZE := Vector2(236, 220)
const TIP_DY := -20.0  # etykieta najechania zachodzi na dolną krawędź wnęki
const RARE_S := 1.0
const DWELL_S := 0.1  # kursor przelatujący nad gniazdami nie zmienia karty
const DIM_A := 0.5
const NEW_FADE_S := 0.6
## najechanie zaraz po wejściu (kursor już nad pozycją) nie oznacza obejrzenia – gracz ma najpierw zobaczyć światło
const NEW_GRACE_S := 1.0
const LACK := {"no_slots": &"slot", "no_place": &"slot", "no_blood": &"icon_blood", "no_souls": &"icon_soul",
	"no_scrap": &"icon_scrap", "no_sand": &"ui_hourglass_small"}

## ostatnio otwarty rodzaj Maszyny i – gdy otwarto stojącą – numer sztuki (-1: karta rodzaju)
var focus := &""
var focus_inst := -1

var _field: Control
var _slots: Control
var _tip: PanelContainer
var _title: ScreenBanner
var _panel: MachinePanel
var _open_at := {}  # panel do otwarcia po pierwszym ułożeniu (setup z `machine`)
var _kinds: Dictionary = {}  # machine id → MachineSlot
var _floor: Dictionary = {}  # id sztuki → MachineSlot
var _empty: Array[MachineSlot] = []
var _built: Dictionary = {}
var _insts: Dictionary = {}  # id sztuki → wpis snapshotu
var _acts: Dictionary = {}  # machine id → akcja build_machine
var _inserts: Dictionary = {}  # id sztuki → {crystal → akcja insert_crystal}
var _dismantles: Dictionary = {}  # id sztuki → akcja dismantle
var _stock: Dictionary = {}
var _schem: Dictionary = {}  # machine id → węzeł `run.schematics.nodes[]`
var _new: Dictionary = {}  # machine id → schematic id (nowy, nieobejrzany)
var _new_fade: Dictionary = {}  # machine id → s do zgaszenia światła
var _hover := &""
var _hover_inst := -1
var _dwell: SceneTreeTimer
var _sig := ""
var _rare := 0.0
var _dirty := false
var _nt := 0.0


func setup(args: Dictionary) -> void:
	var m := StringName(str(args.get("machine", "")))
	if DB.machine(m) != null:
		_open_at = {"machine": m, "inst": int(args.get("inst", -1)), "from": args.get("from", Rect2())}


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
	var dim := ColorRect.new()  # hala przygaszona – gniazda na pierwszym planie
	dim.color = Color(Pal.VOID_DEEP, DIM_A)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_field.add_child(dim)
	_slots = _layer("Slots")
	_title = ScreenBanner.attach(_field, "SCREEN_TITLE_MACHINES")  # sztandar nazwy ekranu (lewy górny róg)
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
		if _stamping():
			return
		if panel() == null:
			close()
		elif not _panel.drop_crystal():  # Esc odkłada najpierw kryształ z ręki
			close_panel()
	elif panel() != null and not _stamping():
		if e.is_action_pressed(&"ui_left") or e.is_action_pressed(&"ui_right"):
			get_viewport().set_input_as_handled()
			step(1 if e.is_action_pressed(&"ui_right") else -1)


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
	return panel() != null and _panel.stamping()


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
	_stock = snap.get("crystals", {})
	_acts.clear()
	_inserts.clear()
	_dismantles.clear()
	for a: Dictionary in GameAPI.available_actions():
		match a["id"]:
			&"build_machine":
				_acts[StringName(str(a["params"]["machine"]))] = a
			&"dismantle":
				_dismantles[int(a["params"]["machine"])] = a
			&"insert_crystal":
				var by: Dictionary = _inserts.get_or_add(int(a["params"]["machine"]), {})
				by[StringName(str(a["params"]["crystal"]))] = a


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


## Otwarty panel Maszyny (null – spis).
func panel() -> MachinePanel:
	return _panel if is_instance_valid(_panel) and not _panel.leaving else null


func sheet() -> MachineSheet:
	return _panel.sheet() if panel() != null else null


## Przebudowa gniazd, gdy zmieniły się akcje, waluty, Maszyny albo rozmiar pola (sonda/test może wołać wprost).
func refresh() -> void:
	if not Run.is_alive or _field == null or _field.size.x <= 0.0 or _stamping():
		return
	_read()
	var sig := "%s|%d|%d|%s|%s|%s|%s|%s" % [str(_field.size), Run.slots_used, Run.slots_total, str(_stock),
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
	_apply_marks()
	if panel() != null:
		if focus_inst >= 0 and not _insts.has(focus_inst):  # rozebrana – nie ma czego pokazywać
			close_panel()
		else:
			_panel.sync(panel_data(focus, focus_inst))
	elif not _open_at.is_empty():
		var o := _open_at
		_open_at = {}
		mark_seen([o["machine"]])
		_open_panel(o["machine"], int(o["inst"]), o["from"])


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
		SchemBits.build_machine(_acts.get(_panel.def().id, {}))
	if not _new.is_empty():
		mark_seen(_new.keys())


# --- wskazanie i wybór ---------------------------------------------------------------------------------------------

## Wskazanie Maszyny `id` (&"" – nic): etykieta, nowy schemat – obejrzany (po NEW_GRACE_S).
func hover(id: StringName, inst := -1) -> void:
	if panel() != null:
		return
	if id != &"" and DB.machine(id) == null:
		id = &""
	_hover = id
	_hover_inst = inst if id != &"" else -1
	if id != &"" and _nt >= NEW_GRACE_S:
		mark_seen([id])
	_apply_marks()


## Klik gniazda: panel tej Maszyny.
func press(id: StringName, inst := -1) -> void:
	if DB.machine(id) == null or panel() != null:
		return
	mark_seen([id])
	AudioHub.play("ui_click")
	_open_panel(id, inst, _local_rect(id, inst))


# --- panel Maszyny ----------------------------------------------------------------------------------------------------

## Wszystko, co panel pokazuje o Maszynie `id` (sztuce `inst`).
func panel_data(id: StringName, inst: int) -> Dictionary:
	var ring := _ring(id, inst)
	return {"def": DB.machine(id), "sheet_no": number_of(id), "no": ring.find([id, inst]) + 1, "total": ring.size(),
		"act": _acts.get(id, {}), "inst": _insts.get(inst, {}), "known": _known(id), "stock": _stock,
		"inserts": _inserts.get(inst, {}), "dismantle": _dismantles.get(inst, {})}


func _open_panel(id: StringName, inst: int, from: Rect2) -> void:
	focus = id
	focus_inst = inst if _insts.has(inst) else -1
	_hover = &""
	_hover_inst = -1
	_apply_marks()
	if is_instance_valid(_panel):
		_panel.queue_free()
	_panel = MachinePanel.new()
	_field.add_child(_panel)
	_panel.back_requested.connect(close_panel)
	_panel.step_requested.connect(step)
	_panel.build_requested.connect(_on_build)
	_title.visible = false  # prześwitywałby przez poszarpany koniec sztandaru panelu
	_panel.open(_field.size, panel_data(focus, focus_inst), from)


## Kolejka strzałek: stojące sztuki (gdy jest ich więcej niż jedna) albo wszystkie rodzaje.
func _ring(id: StringName, inst: int) -> Array:
	var out: Array = []
	if inst >= 0 and _insts.size() > 1:
		for i: int in _insts:
			out.append([StringName(str(_insts[i]["def"])), i])
		return out
	for f: StringName in FAMS:
		for d: MachineDef in _defs(f):
			out.append([d.id, inst if d.id == id else -1])
	return out


## Sąsiednia Maszyna (`dir` −1 / 1), w kółko.
func step(dir: int) -> void:
	if panel() == null or _stamping():
		return
	var ring := _ring(focus, focus_inst)
	var to: Array = ring[posmod(ring.find([focus, focus_inst]) + dir, ring.size())]
	focus = to[0]
	focus_inst = to[1]
	mark_seen([focus])
	_apply_marks()
	_panel.switch_to(panel_data(focus, focus_inst), dir)


## Powrót do spisu: okno panelu wraca do gniazda.
func close_panel() -> void:
	if panel() == null:
		return
	AudioHub.play("ui_back")
	_title.visible = true
	_panel.leave(_local_rect(focus, focus_inst))


func _local_rect(id: StringName, inst: int) -> Rect2:
	var s := (_floor.get(inst, null) if inst >= 0 else _kinds.get(id, null)) as MachineSlot
	return Rect2(s.position, s.size) if s != null else Rect2()


func _on_build(id: StringName) -> void:
	if SchemBits.build_machine(_acts.get(id, {})):
		close()  # 18.12 (autor): po zakupie od razu ekran główny – tam promień przywołania (MachineSummonFx)
		return
	_sig = ""
	refresh()


# --- wskazania w spisie ------------------------------------------------------------------------------------------

## Prostokąt wnęki rodzaju (px ekranu; pusty, gdy brak).
func machine_rect(id: StringName) -> Rect2:
	var s := _kinds.get(id, null) as MachineSlot
	return s.get_global_rect() if s != null else Rect2()


## Mysz: etykieta pojawia się dopiero, gdy kursor chwilę postoi – przelot nad gniazdami nic nie zmienia.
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
	# gniazda, które zajęłaby wskazana Maszyna
	var kind := _hover if _hover_inst < 0 else &""
	var d := DB.machine(kind) as MachineDef if _acts.has(kind) else null
	var need := d.slot_size if d != null and not on_empty else 0
	for k in _empty.size():
		_empty[k].hint = 0 if k >= need else (1 if need <= _empty.size() else 2)
	_show_tip()


## Krótka etykieta wskazanej Maszyny: nazwa i stan.
func _show_tip() -> void:
	if _tip != null:
		_tip.queue_free()
		_tip = null
	var s := (_floor.get(_hover_inst, null) if _hover_inst >= 0 else _kinds.get(_hover, null)) as MachineSlot
	if _hover == &"" or s == null:
		return
	var a: Dictionary = _acts.get(_hover, {})
	var line := tr("UI_MACHINES_READY")
	var col := Pal.BONE_SHADE
	if _hover_inst >= 0:
		line = tr("UI_MSHEET_BUILT")
	elif a.is_empty():
		line = tr("UI_NO_SCHEMATIC")
	elif not bool(a.get("enabled", false)):
		line = MachineSheet.why_text(a)
		col = Pal.ALARM
	_tip = SchemBits.box(Pal.VOID, 3, Vector4(16, 8, 16, 10), Pal.INK)
	_tip.name = "SlotTip"
	_tip.custom_minimum_size.x = s.size.x  # zakrywa podpis pod wnęką
	var box := UiBits.vbox(4)
	for row: Array in [[tr((DB.machine(_hover) as MachineDef).name_key) if _known(_hover) else "???", Pal.BONE],
			[line, col]]:
		var l := UiBits.label(row[0], &"LabelLabel", row[1])
		l.uppercase = true
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(l)
	_tip.add_child(box)
	_slots.add_child(_tip)
	_tip.reset_size()
	var at := s.position + Vector2((s.size.x - _tip.size.x) * 0.5, s.size.y + TIP_DY)
	_tip.position = Vector2(clampf(at.x, 8, _field.size.x - _tip.size.x - 8), at.y).round()


# --- gniazda --------------------------------------------------------------------------------------------------------

func _fill_slots() -> void:
	UiBits.clear(_slots)
	_tip = null
	_kinds.clear()
	_floor.clear()
	_empty.clear()
	var free := maxi(0, Run.slots_total - Run.slots_used)
	_lintel(FLOOR_Y, tr("UI_MACHINES_FLOOR"), tr("UI_MACHINES_FREE_FMT").format({"n": free, "total": Run.slots_total}))
	_fill_floor(free)
	for i in FAMS.size():
		var y := KINDS_Y + KINDS_STEP * i
		_fam_plate(FAMS[i], y)
		var defs := _defs(FAMS[i])
		for k in defs.size():
			_kind_slot(defs[k], Vector2(KIND_X + KIND_STEP * k, y))


func _lintel(y: float, title: String, right: String) -> void:
	var bar := NinePatchRect.new()  # belka 780 px z nitowanymi końcami, środek powtarzany
	bar.texture = UiAssets.texture(&"slot_lintel", Vector2i(780, int(LINTEL_H)))
	bar.patch_margin_left = 24
	bar.patch_margin_right = 24
	bar.axis_stretch_horizontal = NinePatchRect.AXIS_STRETCH_MODE_TILE
	bar.position = Vector2(X0, y)
	bar.size = Vector2(COL_W, LINTEL_H)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_slots.add_child(bar)
	var row := UiBits.hbox(10)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	row.position = Vector2(X0 + 34, y)
	row.custom_minimum_size = Vector2(COL_W - 68, LINTEL_H)
	var t := UiBits.label(title, &"LabelTitle", Pal.BONE)
	t.uppercase = true
	row.add_child(t)
	row.add_child(TabBits.spacer())
	row.add_child(UiBits.label(right, &"LabelTitle", Pal.BONE_SHADE))
	_slots.add_child(row)


## Tabliczka rodziny z lewej strony rzędu: nazwa, co daje, ile schematów w ręku.
func _fam_plate(f: StringName, y: float) -> void:
	var p := Panel.new()
	p.name = "Family_%s" % f
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override(&"panel", SchemBits.flat(Pal.VOID_2, 4, Vector4.ZERO, Pal.INK))
	p.position = Vector2(X0, y)
	p.size = FAM_SIZE
	p.add_child(LevelPaper.rect(Rect2(4, 4, FAM_SIZE.x - 8, 8), Pal.FAMILY_FRAME.get(f, Pal.PANEL)))
	var rows := [[tr("UI_FAMILY_%s" % String(f).to_upper()), &"LabelPlaque", Pal.BONE, 30.0],
		[tr("UI_BUILD_FAM_SUB_%s" % String(f).to_upper()), &"LabelLabel", Pal.FLESH, 78.0],
		[tr("UI_MACHINES_SCHEM_FMT").format({"have": _fam_have(f), "total": _defs(f).size()}), &"LabelLabel",
			Pal.BONE_SHADE, FAM_SIZE.y - 40.0]]
	for r: Array in rows:
		var l := UiBits.label(r[0], r[1], r[2])
		l.uppercase = true
		l.position = Vector2(18, r[3])
		p.add_child(l)
	var x := 18.0
	for id: StringName in FAM_PAYS[f]:
		var ic := UiAssets.boxed(id, Vector2(48, 54))
		ic.position = Vector2(x, 110)
		p.add_child(ic)
		x += 60.0
	_slots.add_child(p)


## Wszystkie gniazda Piwnicy w jednym rzędzie (gdy się nie mieszczą – w dwóch): Maszyny od największej (rząd zawsze
## się domyka), wolne, zamurowane.
func _fill_floor(free: int) -> void:
	var insts := _insts.values()
	insts.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var sa := (DB.machine(StringName(str(a["def"]))) as MachineDef).slot_size
		var sb := (DB.machine(StringName(str(b["def"]))) as MachineDef).slot_size
		return sa > sb if sa != sb else int(a["id"]) < int(b["id"]))
	var most := maxi(Run.slots_total, Run.floor_sys.max_slots())
	var step_x := MachineSlot.CELL.x + MachineSlot.CELL_GAP
	var in_row := most if step_x * most <= COL_W + 8.0 else ceili(most / 2.0)
	var at := 0
	for m: Dictionary in insts:
		var d := DB.machine(StringName(str(m["def"]))) as MachineDef
		var s := MachineSlot.new(d.slot_size)
		s.name = "Cell_%d" % int(m["id"])
		s.def = d
		s.state = &"used"
		s.crystal = StringName(str(m.get("crystal", "")))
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
		s.mouse_default_cursor_shape = Control.CURSOR_ARROW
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
	_wire(s, d.id, -1)
	_kinds[d.id] = s
	_slots.add_child(s)
	var l := UiBits.label(nm, &"LabelLabel", {&"ready": Pal.BONE, &"blocked": Pal.FLESH}.get(s.state, Pal.FLESH_DARK))
	l.uppercase = true
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.clip_text = true
	l.position = at + Vector2((MachineSlot.KIND.x - KIND_STEP) * 0.5, MachineSlot.KIND.y + 5)
	l.size = Vector2(KIND_STEP, 22)
	l.add_theme_color_override(&"font_outline_color", Pal.VOID_DEEP)
	l.add_theme_constant_override(&"outline_size", 6)
	_slots.add_child(l)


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
