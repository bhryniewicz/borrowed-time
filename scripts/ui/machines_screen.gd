# MachinesScreen – zakładka MASZYNY prawego panelu (wejście: zębatka) = SPIS, w którym się BUDUJE. Pole gry
# (x 0 … 1920 − SidePanelJ4.frame_width(); prawy panel zostaje klikalny) na warstwie zakładek PanelTabs.
#
# Układ (27.12.2026, wytyczne autora): najwyżej MAX_SLOTS małych druków Maszyn wybranej kategorii w jednym rzędzie
# (MachinePermit – pozwolenie na budowę), a na samym dole kamienie kategorii – te same co na wyborze postaci
# (MachineFamilyStones: mechaniczne, Tesla, widmowe, pieczęcie – zgaszone do zakupu; bez nazw i bez dymków).
# Klik w druk = stempel i dopiero po nim `place_requested`: zakładka się zamyka, a gracz wskazuje gniazdo w sali
# (nests/place_mode.gd – tam pada `build_machine` i płaci się koszt; potem przywołanie MachineSummonFx).
# Nie stać – czerwona liczba w cenie, po kliku czerwona obwódka.
# 01.01.2027: z pustego gniazda w sali (`setup({"slot": i, "site": …})`, nests/_hub.gd) – spis „dla tego miejsca”: nad
# drukami wycinek posadzki z gniazdem (nests/site_card.gd), a pieczątka od razu kupuje i stawia w tym gnieździe.
# Prawy przycisk, Esc albo klik w wycinek – rezygnacja bez kosztu.
# Karteczka „stoi: n” na zdjęciu otwiera kartę stojącej sztuki (MachinePanel) – osobny
# ekran: strzałki po stojących, a powrót, Esc i rozbiórka zamykają wszystko do Piwnicy, nie do spisu.
# Najechanie: dymek z opisem i liczbami w wolnym pasie nad rzędem (nie zasłania sąsiednich druków).
#
# Dane (tylko odczyt): `GameAPI.available_actions()` – `build_machine`, `insert_crystal`, `dismantle`;
# `Run.snapshot()` – `machines`, `crystals`, `schematics.nodes[]`; definicje z DB. Akcje: `schematics_mark_seen`
# (kryształy i rozbiórka – MachinePanel), a bez gniazd (dawna siatka) od razu `build_machine`. Piasek nie staje.
# Odświeżanie: zdarzenia EventBus (`TabBits.EVENTS`) + rzadki zegar RARE_S, gdy któryś koszt jest w piasku.
# Nowy schemat (`nodes[].new`): światło z oddechem i romb na zdjęciu, romb na kamieniu jego kategorii; obejrzany po
# najechaniu albo kliknięciu, reszta przy wyjściu; „Ogranicz ruch” – bez oddechu i bez wjazdu druków.
# API (kontrakt PanelTabs): `setup({"machine": id, "inst": n, "from": Rect2})` – karta stojącej sztuki (bez sztuki:
# spis na kategorii tej Maszyny); sygnały `close_requested`, `tab_requested`, `place_requested`, `move_requested`;
# dla sond i testów: `pick(family)`,
# `hover(id)`, `press(id, inst)` (karta), `build(id)` (stempel), `finish_stamp()`, `can_build(id)`, `machine_rect(id)`,
# `build_rect(id)`, `slot(id)`, `family_tab(family)`, `panel()`, `sheet()`, `step(dir)`, `close_panel()`.
class_name MachinesScreen
extends Control

signal close_requested
@warning_ignore("unused_signal")
signal tab_requested(id: StringName, args: Dictionary)
signal place_requested(machine: StringName)  # podbity druk: wskaż gniazdo
signal move_requested(inst: int)  # PRZENIEŚ na druku stojącej

