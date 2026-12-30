# PhaseHud – HUD pętli piętra w Piwnicy (24.12.2026, tylko przy fladze `phase.enabled` – bez niej niewidoczny i bez
# wpływu na układ): pasek fal na małym sztandarze (PhasePlaque), pod nim życie
# bossa (PhaseBossBar) i trwające zaklęcia (PhaseSpellRow), bardzo delikatna poświata brzegów pola (zielona
# w przygotowaniu, czerwona w walce) i „Co dalej?” (PhaseOfferFlow, także wybór perka po hordzie).
# 25.12.2026: `ui.route_bar` – zamiast sztandaru piętra i paska fal pasek trasy (RouteBar); reszta HUD-u wisi pod nim.
# 27.12.2026: na czas walki z bossem pasek trasy znika, w jego miejscu jest pasek życia bossa.
# 29.12.2026: w walce z bossem nie ma znaków firm (wiszą tylko obok paska trasy).
# 30.12.2026 (autor): start fali i hordy = mały przycisk tuż pod paskiem trasy (StartButton) albo Enter; klik w pasek
# trasy to przejście dalej (route/go_next.gd). Bez paska trasy startuje też klik w pasek fal.
# Czyta `snapshot.run.phase`, nic nie liczy. Skutki zaklęcia automatu bitewnego (życie bossa, łup, trwające zaklęcia,
# koniec hordy) widać dopiero po zatrzymaniu bębnów (PhaseSpellHold) – logika jest wtedy już dalej.
# Dopóki wisi sztandar piętra (FloorSign), HUD czeka – potem pasek wjeżdża z góry. „Ogranicz ruch”: bez wjazdu,
# mrugania i pulsowania poświaty.
class_name PhaseHud
extends Control

## Siła poświaty brzegów pola (0…1; 0 = bez poświaty) – do strojenia.
const GLOW_BATTLE := 0.16
const GLOW_PREP := 0.09
const GLOW_PULSE := 0.25  # część siły, o którą światło przygasa w pulsie
const TOP := 28.0  # pasek fal od górnej krawędzi (autor 25.12.2026: odsunięty; było 5)
const BAR_GAP := 8.0
const BOSS_TOP := 8.0  # żelazo medalionu wypada na ROUTE_TOP
const ASIDE_DOWN := 8.0  # zaklęcia i ich nazwy obok paska bossa: równo z żelazem medalionu
const ENTER_STEPS: Array[int] = [-110, -60, -26, -8, 0]
const STEP_S := 0.04
const POLL_S := 0.2
const GLOW_IN_S := 0.4
const GLOW_STEP_S := 0.12  # skoki siły poświaty
const PULSE_S := 2.4
const KILL_S := 0.8  # horda skończona zaklęciem: pusty pasek bossa, zanim wejdzie wybór nagrody
const ROUTE_BAR := preload("res://scenes/ui/route/route_bar.tscn")
const ROUTE := preload("res://scripts/ui/route/route_bar.gd")
const GO_NEXT := preload("res://scripts/ui/route/go_next.gd")
const DEAL_SIGNS := preload("res://scripts/ui/side_deal/side_deal_signs.gd")
const ROUTE_TOP := ROUTE.TOP
const ROUTE_SIDE := 16.0  # odstęp długiego paska trasy od brzegów pola
const START_GAP := 6.0  # pasek trasy → przycisk startu
const SIGNS_GAP := 12.0  # między paskiem trasy a znakami firm
const SHADER := preload("res://shaders/phase_glow.gdshader")
const DECISIONS := ROUTE.NO_BAR_PHASES  # decyzja na cały ekran
const START := {PhaseSystem.HORDE_READY: PhaseSystem.ACTION_START_HORDE}  # pozostałe fazy: start_wave

