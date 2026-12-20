# MachinesScreen – zakładka MASZYNY prawego panelu (17.12.2026; przeróbka 20.12.2026 wg autora: „ma być tylko
# grafika i te maszyny do kupna, nic więcej”, bez liczników zasobów – zasoby widać na prawym panelu).
# Pole gry (x 0 … 1920 − SidePanelJ4.frame_width(); prawy panel zostaje widoczny i klikalny, ikona MASZYN w nim
# w stanie aktywnym – PanelTabs) na warstwie zakładek PanelTabs (bez własnej CanvasLayer).
#
# Układ (px pola 1401×1080):
# - tło: `machines_room_bg` (grafika autora – mglista hala z kotłami, prasą i sztandarami; art/v3/gen_machines_bg.py),
#   na całe pole, bez dokładanych świateł;
# - sztandar nazwy ekranu (ScreenBanner, lewy górny róg);
# - 12 Maszyn w dwóch rzędach – górny na pomoście hali, dolny na posadzce (linie y z machines-room.json); rodziny
#   kolumnami po dwie (VERDICT · TRIAL · PENANCE), w rodzinie tier rosnąco. Pod Maszyną plakietka (ramka w kolorze
#   rodziny): nazwa + cena budowy liczbami (ikona waluty / piasek `m:ss`; brak środków – liczba `alarm`). Bez
#   schematu: ciemna sylwetka + kłódka, w plakietce cena schematu albo cel (`TRIAL 0/30`) / `LOCKED`.
#   Zbudowane – `×n` przy Maszynie; nowy schemat – romb `bone` nad Maszyną.
# - najechanie: biała poświata (`bone`) za Maszyną + ramka plakietki `bone`; u dołu pola szeroki niski papirus
#   (`ui_wide_scroll`, styl papirusów Ocalonego) z nazwą, linią rodziny, opisem i tym, co zrobi klik – bez ceny
#   (cena stoi w plakietce). Rozwija się w poziomie ~0,15 s; „Ogranicz ruch” – bez przejść.
#
# Klik w Maszynę: schemat w ręku i stać → `build_machine` (GameAPI.decide), zakładka się zamyka (na ekranie
# głównym promień przywołania – MachineSummonFx); bez schematu, ale da się go zdobyć → sygnał
# `tab_requested(&"shop", {"tab": "schematics"})` (sklep, półka schematów). Nic nie liczy – dostępność, koszt i powód
# blokady z `GameAPI.available_actions()` (`build_machine`), stan schematów z `Run.snapshot().schematics.nodes[]`.
# Nowy schemat (`nodes[].new`) – obejrzany (`schematics_mark_seen`) po najechaniu albo kliknięciu, pozostałe przy
# wyjściu z ekranu.
# Odświeżanie: zdarzenia EventBus (`TabBits.EVENTS`) + rzadki zegar RARE_S, gdy któryś koszt jest w piasku.
# API (kontrakt zakładki PanelTabs): `setup({"machine": id})` (opcjonalnie – ta Maszyna od razu wskazana),
# sygnały `close_requested` (Esc / `close()`), `tab_requested(id, args)`; dla sond i testów: `hover(id)`,
# `press(id)`, `can_build(id)`, `machine_rect(id)`.
class_name MachinesScreen
extends Control

signal close_requested
signal tab_requested(id: StringName, args: Dictionary)

const FAMS: Array[StringName] = [&"verdict", &"trial", &"penance"]
const BG_ID := &"machines_room_bg"
const TIP_ID := &"ui_wide_scroll"
const GEO_PATH := "res://assets/sprites/v3/machines_room/machines-room.json"
## Maszyna na ekranie (pole bryły ×1) i rozstaw kolumn; między rodzinami dodatkowa przerwa.
const ART := 204.0
const COL_STEP := 212.0
const FAM_GAP := 34.0
## Linie stóp rzędów (px pola) – zapas, gdy brak machines-room.json; z pliku: pomost i posadzka hali.
const ROW_FEET := [548.0, 852.0]
const FEET_LIFT := [36.0, 41.0]  # stopy nad linią z obrazu – plakietki dolnego rzędu mieszczą się nad papirusem
const SINK := 10.0  # przezroczysty margines pod bryłą w ilustracji – stopy wchodzą w linię
const PLATE_W := 184.0
const PLATE_GAP := 6.0
## Biała poświata za wskazaną Maszyną: rozmiar względem ART, siła, czas wejścia/wyjścia.
const GLOW_K := 1.7
const GLOW_A := 0.6
const GLOW_S := 0.12
## Papirus opisu: skala pixel artu, odstęp od dołu pola, marginesy treści (px ekranu), czas rozwinięcia.
const TIP_SCALE := 2
const TIP_EDGE := 24  # px grafiki: lewy/prawy kraniec papirusu (NinePatch)
const TIP_BOTTOM := 14.0
const TIP_PAD := Vector4(56, 34, 56, 30)
const TIP_SIDE_W := 330.0
const TIP_OPEN_S := 0.15
const RARE_S := 1.0
## najechanie zaraz po wejściu (kursor już nad pozycją) nie oznacza obejrzenia nowego schematu
const NEW_GRACE_S := 1.0

