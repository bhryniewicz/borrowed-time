# HourglassNiche (Piwnica, prawy panel; v5 27.11 – cyfry 64 `flesh-dark` na kamieniu, pauza w szarości):
# klepsydra + czas pozostały w slotach ramy panelu (rama 19.11.2026 –
# `side-panel-frame.png`; wnęka pod łukiem i tabliczka czasu są częścią ramy, kod ich już nie rysuje).
# Węzeł obejmuje sloty `hourglass` i `timer` (SidePanelSlots). Klepsydra: taśma `hourglass_flow` (alarm –
# `hourglass_alarm_flow`, pauza – bieżąca klatka stoi; brak taśmy – statyka `ui_hourglass` / `ui_hourglass_alarm`),
# filtr liniowy z manifestu, wpisana w slot bez rozciągania i wyśrodkowana. Timer: Silkscreen 40 `bone`, cień `ink` 3,
# wyśrodkowany w slocie `timer`; alarm – `alarm`, pauza – `flesh-dark`. Liczby usunięte z panelu (tempo, numer życia,
# limit zabójstw, aktywne efekty) bez własnego miejsca – dymek ze statystykami wyrzucony (autor 23.12.2026).
# UI tylko czyta (Run, Hourglass) – nic nie liczy.
# 18.12.2026 v4 (autor: „zmniejszyć czcionkę czasu i dobrze wyrównać”): cyfry Silkscreen 40 (cień 3) – 64 nie mieściło
# „59:59” w tabliczce (216 px > 183); slot `timer` = wnętrze tabliczki ramy (art/v3/gen_side_panel_v6.py). Cyfry
# wyśrodkowane w pionie i poziomie po realnym obrysie glifów (DIGIT_CAP – wysokość cyfr Silkscreen = 5/8 rozmiaru).
# 24.12.2026 (autor): w tabliczce jest zawsze tylko czas – linia kosztu pociągnięcia (zegarek + 0:05) usunięta;
# koszt podaje dymek wajchy (ReelLever).
# 25.12.2026 (autor): w przerwie między falami (pętla piętra) tabliczka odlicza przerwę – cyfry `bone` i znak pauzy;
# po przerwie wraca zegar piętra, który cały czas leciał w tle. Mało czasu (`ui.low_time_seconds`): cyfry `alarm`,
# co sekundę drgnięcie i tyknięcie; „Ogranicz ruch” – bez drgania.
# 27.12.2026: gdy gra czeka na PLAY, cyfry są białe ze znakiem pauzy, a tabliczka zwęża się w lewo i robi miejsce
# przyciskowi (PlayButton woła `fit`; `timer_rect` idzie razem z nią).
# 27.12.2026: na starcie piętra tabliczka jest pusta, aż ClockStart przyniesie czas ze środka ekranu (`land` – błysk).
class_name HourglassNiche
extends Control

## v5 (pakiet 2, 27–30.11.2026): cyfry „wykute w kamieniu” – Silkscreen 64 `bone-shade` (jak w referencji),
## cień `ink` 4, bez tabliczki
## Krój czasu (24.12.2026, autor: „spróbuj na ten, co mamy w tytułach… Special”): true – maszynowy z druków
## (Special Elite), false – dawny pikselowy Silkscreen. Zmienna statyczna, żeby sonda mogła pokazać oba.
static var typewriter := true
const TYPE_SIZE := 38  # autor 24.12: mniejszy, z oddechem od góry tabliczki
const TYPE_CELL := 24.0  # stałe pole cyfry (najszersza cyfra kroju ≈ 0,612 rozmiaru) – nic nie skacze przy zmianie
const TYPE_COLON := 13.0
const COLON_SIZE := 28  # dwukropek kroju jest ciężki – mniejszy, uniesiony na środek cyfr
const COLON_UP := 5.0
const TYPE_CAP := 0.71  # wysokość cyfr Special Elite / rozmiar fontu
const TYPE_OUTLINE := 4  # obrys `ink` (2 px z każdej strony)
const TIMER_SIZE := 40
const TIMER_SHADOW := 3
const DIGIT_CAP := 0.625  # wysokość cyfr Silkscreen / rozmiar fontu (5 z 8 pikseli kroju)
const PAUSED_DIM := 0.3  # przyciemnienie cyfr w pauzie (maska Color.WHITE, nie kolor palety)
const MONO := preload("res://shaders/mono_locked.gdshader")

