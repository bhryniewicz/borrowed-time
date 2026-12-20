# Sonda ekranu Alembiku z grafiki autora (Grafik, 20.12.2026 v2, ROBOCZE – podgląd do decyzji autora, NIE prawdziwy
# ekran Alembiku; logika i zakładka zostają). Uwagi autora do v1: głównym obrazem jest ZAWSZE jedna kolba z jego
# grafiki, bez dołożonych świateł i bez dodatkowych kolb; sloty = trzy przegrody lady pod kolbą (wycięte jak ramki
# w sklepie), na starcie środkowa otwarta, boczne zamknięte (łańcuch, kołatka) – kupno otwiera je po kolei.
# Piwnica (main.tscn) z prawym panelem (ikona Alembiku aktywna), nad nią pole zakładki 1920 − SidePanelJ4.frame_width()
# × 1080 bez górnego paska:
# - tło `alembic_room_bg` (obraz autora; przegrody puste i otwarte), sztandar ScreenBanner w lewym górnym rogu;
# - 3 przegrody = 3 kotły (Run.survivors, AlembicChambers.chambers_json): kocioł 0 – środek, 1 – lewa, 2 – prawa;
#   warzy się / gotowe – zielone wnętrze (`alembic_slot_work_c` / `_side`), w nim Ocalony (ilustracja ofiary,
#   przygaszona pod światło) i czas m:ss WYŚRODKOWANY na przegrodzie (Silkscreen 64); gotowe – ikona wyniku + ZBIERZ;
#   pusta – ciemne wnętrze z tła + PUSTA; zamknięta – drzwiczki `alembic_slot_door_*`, nad nimi plakietka z ceną
#   (ikona Dusz z panelu + liczba z balance; brak środków – liczba `alarm`); najechanie: plakietka w ramce `bone`
#   na `panel`, pod ceną OTWÓRZ (zwykłe środki UI, bez świateł);
# - odblokowanie (klik w plakietkę / `--unlock`): łańcuch napina się i pęka (ogniwa lecą), kołatka spada i odbija się
#   od posadzki, drzwiczki drgają i zjeżdżają w dół w ladę z pyłem, z wnętrza bucha zielony żar i przygasa do pustej
#   przegrody; wstrząs przy pęknięciu i przy dojechaniu. ~1,8 s. „Ogranicz ruch” – samo przenikanie drzwiczek;
# - prawy górny róg: papirus z szansami (klatka papirusu wyboru Ocalonego `reel_scroll_loop` ×2, skrócony) – TYLKO
#   lista wyników z procentami;
# - `--stash=a|b` – makieta miejsca na klejnoty z Alembiku (a: nisza w ścianie po lewej, b: pas-sakwa u dołu pola);
#   rzadkość = kolor obwódki (Pal.RARITY_FRAME wg rarity kryształu z data/crystals). Liczby w makiecie przykładowe.
# Użycie: godot --path . res://tests/scenes/alembic_bg_probe.tscn --write-movie <out>.png --fixed-fps 5 --quit-after 3 \
#   [-- --state=start|three|bg] [--hover=i] [--unlock=i] [--tour] [--stash=a|b] [--reduce]
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
const GEO_PATH := "res://assets/sprites/v3/alembic_room/alembic-room.json"
const MARGIN := 24.0
## kocioł → indeks przegrody w alembic-room.json (slots: lewa, środek, prawa)
const SLOT_OF := [1, 0, 2]
const UNLOCK_AT_S := 1.2
## Ocalony w przegrodzie: skala ilustracji (×4 dawnego 24×36) i przygaszenie pod światło paleniska.
const SURVIVOR_SCALE := 6
const SURVIVOR_DIM := Color(0.34, 0.42, 0.34)
## Papirus: wiersze klatki zostawione nad cięciem i od których wraca dół (wałek, pieczęć) – lp ×2.
const SCROLL_LP := 2.0
const SCROLL_CUT := Vector2i(134, 180)
const SCROLL_LIST := Rect2(26, 28, 96, 100)  # lp – wnętrze kropkowanej ramki
## Przykładowe zapasy klejnotów w makiecie (nie z gry): [kryształ, liczba]
const STASH := [["quartz", 7], ["garnet", 3], ["onyx", 1], ["opal", 0]]

var _state := "start"
var _hover := -1
var _unlock_idx := -1
var _tour := false
var _stash := ""
var _btn: PanelTabButton
var _field: Control
var _stage: Control
var _geo: Dictionary
var _slots: Array = []  # per kocioł: {idx, state, node, timer, plaque, door, hit}
var _t := 0.0
var _cursor: Control
var _anim: _Unlock
var _shake := 0.0
var _shake_t := 0.0
var _tour_step := 0