var focus := &""

var _field: Control
var _bg: TextureRect
var _glow: _Glow
var _items: Control
var _marks: _Marks
var _tip: Control
var _tip_bg: NinePatchRect
var _tip_body: Control
var _tip_tw: Tween
var _hits: Dictionary = {}  # machine id → Rect2 (px pola: bryła + plakietka)
var _art_rects: Dictionary = {}  # machine id → Rect2 bryły
var _plates: Dictionary = {}  # machine id → J4Box plakietki
var _glow_k: Dictionary = {}  # machine id → 0..1 (poświata)
var _built: Dictionary = {}
var _acts: Dictionary = {}  # machine id → akcja build_machine
var _schem: Dictionary = {}  # machine id → węzeł `run.schematics.nodes[]`
var _new: Dictionary = {}  # machine id → schematic id (nowy, nieobejrzany)
var _sig := ""
var _rare := 0.0
var _dirty := false
var _hover := &""
var _tip_id := &""
var _nt := 0.0
var _geo: Dictionary = {}


func setup(args: Dictionary) -> void:
	var m := StringName(str(args.get("machine", "")))
	if DB.machine(m) != null:
		focus = m


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if FileAccess.file_exists(GEO_PATH):
		var g: Variant = JSON.parse_string(FileAccess.get_file_as_string(GEO_PATH))
		if g is Dictionary:
			_geo = g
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
	_bg = TextureRect.new()
	_bg.name = "Room"
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg.texture = UiAssets.texture(BG_ID, Vector2i(1401, 1080))
	UiAssets.apply_filter(_bg, BG_ID)
	_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_field.add_child(_bg)
	_glow = _Glow.new(self)
	_glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_field.add_child(_glow)
	_items = Control.new()
	_items.name = "Items"
	_items.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_items.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_field.add_child(_items)
	_marks = _Marks.new(self)
	_marks.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_field.add_child(_marks)
	_build_tip()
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
	_step_glow(delta)
	_rare -= delta
	if _rare <= 0.0:
		_rare = RARE_S
		if _sand_priced():
			_dirty = true
	if _dirty:
		_dirty = false
		refresh()


## Poświata: wskazana Maszyna rośnie do 1, pozostałe gasną (GLOW_S); „Ogranicz ruch” – od razu.
func _step_glow(delta: float) -> void:
	var changed := false
	var ids: Array = _glow_k.keys()
	if _hover != &"" and not ids.has(_hover):
		ids.append(_hover)
	for id: Variant in ids:
		var want := 1.0 if id == _hover else 0.0
		var k := float(_glow_k.get(id, 0.0))
		var nk := want if Settings.reduce_motion else move_toward(k, want, delta / GLOW_S)
		if not is_equal_approx(nk, k) or not _glow_k.has(id):
			changed = true
		if nk <= 0.0 and want <= 0.0:
			_glow_k.erase(id)
		else:
			_glow_k[id] = nk
	if changed:
		_glow.queue_redraw()


## Czy któryś pokazany koszt jest w piasku – dostępność zmienia się z upływem czasu.
func _sand_priced() -> bool:
	for a: Dictionary in _acts.values():
		if float((a.get("cost", {}) as Dictionary).get("sand_s", 0.0)) > 0.0:
			return true
	for n: Dictionary in _schem.values():
		if float((n.get("price", {}) as Dictionary).get("sand_s", 0.0)) > 0.0:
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