var _glass: TextureRect
var _anim: UiAnim
var _timer: Label
var _type: Control  # cyfry kroju maszynowego (dziecko Labela: bierze jego tekst, kolor i przygaszenie)
var _state := &""
var _mono: ShaderMaterial
## Slot czasu w układzie węzła (dla Z24 `−0:20` nad tabliczką).
var timer_rect := Rect2()
## Inna skóra panelu (destylacja) – tabliczka stoi na środku, bez PLAY.
var centered := false
var _home := Rect2()  # miejsce na czas w zwykłej ramie
## Automat v3: wygrany piasek (tiki) już w Klepsydrze, ale jeszcze nie pokazany – timer dolicza go w chwili, gdy
## nagroda dolatuje (ReelHud). Tylko prezentacja – stan bez zmian.
var _held_ticks := 0
## Bez działania od 24.12.2026 (tabliczka pokazuje zawsze sam czas); ustawia ją jeszcze ReelBonus.
var clock_only := false
var _bump_t := -1.0
const BUMP_S := 0.42
## Pętla piętra: zegar przycięty do czasu na bossa (`boss_clock_set`) – cyfry zbiegają skokami do nowego czasu
## w czerwieni i chwilę mrugają. „Ogranicz ruch”: nowy czas od razu, sama czerwień.
const DROP_S := 0.9
const DROP_STEPS := 12
const DROP_BLINK_S := 0.9
const LOSS_RED_S := 0.3  # zabrany czas: tyle ciągłej czerwieni przed mruganiem
const BLINK_S := 0.15
const BREAK_BAR := Vector2(6, 21)  # znak pauzy przed cyframi: dwie belki
const BREAK_ICON_W := 18.0
const BREAK_ICON_GAP := 10.0
const TICK_SOUND := "alarm_enter"  # jedno tyknięcie starego zegara (szyna Clock)
const TICK_S := 0.1
const TICK_UP := 2.0  # px drgnięcia cyfr
var _on_break := false
var _low_s := -1  # ostatnia odtyknięta sekunda (-1 – czasu jest dość)
var _tick_t := -1.0
var _land_t := -1.0  # błysk po przylocie czasu (ClockStart)
var _drop_t := -1.0
var _drop_ticks := 0  # o tyle czasu zegar spadł


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE  # klik łapie panel pod spodem; sloty zachodzą na PLAY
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
	_home = timer_rect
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
	# Z22: tabliczka czasu = waluta Piasek – podpowiedź z samą nazwą
	_timer.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_timer)
	_type = Control.new()
	_type.name = "Typewriter"
	_type.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_type.draw.connect(_draw_type)
	_timer.add_child(_type)


## Wysokość cyfr (px) – obrys glifów, nie pudełko Labela.
func _cap_h() -> float:
	return roundf(TIMER_SIZE * DIGIT_CAP)


## Góra cyfr wyśrodkowanych w pionie w tabliczce.
func _digits_top() -> float:
	return timer_rect.position.y + roundf((timer_rect.size.y - _cap_h()) * 0.5)


## Pozycja Labela timera: górna krawędź cyfr w _digits_top (baseline kroju z fontu), w poziomie środek tabliczki.
func _timer_pos() -> Vector2:
	var f := _timer.get_theme_font(&"font")
	var top_in_label := 0.0
	if f != null:
		var asc := f.get_ascent(TIMER_SIZE)
		top_in_label = roundf((_timer.size.y - f.get_height(TIMER_SIZE)) * 0.5) + asc - _cap_h()
	return Vector2(timer_rect.position.x, _digits_top() - top_in_label)


