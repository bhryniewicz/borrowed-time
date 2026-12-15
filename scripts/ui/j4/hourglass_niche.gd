# HourglassNiche (Piwnica, prawy panel; v5 27.11 – cyfry 64 `flesh-dark` na kamieniu, pauza w szarości):
# klepsydra + czas pozostały w slotach ramy panelu (rama 19.11.2026 –
# `side-panel-frame.png`; wnęka pod łukiem i tabliczka czasu są częścią ramy, kod ich już nie rysuje).
# Węzeł obejmuje sloty `hourglass` i `timer` (SidePanelSlots). Klepsydra: taśma `hourglass_flow` (alarm –
# `hourglass_alarm_flow`, pauza – bieżąca klatka stoi; brak taśmy – statyka `ui_hourglass` / `ui_hourglass_alarm`),
# filtr liniowy z manifestu, wpisana w slot bez rozciągania i wyśrodkowana. Timer: Silkscreen 40 `bone`, cień `ink` 3,
# wyśrodkowany w slocie `timer`; alarm – `alarm`, pauza – `flesh-dark`. Liczby usunięte z panelu (tempo, numer życia,
# limit zabójstw, Lata, aktywne efekty) są w podpowiedzi po najechaniu (F9 – widoczne przed decyzją).
# UI tylko czyta (Run, Hourglass) – nic nie liczy.
class_name HourglassNiche
extends Control

## v5 (pakiet 2, 27–30.11.2026): cyfry „wykute w kamieniu” – Silkscreen 64 `bone-shade` (jak w referencji),
## cień `ink` 4, bez tabliczki
const TIMER_SIZE := 64
const TIMER_SHADOW := 4
const PAUSED_MOD := Color(0.7, 0.7, 0.7, 1.0)  # mnożnik jasności cyfr w pauzie (nie kolor palety)
const MONO := preload("res://shaders/mono_locked.gdshader")

var _glass: TextureRect
var _anim: UiAnim
var _timer: Label
var _state := &""
var _mono: ShaderMaterial
## Slot czasu w układzie węzła (dla Z24 `−0:20` nad tabliczką).
var timer_rect := Rect2()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var box := SidePanelSlots.union(["hourglass", "timer"])
	position = box.position
	size = box.size
	custom_minimum_size = box.size
	var hg := SidePanelSlots.rect("hourglass")
	_glass = TextureRect.new()
	_glass.name = "Hourglass"
	_glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glass.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_glass.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_glass.position = hg.position - box.position
	_glass.size = hg.size
	add_child(_glass)
	_glass.visible = not bool(SidePanelSlots.meta("_no_hourglass", false))  # v6: rama bez klepsydry
	_anim = UiAnim.new(_glass)
	_glass.add_child(_anim)
	timer_rect = Rect2(SidePanelSlots.rect("timer").position - box.position, SidePanelSlots.rect("timer").size)
	_timer = UiBits.label("0:00", &"LabelTimer")
	_timer.name = "Timer"
	_timer.add_theme_font_size_override(&"font_size", TIMER_SIZE)
	_timer.add_theme_color_override(&"font_shadow_color", Pal.INK)
	_timer.add_theme_constant_override(&"shadow_offset_x", TIMER_SHADOW)
	_timer.add_theme_constant_override(&"shadow_offset_y", TIMER_SHADOW)
	_timer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_timer.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_timer.position = timer_rect.position
	_timer.size = timer_rect.size
	# Z22: tabliczka czasu = waluta Piasek – podpowiedź z samą nazwą (klepsydra obok trzyma podpowiedź z tempem itd.)
	_timer.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_timer)


func _ready() -> void:
	TutorialHint.tag(self, "hourglass")
	for s: Signal in [EventBus.sand_changed, EventBus.sand_rate_changed, EventBus.alarm_started,
			EventBus.alarm_ended, EventBus.pause_changed, EventBus.life_started, EventBus.settings_changed]:
		s.connect(func(_p: Dictionary) -> void: refresh())
	refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		refresh()


func refresh() -> void:
	var st := &"alarm" if Hourglass.alarm else (&"paused" if Hourglass.is_paused() else &"normal")
	if st != _state:
		_state = st
		_show_glass(st == &"alarm")
	_anim.paused = st == &"paused"
	_glass.material = _mono_mat() if st == &"paused" else null  # pauza: klepsydra w szarości
	_timer.text = Hourglass.format_mmss(Run.sand_ticks)
	_timer.add_theme_color_override(&"font_color", Pal.ALARM if st == &"alarm" else Pal.BONE_SHADE)
	_timer.modulate = PAUSED_MOD if st == &"paused" else Color.WHITE
	tooltip_text = _tip()
	_timer.tooltip_text = tr("HUD_SAND")


