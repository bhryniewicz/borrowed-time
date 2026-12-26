# CharRoleLine – stanowisko postaci w firmie (`CHAR_<ID>_ROLE`, np. „Specjalista od utylizacji”) w pasie między
# sztandarem z imieniem a kartą pracownika (wybór i odblokowanie postaci). Silkscreen, `bone` z obrysem `void-deep`
# i cieniem `ink` – wprost na ilustracji. Zmiana postaci: stary napis gaśnie, nowy wyłania się razem z literami
# sztandaru; „Ogranicz ruch” – `show_role` w połowie przenikania. Tylko tekst, nic nie liczy.
extends Label

const AT := Vector2(40, 200)  # lewa krawędź liter imienia; pod cieniem tkaniny
const BOX := Vector2(580, 50)  # do górnej krawędzi karty, nie szerzej niż ona
const PX := 24
const OUTLINE := 8
const SHADOW := 3
const OUT_S := 0.1
const IN_S := 0.2
const GAP_S := 0.1  # zmiana: przerwa przed nowym napisem (litery sztandaru już wpadają)

var _tw: Tween


func _init() -> void:
	name = "Role"
	theme_type_variation = &"LabelTitle"
	uppercase = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	position = AT
	size = BOX
	add_theme_font_size_override(&"font_size", PX)
	add_theme_color_override(&"font_color", Pal.BONE)
	add_theme_color_override(&"font_outline_color", Pal.VOID_DEEP)
	add_theme_constant_override(&"outline_size", OUTLINE)
	CharBits.text_shadow(self, Pal.INK, SHADOW)
	add_theme_constant_override(&"shadow_outline_size", OUTLINE)
	ScreenFit.mark(self, &"start", &"start")


## Napis postaci `id` od razu (bez klucza – pusto).
func show_role(id: String) -> void:
	_stop()
	text = role_text(id)
	modulate.a = 1.0


## Wejście ekranu: wyłania się po `delay` s.
func enter(delay := 0.0) -> void:
	_stop()
	if Settings.reduce_motion:
		return
	modulate.a = 0.0
	_tw = create_tween()
	_tw.tween_property(self, "modulate:a", 1.0, IN_S).set_delay(delay)


## Zmiana postaci w pełnym ruchu.
func swap(id: String) -> void:
	_stop()
	_tw = create_tween()
	_tw.tween_property(self, "modulate:a", 0.0, OUT_S)
	_tw.tween_callback(func() -> void: text = role_text(id))
	_tw.tween_property(self, "modulate:a", 1.0, IN_S).set_delay(GAP_S)


static func role_text(id: String) -> String:
	var key := "CHAR_%s_ROLE" % id.to_upper()
	var t := str(TranslationServer.translate(key))
	return "" if t == key else t


func _stop() -> void:
	if _tw != null:
		_tw.kill()
		_tw = null