func _ready() -> void:
	for s: Signal in [EventBus.sand_changed, EventBus.sand_rate_changed, EventBus.alarm_started,
			EventBus.alarm_ended, EventBus.pause_changed, EventBus.life_started, EventBus.settings_changed,
			EventBus.phase_changed, EventBus.run_loaded]:
		s.connect(func(_p: Dictionary) -> void: refresh())
	EventBus.boss_clock_set.connect(func(p: Dictionary) -> void: drop_from(float(p.get("surplus_s", 0.0))))
	for s: Signal in [EventBus.life_started, EventBus.life_ended, EventBus.run_loaded]:
		s.connect(func(_p: Dictionary) -> void: _drop_t = -1.0)
	refresh()


## Zegar został właśnie przycięty o `surplus_s` – pokaż przeskok (sam obraz, czas w logice już jest nowy).
## Bez nadwyżki zegar mógł tylko urosnąć do czasu bossa: zwykłe podbicie cyfr, bez czerwieni.
func drop_from(surplus_s: float) -> void:
	if surplus_s <= 0.0:
		_bump_t = 0.0 if not Settings.reduce_motion else -1.0
		return
	_drop_ticks = DB.balance.s_to_ticks(surplus_s)
	_drop_t = 0.0
	refresh()


## Czas piętra właśnie wpadł do tabliczki: błysk (`ui.clock_start.flash_seconds`) i podbicie cyfr.
func land() -> void:
	_land_t = 0.0
	_bump_t = 0.0
	refresh()


## Stwór zabrał czas (TimeLossFx doleciał): cyfry podskakują i chwilę mrugają na czerwono.
func lose() -> void:
	_drop_ticks = 0
	_drop_t = DROP_S - LOSS_RED_S
	_bump_t = 0.0 if not Settings.reduce_motion else -1.0
	refresh()


## Czas pokazuje jeszcze ClockStart na środku ekranu (przy „Ogranicz ruch” nic nie leci, więc cyfry stoją).
func awaits_time() -> bool:
	return Hourglass.is_paused_by(Hourglass.PAUSE_CLOCK_START) and not Settings.reduce_motion


## Brzegi tabliczki przesunięte o `left` i `right` px (PlayButton).
func fit(left: float, right: float) -> void:
	var r := _home.grow_side(SIDE_LEFT, -left).grow_side(SIDE_RIGHT, right)
	if timer_rect == r:
		return
	timer_rect = r
	_timer.size = r.size
	refresh()


## Gra czeka na PLAY: czas stoi, więc przy cyfrach jest znak pauzy.
func waits() -> bool:
	return Run.is_alive and Run.phase.play.held


## Pauza startu zegara i czekanie na PLAY nie przygaszaja licznika.
func _dimmed() -> bool:
	return Hourglass.pause_reasons().any(func(r: StringName) -> bool:
		return r != Hourglass.PAUSE_CLOCK_START and r != Hourglass.PAUSE_WAVE_READY)


## Ile czasu dolicza jeszcze pokaz przycięcia.
func _drop_left() -> int:
	if _drop_t < 0.0 or _drop_t >= DROP_S or Settings.reduce_motion:
		return 0
	var k := 1.0 - ceilf(_drop_t / DROP_S * DROP_STEPS) / DROP_STEPS
	return roundi(_drop_ticks * k * k)


## Czerwień cyfr po przycięciu: ciągła, gdy zbiegają, potem mruga.
func _drop_lit() -> bool:
	if _drop_t < 0.0:
		return false
	return _drop_t < DROP_S or Settings.reduce_motion or int((_drop_t - DROP_S) / BLINK_S) % 2 == 1


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		refresh()


