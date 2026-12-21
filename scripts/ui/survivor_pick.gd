# SurvivorPick – druki losu (SurvivorForms) dla Ocalonego spoza automatu: karta przy Maszynie (SurvivorCard) i Próg
# (ThresholdPanel). Otwiera klik gracza; piasek płynie i karta odlicza dalej (jak dotąd) – pasek i `m:ss` do
# domyślnej trasy w nagłówku. Po czasie logika sama odsyła Ocalonego (`survivor_auto_routed`) i druki znikają.
# Klik poza drukami albo Esc = odłożenie decyzji. Ustępuje wyborowi z automatu (ReelSurvivorChoice).
class_name SurvivorPick
extends SurvivorForms

const LIVE_S := 0.25
const BAR := Vector2(360, 14)

var survivor_id := -1
var _live := 0.0
var _bar: ProgressBar


func _ready() -> void:
	super()
	name = "SurvivorPick"
	_bar = ProgressBar.new()
	_bar.theme_type_variation = &"MeterGrace"
	_bar.show_percentage = false
	_bar.max_value = 1.0
	_bar.custom_minimum_size = BAR
	_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gap := Control.new()
	gap.custom_minimum_size.y = 8.0
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_head.add_child(gap)
	_head.add_child(_bar)
	_dim.gui_input.connect(func(e: InputEvent) -> void:
		var mb := e as InputEventMouseButton
		if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			_dim.accept_event()
			close())
	EventBus.life_ended.connect(func(_p: Dictionary) -> void: _close_now())


## Własna warstwa ekranu nad polem gry, dziecko `host`.
static func attach(host: Node) -> SurvivorPick:
	var layer := CanvasLayer.new()
	layer.name = "SurvivorPickLayer"
	layer.layer = LAYER
	host.add_child(layer)
	var p := SurvivorPick.new()
	layer.add_child(p)
	return p


func open(id: int) -> void:
	if state != St.HIDDEN:
		return
	survivor_id = id
	_options = _read_options()
	if _options.is_empty():
		return
	_live = 0.0
	_show_forms()
	_sync()


func close() -> void:
	if state == St.IN or state == St.OPEN:
		state = St.OUT
		_t = 0.0


func _read_options() -> Array[Dictionary]:
	return SurvivorOptions.for_survivor(SurvivorBits.actions(), survivor_id)


func _input(e: InputEvent) -> void:
	if (state == St.IN or state == St.OPEN) and e.is_action_pressed(&"ui_cancel") and not e.is_echo():
		get_viewport().set_input_as_handled()
		close()


func _process(delta: float) -> void:
	if state == St.HIDDEN:
		return
	_step(delta)
	_live += delta
	if _live >= LIVE_S and (state == St.IN or state == St.OPEN):
		_live = 0.0
		_sync()


## Odliczanie karty; Ocalony odesłany (czas minął) albo czeka wybór z automatu → zamknięcie.
func _sync() -> void:
	var snap := SurvivorBits.state()
	var s := _survivor(snap)
	if s.is_empty() or int((snap.get("reels", {}) as Dictionary).get("survivor_pending", 0)) > 0:
		close()
		return
	var total := float(s.get("total_s", 0.0))
	var left := float(s.get("left_s", 0.0))
	_bar.visible = str(s.get("state", "")) == "card" and total > 0.0
	_bar.theme_type_variation = &"MeterStreak" if SurvivorBits.is_rare(s) else &"MeterGrace"
	_bar.value = clampf(left / total, 0.0, 1.0) if total > 0.0 else 0.0
	_sub.text = "%s · %s" % [SurvivorBits.kind_text(s), SurvivorBits.route_text(s) if _bar.visible else _sub_text()]


func _survivor(snap: Dictionary) -> Dictionary:
	var sv: Dictionary = snap.get("survivors", {})
	for s: Variant in (sv.get("cards", []) as Array) + (sv.get("threshold", []) as Array):
		if s is Dictionary and int((s as Dictionary).get("id", -1)) == survivor_id:
			return s
	return {}