## Węzeł schematu da się zdobyć (jest, niekupiony, nie legendarny).
func _can_get(n: Dictionary) -> bool:
	var st := str(n.get("state", ""))
	return not n.is_empty() and st != "bought" and st != "legendary_locked" and not bool(n.get("legendary", false))


func _name_of(d: MachineDef) -> String:
	var n: Dictionary = _schem.get(d.id, {})
	if not _acts.has(d.id) and not n.is_empty():
		return SchemBits.name_of(n)
	return tr(d.name_key)


## Schemat w ręku i stać – klik buduje.
func can_build(id: StringName) -> bool:
	return bool((_acts.get(id, {}) as Dictionary).get("enabled", false))


## Przebudowa, gdy zmieniły się akcje, waluty, schematy albo rozmiar pola (sonda/test może wołać wprost).
func refresh() -> void:
	if not Run.is_alive or _field == null or _field.size.x <= 0.0:
		return
	_read()
	var snap := Run.snapshot()
	var sig := "%s|%d|%d|%d|%d|%d|%s|%s|%s|%s" % [str(_field.size), int(snap.get("blood", 0)),
		int(snap.get("souls", 0)), int(snap.get("scrap", 0)), Run.slots_used, Run.slots_total, str(_built),
		str(_new.keys()),
		str(_acts.values().map(func(a: Dictionary) -> String:
			return "%s:%s:%s" % [str(a["params"]), str(a.get("cost", {})), str(a.get("why_disabled", ""))])),
		str(_schem.values().map(func(n: Dictionary) -> String:
			return "%s:%s:%s:%s" % [str(n.get("id", "")), str(n.get("state", "")), str(n.get("goal", {})),
				str(n.get("price", {}))]))]
	if sig == _sig:
		return
	_sig = sig
	_fill()
	if _hover == &"" and focus != &"" and _tip_id == &"":
		_hover = focus  # wejście z `setup({"machine"})` – ta Maszyna od razu wskazana
	_show_tip(_hover, true)
	_marks.queue_redraw()
	_glow.queue_redraw()


# --- Maszyny na tle ------------------------------------------------------------------------------------------------

## Linie stóp rzędów: pomost i posadzka z obrazu (machines-room.json), inaczej ROW_FEET.
func _row_feet(r: int) -> float:
	var key := "platform_y" if r == 0 else "floor_y"
	return float(_geo.get(key, ROW_FEET[r])) - float(FEET_LIFT[r])


func _fill() -> void:
	UiBits.clear(_items)
	_hits.clear()
	_art_rects.clear()
	_plates.clear()
	var cols := FAMS.size() * 2
	var span := COL_STEP * (cols - 1) + FAM_GAP * (FAMS.size() - 1)
	var x0 := roundf(_field.size.x * 0.5 - span * 0.5)
	var first_ready := true
	for fi in FAMS.size():
		var defs := _defs(FAMS[fi])
		for k in defs.size():
			var d := defs[k] as MachineDef
			var col := fi * 2 + (k % 2)
			var row := mini(1, k / 2)
			var cx := x0 + COL_STEP * col + FAM_GAP * fi
			var hit := _item(d, Vector2(cx, roundf(_row_feet(row))))
			if first_ready and can_build(d.id):
				first_ready = false
				TutorialHint.tag(hit, "build_confirm")  # samouczek modalny (D250) – pierwsza Maszyna do zbudowania


