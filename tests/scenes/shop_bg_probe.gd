# Sonda tła Sklepu Demona (Grafik, 20.12.2026, ROBOCZE – podgląd do decyzji autora, NIE prawdziwy ekran sklepu).
# Piwnica (main.tscn) z prawym panelem, nad nią warstwa jak zakładka PanelTabs: pole gry
# 1920 − SidePanelJ4.frame_width() × 1080 bez górnego paska (20.12.2026), tło `shop_bg` (grafika autora bez ramek)
# i N ramek `shop_slot_frame` rozłożonych przez kod w rzędzie wyśrodkowanym na osi lady (geometria z
# assets/sprites/v3/shop/shop-slot-frame.json). W oknie ramki – przykładowy towar Lady (ilustracje z manifestu),
# na plakietce cena: ikona waluty + liczba (Silkscreen, tokeny Pal; brak środków – liczba `alarm`).
# Najechanie (20.12.2026, druga uwaga autora: „laser do usunięcia; z tyłu biała poświata i tyle”): ZA ramką
# aureola `shop_slot_halo` (bone, ciasna przy kamieniu, krótki rozbłysk) + delikatnie rozjaśniona ramka; przejście
# ~0,12 s. Dwa natężenia do wyboru: --glow=a (spokojne) / --glow=b (mocniejsze). U dołu pola szeroki, niski papirus
# `shop_parchment` (ten sam papirus co wybór roli Ocalonego: wałki z czaszkami, pieczęć z laku) z nazwą i pełnym
# opisem działania (desc_key + desc_args Lady) – BEZ ceny (cena stale przy slocie); rozwija się od środka ~0,15 s.
# „Ogranicz ruch” – bez przejść.
# Sztandar nazwy ekranu (ScreenBanner, 20.12.2026) w lewym górnym rogu pola.
# Użycie: godot --path . res://tests/scenes/shop_bg_probe.tscn --write-movie <out>.png --fixed-fps 5 --quit-after 3 \
#   [-- --slots=N] [--hover=i] [--locale=pl] [--sweep] [--glow=a|b]
#   --slots=0 – samo tło; --hover=-1 – bez podświetlenia; --sweep – kursor przechodzi po 3 slotach (film).
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
const GEO_PATH := "res://assets/sprites/v3/shop/shop-slot-frame.json"
const MARGIN := 24.0
## Poświata przy najechaniu – dwa natężenia: [alfa aureoli, rozjaśnienie ramki (mnożnik ilustracji)].
const GLOW := {"a": [0.6, 1.06], "b": [1.0, 1.14]}
const HALO_PAD := 40.0  # px pliku aureoli wokół ramki (gen_shop_slot_halo.py)
const FADE_S := 0.12
## Papirus opisu (`shop_parchment`, prostokąty treści w lp w JSON obok PNG), skala pixel artu, odstęp od dołu pola.
const TIP_META := "res://assets/ui/shop/shop_parchment.json"
const TIP_SCALE := 2
const TIP_BOTTOM := 6.0
const TIP_OPEN_S := 0.15
## Przykładowy towar: [ilustracja, ikona waluty, cena, stać?]
const WARES := [
	[&"counter_bloodletting", &"icon_blood", 200, true],
	[&"counter_hour_vial", &"icon_blood", 100, true],
	[&"counter_quartz", &"icon_blood", 75, true],
	[&"counter_press", &"icon_blood", 150, true],
	[&"counter_soul_wick", &"icon_soul", 60, true],
	[&"counter_credit_hour", &"icon_soul", 120, false],
	[&"counter_garnet", &"icon_scrap", 12, true],
	[&"counter_hire_confessor", &"icon_soul", 90, true],
	[&"counter_temper", &"icon_scrap", 8, false],
]
const SWEEP := [[0.8, 1], [2.0, 2], [3.2, 3], [4.4, -1]]  # [czas s, slot] dla --sweep

var _n := 6
var _hover := 2
var _sweep := false
var _locale := ""
var _glow := "a"
var _shop_btn: PanelTabButton
var _field: Control
var _slots: Array[Dictionary] = []  # {ctrl, frame, halo, ware}
var _cur := -1
var _tip: Control  # przycinanie przy rozwijaniu
var _tip_inner: Control  # papirus + treść w pełnej szerokości
var _tip_name: Label
var _tip_desc: Label
var _tip_x := 0.0
var _tip_tw: Tween
var _items_by_icon := {}
var _cursor: Control
var _t := 0.0