var pay: PhasePaySlip  # zapłata po hordzie wisi przed nagrodą i „Co dalej?”
var late := false  # obraz czeka na bębny – logika jest już po hordzie
var sign_view: FloorSign  # sztandar piętra – HUD czeka, aż zniknie
var plaque := PhasePlaque.new()
var route: ROUTE = ROUTE_BAR.instantiate()
var deal_signs := DEAL_SIGNS.new()  # znaki firm, z którymi gracz ma umowę; tylko obok paska trasy
var start_button := StartButton.new()
var boss := PhaseBossBar.new()
var offer := PhaseOfferFlow.new()
var calls := PhaseCalls.new()  # nazwy zaklęć automatu bitewnego, Krew za zapas czasu
var spells := PhaseSpellRow.new()  # trwające zaklęcia
var hold := PhaseSpellHold.new()
var intro: BossIntro

var _phase := &""
var _last: Dictionary = {}  # ostatnia pokazana faza
var _kill_t := 0.0
var _t := 0.0  # od pokazania HUD-u
var _route_on := false  # HUD wisi na pasku trasy (też wtedy, gdy zasłania go zakładka)
var _boss_on := false  # walka z bossem: jego pasek zamiast paska trasy
var _boss_t := 0.0  # od wejścia paska bossa (po zapowiedzi)
var _poll := 0.0
var _glow: ColorRect
var _mat := ShaderMaterial.new()
var _battle := false
var _glow_t := 0.0  # od zmiany trybu


func _init() -> void:
	name = "PhaseHud"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mat.shader = SHADER
	_glow = ColorRect.new()
	_glow.name = "Glow"
	_glow.material = _mat
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glow.visible = false
	add_child(_glow)
	add_child(route)
	route.pressed.connect(GO_NEXT.go)
	add_child(deal_signs)
	add_child(plaque)
	start_button.pressed.connect(start)
	add_child(start_button)
	boss.hold = hold
	spells.hold = hold
	add_child(boss)
	plaque.pressed.connect(start)
	add_child(spells)
	add_child(calls)
	add_child(offer)
	intro = BossIntro.attach(self)  # zapowiedź bossa i stempel pokonania
	resized.connect(_place)
	_place()


## Miejsce u góry pola zajęte przez licznik, przycisk startu i pasek bossa (0 – HUD-u nie ma).
func top_keep() -> float:
	if not visible:
		return 0.0
	if boss.visible:
		return boss.position.y + boss.size.y
	return start_keep()


## Dolny brzeg paska trasy (0 – paska nie ma, także w walce z bossem).
func route_keep() -> float:
	return ROUTE_TOP + ROUTE.HEIGHT if ROUTE.enabled() and not _boss_on else 0.0


## Dolny brzeg miejsca na przycisk startu (stałe, także gdy przycisku nie ma – nic pod nim nie skacze).
func start_keep() -> float:
	return _start_y() + StartButton.SIZE_MIN.y


func _start_y() -> float:
	return START_GAP + (route_keep() if _route_on else TOP + PhasePlaque.HEIGHT)


## Akcja startu w bieżącej fazie.
func action() -> StringName:
	return START.get(_phase, PhaseSystem.ACTION_START_WAVE)


func start() -> void:
	if not plaque.ready_to_start:
		return
	if not bool(GameAPI.decide({"id": action()}).get("ok", false)):
		AudioHub.play("ui_error")
	_poll = 0.0


