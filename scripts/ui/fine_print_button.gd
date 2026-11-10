# Przycisk oferty Drobnego Druku na dolnym pasku (komponent FinePrintOffer – `.bt-fpo`; Piwnica v4 §5: (1094, 958);
# ekran Koperty – pod dymkiem demona): ikona `env_fine_print_small` ×2, `FINE PRINT`, `THE DEMON OFFERS · CLICK TO
# READ`, pasek pozostałego czasu (`flesh`) i `0:14`. D106: nic o zawartości. Klik → `decide(open_offer)` (ta sama
# akcja co oferta schematu – DemonSystem wie, która oferta stoi). Oferta schematu i Drobny Druk nie nakładają się
# (kamień M8 AC). `live = true` (dolny pasek Piwnicy): przycisk sam czyta `run.demon.offer` co 1/4 s – widoczny,
# gdy oferta to `fine_print` i żaden ekran nie jest otwarty; `left_s`/`ttl_s` z danych demona. Nic nie liczy.
class_name FinePrintButton
extends PanelContainer

const AT := Vector2(1050, -4)  # w BottomBar – to samo miejsce co OfferButton
const BAR := Vector2(200, 8)
const REFRESH_S := 0.25

var live := false
var _clock := REFRESH_S

var _bar_fill: ColorRect
var _time: Label


func _ready() -> void:
	TutorialHint.tag(self, "fine_print_button")
	position = AT
	add_theme_stylebox_override(&"panel", SchemBits.flat(Pal.VOID, 4, Vector4(12, 8, 12, 8), Pal.SCAB))
	var row := UiBits.hbox(12)
	row.add_child(CardBits.sprite(&"env_fine_print_small", CardBits.ENV_SMALL))  # v3: 68×48, liniowo
	var col := UiBits.vbox(6)
	var t := UiBits.label(tr("UI_FINE_PRINT"), &"LabelTitle")
	t.uppercase = true
	col.add_child(t)
	var s := UiBits.label(tr("UI_FINE_PRINT_SUB"), &"LabelLabel", Pal.FLESH)
	s.uppercase = true
	s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	s.custom_minimum_size = Vector2(BAR.x, 0)
	col.add_child(s)
	var bar := SchemBits.box(Pal.VOID_2, 2, Vector4.ZERO)
	bar.custom_minimum_size = BAR
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar_fill = ColorRect.new()
	_bar_fill.color = Pal.FLESH
	_bar_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar_fill.anchor_bottom = 1.0
	holder.add_child(_bar_fill)
	bar.add_child(holder)
	col.add_child(bar)
	row.add_child(col)
	_time = UiBits.label("", &"LabelTitle")
	row.add_child(_time)
	add_child(row)
	RoomBits.clickable(self, func() -> void: GameAPI.decide({"id": "open_offer"}))
	if live:
		visible = false


func _process(delta: float) -> void:
	if not live:
		return
	_clock += delta
	if _clock < REFRESH_S:
		return
	_clock = 0.0
	var offer: Dictionary = {}
	if Run.is_alive:
		offer = (Run.snapshot().get("demon", {}) as Dictionary).get("offer", {})
	var on := str(offer.get("type", "")) == "fine_print" and Run.screen() == &""
	visible = on
	if on:
		set_offer(float(offer.get("left_s", 0.0)), float(offer.get("ttl_s", 1.0)))


## Pozostały czas oferty i jej ttl (z danych demona – UI tylko wyświetla).
func set_offer(left_s: float, ttl_s: float) -> void:
	_bar_fill.anchor_right = clampf(left_s / maxf(ttl_s, 1.0), 0.0, 1.0)
	_time.text = CardBits.mmss(left_s)
