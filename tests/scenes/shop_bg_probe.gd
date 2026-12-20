# Sonda tła Sklepu Demona (Grafik, 20.12.2026, ROBOCZE – podgląd do decyzji autora, NIE prawdziwy ekran sklepu).
# Piwnica (main.tscn) z prawym panelem, nad nią warstwa jak zakładka PanelTabs: pole gry
# 1920 − SidePanelJ4.frame_width() × 1080 bez górnego paska (20.12.2026), tło `shop_bg` (grafika autora bez ramek)
# i N ramek `shop_slot_frame` rozłożonych przez kod w rzędzie wyśrodkowanym na osi lady (geometria z
# assets/sprites/v3/shop/shop-slot-frame.json). W oknie ramki – przykładowy towar Lady (ilustracje z manifestu),
# na plakietce cena: ikona waluty + liczba (Silkscreen, tokeny Pal; brak środków – liczba `alarm`).
# Jeden slot „pod kursorem”: rozjaśniony, uniesiony, plakietka w ramce `bone`.
# Użycie: godot --path . res://tests/scenes/shop_bg_probe.tscn --write-movie <out>.png --fixed-fps 5 --quit-after 3 \
#   [-- --slots=N] [--hover=i]   (--slots=0 – samo tło; --hover=-1 – bez podświetlenia)
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
const GEO_PATH := "res://assets/sprites/v3/shop/shop-slot-frame.json"
const MARGIN := 24.0
const LIFT := 6.0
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

var _n := 6
var _hover := 2
var _shop_btn: PanelTabButton


func _process(_d: float) -> void:
	if _shop_btn != null and not _shop_btn.active:
		_shop_btn.active = true


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--slots="):
			_n = int(a.get_slice("=", 1))
		elif a.begins_with("--hover="):
			_hover = int(a.get_slice("=", 1))
	Save.enabled = false
	Meta.tutorial_flags = {}
	Settings.persist = false
	Settings.set_value(&"tutorial_skip", true)
	add_child(MAIN.instantiate())
	_build.call_deferred()


func _build() -> void:
	GameAPI.start_life({"seed": 3})
	Run.earn(&"blood", 900, &"probe")
	Run.earn(&"souls", 100, &"probe")
	Run.scrap = 10
	var layer := CanvasLayer.new()
	layer.layer = PanelTabs.LAYER
	add_child(layer)
	var field := Control.new()
	field.name = "Field"
	field.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	field.offset_right = -float(SidePanelJ4.frame_width())
	field.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(field)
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
	for i in _n:
		var ware: Array = WARES[i % WARES.size()]
		var slot := Control.new()
		slot.position = Vector2(roundf(x0 + pitch * i), top - (LIFT if i == _hover else 0.0))
		slot.size = w
		field.add_child(slot)
		var fr := UiAssets.sprite(&"shop_slot_frame")
		fr.size = w
		fr.custom_minimum_size = w
		if i == _hover:
			fr.modulate = Color(1.35, 1.3, 1.3)
		slot.add_child(fr)
		var win: Array = geo["window"]
		var wr := Rect2(Vector2(win[0], win[1]) * sc, Vector2(win[2], win[3]) * sc)
		var icon := UiAssets.boxed(ware[0], (wr.size - Vector2(10, 8)).round())
		icon.position = (wr.position + Vector2(5, 4)).round()
		slot.add_child(icon)
		var pq: Array = geo["plaque"]
		var pr := Rect2(Vector2(pq[0], pq[1]) * sc, Vector2(pq[2], pq[3]) * sc)
		if i == _hover:
			slot.add_child(_outline(Rect2(pr.position.round() - Vector2(2, 2), pr.size.round() + Vector2(4, 4)), Pal.BONE, 2))
		var price := HBoxContainer.new()
		price.alignment = BoxContainer.ALIGNMENT_CENTER
		price.add_theme_constant_override(&"separation", 6)
		price.position = pr.position.round()
		price.size = pr.size.round()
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


func _outline(r: Rect2, c: Color, t: int) -> Control:
	var box := Control.new()
	box.position = r.position
	box.size = r.size
	for e in [Rect2(0, 0, r.size.x, t), Rect2(0, r.size.y - t, r.size.x, t), Rect2(0, 0, t, r.size.y),
			Rect2(r.size.x - t, 0, t, r.size.y)]:
		var cr := ColorRect.new()
		cr.color = c
		cr.position = (e as Rect2).position
		cr.size = (e as Rect2).size
		box.add_child(cr)
	return box