const FAMS: Array[StringName] = MachineDef.FAMILIES  # rodziny pułapek (25.12.2026)
const SITE_CARD := preload("res://scripts/ui/nests/site_card.gd")
const BG_ID := &"machines_room_bg"
const MAX_SLOTS := 4  # najwyżej tyle Maszyn naraz (autor 26.12.2026)
const SLOT_GAP := 36.0
const STONES_BOTTOM := 24.0  # jak na ekranie wyboru postaci
const ENTER_S := 0.18
const ENTER_STEP_S := 0.04
const ENTER_DY := 26.0
const TIP_W := 400.0
const TIP_PAD := 15.0
const TIP_GAP := 10.0
const TITLE_END := Vector2(304, ScreenBanner.TOP_Y + 90)  # sztandar nazwy ekranu – wyższy dymek staje obok niego
const RARE_S := 1.0
const SITE_TOP := 18.0
const DWELL_S := 0.2  # kursor przelatujący nad drukami nie otwiera dymka
const DIM_A := 0.5
const NEW_FADE_S := 0.6
## najechanie zaraz po wejściu (kursor już nad pozycją) nie oznacza obejrzenia – gracz ma najpierw zobaczyć światło
const NEW_GRACE_S := 1.0
## waluty kosztu w kolejności pokazywania; `crystal_any` żadna Maszyna dziś nie ma
const COSTS: Array[String] = ["sand_s", "blood", "souls", "scrap"]
## powody odmowy, które widać po czerwonej liczbie ceny – druk nie pisze ich słowami
const POOR: Array[StringName] = [&"no_sand", &"no_blood", &"no_souls", &"no_scrap"]

## ostatnio otwarty rodzaj Maszyny i – gdy otwarto stojącą – numer sztuki (-1: karta rodzaju)
var focus := &""
var focus_inst := -1
## gniazdo wybrane w sali przed wejściem (-1 – najpierw Maszyna, potem miejsce)
var target := -1

var _field: Control
var _slots: Control
var _tip: PanelContainer
var _stones: MachineFamilyStones
var _title: ScreenBanner
var _panel: MachinePanel
var _card_only := false  # wejście z posadzki prosto na kartę – spisu gracz nie widział
var _site := {}
var _site_card: SITE_CARD
var _open_at := {}  # panel do otwarcia po pierwszym ułożeniu (setup z `machine`)
var _family: StringName = FAMS[0]  # wybrana kategoria
var _kinds: Dictionary = {}  # machine id → MachinePermit (tylko wybrana kategoria)
var _shown := ""  # co stoi w `_slots`: kategoria i rozmiar pola
var _built: Dictionary = {}
var _insts: Dictionary = {}  # id sztuki → wpis snapshotu
var _acts: Dictionary = {}  # machine id → akcja build_machine
var _inserts: Dictionary = {}  # id sztuki → {crystal → akcja insert_crystal}
var _dismantles: Dictionary = {}  # id sztuki → akcja dismantle
var _moves: Dictionary = {}  # id sztuki → akcja move_machine
var _repairs: Dictionary = {}  # id sztuki → akcja repair_machine
var _stock: Dictionary = {}
var _schem: Dictionary = {}  # machine id → węzeł `run.schematics.nodes[]`
var _new: Dictionary = {}  # machine id → schematic id (nowy, nieobejrzany)
var _new_fade: Dictionary = {}  # machine id → s do zgaszenia światła
var _hover := &""
var _stamping := &""  # druk podbity, za chwilę wskazywanie gniazda
var _dwell: SceneTreeTimer
var _sig := ""
var _rare := 0.0
var _dirty := false
var _nt := 0.0