func _process(d: float) -> void:
	if _shop_btn != null and not _shop_btn.active:
		_shop_btn.active = true
	if _sweep and not _slots.is_empty():
		_t += d
		var want := -1
		for s: Array in SWEEP:
			if _t >= float(s[0]):
				want = int(s[1])
		_move_cursor(d)
		if want != _cur:
			_set_hover(want)


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--slots="):
			_n = int(a.get_slice("=", 1))
		elif a.begins_with("--hover="):
			_hover = int(a.get_slice("=", 1))
		elif a.begins_with("--locale="):
			_locale = a.get_slice("=", 1)
		elif a.begins_with("--glow="):
			_glow = a.get_slice("=", 1)
		elif a == "--sweep":
			_sweep = true
	Save.enabled = false
	Meta.tutorial_flags = {}
	Settings.persist = false
	if _locale != "":
		Settings.set_value(&"locale", _locale)  # po persist = false – nie zapisuje ustawień gracza
	Settings.set_value(&"tutorial_skip", true)
	add_child(MAIN.instantiate())
	_build.call_deferred()


func _build() -> void:
	GameAPI.start_life({"seed": 3})
	Run.earn(&"blood", 900, &"probe")
	Run.earn(&"souls", 100, &"probe")
	Run.scrap = 10
	for it: Dictionary in (Run.snapshot().get("counter", {}) as Dictionary).get("items", []):
		_items_by_icon[str(it.get("icon_id", ""))] = it
	var layer := CanvasLayer.new()
	layer.layer = PanelTabs.LAYER
	add_child(layer)
	var field := Control.new()
	field.name = "Field"
	field.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	field.offset_right = -float(SidePanelJ4.frame_width())
	field.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(field)
	_field = field
	var under := ColorRect.new()  # pod tłem (aspect expand – pas poza grafiką)
	under.color = Pal.VOID
	under.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	field.add_child(under)
	var bg := UiAssets.sprite(&"shop_bg")
	bg.position = Vector2.ZERO
	field.add_child(bg)
	var geo: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GEO_PATH))
	if _n > 0:
		_row(field, geo)
		_build_tip(field, geo)
	ScreenBanner.attach(field, "SCREEN_TITLE_SHOP")  # sztandar nazwy ekranu (lewy górny róg)
	if _sweep:
		_cursor = _Cursor.new()
		_cursor.position = Vector2(200, 1000)
		field.add_child(_cursor)
	elif _hover >= 0 and _hover < _slots.size():
		_set_hover(_hover, true)
	# ikona sklepu w panelu bocznym w stanie aktywnym (jak przy otwartej zakładce; PanelTabs.refresh() zeruje stan,
	# bo sonda nie otwiera zakładki – stąd podtrzymanie w _process)
	for t in find_children("*", "PanelTabs", true, false):
		_shop_btn = (t as PanelTabs).button(&"shop")