## Maszyna (Prop – obrys `void`, cień rzucony i kontaktowy), `×n`, kłódka bez schematu, plakietka, pole kliku.
func _item(d: MachineDef, feet: Vector2) -> Control:
	var a: Dictionary = _acts.get(d.id, {})
	var locked := a.is_empty()
	var r := UiAssets.boxed(d.art_id, Vector2(ART, ART))
	if locked:  # bez schematu: ciemna sylwetka (obrys zostaje – bryła czytelna)
		r.self_modulate = Pal.ASH_LIGHT
	var prop := TabBackdrop.make_prop(r, {"rim": false, "pool": false, "shadow_w": 0.75, "drop": Vector2(8, 8),
		"drop_alpha": 0.5, "lift": 0.08})
	prop.position = (feet + Vector2(-ART * 0.5, SINK - ART)).round()
	_items.add_child(prop)
	var art_rect := Rect2(prop.position, Vector2(ART, ART))
	_art_rects[d.id] = art_rect
	if locked:
		var lock := UiAssets.boxed(&"icon_lock_closed", Vector2(36, 40))
		lock.position = (feet + Vector2(ART * 0.5 - 52, -56)).round()
		_items.add_child(lock)
	var built := int(_built.get(d.id, 0))
	if built > 0:
		var badge := SchemBits.box(Pal.VOID, 2, Vector4(6, 0, 6, 0), Pal.BONE_SHADE)
		badge.name = "Built"
		badge.add_child(UiBits.label("×%d" % built, &"LabelLabel", Pal.BONE))
		badge.position = (feet + Vector2(ART * 0.5 - 44, -40)).round()
		_items.add_child(badge)
	var plate := _plate(d, a)
	plate.position = (feet + Vector2(-PLATE_W * 0.5, PLATE_GAP + SINK)).round()
	_items.add_child(plate)
	_plates[d.id] = plate
	var top := art_rect.position.y + 12.0
	var box := Rect2(feet.x - COL_STEP * 0.5 + 4, top, COL_STEP - 8, plate.position.y + 64.0 - top)
	_hits[d.id] = box
	var hit := Control.new()
	hit.name = "Hit_%s" % String(d.id)
	hit.position = box.position
	hit.size = box.size
	RoomBits.clickable(hit, press.bind(d.id))
	hit.mouse_entered.connect(hover.bind(d.id))
	hit.mouse_exited.connect(func() -> void:
		if _hover == d.id:
			hover(&""))
	_items.add_child(hit)
	return hit


## Plakietka pod Maszyną: ramka w kolorze rodziny, nazwa + cena (budowy albo schematu) / stan schematu.
func _plate(d: MachineDef, a: Dictionary) -> J4Box:
	var locked := a.is_empty()
	var p := J4Box.make(_plate_rings(false), Pal.VOID_2, 4, Vector4(10, 4, 10, 6))
	p.name = "Plate_%s" % String(d.id)
	p.custom_minimum_size = Vector2(PLATE_W, 0)
	var col := UiBits.vbox(2)
	var nm := UiBits.label(_name_of(d), &"LabelLabel", Pal.FLESH if locked else Pal.BONE)
	nm.uppercase = true
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nm.clip_text = true
	nm.custom_minimum_size = Vector2(PLATE_W - 20, 0)
	col.add_child(nm)
	col.add_child(_plate_price(d, a))
	p.add_child(col)
	return p


func _plate_rings(lit: bool) -> Array:
	return [[Pal.INK, 3], [Pal.BONE if lit else Pal.PANEL, 2]]


## Druga linia plakietki: koszt budowy (stać / nie – `alarm`), bez schematu – cena schematu, cel albo LOCKED.
func _plate_price(d: MachineDef, a: Dictionary) -> Control:
	if not a.is_empty():
		return _price_row(a.get("cost", {}), str(a.get("why_disabled", "")))
	var n: Dictionary = _schem.get(d.id, {})
	var st := str(n.get("state", ""))
	if st == "available":
		var price: Dictionary = (n.get("price", {}) as Dictionary).duplicate()
		price["crystal_any"] = int(price.get("crystals", 0))
		return _price_row(price, str(n.get("why", "")))
	var text := tr("UI_NO_SCHEMATIC_SHORT") if n.is_empty() or st == "locked" else SchemBits.status_text(n)
	var l := UiBits.label(text, &"LabelLabel", Pal.FLESH_DARK)
	l.uppercase = true
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.clip_text = true
	l.custom_minimum_size = Vector2(PLATE_W - 20, 28)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


## Cena ikonami i liczbami (F9): piasek `m:ss`, Krew, Dusze, Złom, kryształ; brak danej waluty – liczba `alarm`.
func _price_row(cost: Dictionary, why: String) -> HBoxContainer:
	var row := UiBits.hbox(6)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.custom_minimum_size = Vector2(0, 28)
	if float(cost.get("sand_s", 0.0)) > 0.0:
		_price_bit(row, &"ui_hourglass_small", Hourglass.format_seconds(ceili(float(cost["sand_s"]))), why == "no_sand")
	for k: Array in SchemBits.COST_CHIPS:
		if int(cost.get(k[0], 0)) > 0:
			_price_bit(row, k[1], str(int(cost[k[0]])), why == k[2])
	if row.get_child_count() == 0:
		row.add_child(UiBits.label(tr("UI_PRICE_FREE"), &"LabelTitle", Pal.BONE))
	return row