## Co klatkę z Piwnicy: snapshot `run` ({} – brak życia).
func sync(snap: Dictionary, delta: float) -> void:
	var p: Dictionary = snap.get("phase", {})
	var on := bool(p.get("enabled", false))
	if on:
		hold.tick(delta)
		late = _late(p, delta)
		if late:
			p = _last
		else:
			_last = p
			if BossEndStamp.playing == null and not _paying():  # stempel, zapłata, potem nagroda i „Co dalej?”
				offer.sync(snap)
	else:
		hold.drop()
		late = false
		_last = {}
		_kill_t = 0.0
	var show_it := on and (sign_view == null or not sign_view.busy()) \
		and (_paying() or not StringName(str(p.get("phase", ""))) in DECISIONS)  # nie prześwituje pod „Co dalej?”
	if not show_it:
		visible = false
		calls.clear()
		return
	if not visible:
		visible = true
		_t = 0.0
		_glow_t = 0.0
	_t += delta
	_boss_on = int((p.get("boss", {}) as Dictionary).get("hp_max", 0)) > 0
	_route_on = ROUTE.enabled() and not _boss_on
	route.visible = _route_on and ROUTE.allowed()
	deal_signs.visible = not _boss_on
	deal_signs.sync(snap.get("side_deals", {}))
	if _route_on:
		route.ready_to_start = plaque.ready_to_start
		var aside := deal_signs.size.x + SIGNS_GAP if deal_signs.size.x > 0.0 else 0.0
		route.max_w = size.x - ROUTE_SIDE - aside * 2.0
		route.gate.locked = StringName(str(p.get("phase", ""))) in PhaseSystem.STOPS \
			or PanelTabs.open_id() == PanelTabs.ENCOUNTER  # ekran przystanku ma własny pasek
		route.sync(p, _t, delta)
		var here := route.current_rect()
		plaque.over = Rect2(here.position * route.scale, here.size * route.scale)
	else:
		plaque.over = Rect2()
	plaque.sync(p, _t)
	boss.sync(p.get("boss", {}))
	_boss_t = 0.0 if not boss.visible or intro.busy() else _boss_t + delta
	plaque.visible = not boss.visible  # w walce z bossem zostaje sam jego pasek (autor 25.12.2026)
	var reels: Dictionary = snap.get("battle_reels", {})
	spells.per_row = maxi(1, int((_aside_w() + PhaseSpellRow.GAP) / (PhaseSpellRow.CHIP.x + PhaseSpellRow.GAP))) \
		if _boss_on else 0
	spells.sync(reels.get("active", []), reels.get("bounty", {}), delta)
	_sync_start(StringName(str(p.get("phase", ""))), delta)
	start_button.sync(p, plaque.ready_to_start)
	_sync_glow(str(p.get("mode", "")) == String(PhaseSystem.MODE_BATTLE), delta)
	_place()


func _paying() -> bool:
	return pay != null and pay.pending()


## Horda skończyła się w logice zaklęciem, którego bębny jeszcze jadą: HUD zostaje przy hordzie (boss na zero),
## aż staną, i jeszcze KILL_S.
func _late(p: Dictionary, delta: float) -> bool:
	if str(_last.get("phase", "")) != String(PhaseSystem.HORDE) or p["phase"] == _last["phase"]:
		_kill_t = 0.0
		return false
	if hold.active():
		_kill_t = KILL_S
		_last = _last.duplicate(true)
		_last["boss"]["hp"] = 0
		return true
	_kill_t -= delta
	return _kill_t > 0.0


func _sync_start(phase: StringName, delta: float) -> void:
	_poll -= delta
	if phase == _phase and _poll > 0.0:
		return
	_phase = phase
	_poll = POLL_S
	var ok := false
	for a: Dictionary in GameAPI.available_actions():
		if a["id"] == action():
			ok = bool(a.get("enabled", false))
	plaque.ready_to_start = ok
	plaque.tooltip_text = tr("UI_PHASE_START_HORDE" if phase == PhaseSystem.HORDE_READY else "UI_PHASE_START_WAVE") \
		if ok and not _route_on else ""


func _sync_glow(battle: bool, delta: float) -> void:
	if battle != _battle:
		_battle = battle
		_glow_t = 0.0
	var top := GLOW_BATTLE if battle else GLOW_PREP
	_glow.visible = top > 0.0
	_glow_t += delta
	var a := top
	if not Settings.reduce_motion:
		var t := floorf(_glow_t / GLOW_STEP_S) * GLOW_STEP_S
		a = top * clampf(t / GLOW_IN_S, 0.0, 1.0) * (1.0 - GLOW_PULSE * (0.5 - 0.5 * cos(t / PULSE_S * TAU)))
	_mat.set_shader_parameter(&"inner", Pal.BLOOD if battle else Pal.GRACE_DARK)
	_mat.set_shader_parameter(&"outer", Pal.ALARM if battle else Pal.GRACE)
	_mat.set_shader_parameter(&"amount", a)


