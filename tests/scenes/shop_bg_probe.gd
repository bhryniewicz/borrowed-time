# Sonda tła Sklepu Demona (Grafik, 20.12.2026, ROBOCZE – podgląd do decyzji autora, NIE prawdziwy ekran sklepu).
# Piwnica (main.tscn) z prawym panelem, nad nią warstwa jak zakładka PanelTabs: pole gry
# 1920 − SidePanelJ4.frame_width() × 1080 bez górnego paska (20.12.2026), tło `shop_bg` (grafika autora bez ramek)
# i N ramek `shop_slot_frame` rozłożonych przez kod w rzędzie wyśrodkowanym na osi lady (geometria z
# assets/sprites/v3/shop/shop-slot-frame.json). W oknie ramki – przykładowy towar Lady (ilustracje z manifestu),
# na plakietce cena: ikona waluty + liczba (Silkscreen, tokeny Pal; brak środków – liczba `alarm`).
# Najechanie (20.12.2026, autor: „jak lasery, tylko mniejsza wersja, podświetlająca”): biały snop światła `bone`
# (SpotLight) nad i za ramką + rozjaśniona ramka + plakietka w ramce `bone`; przejście ~0,12 s. U dołu pola szeroki,
# niski papirus (`tooltip_parchment`) z nazwą, pełnym opisem działania (desc_key + desc_args Lady) i ceną;
# rozwija się w poziomie ~0,15 s. „Ogranicz ruch” – bez przejść.
# Sztandar nazwy ekranu (ScreenBanner, 20.12.2026) w lewym górnym rogu pola.
# Użycie: godot --path . res://tests/scenes/shop_bg_probe.tscn --write-movie <out>.png --fixed-fps 5 --quit-after 3 \
#   [-- --slots=N] [--hover=i] [--locale=pl] [--sweep]
#   --slots=0 – samo tło; --hover=-1 – bez podświetlenia; --sweep – kursor przechodzi po 3 slotach (film).
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
const GEO_PATH := "res://assets/sprites/v3/shop/shop-slot-frame.json"
const MARGIN := 24.0
## Snop: wysokość nad górą ramki (px) i szerokość względem ramki.
const BEAM_ABOVE := 330.0
const BEAM_W_K := 1.9
## Rozjaśnienie ramki przy najechaniu (mnożnik ilustracji).
const FRAME_LIT := Color(1.4, 1.36, 1.36)
const FADE_S := 0.12
## Papirus opisu: szerokość, wysokość (px ekranu), skala pixel artu, marginesy NinePatch (px pliku).
const TIP_W := 1120.0
const TIP_H := 136.0
const TIP_SCALE := 2
const TIP_PATCH := Vector4(22, 16, 22, 16)  # lewy, górny, prawy, dolny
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
var _shop_btn: PanelTabButton
var _field: Control
var _slots: Array[Dictionary] = []  # {ctrl, frame, light, outline, ware}
var _cur := -1
var _tip: Control
var _tip_bg: NinePatchRect
var _tip_body: Control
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
		# snop światła za ramką: od BEAM_ABOVE nad ramką do dołu okna (plama na towarze)
		var bw := roundf(w.x * BEAM_W_K)
		var bh := BEAM_ABOVE + wr.end.y
		var light := SpotLight.make(Pal.BONE, Vector2(bw, bh))
		light.position = Vector2(roundf(pos.x + w.x * 0.5 - bw * 0.5), pos.y - BEAM_ABOVE)
		light.set_shape(12.0, w.x * 0.62, (BEAM_ABOVE + wr.get_center().y) / bh)
		light.idle_power = 0.0
		light.lit_power = 1.0
		field.add_child(light)
		var slot := Control.new()
		slot.position = pos
		slot.size = w
		slot.mouse_filter = Control.MOUSE_FILTER_STOP
		slot.mouse_entered.connect(_set_hover.bind(i))
		slot.mouse_exited.connect(func() -> void:
			if _cur == i:
				_set_hover(-1))
		field.add_child(slot)
		var fr := UiAssets.sprite(&"shop_slot_frame")
		fr.size = w
		fr.custom_minimum_size = w
		fr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(fr)
		var icon := UiAssets.boxed(ware[0], (wr.size - Vector2(10, 8)).round())
		icon.position = (wr.position + Vector2(5, 4)).round()
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(icon)
		# poświata na towarze (przód, słabsza) – rozjaśnia sam przedmiot w oknie
		var front := SpotLight.make(Pal.BONE, Vector2(bw, bh))
		front.position = light.position - pos
		front.set_shape(12.0, w.x * 0.62, (BEAM_ABOVE + wr.get_center().y) / bh)
		front.lit_power = 0.5
		front.clip_contents = false
		slot.add_child(front)
		var pq: Array = geo["plaque"]
		var pr := Rect2(Vector2(pq[0], pq[1]) * sc, Vector2(pq[2], pq[3]) * sc)
		var ol := _outline(Rect2(pr.position.round() - Vector2(2, 2), pr.size.round() + Vector2(4, 4)), Pal.BONE, 2)
		ol.visible = false
		slot.add_child(ol)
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
		_slots.append({"ctrl": slot, "frame": fr, "light": light, "front": front, "outline": ol, "ware": ware})