func _price_bit(row: HBoxContainer, icon_id: StringName, text: String, poor: bool) -> void:
	var ic := UiAssets.boxed(icon_id, Vector2(22, 26))
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(ic)
	var l := UiBits.label(text, &"LabelTitle", Pal.ALARM if poor else Pal.BONE)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(l)


## Prostokąt pola kliku Maszyny (px pola = px ekranu; pusty, gdy brak).
func machine_rect(id: StringName) -> Rect2:
	var r: Rect2 = _hits.get(id, Rect2())
	if r.size.x <= 0.0:
		return r
	return Rect2(r.position + _field.global_position, r.size)


# --- najechanie i klik ---------------------------------------------------------------------------------------------

## Wskazanie Maszyny `id` (&"" – nic): poświata, ramka plakietki `bone`, papirus opisu; nowy schemat – obejrzany.
func hover(id: StringName) -> void:
	if id != &"" and not _hits.has(id):
		id = &""
	if id == _hover and (id == &"" or _tip_id == id):
		return
	var old := _hover
	_hover = id
	for m: StringName in [old, id]:
		if m != &"" and _plates.has(m):
			var p := _plates[m] as J4Box
			p.rings = _plate_rings(m == id)
			p.fill = Pal.PANEL if m == id else Pal.VOID_2
			p.restyle()
	if id != &"" and _nt >= NEW_GRACE_S:
		mark_seen([id])
	_show_tip(id, false)
	_glow.queue_redraw()


## Klik: budowa (schemat w ręku i stać) – zakładka się zamyka; bez schematu – sklep, półka schematów.
func press(id: StringName) -> void:
	mark_seen([id])
	var a: Dictionary = _acts.get(id, {})
	if not a.is_empty():
		if bool(a.get("enabled", false)) and SchemBits.build_machine(a):
			close()  # 18.12 (autor): po zakupie od razu ekran główny – tam promień przywołania (MachineSummonFx)
			return
		_sig = ""
		refresh()
		return
	if _can_get(_schem.get(id, {})):
		AudioHub.play("ui_click")
		tab_requested.emit(&"shop", {"tab": "schematics"})


## Oznacza schematy Maszyn `machines` jako obejrzane (akcja GameAPI); romb „nowe” znika.
func mark_seen(machines: Array) -> void:
	var ids: Array = []
	for m: Variant in machines:
		var mid := StringName(str(m))
		if _new.has(mid):
			ids.append(str(_new[mid]))
			_new.erase(mid)
	if ids.is_empty() or not Run.is_alive:
		return
	GameAPI.decide({"id": "schematics_mark_seen", "params": {"ids": ids}})
	if _marks != null:
		_marks.queue_redraw()


func _exit_tree() -> void:
	if not _new.is_empty():
		mark_seen(_new.keys())


# --- papirus opisu u dołu pola -----------------------------------------------------------------------------------

func _build_tip() -> void:
	var tex := UiAssets.texture(TIP_ID, Vector2i(620, 64))
	var sz := Vector2(tex.get_size()) * TIP_SCALE
	_tip = Control.new()
	_tip.name = "Tip"
	_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip.size = sz
	_tip.anchor_left = 0.5
	_tip.anchor_right = 0.5
	_tip.anchor_top = 1.0
	_tip.anchor_bottom = 1.0
	_tip.offset_left = -roundf(sz.x * 0.5)
	_tip.offset_right = _tip.offset_left + sz.x
	_tip.offset_bottom = -TIP_BOTTOM
	_tip.offset_top = _tip.offset_bottom - sz.y
	_field.add_child(_tip)
	_tip_bg = NinePatchRect.new()  # krańce (gałki, brzegi) stałe, środek kafelkowany – przy rozwijaniu bez ściskania
	_tip_bg.texture = tex
	_tip_bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_tip_bg.patch_margin_left = TIP_EDGE
	_tip_bg.patch_margin_right = TIP_EDGE
	_tip_bg.axis_stretch_horizontal = NinePatchRect.AXIS_STRETCH_MODE_TILE
	_tip_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip_bg.scale = Vector2(TIP_SCALE, TIP_SCALE)
	_tip_bg.size = Vector2(tex.get_size())
	_tip.add_child(_tip_bg)
	_tip_body = Control.new()
	_tip_body.name = "Body"
	_tip_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip_body.position = Vector2(TIP_PAD.x, TIP_PAD.y)
	_tip_body.size = sz - Vector2(TIP_PAD.x + TIP_PAD.z, TIP_PAD.y + TIP_PAD.w)
	_tip.add_child(_tip_body)
	_tip.visible = false