## Rząd N ramek: odstęp z obrazu autora (pitch × display_scale); gdy się nie mieści w polu – odstęp i ramki maleją.
func _row(field: Control, geo: Dictionary) -> void:
	var ds := UiAssets.display_scale(&"shop_slot_frame")
	var fsz := UiAssets.screen_size(&"shop_slot_frame")
	var pitch := float(geo["pitch"]) * ds
	var gap := pitch - fsz.x
	var avail := 1920.0 - float(SidePanelJ4.frame_width()) - 2.0 * MARGIN
	var k := 1.0
	if pitch * _n - gap > avail:
		k = (avail + gap) / (pitch * _n)
	var w := (fsz * k).round()
	pitch *= k
	var cx := float(geo.get("row_cx_bg", 700))
	var top := float(geo["row_y_bg"])
	var total := pitch * (_n - 1) + w.x
	var x0 := roundf(cx - total * 0.5)
	x0 = clampf(x0, MARGIN, 1920.0 - SidePanelJ4.frame_width() - MARGIN - total)
	var sc := ds * k  # px pliku ramki → px ekranu
	var win: Array = geo["window"]
	var wr := Rect2(Vector2(win[0], win[1]) * sc, Vector2(win[2], win[3]) * sc)
	for i in _n:
		var ware: Array = WARES[i % WARES.size()]
		var pos := Vector2(roundf(x0 + pitch * i), top)
		var slot := Control.new()
		slot.position = pos
		slot.size = w
		slot.mouse_filter = Control.MOUSE_FILTER_STOP
		slot.mouse_entered.connect(_set_hover.bind(i))
		slot.mouse_exited.connect(func() -> void:
			if _cur == i:
				_set_hover(-1))
		field.add_child(slot)
		# aureola ZA ramką (pierwsze dziecko slotu – rysowana pod kamieniem), zgaszona
		var halo := UiAssets.sprite(&"shop_slot_halo")
		var hp := roundf(HALO_PAD * sc)
		halo.position = -Vector2(hp, hp)
		halo.size = w + Vector2(hp, hp) * 2.0
		halo.custom_minimum_size = halo.size
		halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		halo.modulate.a = 0.0
		slot.add_child(halo)
		var fr := UiAssets.sprite(&"shop_slot_frame")
		fr.size = w
		fr.custom_minimum_size = w
		fr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(fr)
		var icon := UiAssets.boxed(ware[0], (wr.size - Vector2(10, 8)).round())
		icon.position = (wr.position + Vector2(5, 4)).round()
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(icon)
		var pq: Array = geo["plaque"]
		var pr := Rect2(Vector2(pq[0], pq[1]) * sc, Vector2(pq[2], pq[3]) * sc)
		var price := HBoxContainer.new()
		price.alignment = BoxContainer.ALIGNMENT_CENTER
		price.add_theme_constant_override(&"separation", 6)
		price.position = pr.position.round()
		price.size = pr.size.round()
		price.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ic := UiAssets.boxed(ware[1], Vector2(24, 24))
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		price.add_child(ic)
		var l := Label.new()
		l.theme_type_variation = &"LabelTitle"
		l.text = str(ware[2])
		l.add_theme_color_override(&"font_color", Pal.BONE if ware[3] else Pal.ALARM)
		l.add_theme_color_override(&"font_shadow_color", Pal.INK)
		l.add_theme_constant_override(&"shadow_offset_x", 2)
		l.add_theme_constant_override(&"shadow_offset_y", 2)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		price.add_child(l)
		slot.add_child(price)
		_slots.append({"ctrl": slot, "frame": fr, "halo": halo, "ware": ware})


## Najechanie na slot `i` (−1 – nic): aureola za ramką, rozjaśniona ramka, papirus opisu.
func _set_hover(i: int, instant := false) -> void:
	_cur = i
	var quick := instant or Settings.reduce_motion
	for j in _slots.size():
		var s: Dictionary = _slots[j]
		var on := j == i
		var g: Array = GLOW.get(_glow, GLOW["a"])
		var fr := s["frame"] as Control
		var halo := s["halo"] as Control
		var lit := float(g[1]) if on else 1.0
		var target := Color(lit, lit, lit)
		var ha := float(g[0]) if on else 0.0
		if quick:
			fr.modulate = target
			halo.modulate.a = ha
		else:
			var tw := fr.create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			tw.tween_property(fr, "modulate", target, FADE_S)
			tw.tween_property(halo, "modulate:a", ha, FADE_S)
	_show_tip(i, quick)


# --- papirus opisu u dołu pola -----------------------------------------------------------------------------------

