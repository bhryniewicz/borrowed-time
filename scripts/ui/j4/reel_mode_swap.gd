# ReelModeSwap – przemiana automatu zwykły ↔ bitewny (25.12.2026, przełącznik `ui.reel_mode_swap`): roleta na oknie
# bębnów i para ze szwu (tabliczka: BattleSkin.SHOW_MODE_BADGE). Sama nic nie wie o grze: BattleSkin podaje czas
# przemiany, wygląd i to, czy tabliczka ma wisieć. Ta sama taśma w obie strony. Pozycje i tempo: art/v3/three/roj_25_12/
# reel_mode_swap/README.md (px panelu 519×1080).
class_name ReelModeSwap
extends Control

const SHUTTER := &"reel_mode_swap_shutter"
const STEAM := &"reel_mode_swap_steam"
const BADGE_BATTLE := &"reel_mode_swap_badge_battle"
const BADGE_CALM := &"reel_mode_swap_badge_calm"
const STARTS: Array[float] = [0.0, 0.07, 0.14, 0.23, 0.32, 0.5, 0.59, 0.68]  # początki klatek rolety (s)
const LENGTH_S := 0.77
const SHUT_AT := 0.14  # klatki 2–4: okno zakryte
const SWAP_AT := 0.32  # klatka 4: podmiana symboli, stawek i tabliczki
const OPEN_AT := 0.5
const STEAM_FROM := 2  # para 0 = klatka 2 rolety

var _t := -1.0
var _battle := false
var _badge := false


func _init() -> void:
	name = "ModeSwap"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	size = ReelGrid.LAYER_SIZE


## Klatka rolety w chwili `t` (−1 – rolety nie ma).
static func frame_at(t: float) -> int:
	if t < 0.0 or t >= LENGTH_S:
		return -1
	return STARTS.rfind_custom(func(at: float) -> bool: return t >= at)


## `t` – s od początku przemiany (−1 – nie trwa), `battle` – wygląd, `badge` – czy tabliczka wisi.
func pose(t: float, battle: bool, badge: bool) -> void:
	if t == _t and battle == _battle and badge == _badge:
		return
	_t = t
	_battle = battle
	_badge = badge
	queue_redraw()


func battle_badge() -> bool:
	return _battle


func badge_shown() -> bool:
	return _badge


func badge_text() -> String:
	return tr("UI_REEL_MODE_BATTLE" if _battle else "UI_REEL_MODE_CALM")


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		queue_redraw()


func _draw() -> void:
	var f := frame_at(_t)
	_strip(SHUTTER, f)
	if _badge:
		var id := BADGE_BATTLE if _battle else BADGE_CALM
		var e := UiAssets.entry(id)
		var at := _v2(e["at"])
		draw_texture(UiAssets.texture(id), at)
		PhaseBossBar.say(self, get_theme_font(&"font", &"LabelLabel"), get_theme_font_size(&"font_size", &"LabelLabel"),
			badge_text().to_upper(), at + _v2(e["text"]), Pal.BONE if _battle else Pal.BONE_SHADE)
	_strip(STEAM, f - STEAM_FROM)


func _strip(id: StringName, f: int) -> void:
	var e := UiAssets.entry(id)
	if f < 0 or f >= int(e["frames"]):
		return
	var cell := _v2(e["cell_size"])
	draw_texture_rect_region(UiAssets.texture(id), Rect2(_v2(e["at"]), cell), Rect2(Vector2(cell.x * f, 0), cell))


static func _v2(a: Array) -> Vector2:
	return Vector2(float(a[0]), float(a[1]))