func setup(args: Dictionary) -> void:
	target = int(args.get("slot", -1))
	_site = args.get("site", {})
	var m := StringName(str(args.get("machine", "")))
	if DB.machine(m) != null:
		_family = (DB.machine(m) as MachineDef).family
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
	var dim := ColorRect.new()  # hala przygaszona – druki na pierwszym planie
	dim.color = Color(Pal.VOID_DEEP, DIM_A)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_field.add_child(dim)
	_stones = MachineFamilyStones.new()
	_stones.setup(FAMS, FAMS.find(_family))
	_stones.set_locked(FAMS.filter(func(f: StringName) -> bool: return Run.is_family_locked(f)))
	_stones.picked.connect(func(i: int) -> void: pick(FAMS[i]))
	_stones.hovered.connect(func(i: int) -> void:
		if i >= 0 and panel() == null:
			AudioHub.play("ui_hover"))
	_field.add_child(_stones)
	_stones.enter()
	_slots = _layer("Slots")
	_title = ScreenBanner.attach(_field, "SCREEN_TITLE_MACHINES")  # sztandar nazwy ekranu (lewy górny róg)
	if target >= 0:
		_site_card = SITE_CARD.new()
		_site_card.setup(_site)
		_site_card.cancelled.connect(_drop_site)
		_field.add_child(_site_card)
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


## Rezygnacja z wybranego miejsca: nic nie zapłacone, wracamy do sali.
func _drop_site() -> void:
	if _stamping == &"" and panel() == null:
		AudioHub.play("ui_back")
		close()


func _input(e: InputEvent) -> void:
	var b := e as InputEventMouseButton
	if b != null and b.pressed and b.button_index == MOUSE_BUTTON_RIGHT and target >= 0 and panel() == null \
			and is_visible_in_tree():  # druki same biorą mysz, więc prawy przycisk łapiemy tutaj
		get_viewport().set_input_as_handled()
		_drop_site()
		return
	if e.is_action_pressed(&"ui_cancel") and not e.is_echo() and is_visible_in_tree():
		get_viewport().set_input_as_handled()
		if _stamping != &"":  # stempel już spada – za chwilę i tak zamknie zakładkę
			return
		if panel() == null:
			close()
		elif not _panel.drop_crystal():  # Esc odkłada najpierw kryształ z ręki
			close_panel()
	elif panel() != null:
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
				(_kinds[id] as MachinePermit).fresh = 0.0
	_apply_fresh()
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
	_moves.clear()
	_repairs.clear()
	for a: Dictionary in GameAPI.available_actions():
		match a["id"]:
			&"build_machine":
				_acts[StringName(str(a["params"]["machine"]))] = a
			&"dismantle":
				_dismantles[int(a["params"]["machine"])] = a
			&"move_machine":
				_moves[int(a["params"]["machine"])] = a
			MachineHealth.ACTION_REPAIR:
				_repairs[int(a["preview"]["machine"])] = a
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


## Czy gracz zna tę Maszynę (nazwa i opis na karcie); nieznana bez schematu – `???`.
func _known(id: StringName) -> bool:
	return _acts.has(id) or _built.has(id) or not SchemBits.unknown(_schem.get(id, {}))


## Schemat w ręku i stać – kartę można podbić.
func can_build(id: StringName) -> bool:
	return bool((_acts.get(id, {}) as Dictionary).get("enabled", false))


## Otwarty panel Maszyny (null – spis).
func panel() -> MachinePanel:
	return _panel if is_instance_valid(_panel) and not _panel.leaving else null


## Czy to karta stojącej Maszyny (od klatki wejścia z posadzki do zwolnienia ekranu), a nie zakładka MASZYNY.
func is_card() -> bool:
	return is_instance_valid(_panel) or int(_open_at.get("inst", -1)) >= 0


func sheet() -> MachineSheet:
	return _panel.sheet() if panel() != null else null