## Automat: piasek wygrany (tiki) – nie pokazuj go, dopóki nie doleci (release_ticks). Odświeżenie odroczone: logika
## dolicza piasek dopiero po `reels_spun`, więc teraz pokazany byłby za niski (fałszywy alarm).
func hold_ticks(n: int) -> void:
	_held_ticks += maxi(0, n)
	refresh.call_deferred()


func release_ticks(n: int) -> void:
	_held_ticks = maxi(0, _held_ticks - maxi(0, n))
	_bump_t = 0.0 if not Settings.reduce_motion else -1.0
	refresh()


func clear_held() -> void:
	_held_ticks = 0
	refresh()


func _process(delta: float) -> void:
	if _land_t >= 0.0:
		_land_t += delta
		if _land_t >= float(DB.balance.get_value("ui.clock_start.flash_seconds", 0.0)):
			_land_t = -1.0
	if _bump_t < 0.0 and _drop_t < 0.0 and _tick_t < 0.0 and _land_t < 0.0:
		if break_shown() or _on_break:
			refresh()
		return
	if _bump_t >= 0.0:
		_bump_t += delta
		if _bump_t >= BUMP_S:
			_bump_t = -1.0
	if _tick_t >= 0.0:
		_tick_t = -1.0 if _tick_t >= TICK_S else _tick_t + delta  # co najmniej jedna klatka
	if _drop_t >= 0.0:
		_drop_t += delta
		if _drop_t >= DROP_S + DROP_BLINK_S:
			_drop_t = -1.0
	refresh()


## Mało czasu piętra (`ui.low_time_seconds`), liczone z czasu POKAZANEGO (bez wstrzymanej wygranej). W przerwie nie ma
## alarmu – tabliczka liczy wtedy co innego.
func low_time() -> bool:
	if break_shown():
		return false
	return DB.balance.ticks_to_s(_shown_ticks()) <= float(DB.balance.get_value("ui.low_time_seconds", 0.0))


func _shown_ticks() -> int:
	return maxi(0, Run.sand_ticks - _held_ticks)


## Zostało mało czasu: każda kolejna sekunda to krótkie drgnięcie cyfr i tyknięcie zegara; w pauzie cisza.
func _tick_low() -> void:
	var s := ceili(DB.balance.ticks_to_s(_shown_ticks())) if Run.is_alive and low_time() else -1
	var step := s > 0 and (_low_s < 0 or s < _low_s) and not Hourglass.is_paused()
	if step or s < 0 or s > _low_s:
		_low_s = s
	if not step or not is_visible_in_tree():
		return
	AudioHub.play(TICK_SOUND)
	if not Settings.reduce_motion:
		_tick_t = 0.0


## Tabliczka odlicza przerwę między falami (nie, gdy przerwa czeka na PLAY).
func break_shown() -> bool:
	return Run.is_alive and Run.phase.phase == PhaseSystem.BREAK and not Run.phase.play.held


func refresh() -> void:
	_tick_low()
	var st := &"alarm" if low_time() else (&"paused" if _dimmed() else &"normal")
	if st != _state:
		_state = st
		_show_glass(st == &"alarm")
	_anim.paused = st == &"paused"
	_glass.material = _mono_mat() if st == &"paused" else null  # pauza: klepsydra w szarości
	_on_break = break_shown()
	_timer.text = Hourglass.format_seconds(ceili(Run.phase.break_left_s())) if _on_break \
		else Hourglass.format_mmss(_shown_ticks() + _drop_left())
	var bump := _bump_t >= 0.0
	var ink := Pal.ALARM if st == &"alarm" or _drop_lit() else (Pal.BONE if bump else Pal.BONE_SHADE)
	_timer.add_theme_color_override(&"font_color", Pal.BONE if _on_break or waits() and ink != Pal.ALARM else ink)
	var up := TICK_UP if bump and _bump_t < 0.16 or _tick_t >= 0.0 else 0.0
	_timer.position = _timer_pos() - Vector2(0, up)
	_timer.modulate = Color.WHITE.darkened(PAUSED_DIM) if st == &"paused" and _land_t < 0.0 else Color.WHITE
	_timer.tooltip_text = tr("HUD_BREAK" if _on_break else "HUD_SAND")
	_timer.self_modulate.a = 0.0 if typewriter or awaits_time() else 1.0
	_type.visible = typewriter and not awaits_time()
	_type.queue_redraw()


