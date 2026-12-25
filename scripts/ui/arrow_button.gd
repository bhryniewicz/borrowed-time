# ArrowButton – przycisk-strzałka, wspólny dla wszystkich ekranów (decyzje autora 22–23.12.2026): sama okrągła
# pieczęć firmowa ze strzałką, bez płytki i bez napisu. Grafika gładka z filtrem liniowym – wyjątek od pikselowego UI
# za zgodą autora. Rodzaje: `forward()` – naprzód / zatwierdź, `back()` – wróć (mniejsza), `back_small()` –
# wróć w górnym pasku i panelu, `forward_small()` – naprzód w stopce druku.
# Barwy jak na sztandarze z nazwą ekranu: tło z jego tkaniny, strzałka i pierścienie
# w kolorze napisu.
# Stany to osobne klatki (`ui_arrow_<rodzaj>[_hover|_press|_off]`, art/v3/gen_arrow_button.py) – bez
# przesunięć w kodzie, więc „Ogranicz ruch” niczego nie zmienia. Rozmiar węzła = średnica koła; cień
# rysuje się poza nim (BLEED).
# Najechanie i fokus = tylko trochę jaśniejsze tło (autor 22.12.2026: bez dymku, poświaty i ruchu). Dymek ma wyłącznie
# nieaktywny przycisk z `caption` – mówi, dlaczego nie działa. `caption_key` – nazwa przycisku (nie jest rysowana).
# Dźwięki i klik jak PlaqueButton.
class_name ArrowButton
extends PlaqueButton

enum Tip { SIDE, ABOVE, BELOW }

const FWD := &"fwd"
const BACK := &"back"
const SMALL := &"small"
const BLEED := 10.0  # margines klatki wokół koła (px ekranu; gen_arrow_button.py)
const TIP_GAP := 10.0
const TIP_Z := 60
const EDGE := 8.0  # dymek od krawędzi ekranu

var kind := FWD
var caption_key := ""
var tip_at := Tip.SIDE
var flip := false  # lustrzane odbicie grafiki (mały „następny”)
## Powód blokady – tekst dymku nieaktywnego przycisku.
var caption := "":
	set(v):
		caption = v
		_fill_tip()

var _tip: PanelContainer
var _tip_label: Label


static func forward(key := "UI_NEXT_STEP") -> ArrowButton:
	return _make(FWD, key, "Next")


static func back(key := "UI_BACK") -> ArrowButton:
	return _make(BACK, key, "Back")


## Mniejszy „wróć” do pasków i paneli.
static func back_small(key := "UI_BACK_TO_CELLAR") -> ArrowButton:
	var b := _make(SMALL, key, "Back")
	b.tip_at = Tip.BELOW
	return b


## Mniejszy „naprzód” do stopki druku (raport, Dział Umów; autor 24.12.2026) – odbicie małej grafiki.
static func forward_small(key := "UI_NEXT_STEP") -> ArrowButton:
	var b := _make(SMALL, key, "Next")
	b.flip = true
	b.tip_at = Tip.ABOVE
	return b


## Para małych strzałek „poprzedni / następny” (przełączanie kart); `next` – odbicie małej grafiki.
static func step(next: bool, key: String) -> ArrowButton:
	var b := _make(SMALL, key, "StepNext" if next else "StepPrev")
	b.flip = next
	return b


static func _make(p_kind: StringName, key: String, node_name: String) -> ArrowButton:
	var b := ArrowButton.new()
	b.name = node_name
	b.kind = p_kind
	b.caption_key = key
	b.custom_minimum_size = Vector2.ONE * b.diameter()
	b.size = b.custom_minimum_size
	# w kontenerach nie rozciąga się z wierszem – klik i dymek trzymają się grafiki
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return b


## Średnica koła (px, z manifestu).
func diameter() -> float:
	var id := StringName("ui_arrow_%s" % kind)
	return float(UiAssets.frame_size(id, Vector2i(148, 148)).x) * UiAssets.display_scale(id) - BLEED * 2.0


## Wybór z klawiatury / pada (`ui_accept` na ekranie bez fokusu).
func activate() -> void:
	AudioHub.play("ui_lock")
	pressed.emit()


func tip_text() -> String:
	return caption if caption != "" else tr(caption_key)


## Chowa dymek do następnego najechania / klawisza (np. pod zasłoną po zatwierdzeniu).
func close_tip() -> void:
	_tip.visible = false


func _ready() -> void:
	super()
	UiAssets.linear(self)
	set_notify_transform(true)
	_tip = UiTip.panel()
	_tip.name = "ArrowTip"
	_tip.visible = false
	_tip.z_index = TIP_Z
	_tip.top_level = true  # poza układem i przycięciem kontenera
	_tip_label = UiTip.text("")
	_tip.add_child(_tip_label)
	add_child(_tip)
	_fill_tip()
	for sig: Signal in [mouse_entered, mouse_exited, focus_entered, focus_exited, visibility_changed]:
		sig.connect(_sync_tip)
	pressed.connect(close_tip)


func _fill_tip() -> void:
	if _tip_label == null:
		return
	_tip_label.text = tip_text()
	_tip.reset_size()
	_sync_tip()


## Dymek tylko na nieaktywnym przycisku z podanym powodem.
func _sync_tip() -> void:
	_tip.visible = is_visible_in_tree() and disabled and caption != "" and (_hover or has_focus())
	if _tip.visible:
		_place_tip()


func _place_tip() -> void:
	var r := Rect2(global_position, Vector2.ONE * diameter())
	var s := _tip.size
	var mid := (r.get_center() - s * 0.5)
	var at := Vector2(mid.x, r.position.y - TIP_GAP - s.y)
	match tip_at:
		Tip.BELOW:
			at.y = r.end.y + TIP_GAP
		Tip.SIDE:
			var left := kind != BACK and kind != SMALL
			at = Vector2(r.position.x - TIP_GAP - s.x if left else r.end.x + TIP_GAP, mid.y)
	var view := get_viewport_rect().size
	at.x = clampf(at.x, EDGE, maxf(EDGE, view.x - EDGE - s.x))
	_tip.global_position = at.round()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_fill_tip()
	elif what == NOTIFICATION_TRANSFORM_CHANGED and _tip != null and _tip.visible:
		_place_tip()  # fokus złapany przed ułożeniem kontenera


func _fit() -> void:
	_fitted_text = text


func needed_width() -> float:
	return diameter()


func _state() -> String:
	if disabled:
		return "_off"
	if _sunk():
		return "_press"
	return "_hover" if _hovered() else ""


func _draw() -> void:
	var id := StringName("ui_arrow_%s%s" % [kind, _state()])
	if flip:
		draw_set_transform(Vector2(diameter(), 0), 0.0, Vector2(-1, 1))
	draw_texture_rect(UiAssets.texture(id), Rect2(Vector2.ZERO, Vector2.ONE * diameter()).grow(BLEED), false)