## Przebudowa gniazd, gdy zmieniły się akcje, waluty, Maszyny albo rozmiar pola (sonda/test może wołać wprost).
func refresh() -> void:
	if not Run.is_alive or _field == null or _field.size.x <= 0.0:
		return
	_read()
	var sig := "%s|%s|%s|%s|%s|%s|%s|%s" % [str(_field.size), str(wallet()), str(_stock),
		str(_insts.values().map(func(m: Dictionary) -> String:
			return "%s:%s:%s:%s:%s" % [str(m["id"]), str(m.get("crystal", "")), str(m.get("cycles", 0)),
				str(m.get("last_loot", {})), str(m.get("hp", 0))])),
		str(_repairs.values().map(func(a: Dictionary) -> String: return str(a["why_disabled"]))),
		str(_new.keys()),
		str(_acts.values().map(func(a: Dictionary) -> String:
			return "%s:%s:%s" % [str(a["params"]), str(a.get("cost", {})), str(a.get("why_disabled", ""))])),
		str(_schem.values().map(func(n: Dictionary) -> String:
			return "%s:%s" % [str(n.get("id", "")), str(n.get("state", ""))]))]
	if sig == _sig:
		return
	_sig = sig
	_fill()
	if panel() != null:
		if focus_inst >= 0 and not _insts.has(focus_inst):  # rozebrana – nie ma czego pokazywać
			close_panel()
		else:
			_panel.sync(panel_data(focus, focus_inst))
	elif not _open_at.is_empty():
		var o := _open_at
		_open_at = {}
		mark_seen([o["machine"]])
		if _insts.has(int(o["inst"])):
			_card_only = true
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
			(_kinds[id] as MachinePermit).fresh = clampf(float(_new_fade[id]) / NEW_FADE_S, 0.0, 1.0)
	for id: Variant in _new:
		if _kinds.has(id):
			var b := MachinePermit.BREATH
			(_kinds[id] as MachinePermit).fresh = 1.0 if Settings.reduce_motion \
				else 1.0 - b.y * 0.5 + b.y * 0.5 * sin(_nt * TAU / b.x)


func _exit_tree() -> void:
	if not _new.is_empty() and not _card_only:
		mark_seen(_new.keys())


# --- wskazanie i klik ------------------------------------------------------------------------------------------------

## Wybór kategorii: jej kamień świeci, nad nim druki Maszyn tej rodziny.
func pick(fam: StringName) -> void:
	if fam == _family or not FAMS.has(fam) or panel() != null or _stamping != &"":
		return
	AudioHub.play("stone_press", {"pitch": 1.2, "volume_db": -4.0})
	_select(fam)
	_hover = &""
	_fill()


func _select(fam: StringName) -> void:
	var to := FAMS.find(fam)
	_stones.select(to, signi(to - FAMS.find(_family)))
	_family = fam


## Wskazanie Maszyny `id` (&"" – nic): dymek, nowy schemat – obejrzany (po NEW_GRACE_S).
func hover(id: StringName) -> void:
	if panel() != null or _stamping != &"":
		return
	if id != &"" and DB.machine(id) == null:
		id = &""
	if id != &"" and id != _hover:
		AudioHub.play("ui_hover")
	_hover = id
	if id != &"" and _nt >= NEW_GRACE_S:
		mark_seen([id])
	_apply_marks()


## Karteczka „stoi: n”: karta stojącej sztuki (`inst` −1: pierwsza); niestojąca karty nie ma.
func press(id: StringName, inst := -1) -> void:
	if DB.machine(id) == null or panel() != null or _stamping != &"":
		return
	mark_seen([id])
	if inst < 0:
		inst = _first_inst(id)
	if _insts.has(inst):
		AudioHub.play("ui_click")
		_open_panel(id, inst, _local_rect(id))
	elif not _acts.has(id) and slot(id) != null:
		slot(id).deny()


## Klik w druk: stempel, a po nim wskazywanie gniazda (`finish_stamp`); odmowa – `MachinePermit.deny`.
func build(id: StringName) -> void:
	if panel() != null or _stamping != &"" or slot(id) == null:
		return
	mark_seen([id])
	if not can_build(id):
		slot(id).deny()
		return
	_stamping = id
	_drop_tip()
	slot(id).stamp()


