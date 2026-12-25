# HelperView (M6 §5 `helper_view.tscn`; komponent `HelperStatus`): pomocnik przy lewej krawędzi płyty swojej
# Maszyny (stopy na linii stóp Maszyny), plakietka nad głową: `WAITING` (`PanelPull`, tekst ciemny – nie ma pasującej
# ofiary) albo `UNPAID` (`PanelPenalty` scab + ⊘ Krwi – Kat bez Krwi na utrzymanie; minus = scab, nie alarm –
# zasada 8). Klik → `pressed(helper_id)` (Piwnica otwiera HelperPopup). Dane: wpis `run.helpers.list[]`. Nic nie
# liczy.
# Pomocnicy – nowy styl (22.11, INSTRUKCJA_DLA_LLM §4): jedna klatka `helper_<klasa>_small` (przodem), skalowana
# płynnie (filtr liniowy) do wysokości postaci FIG_H (autor 19.11: małe 64×96 ×1 były za małe przy ofiarach); stopy
# (środek dołu płótna) = środek dolnej krawędzi kontrolki. Bez taśm Animatora – ruch w kodzie: oddech `scale.y`
# 1 → 1 + helper_breath_y → 1 w helper_breath_s, pivot przy stopach; „Ogranicz ruch” → bez oddechu.
class_name HelperView
extends Control

signal pressed(helper_id: int)

const SCALE := 2  # siatka pozycji węzła w FloorView (UiBits.snap); sprite rysowany ×1
const SIZE := Vector2(64, 96)
## Wysokość postaci na ekranie (px) per klasa – autor 19–20.11: Kat 104, Spowiednik 95 (115/105 − 10%) (ofiary ok. 100 –
## Damned.FIG_ZOOM).
const FIG_H := {&"executioner": 104.0, &"confessor": 95.0}
const FIG_H_DEFAULT := 104.0
const PLAQUE_GAP := 6
## Sprzątanie ekranu (autor 19.12.2026): bez plakietek stanu `WAITING` / `UNPAID` nad pomocnikiem (true przywraca).
const SHOW_STATUS := false

var helper: Dictionary = {}
var helper_id := -1

var _sprite: TextureRect
var _plaque: PanelContainer
var _cls := &""
var _plaque_key := ""
var _breath_t := 0.0


func _ready() -> void:
	size = SIZE
	custom_minimum_size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sprite = TextureRect.new()
	_sprite.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	RoomBits.clickable(_sprite, func() -> void: pressed.emit(helper_id))
	add_child(_sprite)
	_plaque = UiBits.panel(&"PanelPull")
	_plaque.visible = false
	_plaque.resized.connect(_layout)
	add_child(_plaque)
	if not helper.is_empty():
		sync(helper)


func sync(h: Dictionary) -> void:
	helper = h
	helper_id = int(h.get("id", -1))
	if not is_node_ready():
		return
	var cls := SurvivorBits.helper_class(h)
	if cls != _cls:
		_cls = cls
		_apply()
	_sprite.tooltip_text = SurvivorBits.class_name_text(cls)
	var unpaid := SHOW_STATUS and (bool(h.get("unpaid", false)) or str(h.get("reason", "")) == "unpaid")
	var waiting := SHOW_STATUS and str(h.get("state", "")) == "waiting"
	var key := "unpaid" if unpaid else ("waiting" if waiting else "")
	key += "|" + TranslationServer.get_locale()
	if key == _plaque_key:
		return
	_plaque_key = key
	UiBits.clear(_plaque)
	_plaque.visible = unpaid or waiting
	if unpaid:
		_plaque.theme_type_variation = &"PanelPenalty"
		var row := UiBits.hbox(4)
		row.add_child(UiBits.currency_icon("blood", true))
		row.add_child(UiBits.label(tr("UI_UNPAID"), &"LabelLabel", Pal.BONE))
		_plaque.add_child(row)
	elif waiting:
		_plaque.theme_type_variation = &"PanelPull"
		_plaque.add_child(UiBits.label(tr("UI_WAITING"), &"LabelDark"))
	_plaque.reset_size()
	_layout()


func sprite_id() -> StringName:
	return StringName("helper_%s_small" % (_cls if _cls != &"" else &"executioner"))


## Tekstura przeskalowana do FIG_H, stopy (środek dołu płótna) w środku dolnej krawędzi kontrolki.
func _apply() -> void:
	if _sprite == null:
		return
	var id := sprite_id()
	var tex := UiAssets.texture(id, Vector2i(SIZE))
	var ts := Vector2(tex.get_size())
	_sprite.texture = tex
	_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sprite.stretch_mode = TextureRect.STRETCH_SCALE
	_sprite.size = (ts * fig_h() / maxf(1.0, ts.y)).round()
	_sprite.pivot_offset = Vector2(_sprite.size.x * 0.5, _sprite.size.y)
	UiAssets.apply_filter(_sprite, id)
	_sprite.position = Vector2(SIZE.x * 0.5, SIZE.y) - _sprite.pivot_offset
	_layout()


func _ui(key: StringName, fallback: float) -> float:
	return float(DB.balance.get_value("ui.%s" % key, fallback))


## Oddech: scale.y 1 → 1 + helper_breath_y → 1 (kosinus) w helper_breath_s; pivot przy stopach.
func _process(delta: float) -> void:
	if Settings.reduce_motion:
		_breath_t = 0.0
		_sprite.scale = Vector2.ONE
		return
	_breath_t += delta
	var period := maxf(0.1, _ui(&"helper_breath_s", 1.6))
	var amp := _ui(&"helper_breath_y", 0.02)
	_sprite.scale = Vector2(1.0, 1.0 + amp * 0.5 * (1.0 - cos(TAU * _breath_t / period)))


## Wysokość postaci tej klasy na ekranie (px).
func fig_h() -> float:
	return float(FIG_H.get(_cls, FIG_H_DEFAULT))


func _layout() -> void:
	if _plaque == null:
		return
	_plaque.position = Vector2(roundf((SIZE.x - _plaque.size.x) * 0.5), SIZE.y - fig_h()
		- PLAQUE_GAP - _plaque.size.y)
