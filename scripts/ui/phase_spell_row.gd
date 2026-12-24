# PhaseSpellRow – trwające zaklęcia automatu bitewnego (PhaseHud, 24.12.2026): rząd małych płytek pod paskiem bossa,
# symbol z bębna + pozostałe sekundy (`snapshot.run.battle_reels.active`). Zaklęcie z kręcenia w ruchu pojawia się
# (albo przedłuża) dopiero, gdy bębny staną (PhaseSpellHold). Tylko rysuje, nic nie liczy.
class_name PhaseSpellRow
extends Control

const U := 3.0
const CHIP := Vector2(87, 48)
const GAP := 9.0
const ICON_CROP := 6.0  # pusty margines pliku symbolu (2 komórki z 28)
const ICON := 48.0  # 24 komórki × 2 px
const ICON_AT := Vector2(4, 0)
const TEXT_X := 66.0  # środek liczby
const SYM_FMT := "reel_sym_%s"

var hold: PhaseSpellHold
var _shown: Dictionary = {}  # id → pokazywane sekundy, w kolejności z danych
var _sig := ""


func _init() -> void:
	name = "PhaseSpellRow"
	size = Vector2(0, CHIP.y)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false


func sync(active: Array, delta: float) -> void:
	var now := {}
	for a: Dictionary in active:
		var id := str(a["id"])
		var left := float(a["left_s"])
		if hold != null and hold.pending(id):  # bębny jeszcze jadą – stary czas biegnie, nowego nie zdradza
			left = float(_shown.get(id, 0.0)) - delta
		if left > 0.0:
			now[id] = left
	_shown = now
	visible = not _shown.is_empty()
	var sig := str(labels())
	if sig != _sig:
		_sig = sig
		size.x = CHIP.x * _shown.size() + GAP * maxi(0, _shown.size() - 1)
		queue_redraw()


## id → napis (sonda, testy).
func labels() -> Dictionary:
	var out := {}
	for id: String in _shown:
		out[id] = str(ceili(float(_shown[id])))
	return out


func _draw() -> void:
	var f := get_theme_font(&"font", &"LabelLabel")
	var px := get_theme_font_size(&"font_size", &"LabelLabel")
	var x := 0.0
	var list := labels()
	for id: String in list:
		PhaseBossBar.plate(self, Rect2(Vector2(x, 0), CHIP))
		var sid := StringName(SYM_FMT % id)
		var tex := UiAssets.texture(sid)
		draw_texture_rect_region(tex, Rect2(ICON_AT + Vector2(x, 0), Vector2.ONE * ICON),
			Rect2(Vector2.ZERO, tex.get_size()).grow(-ICON_CROP))
		PhaseBossBar.say(self, f, px, str(list[id]), Vector2(x + TEXT_X, CHIP.y * 0.5), Pal.BONE)
		x += CHIP.x + GAP