func _process(d: float) -> void:
	if _btn != null and not _btn.active:
		_btn.active = true
	if _field == null:
		return
	_t += d
	if _unlock_idx >= 0 and _anim == null and _t >= UNLOCK_AT_S:
		_buy(_unlock_idx)
		_unlock_idx = -1
	if _tour:
		_tour_tick()
	_live()
	# wstrząs: przesunięcie całej sceny całymi pikselami, wygasa
	if _shake > 0.0 and not Settings.reduce_motion:
		_shake_t += d
		var a := _shake * exp(-_shake_t * 14.0)
		if a < 0.5:
			_shake = 0.0
			_stage.position = Vector2.ZERO
		else:
			_stage.position = Vector2(roundf(sin(_shake_t * 91.0) * a), roundf(cos(_shake_t * 73.0) * a * 0.7))


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--state="):
			_state = a.get_slice("=", 1)
		elif a.begins_with("--hover="):
			_hover = int(a.get_slice("=", 1))
		elif a.begins_with("--unlock="):
			_unlock_idx = int(a.get_slice("=", 1))
		elif a == "--tour":
			_tour = true
		elif a.begins_with("--stash="):
			_stash = a.get_slice("=", 1)
		elif a == "--reduce":
			Settings.reduce_motion = true
	Save.enabled = false
	Meta.tutorial_flags = {}
	Settings.persist = false
	Settings.set_value(&"tutorial_skip", true)
	TranslationServer.set_locale("pl")
	add_child(MAIN.instantiate())
	_build.call_deferred()


func _build() -> void:
	TranslationServer.set_locale("pl")
	GameAPI.start_life({"seed": 3})
	_setup()
	var layer := CanvasLayer.new()
	layer.layer = PanelTabs.LAYER
	add_child(layer)
	_field = Control.new()
	_field.name = "Field"
	_field.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_field.offset_right = -float(SidePanelJ4.frame_width())
	_field.mouse_filter = Control.MOUSE_FILTER_STOP
	_field.clip_contents = true
	layer.add_child(_field)
	var under := ColorRect.new()
	under.color = Pal.VOID
	under.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_field.add_child(under)
	_stage = Control.new()
	_stage.name = "Stage"
	_stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_field.add_child(_stage)
	_stage.add_child(UiAssets.sprite(&"alembic_room_bg"))
	_geo = JSON.parse_string(FileAccess.get_file_as_string(GEO_PATH))
	if _state != "bg":
		_rebuild_slots()
		_odds()
		if _stash != "":
			_stash_mock(_stash)
		if _hover >= 0:
			_set_hover(_hover)
		if _tour:
			_cursor = _Cursor.new()
			_cursor.z_index = 60
			_cursor.position = Vector2(700, 520)
			_field.add_child(_cursor)
	ScreenBanner.attach(_field, "SCREEN_TITLE_ALEMBIC")
	for t in find_children("*", "PanelTabs", true, false):
		_btn = (t as PanelTabs).button(&"alembic")


## start: kocioł 0 warzy (zostało 2:41), boczne zamknięte; three: kupione oba – 0 warzy, 1 gotowy, 2 pusty.
func _setup() -> void:
	var sv := Run.survivors
	if _state == "three":
		Run.earn(&"souls", 600, &"probe")
		for i in 2:
			GameAPI.decide({"id": &"alembic_buy_cauldron", "params": {}})
	else:
		Run.earn(&"souls", 200, &"probe")
	var fill := 2 if _state == "three" else 1
	for i in fill:
		var s := sv.spawn_external(12, false)
		var r := GameAPI.decide({"id": &"alembic_insert", "params": {"chamber": i, "kind": "survivor", "id": s.id}})
		if not bool(r.get("ok", false)):
			sv.decide(s.id, SurvivorSystem.CHOICE_ALEMBIC, i)
	if sv.cauldrons.size() > 0:
		sv.cauldrons[0].left_ticks = DB.balance.s_to_ticks(161.0)
	if _state == "three" and sv.cauldrons.size() > 1:
		sv.cauldrons[1].left_ticks = 1
		sv.tick(1)


# --- przegrody --------------------------------------------------------------------------------------------------------

func _slot_geo(idx: int) -> Dictionary:
	return (_geo["slots"] as Array)[SLOT_OF[idx % 3]]


func _k() -> float:
	return float(_geo["bg_scale"])


func _rebuild_slots() -> void:
	for d: Dictionary in _slots:
		if d.has("node"):
			(d["node"] as Node).queue_free()
	_slots.clear()
	for ch: Dictionary in AlembicChambers.chambers_json(Run.survivors):
		_slot(ch)