## Papirus dla Maszyny `id`: rozwija się od środka w poziomie (gdy był schowany), potem treść; &"" – chowa.
func _show_tip(id: StringName, quick: bool) -> void:
	if _tip == null:
		return
	if _tip_tw != null and _tip_tw.is_valid():
		_tip_tw.kill()
	if id == &"" or DB.machine(id) == null:
		_tip.visible = false
		_tip_id = &""
		return
	var was := _tip.visible
	_fill_tip(DB.machine(id) as MachineDef)
	_tip_id = id
	_tip.visible = true
	if was or quick or Settings.reduce_motion:
		_tip_width(1.0)
		return
	_tip_width(0.15)
	_tip_tw = create_tween()
	_tip_tw.tween_method(_tip_width, 0.15, 1.0, TIP_OPEN_S).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


## Szerokość odsłoniętego papirusu (0..1) – wycinek od środka, skokowo w pikselach grafiki.
func _tip_width(k: float) -> void:
	var tw := float(_tip_bg.texture.get_width())
	var w := maxf(roundf(tw * k * 0.5) * 2.0, TIP_EDGE * 2.0 + 2.0)
	_tip_bg.size = Vector2(w, _tip_bg.texture.get_height())
	_tip_bg.position = Vector2(roundf((tw - w) * 0.5) * TIP_SCALE, 0)
	_tip_body.modulate.a = 1.0 if k >= 0.99 else 0.0


