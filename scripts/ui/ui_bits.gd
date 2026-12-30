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
	return icon(CurrencySkin.icon(id), scale)


## Usuwa dzieci kontenera od razu (przebudowa wiersza).
static func clear(n: Node) -> void:
	for c in n.get_children():
		n.remove_child(c)
		c.queue_free()


## Wyrównanie do siatki skali (obiekty świata na pozycjach podzielnych przez swoją skalę).
static func snap(v: Vector2, step := 3) -> Vector2:
	return Vector2(floorf(v.x / step) * step, floorf(v.y / step) * step)


## Krótka liczba do liczników (18.12.2026, prośba autora): < 1000 bez zmian, potem jedno miejsce po kropce
## i przyrostek k / M / B (1100 → „1.1k”, 25400 → „25.4k”, 1 000 000 → „1M”); od 100 jednostek bez ułamka
## („125k”), żeby zmieścić się w 5 znakach. Zawsze w dół (1199 → „1.1k” – nie więcej niż stan); ten sam zapis
## w EN i PL (kropka). Czysta funkcja – sam format, nic nie liczy w regułach gry.
const SHORT_SUFFIXES: Array[String] = ["k", "M", "B", "T"]
const SHORT_STEP := 1000


static func short_num(n: int) -> String:
	if n < 0:
		return "-" + short_num(-n)
	if n < SHORT_STEP:
		return str(n)
	var unit := 1
	var i := -1
	while i + 1 < SHORT_SUFFIXES.size() and n >= unit * SHORT_STEP:
		unit *= SHORT_STEP
		i += 1
	@warning_ignore("integer_division")
	var whole := n / unit
	if whole >= 100:
		return "%d%s" % [whole, SHORT_SUFFIXES[i]]
	@warning_ignore("integer_division")
	var tenths := (n % unit) / (unit / 10)
	return "%d%s" % [whole, SHORT_SUFFIXES[i]] if tenths == 0 else "%d.%d%s" % [whole, tenths, SHORT_SUFFIXES[i]]


## Ilustracja zakrywa całe `room`, nadmiar ucięty; `focus` (0…1) – który kawałek zostaje: 0 lewy / górny,
## 1 prawy / dolny.
static func cover(art: TextureRect, room: Vector2, focus: Vector2) -> void:
	var src := art.texture.get_size()
	art.size = (src * maxf(room.x / src.x, room.y / src.y)).ceil()
	art.position = ((room - art.size) * focus).round()