func _slot(ch: Dictionary) -> void:
	var idx := int(ch["idx"])
	var g := _slot_geo(idx)
	var st := str(ch["state"])
	var pos := Vector2(g["pos"][0], g["pos"][1])
	var sz := Vector2(g["size"][0], g["size"][1])
	var center := String(g["key"]) == "c"
	var node := Control.new()
	node.name = "Slot%d" % idx
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(node)
	var d := {"idx": idx, "state": st, "node": node, "pos": pos, "size": sz, "center": center}
	if st == "brewing" or st == "ready":
		var wid := &"alembic_slot_work_c" if center else &"alembic_slot_work_side"
		var w := UiAssets.sprite(wid)
		w.position = (Vector2(g["work_pos"][0], g["work_pos"][1]) if center else pos).round()
		node.add_child(w)
	var mid := (pos + sz * 0.5).round()
	match st:
		"brewing":
			var occ: Dictionary = ch.get("occupant", {}) if ch.get("occupant") is Dictionary else {}
			var wgt := str(occ.get("rank", "")).to_lower()
			var fig := SurvivorBits.victim_view({"weight": wgt if wgt != "" else "light"}, SURVIVOR_SCALE, false)
			fig.modulate = SURVIVOR_DIM
			fig.position = Vector2(roundf(mid.x - fig.size.x * 0.5), roundf(pos.y + sz.y - fig.size.y - 6.0))
			node.add_child(fig)
			var tl := UiBits.label(SurvivorBits.mmss(float(ch["eta_s"])), &"LabelTimer", Pal.BONE)
			tl.add_theme_color_override(&"font_outline_color", Pal.VOID_DEEP)
			tl.add_theme_constant_override(&"outline_size", 12)
			tl.add_theme_color_override(&"font_shadow_color", Pal.INK)
			tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			tl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			tl.size = Vector2(sz.x, 80)
			tl.position = Vector2(pos.x, roundf(mid.y - 40.0))
			node.add_child(tl)
			d["timer"] = tl
		"ready":
			var ic := UiAssets.boxed(AlembicTabScreen.result_icon(str(ch.get("result", ""))), Vector2(84, 84))
			ic.position = (mid - Vector2(42, 62)).round()
			node.add_child(ic)
			d["icon"] = ic
			var cl := _outlined(tr("UI_ALEMBIC_TAB_COLLECT"), &"LabelPlaque", Pal.BONE)
			cl.size = Vector2(sz.x, 40)
			cl.position = Vector2(pos.x, mid.y + 32.0).round()
			node.add_child(cl)
		"empty":
			var el := _outlined(tr("UI_ALEMBIC_TAB_STATE_EMPTY"), &"LabelTitle", Pal.FLESH_DARK)
			el.size = Vector2(sz.x, 32)
			el.position = Vector2(pos.x, mid.y - 16.0).round()
			node.add_child(el)
			d["empty_label"] = el
		"locked":
			var side := String(g["key"])
			var door := UiAssets.sprite(StringName("alembic_slot_door_%s" % side))
			door.position = pos.round()
			node.add_child(door)
			d["door"] = door
			var price := _unlock_price(idx)
			var pl := _Plaque.new()
			pl.setup(price, Run.souls >= price, ch["unlock_cost"] != null and int(ch["unlock_cost"]) >= 0)
			pl.size = Vector2(0, 52)
			pl.position = Vector2(0, roundf(float(_geo["counter_top_y"]) - 52.0 + 26.0))
			node.add_child(pl)
			pl.position.x = roundf(mid.x - pl.size.x * 0.5)
			d["plaque"] = pl
			# obszar najechania: plakietka + drzwiczki
			for c: Control in [pl, door]:
				c.mouse_filter = Control.MOUSE_FILTER_STOP
				c.mouse_entered.connect(_set_hover.bind(idx))
				c.mouse_exited.connect(func() -> void:
					if _hover == idx:
						_set_hover(-1))
				c.gui_input.connect(func(e: InputEvent) -> void:
					if e is InputEventMouseButton and (e as InputEventMouseButton).pressed:
						_buy(idx))
	while _slots.size() <= idx:
		_slots.append({})
	_slots[idx] = d


func _outlined(text: String, variation: StringName, col: Color) -> Label:
	var l := UiBits.label(text, variation, col)
	l.add_theme_color_override(&"font_outline_color", Pal.VOID_DEEP)
	l.add_theme_constant_override(&"outline_size", 8)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


## Cena odblokowania kotła `idx` z balance (survivors.alembic_cauldron_costs; kotły ponad startowe po kolei).
func _unlock_price(idx: int) -> int:
	var costs: Array = DB.balance.get_value("survivors.alembic_cauldron_costs", [])
	var i := idx - int(DB.balance.get_value("survivors.alembic_cauldrons_start", 0))
	return int(costs[clampi(i, 0, costs.size() - 1)]) if not costs.is_empty() else 0


func _set_hover(idx: int) -> void:
	_hover = idx
	for d: Dictionary in _slots:
		if d.is_empty() or not d.has("plaque"):
			continue
		var on := int(d["idx"]) == idx
		(d["plaque"] as _Plaque).set_hot(on)
		(d["door"] as CanvasItem).self_modulate = Color(1.18, 1.14, 1.14) if on else Color.WHITE


## Kupno przez GameAPI (jak prawdziwy ekran), potem animacja odblokowania; zablokowane – nic.
func _buy(idx: int) -> void:
	if _anim != null or idx >= _slots.size() or not (_slots[idx] as Dictionary).has("door"):
		return
	var r := GameAPI.decide({"id": &"alembic_buy_cauldron", "params": {}})
	if not bool(r.get("ok", false)):
		return
	var d: Dictionary = _slots[idx]
	var g := _slot_geo(idx)
	_set_hover(-1)
	(d["door"] as Control).visible = false
	_anim = _Unlock.new()
	_anim.setup(self, g, _k(), float(_geo["floor_y"]))
	_stage.add_child(_anim)
	_anim.plaque = d["plaque"]
	_anim.finished.connect(func() -> void:
		_anim.queue_free()
		_anim = null
		_rebuild_slots())


func shake(px: float) -> void:
	_shake = px
	_shake_t = 0.0


