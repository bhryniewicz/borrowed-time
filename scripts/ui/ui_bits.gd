# Drobne klocki UI budowane w kodzie (M2): etykieta w stylu Theme, ikona po id, wiersz „ikona + liczba” waluty,
# plakietka PanelContainer. Kolory tylko z Pal / Theme; teksty podaje wołający (tr()).
class_name UiBits
extends RefCounted


static func label(text: String, variation: StringName = &"LabelLabel", color: Variant = null) -> Label:
	var l := Label.new()
	l.theme_type_variation = variation
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if color is Color:
		l.add_theme_color_override(&"font_color", color)
	return l


static func icon(id: StringName, scale := 2) -> TextureRect:
	return UiAssets.sprite(id, scale)


static func hbox(sep := 4) -> HBoxContainer:
	var b := HBoxContainer.new()
	b.add_theme_constant_override(&"separation", sep)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.alignment = BoxContainer.ALIGNMENT_CENTER
	return b


static func vbox(sep := 4) -> VBoxContainer:
	var b := VBoxContainer.new()
	b.add_theme_constant_override(&"separation", sep)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b


static func panel(variation: StringName) -> PanelContainer:
	var p := PanelContainer.new()
	p.theme_type_variation = variation
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


## Ikona waluty (`blood`/`souls`) – `none` = przekreślona (⊘: tej waluty ofiara nie da).
static func currency_icon(currency: String, none := false, scale := 2) -> TextureRect:
	var id := (&"icon_blood" if currency == "blood" else &"icon_soul")
	if none:
		id = (&"icon_blood_none" if currency == "blood" else &"icon_soul_none")
	return icon(id, scale)


## Usuwa dzieci kontenera od razu (przebudowa wiersza).
static func clear(n: Node) -> void:
	for c in n.get_children():
		n.remove_child(c)
		c.queue_free()


## Wyrównanie do siatki skali (obiekty świata na pozycjach podzielnych przez swoją skalę).
static func snap(v: Vector2, step := 3) -> Vector2:
	return Vector2(floorf(v.x / step) * step, floorf(v.y / step) * step)