## Treść papirusu: nazwa · linia rodziny, opis (bez ceny – stoi w plakietce); z prawej – co zrobi klik / cel schematu.
func _fill_tip(d: MachineDef) -> void:
	UiBits.clear(_tip_body)
	var a: Dictionary = _acts.get(d.id, {})
	var n: Dictionary = _schem.get(d.id, {})
	var bw := _tip_body.size.x
	var main_w := bw - TIP_SIDE_W - 24.0
	var head := UiBits.hbox(14)
	head.alignment = BoxContainer.ALIGNMENT_BEGIN
	head.position = Vector2.ZERO
	head.size = Vector2(main_w, 30)
	var name_l := UiBits.label(_name_of(d), &"LabelTitle", Pal.VOID)
	name_l.uppercase = true
	head.add_child(name_l)
	var bits: Array[String] = [SchemBits.line_text({"family": String(d.family), "tier": d.tier,
		"slot_size": d.slot_size}), tr("UI_CYCLE_FMT").format({"s": TextFmt.fmt(d.work_time_s, "num")})]
	if d.crystal_slots > 0:
		bits.append(tr("UI_BUILD_SOCKETS_FMT").format({"n": d.crystal_slots}))
	var line := UiBits.label(" · ".join(bits), &"LabelLabel", Pal.SCAB_DARK)
	line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.clip_text = true
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(line)
	_tip_body.add_child(head)
	var text := ""
	if not (n.is_empty() and a.is_empty()) and not (SchemBits.unknown(n) and a.is_empty()):
		var prev: Dictionary = a.get("preview", {})
		text = tr(d.desc_key).format(prev["desc_args"]) if prev.has("desc_args") \
			else TextFmt.desc(d.desc_key, d.desc_args, d)
		if d.rule_key != "":
			text += " " + TextFmt.text(d, "rule_key")
	else:
		text = tr("UI_MACHINES_LOCKED_HINT")
	var desc := UiBits.label(text, &"LabelBody", Pal.INK)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	desc.position = Vector2(0, 34)
	desc.size = Vector2(main_w, _tip_body.size.y - 34)
	desc.max_lines_visible = 2
	desc.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_tip_body.add_child(desc)
	var rule := ColorRect.new()  # pionowa kreska tuszem między opisem a stanem
	rule.color = Pal.FLESH
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule.position = Vector2(bw - TIP_SIDE_W - 12, 4)
	rule.size = Vector2(2, _tip_body.size.y - 8)
	_tip_body.add_child(rule)
	var side := UiBits.vbox(4)
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	side.position = Vector2(bw - TIP_SIDE_W, 0)
	side.size = Vector2(TIP_SIDE_W, _tip_body.size.y)
	for s: Array in _tip_state(d, a, n):
		var l := UiBits.label(str(s[0]), StringName(s[1]), s[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(TIP_SIDE_W, 0)
		if StringName(s[1]) == &"LabelLabel":
			l.uppercase = true
		side.add_child(l)
	_tip_body.add_child(side)


## Prawa część papirusu: [tekst, styl, kolor] – co zrobi klik albo dlaczego nie, cel schematu, liczba zbudowanych.
func _tip_state(d: MachineDef, a: Dictionary, n: Dictionary) -> Array:
	var out: Array = []
	var built := int(_built.get(d.id, 0))
	if not a.is_empty():
		if bool(a.get("enabled", false)):
			out.append([tr("UI_MACHINES_CLICK_BUILD"), &"LabelTitle", Pal.SCAB])
		else:
			out.append([MachineRow.why_text(a), &"LabelTitle", Pal.SCAB])
		out.append([tr("HUD_LIST_SLOTS").format({"used": Run.slots_used, "total": Run.slots_total}), &"LabelLabel",
			Pal.SCAB_DARK])
		if built > 0:
			out.append([tr("UI_MACHINES_BUILT_FMT").format({"n": built}), &"LabelLabel", Pal.SCAB_DARK])
		return out
	var st := str(n.get("state", ""))
	if st == "goal":
		for g: Array in SchemBits.goal_full_lines(n):
			out.append([str(g[0]), &"LabelLabel", Pal.SCAB_DARK])
			out.append(["%d / %d" % [int(g[1]), int(g[2])], &"LabelTitle", Pal.VOID])
		return out
	if st == "available":
		out.append([tr("UI_MACHINES_CLICK_SCHEM"), &"LabelTitle", Pal.SCAB])
		out.append([tr("UI_MACHINES_NEED_SCHEM"), &"LabelLabel", Pal.SCAB_DARK])
		return out
	out.append([tr("UI_NO_SCHEMATIC") if n.is_empty() or st == "locked" else SchemBits.status_text(n),
		&"LabelTitle", Pal.SCAB_DARK])
	return out


# --- rysowane kodem ------------------------------------------------------------------------------------------------

## Biała poświata za wskazaną Maszyną (miękka tarcza `bone`, zwykłe mieszanie – bez snopów i laserów).
class _Glow:
	extends Control

	var _s: MachinesScreen

	func _init(s: MachinesScreen) -> void:
		_s = s
		name = "Glow"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR

	func _draw() -> void:
		var disc := TabBackdrop.soft_disc()
		for id: Variant in _s._glow_k.keys():
			if not _s._art_rects.has(id):
				continue
			var k := float(_s._glow_k[id])
			if k <= 0.0:
				continue
			var r: Rect2 = _s._art_rects[id]
			var sz := Vector2(ART, ART) * GLOW_K
			var c := Pal.BONE
			c.a = GLOW_A * k
			draw_texture_rect(disc, Rect2(r.get_center() - sz * 0.5 + Vector2(0, 6), sz), false, c)


## Romb „nowy schemat” nad Maszyną (UI, płaski: `ink` + `bone`).
class _Marks:
	extends Control

	var _s: MachinesScreen

	func _init(s: MachinesScreen) -> void:
		_s = s
		name = "Marks"
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		for id: Variant in _s._new.keys():
			if _s._art_rects.has(id):
				var r: Rect2 = _s._art_rects[id]
				var c := Vector2(r.get_center().x, r.position.y + 4)
				var big := PackedVector2Array([c + Vector2(0, -12), c + Vector2(12, 0), c + Vector2(0, 12),
					c + Vector2(-12, 0)])
				var pts := PackedVector2Array([c + Vector2(0, -8), c + Vector2(8, 0), c + Vector2(0, 8), c + Vector2(-8, 0)])
				draw_colored_polygon(big, Pal.INK)
				draw_colored_polygon(pts, Pal.BONE)
