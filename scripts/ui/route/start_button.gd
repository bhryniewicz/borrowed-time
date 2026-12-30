# StartButton – PROWIZORYCZNY przycisk „ROZPOCZNIJ CZYSZCZENIE” tuż pod paskiem trasy (autor 30.12.2026: „nie ma być
# przycisku PLAY obok czasu, również na hordzie; ma być pod paskiem naszej drogi, dosyć mały”). Rusza falę, hordę
# i bossa; przejście do następnej sali to klik w świecący przystanek paska (go_next.gd), więc wtedy przycisku nie ma.
# Dziecko PhaseHud: on podaje fazę i to, czy akcja jest teraz dozwolona (`sync`), i wykonuje start (klik i Enter).
# Obok stoi znak czekających listów gończych (WantedSign). Płaska ramka UI, bez ruchu.
class_name StartButton
extends Button

const GROUP := &"start_button"
const PLACE := preload("res://scripts/ui/nests/place_mode.gd")
const WANTED_SIGN := preload("res://scripts/ui/route/wanted_sign.gd")
const SIZE_MIN := Vector2(0, 36)
const FONT_PX := 18
const PAD_X := 18.0
const SIGN_GAP := 10.0
const TIPS := {"wave": "UI_PLAY_WAVE", "horde": "UI_PLAY_HORDE", "boss": "UI_PLAY_BOSS"}

## Prawy panel: w bonusie i przy zmianie skóry po walce przycisku nie ma (null – nie sprawdzaj).
var panel: SidePanelJ4
var letters := WANTED_SIGN.new()

var _play := {}  # `run.phase.play`


func _init() -> void:
	name = "StartButton"
	add_to_group(GROUP)
	focus_mode = Control.FOCUS_NONE  # Enter obsługuje PhaseHud
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	custom_minimum_size = SIZE_MIN
	visible = false
	add_theme_font_override(&"font", DocFont.BOLD)
	add_theme_font_size_override(&"font_size", FONT_PX)
	for c: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_hover_pressed_color"]:
		add_theme_color_override(c, Pal.BONE)
	add_theme_color_override(&"font_disabled_color", Pal.FLESH_DARK)
	_look(&"normal", Pal.BLOOD, Pal.VOID)
	_look(&"hover", Pal.BLOOD, Pal.BONE)
	_look(&"pressed", Pal.SCAB, Pal.BONE)
	_look(&"hover_pressed", Pal.SCAB, Pal.BONE)
	_look(&"disabled", Pal.VOID_2, Pal.VOID)
	add_child(letters)


func _ready() -> void:
	mouse_entered.connect(func() -> void:
		if not disabled:
			AudioHub.play("ui_hover"))
	button_down.connect(func() -> void: AudioHub.play("stone_press"))
	resized.connect(_place_sign)
	_place_sign()


## Przycisk na scenie, w której stoi `n` (sondy, testy, samouczek).
static func of(n: Node) -> StartButton:
	return n.get_tree().get_first_node_in_group(GROUP) as StartButton


## Co klatkę z PhaseHud: `phase` – `run.phase`, `allowed` – akcja startu jest teraz czynna.
func sync(phase: Dictionary, allowed: bool) -> void:
	_play = phase.get("play", {})
	disabled = not allowed
	visible = shown()
	if not visible:
		return
	text = tr("UI_START_CLEANING")
	tooltip_text = tip()
	reset_size()


## Jest co zacząć, maszyna nie gra bonusu ani nie zmienia skóry, a gracz nie wskazuje gniazda (tam jest instrukcja).
func shown() -> bool:
	return TIPS.has(str((_play.get("next", {}) as Dictionary).get("kind", ""))) \
		and not PLACE.placing() and Run.reels.mode == ReelSystem.MODE_NORMAL \
		and not Hourglass.anim_running(Hourglass.PAUSE_REELS_BONUS_ANIM) and not _battle_skin()


func ready_to_press() -> bool:
	return is_visible_in_tree() and not disabled


## Co wystartuje (i czemu teraz nie wolno) – tekst dymku.
func tip() -> String:
	var next: Dictionary = _play.get("next", {})
	var t := tr(str(TIPS[next["kind"]])).format({"n": next["wave"], "of": next["waves"], "count": next["count"]})
	return tr("UI_PLAY_NOT_NOW") + "\n" + t if disabled else t


func _battle_skin() -> bool:
	var skin := panel.get_node_or_null(^"BattleSkin") as BattleSkin if panel != null else null
	return skin != null and skin.shown()


func _place_sign() -> void:
	letters.position = Vector2(size.x + SIGN_GAP, roundf((size.y - letters.size.y) * 0.5))


func _look(state: StringName, fill: Color, edge: Color) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = edge
	s.set_border_width_all(1)
	s.anti_aliasing = false
	s.content_margin_left = PAD_X
	s.content_margin_right = PAD_X
	s.content_margin_top = 3.0  # litery fontu siedzą nad środkiem
	add_theme_stylebox_override(state, s)
