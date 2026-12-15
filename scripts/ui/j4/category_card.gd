# CategoryCard (Piwnica, prawy panel v5 – paczka autora `pakiet 2`, 27.11.2026, PANEL_BOCZNY_INSTRUKCJA §5): wnęka
# w kamieniu z samą ikoną. Wnęka jest częścią ramy (`side-panel-top.png`), węzeł = slot wnęki (klik, najechanie, stan).
# Ikona HD (ikony-podglad.png, 30.11 – filtr liniowy z manifestu) w natywnym rozmiarze, wyśrodkowana. **Bez nazwy,
# bez linii stanu i bez pinezek** – nazwa
# kategorii i stan są tylko w podpowiedzi (jedyne miejsce, gdzie nazwa się pokazuje).
# Stany: najechanie – ikona jaśnieje; wciśnięcie – ikona 2 px w dół; „wymaga uwagi” (`marked`) – ikona w czerwonej
# rampie (`<id>_alert`: scab/blood/alarm) z poświatą `blood` pulsującą co PULSE_S (przy „Ogranicz ruch” stała);
# `clickable == false` – ikona przygaszona. Karta niczego nie liczy: stan, znacznik i podpowiedź ustawia rodzic.
class_name CategoryCard
extends Control

signal pressed(id: StringName)

const PRESS_DY := 2
const PULSE_S := 1.5
const GLOW_STEPS := 3  # poświata: kilka kół o malejącej alfie (wyjątek „poświaty ikon” z instrukcji)
const GLOW_STEP_PX := 4
const GLOW_ALPHA := 0.09
## mnożniki jasności ikony (nie kolory palety): najechanie, zablokowana
const HOVER_MOD := Color(1.35, 1.35, 1.35, 1.0)
const LOCKED_MOD := Color(0.55, 0.55, 0.55, 1.0)

var id: StringName = &""
var clickable := true:
	set(v):
		clickable = v
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if v else Control.CURSOR_ARROW
		_restyle()
var marked := false:
	set(v):
		if marked == v:
			return
		marked = v
		_apply_art()

var _art_id: StringName = &""
var _art: TextureRect
var _name_key := ""
## Tekst stanu (bez rysowania – tylko do podpowiedzi).
var status_text := ""
var _hover := false
var _down := false
var _pulse := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	focus_mode = Control.FOCUS_NONE
	_art = TextureRect.new()
	_art.name = "Art"
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.stretch_mode = TextureRect.STRETCH_KEEP  # natywny rozmiar, bez skalowania
	add_child(_art)
	mouse_entered.connect(func() -> void:
		_hover = true
		_restyle())
	mouse_exited.connect(func() -> void:
		_hover = false
		_down = false
		_restyle())


## id kategorii, klucz nazwy (`tr`, tylko podpowiedź), id ikony z assets.json (wersja `_alert` = id + `_alert`)
## i nazwa slotu ramy.
func setup(card_id: StringName, name_key: String, art_id: StringName, slot: String = "") -> void:
	id = card_id
	name = "Card_%s" % String(card_id)
	_name_key = name_key
	_art_id = art_id
	var r := SidePanelSlots.rect(slot if slot != "" else String(card_id))
	position = r.position
	size = r.size
	custom_minimum_size = r.size
	_apply_art()


## Zmiana nazwy w podpowiedzi (PERK TREE: w życiu drzewko Maszyny).
func set_name_key(name_key: String) -> void:
	_name_key = name_key


func name_text() -> String:
	return tr(_name_key)


## Stan karty ("" = brak) – nie rysowany, dopisywany do podpowiedzi. Parametry poza `text` zostają dla zgodności.
func set_status(text: String, _active := false, _icon_id: StringName = &"", _alarm := false) -> void:
	status_text = text


## Podpowiedź = tooltip_text ustawiony przez rodzica (z nazwą) + stan, jeśli go tam jeszcze nie ma.
func _get_tooltip(_at: Vector2) -> String:
	var t := tooltip_text if tooltip_text != "" else name_text()
	if status_text == "" or t.contains(status_text):
		return t
	return t + "\n" + status_text


func _gui_input(event: InputEvent) -> void:
	if not clickable:
		return
	var mb := event as InputEventMouseButton
	if mb == null or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	accept_event()
	_down = mb.pressed
	_restyle()
	if mb.pressed:
		pressed.emit(id)


func _process(delta: float) -> void:
	if not marked:
		return
	_pulse = fmod(_pulse + delta, PULSE_S)
	if not Settings.reduce_motion:
		queue_redraw()


func _restyle() -> void:
	queue_redraw()
	if _art == null or _art.texture == null:
		return
	var tex := Vector2(_art.texture.get_size())
	_art.size = tex
	_art.position = ((size - tex) / 2.0).floor() + (Vector2(0, PRESS_DY) if _down and clickable else Vector2.ZERO)
	_art.modulate = LOCKED_MOD if not clickable else (HOVER_MOD if _hover else Color.WHITE)
	queue_redraw()


func _apply_art() -> void:
	if _art_id == &"":
		return
	var aid := StringName(String(_art_id) + "_alert") if marked else _art_id
	_art.texture = UiAssets.texture(aid, Vector2i(64, 64))
	UiAssets.apply_filter(_art, aid)  # 30.11: ikony HD z podglądu – filtr z manifestu (liniowy)
	_pulse = 0.0
	_restyle()


## Poświata „wymaga uwagi” pod ikoną: koncentryczne koła `blood` o niskiej alfie (miękka plama jak w referencji),
## puls (sinus) co PULSE_S.
func _draw() -> void:
	if _art.texture == null:  # v6: ikona wpieczona w ramę – obrys przy najechaniu, poświata na środku slotu
		_draw_baked()
		return
	if not marked:
		return
	var k := 1.0 if Settings.reduce_motion else 0.55 + 0.45 * sin(_pulse / PULSE_S * TAU)
	var c0 := _art.position + _art.size / 2.0
	var r0 := minf(_art.size.x, _art.size.y) * 0.22
	for i in GLOW_STEPS:
		var c := Pal.BLOOD
		c.a = GLOW_ALPHA * k
		draw_circle(c0, r0 + i * GLOW_STEP_PX, c)


func _draw_baked() -> void:
	if _hover and clickable:
		draw_rect(Rect2(Vector2.ZERO, size).grow(-1), Pal.BONE_SHADE, false, 2.0)
	if not marked:
		return
	var k := 1.0 if Settings.reduce_motion else 0.55 + 0.45 * sin(_pulse / PULSE_S * TAU)
	var r0 := minf(size.x, size.y) * 0.22
	for i in GLOW_STEPS:
		var c := Pal.BLOOD
		c.a = GLOW_ALPHA * k
		draw_circle(size / 2.0, r0 + i * GLOW_STEP_PX, c)
