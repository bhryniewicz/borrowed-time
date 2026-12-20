# TabTopBar – wspólny górny pasek ekranów zakładek i Warsztatu (18.12.2026, przegląd zakładek: pasek był skopiowany
# w MachinesScreen, ShopScreen, AlembicTabScreen i BuildScreen). Wysokość 84 px, tło `void-2`, dolna krawędź 4 px
# `ink`, wiersz od lewej: `‹ BACK` (sygnał `back_pressed`) + to, co ekran dołoży; licznik piasku `m:ss` (pigułka
# z ramką `bone`) odświeża się sam w `_process` – czas płynie (D237). Tylko odczyt stanu (`Run`, `Hourglass`).
#
# Użycie (ekran przebudowuje treść przy każdym odświeżeniu):
#   _bar = TabTopBar.new()            # albo TabTopBar.new(12) – większy margines pionowy (Warsztat)
#   _bar.back_pressed.connect(close)
#   _field.add_child(_bar)
#   _bar.begin()                      # czyści wiersz i wstawia ‹ BACK
#   _bar.title(tr("UI_SHOP_TITLE")); _bar.note(...); _bar.spacer()
#   _bar.res(&"icon_blood", Run.blood); _bar.slots(); _bar.crystals(tip); _bar.time_pill()
class_name TabTopBar
extends PanelContainer

signal back_pressed

const H := 84

var _row: HBoxContainer
var _time_l: Label


func _init(pad_y := 10) -> void:
	name = "TopBar"
	set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	custom_minimum_size = Vector2(0, H)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var sb := SchemBits.flat(Pal.VOID_2, 0, Vector4(24, pad_y, 24, pad_y))
	sb.border_width_bottom = 4
	sb.border_color = Pal.INK
	add_theme_stylebox_override(&"panel", sb)
	_row = UiBits.hbox(16)
	_row.alignment = BoxContainer.ALIGNMENT_BEGIN
	add_child(_row)


## Czyści wiersz i wstawia `‹ BACK` (podpowiedź: powrót do Piwnicy · Esc).
func begin() -> void:
	UiBits.clear(_row)
	_time_l = null
	var back := PlaqueButton.make("‹ " + tr("UI_BACK"), Vector2(0, 64))
	back.name = "Back"
	back.tooltip_text = tr("UI_BACK_TO_CELLAR") + " · " + tr("UI_ESC")
	back.focus_mode = Control.FOCUS_NONE
	back.pressed.connect(func() -> void: back_pressed.emit())
	_row.add_child(back)


func add(c: Control) -> Control:
	_row.add_child(c)
	return c


## Tytuł ekranu (WIELKIE LITERY, `bone`).
func title(text: String, variation: StringName = &"LabelPlaque") -> Label:
	var l := UiBits.label(text, variation, Pal.BONE)
	l.uppercase = true
	_row.add_child(l)
	return l


## Podpis obok tytułu (Silkscreen 16).
func note(text: String, color: Color = Pal.FLESH, upper := false) -> Label:
	var l := UiBits.label(text, &"LabelLabel", color)
	l.uppercase = upper
	_row.add_child(l)
	return l


func spacer() -> void:
	_row.add_child(TabBits.spacer())


## Waluta: ikona + liczba (`SchemBits.res_box`).
func res(icon_id: StringName, value: int) -> void:
	_row.add_child(SchemBits.res_box(icon_id, str(value)))


## Gniazda posadzki `n/m`; `word` – dopisek SLOTS w pasku, inaczej podpowiedź po najechaniu.
func slots(word := false) -> void:
	var box := SchemBits.box(Pal.VOID_2, 3, Vector4(14, 6, 14, 6))
	var r := UiBits.hbox(10)
	r.add_child(UiBits.icon(&"icon_slot", 2))
	r.add_child(UiBits.label("%d/%d" % [Run.slots_used, Run.slots_total], &"LabelTitle"))
	if word:
		r.add_child(UiBits.label(tr("UI_BUILD_SLOTS_WORD"), &"LabelLabel", Pal.FLESH))
	else:
		box.tooltip_text = tr("UI_BUILD_SLOTS_WORD")
		box.mouse_filter = Control.MOUSE_FILTER_PASS
	box.add_child(r)
	_row.add_child(box)


## Cztery kryształy z liczbami (Alembik).
func crystals(tip: String) -> void:
	var box := SchemBits.box(Pal.VOID_2, 3, Vector4(12, 4, 12, 4))
	var r := UiBits.hbox(8)
	for k: String in ["quartz", "garnet", "onyx", "opal"]:
		r.add_child(UiAssets.boxed(StringName("icon_crystal_%s" % k), Vector2(22, 28)))
		r.add_child(UiBits.label(str(int(Run.crystals.get(StringName(k), Run.crystals.get(k, 0)))), &"LabelTitle"))
	box.add_child(r)
	box.tooltip_text = tip
	box.mouse_filter = Control.MOUSE_FILTER_PASS
	_row.add_child(box)


## Piasek `m:ss` (pigułka `void` z ramką `bone`) – odświeżany co klatkę, tylko gdy tekst się zmienił.
func time_pill() -> void:
	var pill := SchemBits.box(Pal.VOID, 3, Vector4(14, 6, 14, 6), Pal.BONE)
	var r := UiBits.hbox(10)
	r.add_child(UiBits.icon(&"ui_hourglass_small", 2))
	_time_l = UiBits.label(Hourglass.format_mmss(Run.sand_ticks), &"LabelTitle")
	r.add_child(_time_l)
	pill.add_child(r)
	_row.add_child(pill)


func _process(_delta: float) -> void:
	if _time_l != null and is_instance_valid(_time_l):
		var t := Hourglass.format_mmss(Run.sand_ticks)
		if _time_l.text != t:
			_time_l.text = t
