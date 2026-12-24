# PhaseHud – HUD pętli piętra w Piwnicy (24.12.2026, tylko przy fladze `phase.enabled` – bez niej niewidoczny i bez
# wpływu na układ): licznik fal (PhasePlaque), pasek życia bossa (PhaseBossBar), przycisk startu fali / hordy
# (PlaqueButton w prawym dolnym rogu pola, klawisz Enter), poświata trybu bitwy (MODE_GLOW) i „Co dalej?”
# (PhaseOfferFlow, także wybór perka po hordzie). Czyta `snapshot.run.phase`, woła `start_wave` / `start_horde`;
# nic nie liczy.
# Dopóki wisi sztandar piętra (FloorSign), HUD czeka – potem licznik wjeżdża z góry. „Ogranicz ruch”: bez wjazdu,
# mrugania lampki i pulsowania poświaty.
class_name PhaseHud
extends Control

## Czerwona poświata brzegów pola w trybie bitwy; `false` = bez znaku trybu.
const MODE_GLOW := true
const TOP := 12.0
const BAR_GAP := 10.0
const BUTTON := Vector2(366, 70)  # z cieniem; mieści najdłuższy napis – szerokość nie skacze
const BUTTON_PAD := Vector2(22, 20)  # od prawej i dolnej krawędzi pola
const KEEP := BUTTON.x + 40.0  # miejsce przycisku, w które nie wchodzi pasek perków
const ENTER_STEPS: Array[int] = [-110, -60, -26, -8, 0]
const STEP_S := 0.04
const POLL_S := 0.2
const BLINK_S := 0.6
const GLOW_A := 0.3
const GLOW_PULSE := 0.06
const GLOW_IN_S := 0.4
const GLOW_STEP_S := 0.12  # skoki siły poświaty
const PULSE_S := 2.4
const SHADER := preload("res://shaders/phase_glow.gdshader")
const DECISIONS: Array[StringName] = [PhaseSystem.REWARD, PhaseSystem.OFFER]  # decyzja na cały ekran
const START := {PhaseSystem.HORDE_READY: PhaseSystem.ACTION_START_HORDE}  # pozostałe fazy: start_wave
const BUTTON_TEXT := {PhaseSystem.WAVE: "UI_PHASE_WAVE_ON", PhaseSystem.HORDE_READY: "UI_PHASE_START_HORDE",
	PhaseSystem.HORDE: "UI_PHASE_HORDE_ON"}  # pozostałe fazy: UI_PHASE_START_WAVE

var sign_view: FloorSign  # sztandar piętra – HUD czeka, aż zniknie
var plaque := PhasePlaque.new()
var boss := PhaseBossBar.new()
var button: PlaqueButton
var offer := PhaseOfferFlow.new()
var calls := PhaseCalls.new()  # nazwy zaklęć automatu bitewnego, Krew za zapas czasu

var _phase := &""
var _t := 0.0  # od pokazania HUD-u
var _poll := 0.0
var _glow: ColorRect
var _mat := ShaderMaterial.new()
var _battle_t := 0.0


func _init() -> void:
	name = "PhaseHud"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mat.shader = SHADER
	_mat.set_shader_parameter(&"inner", Pal.BLOOD)
	_mat.set_shader_parameter(&"outer", Pal.ALARM)
	_glow = ColorRect.new()
	_glow.name = "Glow"
	_glow.material = _mat
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glow.visible = false
	add_child(_glow)
	add_child(plaque)
	add_child(boss)
	button = PlaqueButton.make("", BUTTON)
	button.name = "StartButton"
	button.focus_mode = Control.FOCUS_NONE  # Enter obsługuje HUD
	button.pressed.connect(start)
	add_child(button)
	add_child(calls)
	add_child(offer)
	resized.connect(_place)
	_place()


## Miejsce u góry pola zajęte przez licznik i pasek bossa (0 – HUD-u nie ma).
func top_keep() -> float:
	if not visible:
		return 0.0
	return boss.position.y + boss.size.y if boss.visible else TOP + PhasePlaque.SIZE.y