## Odcisk na papierze: sala i wybór gniazda (nic jeszcze nie zapłacone). Gdy logika w tej chwili już odmawia – odcisk
## znika, zakładka zostaje.
func finish_stamp() -> void:
	var id := _stamping
	if id == &"":
		return
	_stamping = &""
	_read()
	var go := can_build(id)
	if go and target >= 0 and (_acts[id]["slots"] as Array).has(target):
		go = bool(GameAPI.decide({"id": "build_machine",
			"params": {"machine": String(id), "slot": target}}).get("ok", false))
	elif go and Run.floor_sys.nested:  # także gdy wybrane gniazdo w tym czasie przepadło – gracz wskaże inne
		place_requested.emit(id)
	elif go:
		go = SchemBits.build_machine(_acts[id])
	if go:
		close()  # 18.12 (autor): po zakupie od razu ekran główny
		return
	slot(id).unstamp()
	slot(id).deny()
	_sig = ""
	refresh()


func _first_inst(id: StringName) -> int:
	for i: int in _insts:
		if StringName(str(_insts[i]["def"])) == id:
			return i
	return -1


# --- panel Maszyny ----------------------------------------------------------------------------------------------------

## Wszystko, co karta pokazuje o stojącej sztuce `inst` Maszyny `id`.
func panel_data(id: StringName, inst: int) -> Dictionary:
	var ring := _ring(id, inst)
	return {"def": DB.machine(id), "sheet_no": number_of(id), "no": ring.find([id, inst]) + 1, "total": ring.size(),
		"act": _acts.get(id, {}), "inst": _insts.get(inst, {}), "known": _known(id), "stock": _stock,
		"inserts": _inserts.get(inst, {}), "dismantle": _dismantles.get(inst, {}),
		"move": _moves.get(inst, {}), "repair": _repairs.get(inst, {})}


func _open_panel(id: StringName, inst: int, from: Rect2) -> void:
	focus = id
	focus_inst = inst if _insts.has(inst) else -1
	_hover = &""
	_apply_marks()
	if is_instance_valid(_panel):
		_panel.queue_free()
	_panel = MachinePanel.new()
	_field.add_child(_panel)
	_panel.back_requested.connect(close_panel)
	_panel.step_requested.connect(step)
	_panel.move_requested.connect(_on_move)
	_title.visible = false  # prześwitywałby przez poszarpany koniec sztandaru panelu
	if _site_card != null:
		_site_card.visible = false
	_panel.open(_field.size, panel_data(focus, focus_inst), from)


## Kolejka strzałek karty: stojące sztuki.
func _ring(_id: StringName, _inst: int) -> Array:
	return _insts.keys().map(func(i: int) -> Array: return [StringName(str(_insts[i]["def"])), i])


## Sąsiednia Maszyna (`dir` −1 / 1), w kółko.
func step(dir: int) -> void:
	if panel() == null or _insts.size() < 2:
		return
	var ring := _ring(focus, focus_inst)
	var to: Array = ring[posmod(ring.find([focus, focus_inst]) + dir, ring.size())]
	focus = to[0]
	focus_inst = to[1]
	mark_seen([focus])
	_apply_marks()
	_panel.switch_to(panel_data(focus, focus_inst), dir)


## Koniec karty (powrót, Esc, rozbiórka): zawsze Piwnica, także po wejściu ze spisu.
func close_panel() -> void:
	if panel() == null:
		return
	AudioHub.play("ui_back")
	_panel.leave()
	close()


## PRZENIEŚ na druku: karta znika, gniazdo wskazuje się w sali.
func _on_move(inst: int) -> void:
	move_requested.emit(inst)
	close_panel()


func _local_rect(id: StringName) -> Rect2:
	var s := slot(id)
	return Rect2(s.position, s.size) if s != null else Rect2()


# --- spis ----------------------------------------------------------------------------------------------------------

## Druk Maszyny wybranej kategorii (null – inna kategoria).
func slot(id: StringName) -> MachinePermit:
	return _kinds.get(id, null) as MachinePermit