func _live() -> void:
	var chambers := AlembicChambers.chambers_json(Run.survivors)
	for d: Dictionary in _slots:
		if d.is_empty():
			continue
		if d.has("timer"):
			for ch: Dictionary in chambers:
				if int(ch["idx"]) == int(d["idx"]):
					(d["timer"] as Label).text = SurvivorBits.mmss(float(ch["eta_s"]))
		if d.has("icon") and not Settings.reduce_motion:
			var mid: Vector2 = d["pos"] + d["size"] * 0.5
			(d["icon"] as Control).position.y = roundf(mid.y - 62.0 + [0.0, -2.0, -4.0, -2.0][int(_t * 6.0) % 4])


# --- przegląd (film): kursor → plakietka lewej → klik → odblokowanie → plakietka prawej ------------------------------

func _tour_tick() -> void:
	if _cursor == null or _slots.size() < 3:
		return
	var steps := [0.6, 1.6, 2.4, 4.6, 5.6]
	while _tour_step < steps.size() and _t >= float(steps[_tour_step]):
		match _tour_step:
			0, 3:
				var i := 1 if _tour_step == 0 else 2
				var d: Dictionary = _slots[i]
				if d.has("plaque"):
					var p := d["plaque"] as Control
					_cursor_to(p.position + p.size * Vector2(0.55, 0.6))
					_set_hover(i)
			1:
				_buy(1)
			2:
				_cursor_to(Vector2(560, 560))
			4:
				_set_hover(-1)
				_cursor_to(Vector2(720, 860))
		_tour_step += 1