## Przesypywanie (taśma Animatora); bez taśmy – statyczna klepsydra.
## 30.11 (pakiet 2): klepsydra z referencji panelu (`side_hourglass_v5`, statyczna HD) zamiast taśmy v3 – wygląd jak
## w referencji ma pierwszeństwo; taśmy zostają jako zapas, gdy brak pliku.
const PANEL_GLASS := &"side_hourglass_v5"


func _show_glass(alarm: bool) -> void:
	if UiAssets.has(PANEL_GLASS):
		_anim.stop()
		_glass.texture = UiAssets.texture(PANEL_GLASS, Vector2i(112, 162))
		_glass.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED  # rozmiar z pliku (jak w referencji), bez skalowania
		UiAssets.apply_filter(_glass, PANEL_GLASS)
		return
	_glass.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var aid := &"hourglass_alarm_flow" if alarm else &"hourglass_flow"
	if _anim.play(aid, &"alarm_flow" if alarm else &"flow"):
		UiAssets.apply_filter(_glass, aid)
		return
	var sid := &"ui_hourglass_alarm" if alarm else &"ui_hourglass"
	_glass.texture = UiAssets.texture(sid, Vector2i(112, 168))
	UiAssets.apply_filter(_glass, sid)


## Podpowiedź: tempo i życie, limit piasku z zabójstw, Lata, pauza, aktywne efekty (snapshot `run`).
func _tip() -> String:
	if not Run.is_alive:
		return ""
	var snap := Run.snapshot()
	var lines: PackedStringArray = []
	lines.append(tr("HUD_RATE_LIFE").format({"rate": _rate_text(Hourglass.rate()),
		"life": Run.life_index}))
	var cap := Hourglass.kill_cap_s()
	lines.append("%s %s" % [tr("HUD_KILLS"), tr("HUD_KILLS_CAP").format({
		"given": Hourglass.format_seconds(roundi(Hourglass.kill_bonus_given_s())),
		"cap": Hourglass.format_seconds(roundi(cap))})])
	var thr := int(float((snap.get("years_state", {}) as Dictionary).get("threshold", 0.0)))
	var yrs := int(float(snap.get("years", 0.0)))
	lines.append(tr("UI_YEARS_THRESHOLD_FMT").format({"n": yrs, "max": thr}) if thr > 0
			else tr("UI_YEARS_FMT").format({"n": yrs}))
	# v5: Blizny i Złom bez miejsca w panelu (pakiet 2 §5) – w podpowiedzi klepsydry
	lines.append("%s %d · %s %d" % [tr("HUD_SCARS"), int(((snap.get("cellar_panel", {}) as Dictionary).get(
		"scar_tree", {}) as Dictionary).get("scars", Meta.scars)), tr("HUD_SCRAP"), Run.scrap])
	if Hourglass.is_paused():
		lines.append(tr("HUD_SAND_PAUSED"))
	for c: Dictionary in EffectChips.group_penalties(snap.get("chips", [])):
		var t := EffectChips.penalty_tip(c) if EffectChips.is_penalty(c) else \
			tr(str(c.get("label_key", ""))).format(c.get("args", {}))
		var rem := float(c.get("remaining_s", 0.0))
		lines.append("%s %s" % [t, Hourglass.format_seconds(ceili(rem))] if rem > 0.0 else t)
	return "\n".join(lines)


func _mono_mat() -> ShaderMaterial:
	if _mono == null:
		_mono = ShaderMaterial.new()
		_mono.shader = MONO
		_mono.set_shader_parameter(&"col_dark", Pal.VOID_2)
		_mono.set_shader_parameter(&"col_mid", Pal.ASH_LIGHT)
		_mono.set_shader_parameter(&"col_light", Pal.FLESH_DARK)
		_mono.set_shader_parameter(&"soft", true)
	return _mono


## Tempo bez zbędnych zer: 1.0, 0.95, 0.9 (jak HourglassHud – AC M1 „1.0 S/S”).
static func _rate_text(rate: float) -> String:
	var t := "%.2f" % rate
	return t.substr(0, t.length() - 1) if t.ends_with("0") else t