func _build_tip(field: Control, geo: Dictionary) -> void:
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(TIP_META))
	var full := Vector2(meta["size"][0], meta["size"][1]) * TIP_SCALE
	var cx := float(geo.get("row_cx_bg", 700))
	var field_w := 1920.0 - float(SidePanelJ4.frame_width())
	_tip = Control.new()
	_tip.name = "Tip"
	_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip.clip_contents = true
	_tip.size = full
	_tip.position = Vector2(clampf(roundf(cx - full.x * 0.5), MARGIN, field_w - MARGIN - full.x),
		1080.0 - TIP_BOTTOM - full.y)
	_tip_x = _tip.position.x
	field.add_child(_tip)
	_tip_inner = Control.new()
	_tip_inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip_inner.size = full
	_tip.add_child(_tip_inner)
	var bg := UiAssets.sprite(&"shop_parchment")
	bg.size = full
	bg.custom_minimum_size = full
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip_inner.add_child(bg)
	_tip_name = UiBits.label("", &"LabelTitle", Pal.VOID)
	_tip_name.uppercase = true
	_tip_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tip_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_place(_tip_name, meta["name"])
	_tip_inner.add_child(_tip_name)
	_tip_desc = UiBits.label("", &"LabelBody", Pal.SCAB_DEEP)
	_tip_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tip_desc.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_tip_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip_desc.max_lines_visible = 2
	_tip_desc.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_place(_tip_desc, meta["desc"])
	_tip_inner.add_child(_tip_desc)
	_tip.visible = false


static func _place(c: Control, r: Array) -> void:
	c.position = Vector2(float(r[0]), float(r[1])) * TIP_SCALE
	c.size = Vector2(float(r[2]), float(r[3])) * TIP_SCALE


## Rozwinięcie papirusu od środka w poziomie (szerokość okna przycinania skokowo co piksel lp), potem treść.
func _show_tip(i: int, quick: bool) -> void:
	if _tip == null:
		return
	if _tip_tw != null and _tip_tw.is_valid():
		_tip_tw.kill()
	if i < 0:
		_tip.visible = false
		return
	_fill_tip(_slots[i]["ware"])
	_tip.visible = true
	if quick:
		_tip_width(1.0)
		return
	_tip_width(0.15)
	_tip_tw = create_tween()
	_tip_tw.tween_method(_tip_width, 0.15, 1.0, TIP_OPEN_S).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _tip_width(k: float) -> void:
	var full := _tip_inner.size.x
	var w := roundf(full * k / (2.0 * TIP_SCALE)) * 2.0 * TIP_SCALE
	var x0 := roundf((full - w) * 0.5 / TIP_SCALE) * TIP_SCALE
	_tip.position.x = _tip_x + x0
	_tip.size.x = w
	_tip_inner.position.x = -x0
	_tip_name.modulate.a = 1.0 if k >= 0.99 else 0.0
	_tip_desc.modulate.a = _tip_name.modulate.a


func _fill_tip(ware: Array) -> void:
	var it: Dictionary = _items_by_icon.get(String(ware[0]), {})
	_tip_name.text = tr(str(it.get("name_key", ""))) if not it.is_empty() else String(ware[0])
	_tip_desc.text = (tr(str(it.get("desc_key", ""))).format(it.get("desc_args", {})) if not it.is_empty() else "")


# --- kursor do filmu (--sweep) ------------------------------------------------------------------------------------

func _move_cursor(d: float) -> void:
	if _cursor == null:
		return
	var target := Vector2(200, 1000)
	if _cur >= 0:
		var s := _slots[_cur]["ctrl"] as Control
		target = s.position + s.size * Vector2(0.55, 0.45)
	var want := -1
	for s2: Array in SWEEP:
		if _t + 0.35 >= float(s2[0]):
			want = int(s2[1])
	if want >= 0:
		var c := _slots[want]["ctrl"] as Control
		target = c.position + c.size * Vector2(0.55, 0.45)
	else:
		target = Vector2(780, 1010)
	_cursor.position = _cursor.position.lerp(target, clampf(d * 9.0, 0.0, 1.0)).round()


## Pikselowa strzałka kursora (tylko film sondy): bone z obrysem void, ×3.
class _Cursor extends Control:
	const ROWS := ["X", "XX", "XOX", "XOOX", "XOOOX", "XOOOOX", "XOOOOOX", "XOOOXXXX", "XOXOX", "XX XOX", "X  XOX",
		"    XX"]

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		z_index = 50

	func _draw() -> void:
		for y in ROWS.size():
			var r: String = ROWS[y]
			for x in r.length():
				var ch := r[x]
				if ch == "X":
					draw_rect(Rect2(x * 3, y * 3, 3, 3), Pal.VOID)
				elif ch == "O":
					draw_rect(Rect2(x * 3, y * 3, 3, 3), Pal.BONE)
