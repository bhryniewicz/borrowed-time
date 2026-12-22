# ArrowButton – mały przycisk-strzałka, wspólny dla wszystkich ekranów (decyzja autora 23.12.2026: zamiast dużych
# przycisków ROZPOCZNIJ / DALEJ / WRÓĆ). Sama strzałka w „opakowaniu” `wrap`: STONE – kamienna płytka z pieczęcią
# firmową (domyślne; grafika gładka z filtrem liniowym – wyjątek od pikselowego UI za zgodą autora), próbki pixel art:
# STAMP – pieczątka, SEAL – lak, TICKET – kwitek z perforacją. Rodzaje:
# `forward()` – naprzód / zatwierdź, `back()` – wróć, `back_small()` – wróć w górnym pasku i panelu.
# Stany to osobne klatki (`ui_arrow_<opakowanie>_<rodzaj>[_hover|_press|_focus|_off]`,
# art/v3/gen_arrow_button.py) – bez przesunięć w kodzie, więc „Ogranicz ruch” niczego nie zmienia.
# Napis (`caption_key` + `suffix_key` albo `caption`, np. powód blokady) jest w dymku: po najechaniu, przy fokusie
# i – gdy `default_action` (Enter / A uruchamia go bez fokusu) – po użyciu klawiatury albo pada.
# Dźwięki i klik jak PlaqueButton.
class_name ArrowButton
extends PlaqueButton

enum Tip { SIDE, ABOVE, BELOW }

const STONE := &"stone"
const STAMP := &"stamp"
const SEAL := &"seal"
const TICKET := &"ticket"
const FWD := &"fwd"
const BACK := &"back"
const SMALL := &"small"
const OK := &"ok"  # „OK” zamiast strzałki – próbka, tylko STAMP
const CHECK := &"check"  # ptaszek zamiast strzałki – tylko STONE
const DROP := {FWD: 8, BACK: 8, SMALL: 4, OK: 8}  # cień (px)
const TIP_GAP := 10.0
const TIP_Z := 60
const EDGE := 8.0  # dymek od krawędzi ekranu

static var wrap := STONE  # inne tylko w sondach
static var forward_kind := FWD  # CHECK / OK tylko w sondach

var kind := FWD
var caption_key := ""
var suffix_key := ""
var tip_at := Tip.SIDE
var default_action := false
## Gotowy tekst dymku zamiast klucza (np. powód blokady); pusty – `caption_key`.
var caption := "":
	set(v):
		caption = v
		_fill_tip()

var _tip: PanelContainer
var _tip_label: Label
var _keys := false  # ostatnio użyto klawiatury albo pada


static func forward(key := "UI_NEXT_STEP") -> ArrowButton:
	return _make(forward_kind, key, "Next")


static func back(key := "UI_BACK") -> ArrowButton:
	return _make(BACK, key, "Back")


## Mniejszy „wróć” do pasków i paneli; dymek pod przyciskiem, z dopiskiem Esc.
static func back_small(key := "UI_BACK_TO_CELLAR") -> ArrowButton:
	var b := _make(SMALL, key, "Back")
	b.suffix_key = "UI_ESC"
	b.tip_at = Tip.BELOW
	return b


static func _make(p_kind: StringName, key: String, node_name: String) -> ArrowButton:
	var b := ArrowButton.new()
	b.name = node_name
	b.kind = p_kind
	b.caption_key = key
	b.custom_minimum_size = Vector2.ONE * b.frame_px()
	b.size = b.custom_minimum_size
	# w kontenerach nie rozciąga się z wierszem – klik i dymek trzymają się grafiki
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return b


## Bok klatki z cieniem (px, z manifestu).
func frame_px() -> float:
	var id := StringName("ui_arrow_%s_%s" % [wrap, kind])
	return float(UiAssets.frame_size(id, Vector2i(96, 96)).x) * UiAssets.display_scale(id)


func drop_px() -> float:
	if wrap == STONE:
		return 4.0 if kind == SMALL else 6.0
	return float(DROP[kind])


## Bok lica bez cienia (px) – do równania z krawędzią innych elementów.
func face() -> float:
	return frame_px() - drop_px()


## Wybór z klawiatury / pada (`ui_accept` na ekranie bez fokusu).
func activate() -> void:
	AudioHub.play("ui_lock")
	pressed.emit()


func tip_text() -> String:
	if caption != "":
		return caption
	return tr(caption_key) + (" · " + tr(suffix_key) if suffix_key != "" else "")


## Chowa dymek do następnego najechania / klawisza (np. pod zasłoną po zatwierdzeniu).
func close_tip() -> void:
	_tip.visible = false


func _ready() -> void:
	super()
	if UiAssets.is_art(StringName("ui_arrow_%s_%s" % [wrap, kind])):
		UiAssets.linear(self)
	set_notify_transform(true)
	_tip = CharBits.box(Pal.VOID, Pal.INK, 3, 12)
	_tip.name = "ArrowTip"
	_tip.visible = false
	_tip.z_index = TIP_Z
	_tip.top_level = true  # poza układem i przycięciem kontenera
	_tip_label = StaffFileBits.silk("", 16, Pal.BONE)
	_tip.add_child(_tip_label)
	add_child(_tip)
	_fill_tip()
	for sig: Signal in [mouse_entered, mouse_exited, focus_entered, focus_exited, visibility_changed]:
		sig.connect(_sync_tip)
	pressed.connect(close_tip)


func _input(e: InputEvent) -> void:
	var keys := _keys
	if e is InputEventKey or e is InputEventJoypadButton:
		_keys = true
	elif e is InputEventMouse:
		_keys = false
	if default_action and keys != _keys:
		_sync_tip()


func _fill_tip() -> void:
	if _tip_label == null:
		return
	_tip_label.text = tip_text()
	_tip.reset_size()
	_sync_tip()


## Dymek także na nieaktywnym przycisku – mówi, dlaczego nie działa.
func _sync_tip() -> void:
	_tip.visible = is_visible_in_tree() and mouse_filter != MOUSE_FILTER_IGNORE \
		and (_hover or has_focus() or preview_state == &"tip" or (default_action and _keys))
	if _tip.visible:
		_place_tip()


func _place_tip() -> void:
	var r := Rect2(global_position, Vector2.ONE * face())
	var s := _tip.size
	var mid := (r.get_center() - s * 0.5)
	var at := Vector2(mid.x, r.position.y - TIP_GAP - s.y)
	match tip_at:
		Tip.BELOW:
			at.y = r.end.y + drop_px() + TIP_GAP
		Tip.SIDE:
			var left := kind != BACK and kind != SMALL
			at = Vector2(r.position.x - TIP_GAP - s.x if left else r.end.x + drop_px() + TIP_GAP, mid.y)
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
	return frame_px()


func _state() -> String:
	if disabled:
		return "_off"
	if _sunk():
		return "_press"
	if preview_state == &"focus" or (has_focus() and not _hover):
		return "_focus"
	return "_hover" if _hovered() else ""


func _draw() -> void:
	var id := StringName("ui_arrow_%s_%s%s" % [wrap, kind, _state()])
	draw_texture_rect(UiAssets.texture(id), Rect2(Vector2.ZERO, Vector2.ONE * frame_px()), false)
