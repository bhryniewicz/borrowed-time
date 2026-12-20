# HourglassNiche (Piwnica, prawy panel; v5 27.11 – cyfry 64 `flesh-dark` na kamieniu, pauza w szarości):
# klepsydra + czas pozostały w slotach ramy panelu (rama 19.11.2026 –
# `side-panel-frame.png`; wnęka pod łukiem i tabliczka czasu są częścią ramy, kod ich już nie rysuje).
# Węzeł obejmuje sloty `hourglass` i `timer` (SidePanelSlots). Klepsydra: taśma `hourglass_flow` (alarm –
# `hourglass_alarm_flow`, pauza – bieżąca klatka stoi; brak taśmy – statyka `ui_hourglass` / `ui_hourglass_alarm`),
# filtr liniowy z manifestu, wpisana w slot bez rozciągania i wyśrodkowana. Timer: Silkscreen 40 `bone`, cień `ink` 3,
# wyśrodkowany w slocie `timer`; alarm – `alarm`, pauza – `flesh-dark`. Liczby usunięte z panelu (tempo, numer życia,
# limit zabójstw, Lata, aktywne efekty) są w podpowiedzi po najechaniu (F9 – widoczne przed decyzją).
# UI tylko czyta (Run, Hourglass) – nic nie liczy.
# 18.12.2026 (punkt C makiety panelu, SidePanelJ4.LAYOUT_C): koszt pociągnięcia wajchy (ikona klepsydry + m:ss,
# `available_actions` `pull_lever.cost.sand_s` – ten sam co pod wajchą) jako druga linia tabliczki timera: wąska
# tabliczka (obrys `void`, ramka `ink`, linia `panel`, wnętrze `void-2`) wpuszczona w dolną krawędź tabliczki ramy,
# Silkscreen 16 `bone-shade`. Akcja niedostępna – napis `flesh-dark`.
# 18.12.2026 v4 (autor: „zmniejszyć czcionkę czasu i dobrze wyrównać”): cyfry Silkscreen 40 (cień 3) – 64 nie mieściło
# „59:59” w tabliczce (216 px > 183); slot `timer` = wnętrze tabliczki ramy (art/v3/gen_side_panel_v6.py). Cyfry
# i linia kosztu (ikona + m:ss, bez własnej tabliczki) to jedna grupa wyśrodkowana w pionie i poziomie
# po realnym obrysie glifów (DIGIT_CAP – wysokość cyfr Silkscreen = 5/8 rozmiaru), równe marginesy góra/dół.
class_name HourglassNiche
extends Control

## v5 (pakiet 2, 27–30.11.2026): cyfry „wykute w kamieniu” – Silkscreen 64 `bone-shade` (jak w referencji),
## cień `ink` 4, bez tabliczki
const TIMER_SIZE := 40
const TIMER_SHADOW := 3
const DIGIT_CAP := 0.625  # wysokość cyfr Silkscreen / rozmiar fontu (5 z 8 pikseli kroju)
const PAUSED_DIM := 0.3  # przyciemnienie cyfr w pauzie (maska Color.WHITE, nie kolor palety)
const MONO := preload("res://shaders/mono_locked.gdshader")

var _glass: TextureRect
var _anim: UiAnim
var _timer: Label
var _state := &""
var _mono: ShaderMaterial
## Slot czasu w układzie węzła (dla Z24 `−0:20` nad tabliczką).
var timer_rect := Rect2()
## Automat v3: wygrany piasek (tiki) już w Klepsydrze, ale jeszcze nie pokazany – timer dolicza go w chwili, gdy
## nagroda dolatuje (ReelHud). Tylko prezentacja – stan bez zmian.
var _held_ticks := 0
const SPIN_ACTION := &"pull_lever"
const SPIN_H := 16  # wysokość linii kosztu = ikona klepsydry (napis 16 wyśrodkowany przy niej)
const SPIN_PAD := 8
const SPIN_GAP := 4  # dół cyfr → góra ikony kosztu (cień cyfr 3 px mieści się w odstępie)
const SPIN_EVERY_S := 0.25
var _spin: Control  # tabliczka kosztu (null bez LAYOUT_C)
var _spin_row: HBoxContainer
var _spin_l: Label
var _spin_t := 0.0
var _bump_t := -1.0
const BUMP_S := 0.42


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
	if SidePanelJ4.LAYOUT_C:
		_make_spin()