## Miejsce przycisku przy prawej krawędzi pola (0 – bez pętli piętra).
static func right_keep() -> float:
	return KEEP if PhaseSystem.on() else 0.0


## Akcja startu w bieżącej fazie.
func action() -> StringName:
	return START.get(_phase, PhaseSystem.ACTION_START_WAVE)


func start() -> void:
	if button.disabled:
		return
	if not bool(GameAPI.decide({"id": action()}).get("ok", false)):
		AudioHub.play("ui_error")
	_poll = 0.0


## Co klatkę z Piwnicy: snapshot `run` ({} – brak życia).
func sync(snap: Dictionary, delta: float) -> void:
	var p: Dictionary = snap.get("phase", {})
	var on := bool(p.get("enabled", false))
	if on:
		offer.sync(snap)
	var show_it := on and (sign_view == null or not sign_view.busy()) \
		and not StringName(str(p.get("phase", ""))) in DECISIONS  # nie prześwituje pod „Co dalej?”
	if not show_it:
		visible = false
		calls.clear()
		return
	if not visible:
		visible = true
		_t = 0.0
		_battle_t = 0.0
	_t += delta
	plaque.sync(p)
	boss.sync(p.get("boss", {}))
	_sync_button(StringName(str(p.get("phase", ""))), delta)
	_sync_glow(str(p.get("mode", "")) == String(PhaseSystem.MODE_BATTLE), delta)
	_place()


func _sync_button(phase: StringName, delta: float) -> void:
	_poll -= delta
	if phase != _phase or _poll <= 0.0:
		_phase = phase
		_poll = POLL_S
		button.text = tr(BUTTON_TEXT.get(phase, "UI_PHASE_START_WAVE"))
		var ok := false
		for a: Dictionary in GameAPI.available_actions():
			if a["id"] == action():
				ok = bool(a.get("enabled", false))
		button.disabled = not ok
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if ok else Control.CURSOR_ARROW
	# horda czeka na gracza – lampka mruga
	var lit := phase == PhaseSystem.HORDE_READY and not button.disabled \
		and (Settings.reduce_motion or int(_t / BLINK_S) % 2 == 0)
	if button.primary != lit:
		button.primary = lit


func _sync_glow(battle: bool, delta: float) -> void:
	_glow.visible = MODE_GLOW and battle
	if not _glow.visible:
		_battle_t = 0.0
		return
	_battle_t += delta
	var a := GLOW_A
	if not Settings.reduce_motion:
		var t := floorf(_battle_t / GLOW_STEP_S) * GLOW_STEP_S
		a = GLOW_A * clampf(t / GLOW_IN_S, 0.0, 1.0) - GLOW_PULSE * (0.5 - 0.5 * cos(t / PULSE_S * TAU))
	_mat.set_shader_parameter(&"amount", maxf(0.0, a))


func _place() -> void:
	if button == null:
		return
	_glow.size = size
	_mat.set_shader_parameter(&"rect_px", size)
	var dy := 0.0
	if not Settings.reduce_motion:
		dy = ENTER_STEPS[mini(int(_t / STEP_S), ENTER_STEPS.size() - 1)]
	plaque.position = Vector2(roundf((size.x - PhasePlaque.SIZE.x) * 0.5), TOP + dy)
	boss.position = Vector2(roundf((size.x - PhaseBossBar.SIZE.x) * 0.5), TOP + PhasePlaque.SIZE.y + BAR_GAP)
	calls.size = Vector2(size.x, 0.0)
	calls.position = Vector2(0.0, boss.position.y + PhaseBossBar.SIZE.y + BAR_GAP)
	button.size = button.custom_minimum_size
	button.position = (size - button.size - BUTTON_PAD).round()


func _unhandled_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if k == null or not k.pressed or k.echo or not is_visible_in_tree() or button.disabled:
		return
	if k.keycode == KEY_ENTER or k.keycode == KEY_KP_ENTER:
		get_viewport().set_input_as_handled()
		start()
