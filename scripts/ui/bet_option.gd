# Opcja zakladu (komponent BetOption z systemu designu, D-072): przycisk-przelacznik z etykieta, kursem i szansa.
# Wybrana: ramka SAND („flesh”), kurs BONE; niewybrana: ramka ASH, kurs SAND; wylaczona: VOID-2, tekst ASH-LIGHT.
# Wiersz (ROW): etykieta ALARM, gdy przegrana > 50% (smiertelna szansa). Liczby przychodza z *_odds() – opcja ich nie liczy.
# Uklady: TILE (plansza 08: dwa kafelki obok siebie, kurs Silkscreen 16) i ROW (pelna szerokosc, jeden wiersz).
class_name BetOption
extends Button

enum Layout { TILE, ROW }

var layout: Layout = Layout.TILE
var option: Variant = null
var _label: Label
var _odds: Label
var _chance: Label
var _danger: bool = false


func _init(p_layout: Layout = Layout.TILE) -> void:
	layout = p_layout
	toggle_mode = true
	focus_mode = Control.FOCUS_NONE
	text = ""
	clip_contents = true
	add_theme_stylebox_override(&"normal", UiUtil.box(Pal.VOID_2, Pal.ASH, 1))
	add_theme_stylebox_override(&"hover", UiUtil.box(Pal.ASH, Pal.ASH_LIGHT, 1))
	add_theme_stylebox_override(&"pressed", UiUtil.box(Pal.VOID_2, Pal.SAND, 1))
	add_theme_stylebox_override(&"hover_pressed", UiUtil.box(Pal.ASH, Pal.SAND, 1))
	add_theme_stylebox_override(&"disabled", UiUtil.box(Pal.VOID, Pal.VOID_2, 1))
	add_theme_stylebox_override(&"focus", StyleBoxEmpty.new())
	_label = UiUtil.caption("")
	_odds = UiUtil.caption("")
	_chance = UiUtil.caption("")
	for l: Label in [_label, _odds, _chance]:
		add_child(l)
	if layout == Layout.TILE:
		_odds.theme_type_variation = &"Heading"
		for l: Label in [_label, _odds, _chance]:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	else:
		_odds.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_chance.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	toggled.connect(func(_on: bool) -> void: _refresh_colors())
	resized.connect(_layout)


## label – nazwa opcji, odds – „×2.37”, chance – „SZANSA 40%”, loss_chance – do koloru etykiety (ALARM > 50%).
func set_data(label: String, odds: String, chance: String, loss_chance: float = 0.0) -> void:
	_label.text = label
	_odds.text = odds
	_chance.text = chance
	# ALARM tylko w wierszach (np. Beben 5 nabojow, plansza 04); w kafelkach (PRZEZYJE/ZGINIE) kolor nazwy mylilby
	# strone zakladu ze smiercia – ryzyko widac w liczbie szansy.
	_danger = layout == Layout.ROW and loss_chance > 0.5
	tooltip_text = "%s · %s · %s" % [label, odds, chance]
	_layout()
	_refresh_colors()


func set_enabled(on: bool) -> void:
	disabled = not on
	_refresh_colors()


func _layout() -> void:
	var w := size.x
	if layout == Layout.TILE:
		_label.position = Vector2(0, 4)
		_label.size = Vector2(w, 8)
		_odds.position = Vector2(0, 13)
		_odds.size = Vector2(w, 16)
		_chance.position = Vector2(0, size.y - 11)
		_chance.size = Vector2(w, 8)
	else:
		var cy := floorf((size.y - 8.0) / 2.0)
		_label.position = Vector2(5, cy)
		_label.size = Vector2(w * 0.5, 8)
		_chance.position = Vector2(w * 0.5 - 6, cy)
		_chance.size = Vector2(w * 0.25, 8)
		_odds.position = Vector2(w * 0.75 - 6, cy)
		_odds.size = Vector2(w * 0.25, 8)


func _refresh_colors() -> void:
	if _label == null:
		return
	if disabled:
		# Wylaczona, ale wybrana (zaklad stoi / po rzucie): ramka FLESH-DARK, kurs SAND – widac, na co postawiono.
		add_theme_stylebox_override(&"disabled", UiUtil.box(Pal.VOID, Pal.FLESH_DARK if button_pressed else Pal.VOID_2, 1))
		_label.add_theme_color_override(&"font_color", Pal.SAND if button_pressed else Pal.ASH_LIGHT)
		_odds.add_theme_color_override(&"font_color", Pal.SAND if button_pressed else Pal.ASH_LIGHT)
		_chance.add_theme_color_override(&"font_color", Pal.FLESH_DARK if button_pressed else Pal.ASH_LIGHT)
		return
	_label.add_theme_color_override(&"font_color", Pal.ALARM if _danger else (Pal.BONE if button_pressed else Pal.BONE_SHADE))
	_odds.add_theme_color_override(&"font_color", Pal.BONE if button_pressed else Pal.SAND)
	_chance.add_theme_color_override(&"font_color", Pal.SAND if button_pressed else Pal.FLESH_DARK)
