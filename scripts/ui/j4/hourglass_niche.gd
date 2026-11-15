# HourglassNiche (Piwnica J4, prawy panel – pakiet J4-P, 09.11.2026): nisza z dużą klepsydrą + tabliczka czasu.
# Wzorzec: assets/UI/hourglass-time{,-alarm,-paused}.png, side-panel.webp i zrzuty Screens/cellar-j4/{cellar,alarm,
# paused}.webp. Kadr 254×270 px ekranu (na panelu od x 62, y 28): nisza 188×184 (ilustracja v3 `j4_niche*`, filtr
# liniowy) i tabliczka 248×80 + cień 6 (UI: ink 4, ramka panel 3, wnętrze void, nity ash-light, timer `hd-timer` 64).
# Stany: zwykły (bone), alarm (nisza i klepsydra alarm, ramka tabliczki alarm podwójna, cyfry alarm), pauza (nisza
# szara, cyfry flesh-dark). Liczby usunięte z panelu J4 (tempo, numer życia, limit zabójstw, Lata, aktywne efekty)
# są w podpowiedzi po najechaniu (F9 – widoczne przed decyzją). UI tylko czyta (Run, Hourglass) – nic nie liczy.
class_name HourglassNiche
extends Control

const NICHE_POS := Vector2(30, 0)
const NICHE_SIZE := Vector2(188, 184)
const BOX := Rect2(0, 184, 248, 80)
const SHADOW := 6
const RIVET := 6

var _niche: TextureRect
var _timer: Label
var _state := &"normal"


func _init() -> void:
	custom_minimum_size = Vector2(BOX.size.x + SHADOW, BOX.end.y + SHADOW)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_STOP
	_niche = TextureRect.new()
	_niche.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_niche.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_niche.stretch_mode = TextureRect.STRETCH_SCALE
	_niche.position = NICHE_POS
	_niche.size = NICHE_SIZE
	add_child(_niche)
	_timer = UiBits.label("0:00", &"LabelTimer")
	_timer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_timer.position = BOX.position
	_timer.size = BOX.size
	# Z22: tabliczka czasu = waluta Piasek – podpowiedź z samą nazwą (nisza obok trzyma podpowiedź z tempem itd.)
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
	if st != _state or _niche.texture == null:
		_state = st
		var nid := &"j4_niche" if st == &"normal" else StringName("j4_niche_%s" % st)
		_niche.texture = UiAssets.texture(nid, Vector2i(94, 92))
		UiAssets.apply_filter(_niche, nid)
		queue_redraw()
	_timer.text = Hourglass.format_mmss(Run.sand_ticks)
	var col := Pal.ALARM if st == &"alarm" else (Pal.FLESH_DARK if st == &"paused" else Pal.BONE)
	_timer.add_theme_color_override(&"font_color", col)
	tooltip_text = _tip()
	_timer.tooltip_text = tr("HUD_SAND")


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
	if Hourglass.is_paused():
		lines.append(tr("HUD_SAND_PAUSED"))
	for c: Dictionary in EffectChips.group_penalties(snap.get("chips", [])):
		var t := EffectChips.penalty_tip(c) if EffectChips.is_penalty(c) else \
			tr(str(c.get("label_key", ""))).format(c.get("args", {}))
		var rem := float(c.get("remaining_s", 0.0))
		lines.append("%s %s" % [t, Hourglass.format_seconds(ceili(rem))] if rem > 0.0 else t)
	return "\n".join(lines)


## Tempo bez zbędnych zer: 1.0, 0.95, 0.9 (jak HourglassHud – AC M1 „1.0 S/S”).
static func _rate_text(rate: float) -> String:
	var t := "%.2f" % rate
	return t.substr(0, t.length() - 1) if t.ends_with("0") else t


func _draw() -> void:
	var alarm := _state == &"alarm"
	var b := BOX
	draw_rect(Rect2(b.position + Vector2(SHADOW, SHADOW), b.size), Pal.INK)
	if alarm:
		draw_rect(b.grow(2), Pal.ALARM)  # podwójna ramka alarmu (wzorzec alarm.webp)
	draw_rect(b, Pal.INK)
	draw_rect(b.grow(-4), Pal.ALARM if alarm else Pal.PANEL)
	draw_rect(b.grow(-7), Pal.INK)
	draw_rect(b.grow(-9), Pal.VOID)
	var rc := Pal.ALARM if alarm else Pal.ASH_LIGHT
	for p: Vector2 in [Vector2(14, 14), Vector2(b.size.x - 14 - RIVET, 14), Vector2(14, b.size.y - 14 - RIVET),
			Vector2(b.size.x - 14 - RIVET, b.size.y - 14 - RIVET)]:
		draw_rect(Rect2(b.position + p - Vector2.ONE, Vector2(RIVET + 2, RIVET + 2)), Pal.INK)
		draw_rect(Rect2(b.position + p, Vector2(RIVET, RIVET)), rc)