## Prostokąt druku Maszyny / jego pola stempla (px ekranu; pusty, gdy nie ma go na ekranie).
func machine_rect(id: StringName) -> Rect2:
	return slot(id).get_global_rect() if slot(id) != null else Rect2()


func build_rect(id: StringName) -> Rect2:
	return slot(id).field_rect() if slot(id) != null else Rect2()


## Kamień kategorii.
func family_tab(fam: StringName) -> Control:
	return _stones.tiles()[FAMS.find(fam)]


## Druki; węzły powstają od nowa tylko przy zmianie kategorii albo rozmiaru pola.
func _fill(move := true) -> void:
	_stones.position = Vector2(roundf((_field.size.x - _stones.size.x) * 0.5),
		_field.size.y - STONES_BOTTOM - CharStoneRow.row_height())
	if _site_card != null:
		_site_card.reset_size()
		_site_card.position = Vector2(maxf(TITLE_END.x, (_field.size.x - _site_card.size.x) * 0.5), SITE_TOP).round()
	var shown := "%s|%s" % [_family, str(_field.size)]
	if shown != _shown:
		var turned := _shown != "" and _shown.get_slice("|", 0) != String(_family)
		_shown = shown
		UiBits.clear(_slots)
		_drop_tip()
		_kinds.clear()
		var defs := _defs(_family).slice(0, MAX_SLOTS)
		for k in defs.size():
			var d := defs[k] as MachineDef
			var s := MachinePermit.new(d, number_of(d.id), k)
			s.position = _slot_at(k, defs.size())
			s.build_pressed.connect(build)
			s.card_pressed.connect(press)
			s.pointed.connect(_on_pointed)
			s.stamped.connect(func(_id: StringName) -> void: finish_stamp())
			_kinds[d.id] = s
			_slots.add_child(s)
			if turned and move and not Settings.reduce_motion:
				_enter_slot(s, k)
	for id: StringName in _kinds:
		slot(id).show_state(_slot_state(id))
	_apply_marks()


func _enter_slot(s: Control, k: int) -> void:
	var y := s.position.y
	s.position.y = y + ENTER_DY
	s.modulate.a = 0.0
	var tw := s.create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(s, "position:y", y, ENTER_S).set_delay(ENTER_STEP_S * k)
	tw.tween_property(s, "modulate:a", 1.0, ENTER_S).set_delay(ENTER_STEP_S * k)


## Rząd druków w połowie między sztandarem nazwy ekranu a kamieniami rodzajów.
func _slot_at(k: int, n: int) -> Vector2:
	var step := MachinePermit.SIZE.x + SLOT_GAP
	var y := roundf((TITLE_END.y + _stones.position.y - MachinePermit.SIZE.y) * 0.5)
	return Vector2(roundf((_field.size.x - step * n + SLOT_GAP) * 0.5) + step * k, y)


## Zasoby gracza w jednostkach kosztu (sekundy piasku, sztuki).
static func wallet() -> Dictionary:
	return {"sand_s": floorf(Hourglass.sand_s()), "blood": Run.blood, "souls": Run.souls, "scrap": Run.scrap}


func _slot_state(id: StringName) -> Dictionary:
	var a: Dictionary = _acts.get(id, {})
	var why := str(a.get("why_disabled", ""))
	var have := wallet()
	var costs: Array = []
	for k in COSTS:
		var v := float((a.get("cost", {}) as Dictionary).get(k, 0.0))
		if v > 0.0:  # logika podaje tylko pierwszy powód – brak każdej waluty widać po zapasie
			costs.append([k, Hourglass.format_seconds(ceili(v)) if k == "sand_s" else str(int(v)),
				float(have[k]) < v])
	var state := &"locked"
	if not a.is_empty():
		state = &"ready" if can_build(id) else (&"poor" if POOR.has(StringName(why)) else &"blocked")
	return {"state": state, "info": _info(id),
		"title": tr((DB.machine(id) as MachineDef).name_key) if _known(id) else "???",
		"count": int(_built.get(id, 0)), "costs": costs,
		"why": tr("WHY_%s" % why.to_upper()) if state == &"blocked" and why != "" else ""}