## Najechanie na slot `i` (−1 – nic): snop + przednia poświata, rozjaśniona ramka, ramka plakietki, papirus opisu.
func _set_hover(i: int, instant := false) -> void:
	_cur = i
	var quick := instant or Settings.reduce_motion
	for j in _slots.size():
		var s: Dictionary = _slots[j]
		var on := j == i
		(s["light"] as SpotLight).set_lit(on, quick)
		(s["front"] as SpotLight).set_lit(on, quick)
		(s["outline"] as Control).visible = on
		var fr := s["frame"] as Control
		var target := FRAME_LIT if on else Color(1, 1, 1)
		if quick:
			fr.modulate = target
		else:
			fr.create_tween().tween_property(fr, "modulate", target, FADE_S)
	_show_tip(i, quick)


# --- papirus opisu u dołu pola -----------------------------------------------------------------------------------

func _build_tip(field: Control, geo: Dictionary) -> void:
	_tip = Control.new()
	_tip.name = "Tip"
	_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip.size = Vector2(TIP_W, TIP_H)
	var cx := float(geo.get("row_cx_bg", 700))
	var field_w := 1920.0 - float(SidePanelJ4.frame_width())
	var x := clampf(roundf(cx - TIP_W * 0.5), MARGIN, field_w - MARGIN - TIP_W)
	_tip.position = Vector2(x, 1080.0 - MARGIN - TIP_H - 24.0)
	field.add_child(_tip)
	_tip_bg = NinePatchRect.new()
	_tip_bg.texture = UiAssets.texture(&"tooltip_parchment", Vector2i(128, 64))
	_tip_bg.patch_margin_left = int(TIP_PATCH.x)
	_tip_bg.patch_margin_top = int(TIP_PATCH.y)
	_tip_bg.patch_margin_right = int(TIP_PATCH.z)
	_tip_bg.patch_margin_bottom = int(TIP_PATCH.w)
	_tip_bg.scale = Vector2(TIP_SCALE, TIP_SCALE)
	_tip_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip.add_child(_tip_bg)
	_tip_body = Control.new()
	_tip_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip_body.position = Vector2(TIP_PATCH.x * TIP_SCALE + 16, TIP_PATCH.y * TIP_SCALE + 2)
	_tip_body.size = Vector2(TIP_W - 2 * (TIP_PATCH.x * TIP_SCALE + 16), TIP_H - 2 * (TIP_PATCH.y * TIP_SCALE + 2))
	_tip.add_child(_tip_body)
	_tip.visible = false


## Rozwinięcie papirusu w poziomie od środka (szerokość NinePatch skokowo w pikselach pliku), potem treść.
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
	_tip_width(0.2)
	_tip_tw = create_tween()
	_tip_tw.tween_method(_tip_width, 0.2, 1.0, TIP_OPEN_S).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _tip_width(k: float) -> void:
	var w := roundf(TIP_W * k / TIP_SCALE)
	w = maxf(w, TIP_PATCH.x + TIP_PATCH.z + 2)
	_tip_bg.size = Vector2(w, TIP_H / TIP_SCALE)
	_tip_bg.position = Vector2(roundf((TIP_W - w * TIP_SCALE) * 0.5), 0)
	_tip_body.modulate.a = 1.0 if k >= 0.99 else 0.0


func _fill_tip(ware: Array) -> void:
	for c in _tip_body.get_children():
		c.queue_free()
	var it: Dictionary = _items_by_icon.get(String(ware[0]), {})
	var price_w := 180.0
	var tw := _tip_body.size.x - price_w - 24.0
	var name := UiBits.label(tr(str(it.get("name_key", ""))) if not it.is_empty() else String(ware[0]),
		&"LabelTitle", Pal.VOID)
	name.uppercase = true
	name.position = Vector2(0, 0)
	name.size = Vector2(tw, 30)
	_tip_body.add_child(name)
	var desc := UiBits.label(tr(str(it.get("desc_key", ""))).format(it.get("desc_args", {})) if not it.is_empty()
		else "", &"LabelBody", Pal.SCAB_DARK)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	desc.position = Vector2(0, 34)
	desc.size = Vector2(tw, 56)
	desc.max_lines_visible = 2
	desc.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_tip_body.add_child(desc)
	var price := UiBits.hbox(8)
	price.alignment = BoxContainer.ALIGNMENT_END
	price.position = Vector2(_tip_body.size.x - price_w, 0)
	price.size = Vector2(price_w, _tip_body.size.y)
	var ic := UiAssets.boxed(ware[1], Vector2(32, 32))
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	price.add_child(ic)
	var l := UiBits.label(str(ware[2]), &"LabelPlaque", Pal.VOID if ware[3] else Pal.ALARM)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	price.add_child(l)
	_tip_body.add_child(price)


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


func _outline(r: Rect2, c: Color, t: int) -> Control:
	var box := Control.new()
	box.position = r.position
	box.size = r.size
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for e in [Rect2(0, 0, r.size.x, t), Rect2(0, r.size.y - t, r.size.x, t), Rect2(0, 0, t, r.size.y),
			Rect2(r.size.x - t, 0, t, r.size.y)]:
		var cr := ColorRect.new()
		cr.color = c
		cr.position = (e as Rect2).position
		cr.size = (e as Rect2).size
		cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(cr)
	return box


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
