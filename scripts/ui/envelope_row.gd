# EnvelopeRow (system designu `EnvelopeRow` / `Envelope`; makieta ScreenEnvelopeOpen – panel ENVELOPES, Piwnica –
# zakładka ENVELOPES): ikona Koperty `env_<id>_small` ×2, nazwa (24), podpis reguły `3 CARDS` / `PICK 1 OF 3` /
# `1 CARD` (16 `flesh`), cena w ramce `blood` (Krew / Dusze / piasek, `NO. n` przy kolejnym zakupie, `FREE ×n`).
# D106: tylko cena, kolor i nazwa (+ liczba kart i sposób – reguła Koperty, nie zawartość); bez rodzajów, bez szans.
# Stany: zwykły / bieżąca (otwierana teraz – krawędź `alarm`) / brak środków (cena `alarm`, tło `void-2`) /
# zablokowana (`why_disabled` w podpowiedzi – klucze `WHY_*`; Kajdany M9). Klik → `pressed(id)` – akcję
# `buy_envelope` woła rodzic (`CardBits.buy` – darmowa z Talii przy `FREE ×n`).
class_name EnvelopeRow
extends PanelContainer

signal pressed(id: StringName)

var row: Dictionary = {}

var _icon: TextureRect
var _name: Label
var _sub: Label
var _price_holder: Control
var _inner: PanelContainer


func _ready() -> void:
	TutorialHint.tag(self, "envelope_row")  # samouczek modalny (D250)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	custom_minimum_size = Vector2(0, 76)
	var r := UiBits.hbox(10)  # rama panelu 19.11.2026: lista ENVELOPES 320 px
	r.alignment = BoxContainer.ALIGNMENT_BEGIN
	_icon = CardBits.sprite(&"env_grey_small", CardBits.ENV_SMALL)
	_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(_icon)
	var col := UiBits.vbox(6)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	_name = UiBits.label("", &"LabelTitle")
	_name.uppercase = true
	_sub = UiBits.label("", &"LabelLabel", Pal.FLESH)
	_sub.uppercase = true
	col.add_child(_name)
	col.add_child(_sub)
	r.add_child(col)
	_price_holder = UiBits.hbox(0)
	r.add_child(_price_holder)
	_inner = PanelContainer.new()
	_inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_inner.add_child(r)
	add_child(_inner)
	gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and (e as InputEventMouseButton).pressed \
				and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			if bool(row.get("enabled", true)):
				pressed.emit(StringName(str(row.get("id", "")))))
	_apply()


## {id, mode, cards, price {blood, souls, sand_s}, bought, free, enabled, why_disabled, current}
func set_row(d: Dictionary) -> void:
	row = d
	if is_node_ready():
		_apply()


func _apply() -> void:
	var id := str(row.get("id", "grey"))
	CardBits.fit(_icon, StringName("env_%s_small" % id), CardBits.ENV_SMALL)  # v3: 68×48 ×1, liniowo
	_name.text = CardBits.env_name(id)
	_sub.text = CardBits.row_line(str(row.get("mode", "all")), int(row.get("cards", 3)))
	var enabled := bool(row.get("enabled", true))
	var poor := not enabled and str(row.get("why_disabled", "")) in ["no_currency", "no_sand"]
	var border := Pal.ALARM if bool(row.get("current", false)) else Pal.PANEL
	var bg := Pal.VOID_2 if enabled or poor else Pal.VOID
	# krawędź 3 `ink` + wewnętrzna ramka 3 `panel` (bieżąca: `alarm`) – makieta .bt-envrow
	add_theme_stylebox_override(&"panel", SchemBits.flat(bg, 3, Vector4.ZERO, Pal.INK))
	_inner.add_theme_stylebox_override(&"panel", SchemBits.flat(bg, 3, Vector4(8, 8, 8, 8), border))
	UiBits.clear(_price_holder)
	_price_holder.add_child(CardBits.price_box(row.get("price", {}), int(row.get("bought", 0)),
		int(row.get("free", 0)), poor))
	tooltip_text = "" if enabled else CardBits.why_text(str(row.get("why_disabled", "")))
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if enabled else Control.CURSOR_ARROW