func _place() -> void:
	if _glow == null:
		return
	_glow.size = size
	_mat.set_shader_parameter(&"rect_px", size)
	var dy := _drop(_t)
	plaque.position = Vector2(roundf((size.x - plaque.size.x) * 0.5), TOP + dy)
	if _route_on:
		route.center_in(size.x, dy)
		plaque.position = route.position + plaque.over.position
	boss.position = Vector2(roundf((size.x - PhaseBossBar.FULL.x) * 0.5), BOSS_TOP + _drop(minf(_t, _boss_t)))
	var bar: Control = route if _route_on else boss
	var bar_w := route.size.x * route.scale.x if _route_on else PhaseBossBar.FULL.x
	deal_signs.position = Vector2(bar.position.x + bar_w + SIGNS_GAP, bar.position.y)
	start_button.position = Vector2(roundf((size.x - start_button.size.x) * 0.5), _start_y() + dy)
	calls.size = Vector2(size.x, 0.0)
	var y := BAR_GAP + (route_keep() if _route_on else TOP + PhasePlaque.HEIGHT)
	spells.position = Vector2(roundf((size.x - spells.size.x) * 0.5), y)
	calls.position = Vector2(0.0, y + (PhaseSpellRow.CHIP.y + BAR_GAP if spells.visible else 0.0))
	if _boss_on:
		_place_aside()


## Miejsce na zaklęcia między brzegiem pola a paskiem bossa.
func _aside_w() -> float:
	return roundf((size.x - PhaseBossBar.FULL.x) * 0.5) - BAR_GAP * 2.0


## Walka z bossem: pod jego paskiem jest tylko zdanie zapowiedzi (`told_y`), a zaklęcia automatu i ich nazwy stoją
## na lewo od paska, bo na środku zasłaniałyby bossa przy górnej ścianie i znaki nad jego głową.
## Na prawo od paska stoją tabliczki umiejętności bossa (boss_fx).
func _place_aside() -> void:
	var room := _aside_w()
	spells.position = Vector2(maxf(BAR_GAP, roundf((room - spells.size.x) * 0.5) + BAR_GAP), BOSS_TOP + ASIDE_DOWN)
	calls.size.x = room
	calls.position = Vector2(BAR_GAP, spells.position.y + (spells.size.y + BAR_GAP if spells.visible else 0.0))


## Góra zdania zapowiedzi umiejętności (boss_fx/<id>.gd), tuż pod paskiem bossa.
func told_y() -> float:
	return BOSS_TOP + PhaseBossBar.FULL.y + BAR_GAP


## Pole zaklęć i ich nazw na lewo od paska bossa (puste – nic nie wisi): zdanie zapowiedzi staje pod nim.
func aside_box() -> Rect2:
	var out := Rect2()
	for c: Control in [spells, calls]:
		if c.visible and c.size.y > 0.0:
			out = out.merge(Rect2(c.position, c.size)) if out.has_area() else Rect2(c.position, c.size)
	return out


## Wjazd z góry: przesunięcie po `t` od pokazania.
func _drop(t: float) -> float:
	return 0.0 if Settings.reduce_motion else float(ENTER_STEPS[mini(int(t / STEP_S), ENTER_STEPS.size() - 1)])


func _unhandled_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if k == null or not k.pressed or k.echo or not is_visible_in_tree() \
			or not plaque.ready_to_start:
		return
	if k.keycode == KEY_ENTER or k.keycode == KEY_KP_ENTER:
		get_viewport().set_input_as_handled()
		start()