## Czas krojem maszynowym na środku tabliczki.
func _draw_type() -> void:
	var mid := timer_rect.get_center() - _timer_pos()  # układ Labela; podskok przy zysku czasu niesie sam Label
	mid.y = timer_rect.position.y + roundf((timer_rect.size.y + TYPE_SIZE * TYPE_CAP) * 0.5) \
		- TYPE_SIZE * TYPE_CAP * 0.5 - _timer_pos().y
	var col := _timer.get_theme_color(&"font_color")
	if _land_t >= 0.0:
		_type.draw_rect(Rect2(timer_rect.position - _timer_pos(), timer_rect.size), Pal.BONE_SHADE)
		paint_time(_type, _timer.text, mid, 1.0, Pal.INK, Pal.BONE_SHADE)
		return
	if _on_break or waits():
		mid.x += roundf((BREAK_ICON_W + BREAK_ICON_GAP) * 0.5)
		var left := roundf(mid.x - time_width(_timer.text) * 0.5)
		var at := Vector2(left - BREAK_ICON_GAP - BREAK_ICON_W, roundf(mid.y - BREAK_BAR.y * 0.5))
		for x: float in [0.0, BREAK_ICON_W - BREAK_BAR.x]:
			var bar := Rect2(at + Vector2(x, 0), BREAK_BAR)
			_type.draw_rect(bar.grow(2.0), Pal.INK)
			_type.draw_rect(bar, col)
	paint_time(_type, _timer.text, mid, 1.0, col)


static func time_width(txt: String) -> float:
	var w := 0.0
	for ch in txt:
		w += TYPE_COLON if ch == ":" else TYPE_CELL
	return w


## Cyfry licznika na `ci`, środek w `mid`, `k` razy większe niż w tabliczce: każda cyfra na środku stałego pola.
static func paint_time(ci: CanvasItem, txt: String, mid: Vector2, k: float, col: Color, edge := Pal.INK) -> void:
	var base := mid.y + TYPE_SIZE * TYPE_CAP * k * 0.5
	for layer in 3:  # cień, obrys, cyfra
		var x := roundf(mid.x - time_width(txt) * k * 0.5)
		for ch in txt:
			var colon := ch == ":"
			var cell := (TYPE_COLON if colon else TYPE_CELL) * k
			var f := DocFont.REGULAR if colon else DocFont.BOLD
			var fs := roundi((COLON_SIZE if colon else TYPE_SIZE) * k)
			var adv := f.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			var at := Vector2(roundf(x + (cell - adv) * 0.5), base - (COLON_UP * k if colon else 0.0))
			match layer:
				0:
					ci.draw_string(f, at + Vector2.ONE * TIMER_SHADOW * k, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, edge)
				1:
					ci.draw_string_outline(f, at, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, roundi(TYPE_OUTLINE * k), edge)
				2:
					ci.draw_string(f, at, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
			x += cell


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


func _mono_mat() -> ShaderMaterial:
	if _mono == null:
		_mono = ShaderMaterial.new()
		_mono.shader = MONO
		_mono.set_shader_parameter(&"col_dark", Pal.VOID_2)
		_mono.set_shader_parameter(&"col_mid", Pal.ASH_LIGHT)
		_mono.set_shader_parameter(&"col_light", Pal.FLESH_DARK)
		_mono.set_shader_parameter(&"soft", true)
	return _mono