func _cursor_to(p: Vector2) -> void:
	var tw := create_tween()
	tw.tween_property(_cursor, "position", p.round(), 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


# --- papirus szans ----------------------------------------------------------------------------------------------------

## Klatka papirusu wyboru Ocalonego (`reel_scroll_loop` kl. 0, ×2 Nearest), skrócona: wiersze [0, CUT.x)
## + [CUT.y, koniec)
## – zostaje kropkowana ramka (lista) i dół z pieczęcią. W ramce TYLKO lista wyników: ikona, nazwa, %.
func _odds() -> void:
	var sf := ReelScroll.frames()
	var tex: Texture2D = sf.get_frame_texture(&"scroll_loop", 0) if sf != null and sf.has_animation(&"scroll_loop") \
		else null
	var tsz := Vector2(tex.get_size()) if tex != null else Vector2(148, 240)
	var h := (float(SCROLL_CUT.x) + tsz.y - float(SCROLL_CUT.y)) * SCROLL_LP
	var plate := _ScrollPlate.new()
	plate.tex = tex
	plate.cut = SCROLL_CUT
	plate.size = Vector2(tsz.x * SCROLL_LP, h)
	plate.position = Vector2(_field.size.x - MARGIN - plate.size.x + 6.0, MARGIN - 6.0).round()
	_stage.add_child(plate)
	var tbl: Dictionary = Run.survivors.alembic_weights(&"common")
	var list := UiBits.vbox(4)
	list.alignment = BoxContainer.ALIGNMENT_CENTER
	var inner := Rect2(SCROLL_LIST.position * SCROLL_LP, SCROLL_LIST.size * SCROLL_LP)
	for res: String in tbl.keys():
		var row := UiBits.hbox(8)
		row.add_child(UiAssets.boxed(AlembicTabScreen.result_icon(res), Vector2(28, 28)))
		var n := UiBits.label(SurvivorBits.result_text(res), &"LabelLabel", Pal.VOID)
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(n)
		var p := UiBits.label("%d%%" % roundi(float(tbl[res])), &"LabelLabel", Pal.SCAB)
		p.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		p.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(p)
		row.custom_minimum_size = Vector2(inner.size.x - 16.0, 36)
		list.add_child(row)
	list.position = inner.position + Vector2(8, 0)
	list.size = Vector2(inner.size.x - 16.0, inner.size.y)
	plate.add_child(list)


# --- makieta: gdzie trzymać klejnoty ----------------------------------------------------------------------------------

func _gem_cell(cid: String, n: int, box: float) -> Control:
	var cell := _GemCell.new()
	var def := DB.crystal(StringName(cid))
	var rar := int(def.get("rarity")) if def != null else 1
	cell.frame = Pal.RARITY_FRAME[clampi(rar, 1, Pal.RARITY_FRAME.size() - 1)]
	cell.empty = n <= 0
	cell.custom_minimum_size = Vector2(box, box)
	cell.size = cell.custom_minimum_size
	var ic := UiAssets.boxed(StringName("icon_crystal_%s" % cid), Vector2(box - 18.0, box - 18.0))
	ic.position = Vector2(9, 7)
	if n <= 0:
		ic.modulate = Color(1, 1, 1, 0.35)
	cell.add_child(ic)
	var l := _outlined("×%d" % n, &"LabelLabel", Pal.BONE if n > 0 else Pal.FLESH_DARK)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.size = Vector2(box - 6.0, 20)
	l.position = Vector2(0, box - 22.0)
	cell.add_child(l)
	return cell


func _stash_mock(kind: String) -> void:
	if kind == "a":
		# a: nisza w ścianie po lewej (wnęka ze świecami w obrazie autora, px tła x 155…290, y 280…520) – dwie kamienne
		# półki po dwa klejnoty, podpis na tabliczce nad łukiem niszy
		var box := 52.0
		var x0 := 162.0
		var t := _outlined(tr("UI_ALEMBIC_STASH"), &"LabelLabel", Pal.FLESH)
		var tag := _Shelf.new()
		tag.size = Vector2(150, 30)
		tag.position = Vector2(148, 238)
		_stage.add_child(tag)
		t.size = tag.size
		tag.add_child(t)
		for row in 2:
			var ly := 384.0 + row * 84.0
			var ledge := _Shelf.new()
			ledge.size = Vector2(150, 14)
			ledge.position = Vector2(148, ly)
			_stage.add_child(ledge)
			for c in 2:
				var i := row * 2 + c
				var cell := _gem_cell(str(STASH[i][0]), int(STASH[i][1]), box)
				cell.position = Vector2(x0 + c * (box + 14.0), ly - box - 2.0)
				_stage.add_child(cell)
	else:
		# b: pas-sakwa u dołu pola, pod ladą – sakwa (ikona zakładki Sklepu) + rząd klejnotów
		var box := 56.0
		var strip := _Strip.new()
		var w := 84.0 + STASH.size() * (box + 10.0) + 4.0
		strip.size = Vector2(w, 76)
		strip.position = Vector2(roundf(float(_slot_geo(0)["pos"][0]) + float(_slot_geo(0)["size"][0]) * 0.5 - w * 0.5),
			_field.size.y - strip.size.y - 14.0)
		_stage.add_child(strip)
		var bag := UiAssets.boxed(&"panel_tab_shop", Vector2(56, 56))
		bag.position = Vector2(12, 10)
		strip.add_child(bag)
		var t := _outlined(tr("UI_ALEMBIC_STASH"), &"LabelLabel", Pal.FLESH)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		t.position = Vector2(-4, -26)
		t.size = Vector2(160, 22)
		strip.add_child(t)
		for i in STASH.size():
			var c := _gem_cell(str(STASH[i][0]), int(STASH[i][1]), box)
			c.position = Vector2(84 + i * (box + 10.0), 10)
			strip.add_child(c)


# --- klasy pomocnicze -------------------------------------------------------------------------------------------------

## Plakietka ceny nad zamkniętą przegrodą: ramka 3 px `ink` na `void-2` z wewnętrzną linią `scab-dark`, ikona Dusz
## (ikona waluty z panelu) + cena Silkscreen 32. Najechanie: ramka `bone`, tło `panel`, pod ceną OTWÓRZ (dostępne)
## albo powód blokady (najpierw poprzednia). Brak środków: cena `alarm`.
class _Plaque:
	extends Control

	var hot := false
	var _row: HBoxContainer
	var _price: Label
	var _sub: Label
	var _ok := true
	var _next := true

	func setup(price: int, afford: bool, is_next: bool) -> void:
		_ok = afford
		_next = is_next
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		_row = UiBits.hbox(10)
		_row.add_child(UiAssets.boxed(&"side_cur_v6_soul", Vector2(34, 34)))
		_price = UiBits.label(str(price), &"LabelPlaque", Pal.BONE_SHADE if afford else Pal.ALARM)
		_price.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_row.add_child(_price)
		_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_row)
		_sub = UiBits.label(tr("UI_ALEMBIC_TAB_UNLOCK") if is_next else tr("UI_ALEMBIC_TAB_STATE_LOCKED"),
			&"LabelTitle", Pal.BONE if is_next and afford else Pal.FLESH_DARK)
		_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_sub.visible = false
		_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_sub)

	func _ready() -> void:
		var bottom := position.y + size.y
		_layout()
		position.y = bottom - size.y
		if hot:
			_sub.visible = true

	func _layout() -> void:
		var ms := _row.get_combined_minimum_size()
		var w := ceilf(ms.x + 36.0)
		var h := 52.0 + (34.0 if hot else 0.0)
		size = Vector2(w, h)
		custom_minimum_size = size
		_row.position = Vector2(18, 9)
		_row.size = ms
		_sub.position = Vector2(0, 52)
		_sub.size = Vector2(w, 26)
		queue_redraw()

	func set_hot(on: bool) -> void:
		if hot == on:
			return
		var bottom := position.y + size.y
		hot = on
		_sub.visible = on
		if _ok:
			_price.add_theme_color_override(&"font_color", Pal.BONE if on else Pal.BONE_SHADE)
		_layout()
		position.y = bottom - size.y  # rośnie w górę – dół plakietki zostaje na nadprożu

	func _get_minimum_size() -> Vector2:
		return custom_minimum_size

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(Rect2(r.position + Vector2(4, 4), r.size), Pal.INK)  # twardy cień
		draw_rect(r, Pal.BONE if hot and _next else Pal.INK)
		draw_rect(r.grow(-3.0), Pal.PANEL if hot else Pal.VOID_2)
		draw_rect(r.grow(-5.0), Pal.ASH_LIGHT if hot else Pal.SCAB_DARK, false, 1.0)
		if hot:
			draw_rect(Rect2(8, 50, size.x - 16, 2), Pal.ASH_LIGHT)
			# grot w dół – wskazuje drzwiczki
			var cx := roundf(size.x * 0.5)
			draw_colored_polygon(PackedVector2Array([Vector2(cx - 12, size.y), Vector2(cx + 12, size.y),
				Vector2(cx, size.y + 12)]), Pal.BONE if _next else Pal.INK)


