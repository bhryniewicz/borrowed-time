# Zakładka ENVELOPES prawego panelu (Piwnica v3/v4, kamień M8 §5 `envelopes_tab`): 4 Koperty sklepu (`EnvelopeRow`:
# Szara, Czerwona, Popielata, Czarna) z bieżącymi cenami (rosną po zakupie), `NO. n`, `FREE ×1` (Talia, D89) i
# wiersz `FINE PRINT · FROM THE DEMON · NEXT 4:12`. D106: tylko cena, kolor, nazwa (+ reguła: liczba kart / wybór).
# Klik wiersza → `decide(buy_envelope {envelope[, free]})` (zakup → stół z pauzą robi akcja). Brak środków → cena
# `alarm`, podpowiedź `WHY_*` (`run.envelopes.shop[].why`). Stan czyta sama ze snapshotu (`run.envelopes`,
# `available_actions` – darmowa Koperta) co 1/4 s, gdy widoczna. Nic nie liczy.
class_name EnvelopesTab
extends VBoxContainer

const REFRESH_S := 0.25

var _rows: VBoxContainer
var _next: Label
var _clock := REFRESH_S
var _sig := ""


func _ready() -> void:
	TutorialHint.tag(self, "envelopes_list")  # samouczek modalny (D240)
	add_theme_constant_override(&"separation", 10)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rows = UiBits.vbox(10)
	add_child(_rows)
	_next = UiBits.label("", &"LabelLabel", Pal.FLESH_DARK)
	_next.uppercase = true
	_next.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_next)
	EventBus.settings_changed.connect(func(_p: Dictionary) -> void: _sig = "")


func _process(delta: float) -> void:
	if not is_visible_in_tree() or not Run.is_alive:
		return
	_clock += delta
	if _clock < REFRESH_S:
		return
	_clock = 0.0
	var env: Dictionary = Run.snapshot().get("envelopes", {})
	show_state({"rows": CardBits.shop_rows(env, GameAPI.available_actions()),
		"fine_print_next_s": float(env.get("fine_print_next_s", -1.0))})


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_sig = ""


## {rows: [{id, mode, cards, price, bought, free, enabled, why_disabled, current}], fine_print_next_s}
func show_state(st: Dictionary) -> void:
	var nx := float(st.get("fine_print_next_s", -1.0))
	var sig := JSON.stringify(st.get("rows", [])) + TranslationServer.get_locale()
	if sig != _sig:
		_sig = sig
		UiBits.clear(_rows)
		for r: Dictionary in st.get("rows", []):
			var row := EnvelopeRow.new()
			row.set_row(r)
			var rr := r
			row.pressed.connect(func(_id: StringName) -> void: CardBits.buy(rr))
			_rows.add_child(row)
	_next.visible = nx >= 0.0
	_next.text = tr("UI_ENV_FINE_PRINT_NEXT_FMT").format({"t": CardBits.mmss(nx)})