## Linie informacji druku – to samo, co na karcie stojącej Maszyny (nieznana: `?`).
func _info(id: StringName) -> Array:
	var d := DB.machine(id) as MachineDef
	var rows := TrapInfo.rows(d, TrapSystem.def_json(d))
	return rows if _known(id) else rows.map(func(r: Array) -> Array: return [r[0], "?"])


## Mysz: druk unosi się od razu, dymek dopiero, gdy kursor chwilę postoi.
func _on_pointed(id: StringName, on: bool) -> void:
	if not on and slot(id) != null and slot(id).get_global_rect().has_point(get_global_mouse_position()):
		return  # kursor zszedł na karteczkę „stoi” tego samego druku
	if panel() != null or _stamping != &"":
		return
	var to := id if on else &""
	if to != _hover:
		if on:
			AudioHub.play("ui_hover")
		_hover = to
		_drop_tip()
		_apply_hot()
	_dwell = get_tree().create_timer(DWELL_S)
	_dwell.timeout.connect(_dwelt.bind(_dwell, to))


func _dwelt(t: SceneTreeTimer, id: StringName) -> void:
	if t == _dwell and is_inside_tree() and id == _hover:
		hover(id)


func _apply_hot() -> void:
	for id: StringName in _kinds:
		slot(id).hot = id == _hover


func _apply_marks() -> void:
	_apply_hot()
	var fams: Dictionary = {}
	for m: StringName in _new:
		fams[(DB.machine(m) as MachineDef).family] = true
	_stones.set_fresh(fams)
	_show_tip()


func _drop_tip() -> void:
	if _tip != null:
		_tip.queue_free()
		_tip = null


## Karteczka UiTip z nagłówkiem i wierszami, nad punktem `foot` (środek dolnej krawędzi), w granicach pola.
func _make_tip(id: String, head: String, lines: Array[String], foot: Vector2, w: float) -> PanelContainer:
	var t := UiTip.panel()
	t.name = id
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.z_index = 5
	var box := UiBits.vbox(4)
	box.add_child(UiTip.head(head))
	for line in lines:
		box.add_child(UiTip.text(line, w))
	t.add_child(box)
	_field.add_child(t)
	t.reset_size()
	_place_tip(t, foot)
	_place_tip.call_deferred(t, foot)  # wysokość znana dopiero po zawinięciu tekstu
	return t


func _place_tip(t: PanelContainer, foot: Vector2) -> void:
	if not is_instance_valid(t):
		return
	t.reset_size()
	var y := maxf(TIP_GAP, foot.y - t.size.y)
	var left := TIP_GAP if y >= TITLE_END.y else TITLE_END.x
	t.position = Vector2(clampf(foot.x - t.size.x * 0.5, left, _field.size.x - TIP_GAP - t.size.x), y).round()


## Dymek wskazanej Maszyny nad jej drukiem: co robi; bez schematu – skąd go wziąć.
func _show_tip() -> void:
	_drop_tip()
	var s := slot(_hover)
	if s == null or _stamping != &"":
		return
	_tip = _make_tip("SlotTip", tr(s.def.name_key) if _known(_hover) else "???", _tip_lines(s.def),
		s.position + Vector2(s.size.x * 0.5, -MachinePermit.LIFT - TIP_GAP), TIP_W - TIP_PAD * 2.0)


func _tip_lines(d: MachineDef) -> Array[String]:
	var out: Array[String] = []
	var a: Dictionary = _acts.get(d.id, {})
	if a.is_empty():
		out.append(tr("UI_MACHINES_SCHEM_FROM_BONUS"))
		return out
	var prev: Dictionary = a.get("preview", {})
	out.append(tr(d.desc_key).format(prev.get("desc_args", {})))
	return out