## Klatka papirusu ×2 skrócona o pas [cut.x, cut.y) (Nearest).
class _ScrollPlate:
	extends Control

	var tex: Texture2D
	var cut := Vector2i(134, 180)

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	func _draw() -> void:
		if tex == null:
			draw_rect(Rect2(Vector2.ZERO, size).grow(-8.0), Pal.BONE_SHADE)
			return
		var ts := Vector2(tex.get_size())
		var k := 2.0
		draw_texture_rect_region(tex, Rect2(0, 0, ts.x * k, cut.x * k), Rect2(0, 0, ts.x, cut.x))
		draw_texture_rect_region(tex, Rect2(0, cut.x * k, ts.x * k, (ts.y - cut.y) * k),
			Rect2(0, cut.y, ts.x, ts.y - cut.y))


## Komórka klejnotu: obwódka 3 px w kolorze rzadkości, tło `void-2`, obrys `ink`; pusta – paski `void`.
class _GemCell:
	extends Control

	var frame: Color = Pal.ASH_LIGHT
	var empty := false

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, Pal.INK)
		draw_rect(r.grow(-1.0), Pal.ASH_LIGHT if empty else frame)
		draw_rect(r.grow(-4.0), Pal.VOID_2)
		if empty:
			var y := 6.0
			while y < size.y - 6.0:
				draw_rect(Rect2(6, y, size.x - 12, 2), Pal.VOID)
				y += 8.0


## Półka w niszy (wariant a): kamienna płyta `void-2` z krawędzią `panel`, obrys `ink`, twardy cień.
class _Shelf:
	extends Control

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(Rect2(r.position + Vector2(5, 5), r.size), Pal.INK)
		draw_rect(r, Pal.INK)
		draw_rect(r.grow(-3.0), Pal.VOID_2)
		draw_rect(Rect2(3, 3, size.x - 6, 2), Pal.PANEL)
		draw_rect(Rect2(3, 34, size.x - 6, 1), Pal.WALL_SEAM)


## Pas-sakwa (wariant b): skóra `scab-deep` ze szwem `scab-dark` (kreski co 8 px), obrys `ink`, twardy cień.
class _Strip:
	extends Control

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(Rect2(r.position + Vector2(5, 5), r.size), Pal.INK)
		draw_rect(r, Pal.INK)
		draw_rect(r.grow(-3.0), Pal.SCAB_DEEP)
		var x := 8.0
		while x < size.x - 8.0:
			draw_rect(Rect2(x, 6, 4, 2), Pal.SCAB_DARK)
			draw_rect(Rect2(x, size.y - 8, 4, 2), Pal.SCAB_DARK)
			x += 8.0


## Strzałka kursora do filmu (tylko sonda): `bone` z obrysem `void`.
class _Cursor:
	extends Control

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var pts := PackedVector2Array([Vector2(0, 0), Vector2(0, 30), Vector2(8, 23), Vector2(13, 34),
			Vector2(18, 32), Vector2(13, 21), Vector2(23, 21)])
		draw_colored_polygon(pts, Pal.BONE)
		var o := pts.duplicate()
		o.append(pts[0])
		draw_polyline(o, Pal.VOID, 3.0)