## Linia kosztu pociągnięcia pod cyframi (punkt C; bez własnej tabliczki – sam napis w tabliczce czasu).
func _make_spin() -> void:
	_spin = Control.new()
	_spin.name = "SpinCost"
	_spin.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_spin)
	_spin_row = UiBits.hbox(4)
	_spin_row.add_child(UiBits.icon(&"ui_hourglass_small", 2))
	_spin_l = UiBits.label("", &"LabelLabel", Pal.BONE_SHADE)
	_spin_row.add_child(_spin_l)
	_spin.add_child(_spin_row)
	_refresh_spin()


func _refresh_spin() -> void:
	var a := {}
	for x: Dictionary in GameAPI.available_actions():
		if StringName(str(x.get("id", ""))) == SPIN_ACTION:
			a = x
			break
	var cost := float((a.get("cost", {}) as Dictionary).get("sand_s", 0.0))
	_spin.visible = cost > 0.0
	_spin_l.text = Hourglass.format_seconds(ceili(cost))
	var ok := not a.is_empty() and bool(a.get("enabled", false))
	_spin_l.add_theme_color_override(&"font_color", Pal.BONE_SHADE if ok else Pal.FLESH_DARK)
	_spin.tooltip_text = tr("HUD_LEVER_COST_FMT").format({"t": _spin_l.text})
	_spin_row.reset_size()
	var w := _spin_row.size.x + SPIN_PAD * 2.0
	_spin.size = Vector2(w, SPIN_H)
	_spin.position = Vector2(roundf(timer_rect.get_center().x - w * 0.5), _group_top() + _cap_h() + SPIN_GAP)
	_spin_row.position = Vector2(SPIN_PAD, roundf((SPIN_H - _spin_row.size.y) * 0.5))


## Wysokość cyfr (px) – obrys glifów, nie pudełko Labela.
func _cap_h() -> float:
	return roundf(TIMER_SIZE * DIGIT_CAP)


## Góra grupy (cyfry + linia kosztu) wyśrodkowanej w pionie w tabliczce.
func _group_top() -> float:
	var h: float = _cap_h() + (float(SPIN_GAP + SPIN_H) if _spin != null and _spin.visible else 0.0)
	return timer_rect.position.y + roundf((timer_rect.size.y - h) * 0.5)


## Pozycja Labela timera: górna krawędź cyfr = góra grupy (baseline kroju z fontu), w poziomie środek tabliczki.
func _timer_pos() -> Vector2:
	var f := _timer.get_theme_font(&"font")
	var top_in_label := 0.0
	if f != null:
		var asc := f.get_ascent(TIMER_SIZE)
		top_in_label = roundf((_timer.size.y - f.get_height(TIMER_SIZE)) * 0.5) + asc - _cap_h()
	return Vector2(timer_rect.position.x, _group_top() - top_in_label)


func _ready() -> void:
	TutorialHint.tag(self, "hourglass")
	for s: Signal in [EventBus.sand_changed, EventBus.sand_rate_changed, EventBus.alarm_started,
			EventBus.alarm_ended, EventBus.pause_changed, EventBus.life_started, EventBus.settings_changed]:
		s.connect(func(_p: Dictionary) -> void: refresh())
	refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		refresh()


## Automat: piasek wygrany (tiki) – nie pokazuj go, dopóki nie doleci (release_ticks).
func hold_ticks(n: int) -> void:
	_held_ticks += maxi(0, n)
	refresh()


func release_ticks(n: int) -> void:
	_held_ticks = maxi(0, _held_ticks - maxi(0, n))
	_bump_t = 0.0 if not Settings.reduce_motion else -1.0
	refresh()


func clear_held() -> void:
	_held_ticks = 0
	refresh()


func _process(delta: float) -> void:
	if _spin != null:
		_spin_t -= delta
		if _spin_t <= 0.0:
			_spin_t = SPIN_EVERY_S
			_refresh_spin()
	if _bump_t < 0.0:
		return
	_bump_t += delta
	if _bump_t >= BUMP_S:
		_bump_t = -1.0
	refresh()


func refresh() -> void:
	var st := &"alarm" if Hourglass.alarm else (&"paused" if Hourglass.is_paused() else &"normal")
	if st != _state:
		_state = st
		_show_glass(st == &"alarm")
	_anim.paused = st == &"paused"
	_glass.material = _mono_mat() if st == &"paused" else null  # pauza: klepsydra w szarości
	_timer.text = Hourglass.format_mmss(maxi(0, Run.sand_ticks - _held_ticks))
	var bump := _bump_t >= 0.0
	_timer.add_theme_color_override(&"font_color", Pal.ALARM if st == &"alarm" else (Pal.BONE if bump else Pal.BONE_SHADE))
	_timer.position = _timer_pos() + Vector2(0, -2 if bump and _bump_t < 0.16 else 0)
	_timer.modulate = Color.WHITE.darkened(PAUSED_DIM) if st == &"paused" else Color.WHITE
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