## Animacja odblokowania przegrody (~1,8 s). Oś czasu (s):
## 0,00–0,38 napięcie – połowy łańcucha i kołatka drżą coraz mocniej, plakietka znika;
## 0,38 PĘKNIĘCIE – połowy łańcucha opadają na zaczepach (sprężyna z dobiciem), kołatka spada (grawitacja, obrót)
##   i odbija się od posadzki, 7 ogniw leci w górę i na boki, kłąb pyłu; wstrząs 6 px;
## 0,55 drzwiczki podskakują o 4 px, 0,64–1,08 zjeżdżają w dół w ladę (przyspieszając), pył spod krawędzi; wstrząs 3 px
##   przy dojechaniu;
## 0,95–1,30 z otwartego wnętrza bucha zielony żar (warstwa „działa” + jej kopia ADD), 1,30–1,80 przygasa do pustej.
## „Ogranicz ruch”: drzwiczki i plakietka przenikają (0,4 s) do pustej przegrody, bez cząstek i wstrząsu.
class _Unlock:
	extends Control

	signal finished

	const T_SNAP := 0.38
	const T_JOLT := 0.55
	const T_SLIDE := 0.64
	const T_DOWN := 1.08
	const T_BURST := 0.95
	const T_PEAK := 1.22
	const T_END := 1.8
	const RM_S := 0.4
	const GRAV := 2600.0

	var plaque: Control
	var _p: Node
	var _k := 1.0
	var _floor := 0.0
	var _pos := Vector2.ZERO
	var _sz := Vector2.ZERO
	var _t := 0.0
	var _clip: Control
	var _door: Control
	var _plain: TextureRect
	var _ca: TextureRect
	var _cb: TextureRect
	var _ring: TextureRect
	var _work: TextureRect
	var _flash: TextureRect
	var _fx: Control
	var _ring_v := Vector2.ZERO
	var _ring_off := Vector2.ZERO
	var _ring_rot := 0.0
	var _ring_bounced := false
	var _links: Array = []  # [pos, vel, rot, vr]
	var _dust: Array = []  # [pos, vel, r, life, max]
	var _snapped := false
	var _landed := false
	var _anchor_a := Vector2.ZERO
	var _anchor_b := Vector2.ZERO
	var _ang_a := 0.0
	var _ang_b := 0.0
	var _break := Vector2.ZERO
	var _done := false
	var _burst := false

	func setup(probe: Node, g: Dictionary, k: float, floor_y: float) -> void:
		_p = probe
		_k = k
		_floor = floor_y
		_pos = Vector2(g["pos"][0], g["pos"][1]).round()
		_sz = Vector2(g["size"][0], g["size"][1]).round()
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var side := String(g["key"])
		_work = _art(&"alembic_slot_work_side", _pos)
		_work.modulate.a = 0.0
		add_child(_work)
		_flash = _art(&"alembic_slot_work_side", _pos)
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_flash.material = m
		_flash.modulate.a = 0.0
		add_child(_flash)
		_clip = Control.new()
		_clip.clip_contents = true
		_clip.position = _pos
		_clip.size = _sz
		_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_clip)
		_door = Control.new()
		_door.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_clip.add_child(_door)
		_plain = _art(StringName("alembic_slot_door_plain_%s" % side), Vector2.ZERO)
		_door.add_child(_plain)
		_anchor_a = Vector2(g["chain_anchor_a"][0], g["chain_anchor_a"][1]) * k
		_anchor_b = Vector2(g["chain_anchor_b"][0], g["chain_anchor_b"][1]) * k
		_ca = _art(StringName("alembic_slot_chain_a_%s" % side), Vector2.ZERO)
		_ca.pivot_offset = _anchor_a
		_door.add_child(_ca)
		_cb = _art(StringName("alembic_slot_chain_b_%s" % side), Vector2.ZERO)
		_cb.pivot_offset = _anchor_b
		_door.add_child(_cb)
		_ring = _art(StringName("alembic_slot_ring_%s" % side), _pos)
		_ring.pivot_offset = Vector2(g["ring_center"][0], g["ring_center"][1]) * k
		_break = _pos + Vector2(g["ring_top"][0], g["ring_top"][1]) * k
		add_child(_ring)
		_fx = Control.new()
		_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_fx.draw.connect(_draw_fx)
		add_child(_fx)
		if Settings.reduce_motion:
			var full := UiAssets.sprite(StringName("alembic_slot_door_%s" % side))
			full.position = Vector2.ZERO
			_door.add_child(full)
			_ca.visible = false
			_cb.visible = false
			_ring.visible = false

	func _art(id: StringName, at: Vector2) -> TextureRect:
		var r := UiAssets.sprite(id)
		r.position = at
		return r

	## Deterministyczny „los” bez Rng (sonda): ułamek z sinusa.
	func _h(i: int, salt: float) -> float:
		var v := sin(float(i) * 12.9898 + salt * 78.233) * 43758.5453
		return v - floorf(v)

	func _process(d: float) -> void:
		if _done:
			return
		_t += d
		if Settings.reduce_motion:
			var a := clampf(_t / RM_S, 0.0, 1.0)
			_door.modulate.a = 1.0 - a
			if plaque != null:
				plaque.modulate.a = 1.0 - a
			if _t >= RM_S:
				_finish()
			return
		# plakietka: krótkie skurczenie i zniknięcie
		if plaque != null:
			var pa := clampf(_t / 0.22, 0.0, 1.0)
			plaque.modulate.a = 1.0 - pa
			plaque.scale = Vector2.ONE * (1.0 - 0.15 * pa)
			plaque.pivot_offset = plaque.size * 0.5
		if _t < T_SNAP:
			var amp := 0.5 + 2.5 * (_t / T_SNAP)
			var j := int(_t * 40.0)
			var jx := roundf((_h(j, 1.0) - 0.5) * 2.0 * amp)
			var jy := roundf((_h(j, 2.0) - 0.5) * 2.0 * amp)
			_ca.position = Vector2(jx, jy) * 0.6
			_cb.position = Vector2(-jx, jy) * 0.6
			_ring.position = _pos + Vector2(jy, jx) * 0.8
			_door.position = Vector2(roundf(jx * 0.25), 0)
		elif not _snapped:
			_snap()
		if _snapped:
			var ts := _t - T_SNAP
			var spring := 1.0 - exp(-5.5 * ts) * cos(11.0 * ts)
			_ca.rotation = deg_to_rad(72.0) * spring
			_cb.rotation = deg_to_rad(-72.0) * spring
			_ca.position = Vector2.ZERO
			_cb.position = Vector2.ZERO
			_ring_fall(d)
		# drzwiczki: podskok, zjazd w ladę
		if _t >= T_JOLT and _t < T_SLIDE:
			_door.position = Vector2(0, -4)
		elif _t >= T_SLIDE:
			var u := clampf((_t - T_SLIDE) / (T_DOWN - T_SLIDE), 0.0, 1.0)
			_door.position = Vector2(0, roundf(-4.0 + (_sz.y + 8.0) * u * u))
			if u < 1.0 and int(_t * 60.0) % 2 == 0:
				_emit_dust(Vector2(_pos.x + _h(int(_t * 97.0), 3.0) * _sz.x, _pos.y + _sz.y), 2, 0.7)
			if u >= 1.0 and not _landed:
				_landed = true
				_p.call(&"shake", 3.0)
				for i in 14:
					_emit_dust(Vector2(_pos.x + _sz.x * (float(i) + 0.5) / 14.0, _pos.y + _sz.y - 4.0), 1, 1.3)
		# zielony żar
		if _t >= T_BURST:
			var up := clampf((_t - T_BURST) / (T_PEAK - T_BURST), 0.0, 1.0)
			var down := clampf((_t - T_PEAK) / (T_END - T_PEAK), 0.0, 1.0)
			var a := up * (1.0 - down * down)
			_work.modulate.a = a
			_flash.modulate.a = (up * up) * (1.0 - down) * 0.9
			# buchnięcie: kopia ADD rośnie w górę od dna otworu i opada
			_flash.pivot_offset = Vector2(_sz.x * 0.5, _sz.y)
			_flash.scale = Vector2(1.0 + 0.04 * up * (1.0 - down), 1.0 + 0.22 * up * (1.0 - down))
			if not _burst and up > 0.6:
				_burst = true
				_p.call(&"shake", 2.0)
		_step_particles(d)
		_fx.queue_redraw()
		if _t >= T_END + 0.1:
			_finish()

	func _snap() -> void:
		_snapped = true
		_p.call(&"shake", 6.0)
		for i in 9:
			var ang := deg_to_rad(-160.0 + 140.0 * _h(i, 5.0))
			var sp := 380.0 + 420.0 * _h(i, 6.0)
			_links.append([_break + Vector2((_h(i, 7.0) - 0.5) * 30.0, 0), Vector2(cos(ang), sin(ang)) * sp,
				_h(i, 8.0) * TAU, (_h(i, 9.0) - 0.5) * 30.0])
		_emit_dust(_break, 8, 0.8)
		_ring_v = Vector2(40.0, -120.0)

	func _ring_fall(d: float) -> void:
		_ring_v.y += GRAV * d
		_ring_off += _ring_v * d
		_ring_rot += d * (2.2 if not _ring_bounced else 1.0)
		var bottom := _pos.y + (_ring.pivot_offset.y + 40.0 * _k) + _ring_off.y
		if bottom >= _floor + 12.0 and _ring_v.y > 0.0:
			_ring_off.y -= bottom - (_floor + 12.0)
			if not _ring_bounced:
				_ring_bounced = true
				_ring_v = Vector2(_ring_v.x * 0.6, -_ring_v.y * 0.28)
				_emit_dust(Vector2(_pos.x + _ring.pivot_offset.x + _ring_off.x, _floor + 10.0), 6, 0.7)
			else:
				_ring_v = Vector2(_ring_v.x * 0.9, 0)
		_ring.position = (_pos + _ring_off).round()
		_ring.rotation = _ring_rot * 0.35
		if _ring_bounced:
			_ring.modulate.a = clampf(_ring.modulate.a - d * 1.6, 0.0, 1.0)

	func _emit_dust(at: Vector2, n: int, power: float) -> void:
		for i in n:
			var s := _dust.size() + i
			var ang := deg_to_rad(-180.0 * _h(s, 11.0))
			var sp := (40.0 + 120.0 * _h(s, 12.0)) * power
			var life := 0.5 + 0.5 * _h(s, 13.0)
			_dust.append([at, Vector2(cos(ang), sin(ang) * 0.6) * sp, 9.0 + 14.0 * _h(s, 14.0) * power, life, life])

	func _step_particles(d: float) -> void:
		for l: Array in _links:
			l[1] = (l[1] as Vector2) + Vector2(0, GRAV * 0.9 * d)
			l[0] = (l[0] as Vector2) + (l[1] as Vector2) * d
			l[2] = float(l[2]) + float(l[3]) * d
		var keep: Array = []
		for p: Array in _dust:
			p[3] = float(p[3]) - d
			if float(p[3]) <= 0.0:
				continue
			p[1] = (p[1] as Vector2) * (1.0 - 2.5 * d) + Vector2(0, -12.0 * d)
			p[0] = (p[0] as Vector2) + (p[1] as Vector2) * d
			keep.append(p)
		_dust = keep

	func _draw_fx() -> void:
		for p: Array in _dust:
			var life := float(p[3]) / float(p[4])
			var r := float(p[2]) * (1.6 - 0.6 * life)
			_fx.draw_circle(p[0], r, Color(Pal.ASH_LIGHT, 0.18 * life))
			_fx.draw_circle(p[0], r * 0.7, Color(Pal.ASH_LIGHT, 0.14 * life))
			_fx.draw_circle(p[0], r * 0.4, Color(Pal.FLESH_DARK, 0.16 * life))
		for l: Array in _links:
			var at := (l[0] as Vector2).round()
			if at.y > _floor + 40.0:
				continue
			# ogniwo: wydłużone oczko z żelaza (obrys void, metal panel, blik ash-light z lewej-góry)
			_fx.draw_set_transform(at, float(l[2]), Vector2(1.6, 1.0))
			_fx.draw_arc(Vector2.ZERO, 6.0, 0.0, TAU, 14, Pal.VOID, 6.0)
			_fx.draw_arc(Vector2.ZERO, 6.0, 0.0, TAU, 14, Pal.PANEL, 3.0)
			_fx.draw_arc(Vector2.ZERO, 6.0, PI, PI * 1.5, 6, Pal.ASH_LIGHT, 1.5)
			_fx.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	func _finish() -> void:
		_done = true
		finished.emit()
