# LastChanceButton (system designu, „Koniec czasu”): 440×86, widoczny tylko w alarmie. M1: zaślepka –
# zawsze disabled (wygląd `dim`), podpis i podpowiedź `NOT YET`; działa od M9 (L3: 12 Lat, raz na życie).
# M9 faza A (uzbrojenie, brief Pytanie 3): stany widoku `show_view(v)` – `buy` (aktywny: `LAST CHANCE` +
# `12 YEARS · ONCE A LIFE`, puls `alarm` ↔ `blood` co 0,25 s; klik → `use_last_chance` = kupno i uzbrojenie),
# `armed` (`ARMED` + `AT 0:00 · +1:00`, bez pulsu, tło `scab` z ramką `bone` 4 px – zadziała samo przy 0:00),
# `used` (`USED THIS LIFE`), `no_years` (`NEED 12 YEARS`), `not_yet` (zaślepka M1). reduce_motion – bez pulsu.
# Faza B: stan z GameAPI.available_actions() – akcja `use_last_chance` (enabled; why_disabled `armed` → ARMED,
# `limit` → USED, `no_currency` → NEED n YEARS; cena `cost.years`, piasek `preview.sand_s` – Krótszy Lont 0:30).
# Widoczna w alarmie. `show_view(v)` – widok podany z zewnątrz (probe) zamiast stanu.
extends Button

const PULSE_S := 0.25

var _view: Dictionary = {}
var _pulse_t := 0.0
var _pulse_on := false

@onready var _title: Label = %Title
@onready var _sub: Label = %Sub


func _ready() -> void:
	TutorialHint.tag(self, "last_chance_button")
	_sub.add_theme_color_override(&"font_color", Pal.BONE_SHADE)
	EventBus.alarm_started.connect(_on_any)
	EventBus.alarm_ended.connect(_on_any)
	EventBus.life_started.connect(_on_any)
	for sg: Signal in [EventBus.last_chance_armed, EventBus.last_chance_used, EventBus.years_changed,
			EventBus.counter_bought]:
		sg.connect(_on_any)
	pressed.connect(_on_pressed)
	refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		refresh()


func _on_any(_payload: Dictionary) -> void:
	refresh()


## Widok przycisku (probe / faza B): state (`buy`/`armed`/`used`/`no_years`/`not_yet`), years (cena), sand_s
## (piasek przy 0:00 – z danych, Krótszy Lont 30), visible (domyślnie w alarmie).
func show_view(v: Dictionary) -> void:
	_view = v
	refresh()


func refresh() -> void:
	var v := _view if not _view.is_empty() else _live_view()
	visible = bool(v.get("visible", Hourglass.alarm))
	var state := str(v.get("state", "not_yet"))
	var years := int(v.get("years", 0))
	disabled = state != "buy"
	_title.text = tr("UI_ARMED") if state == "armed" else tr("UI_LAST_CHANCE")
	match state:
		"buy":
			_sub.text = tr("UI_LAST_CHANCE_BUY_FMT").format({"n": years})
		"armed":
			_sub.text = tr("UI_LAST_CHANCE_ARMED_FMT").format({
				"t": Hourglass.format_seconds(int(v.get("sand_s", 0)))})
		"used":
			_sub.text = tr("UI_LAST_CHANCE_USED")
		"no_years":
			_sub.text = tr("UI_LAST_CHANCE_NO_YEARS_FMT").format({"n": years})
		_:
			_sub.text = tr("UI_NOT_YET")
	tooltip_text = _sub.text
	if state != "buy":
		_set_pulse(false)
	# uzbrojona: tło `scab` z ramką `bone` 4 px – „zamknięte w zapasie”, odróżnia się od `dim` (niedostępna)
	if state == "armed":
		add_theme_stylebox_override(&"disabled", SchemBits.flat(Pal.SCAB, 4, Vector4(16, 8, 16, 8), Pal.BONE))
	else:
		remove_theme_stylebox_override(&"disabled")


## Widok ze stanu: akcja `use_last_chance` z available_actions.
func _live_view() -> Dictionary:
	if not Run.is_alive:
		return {"visible": false}
	for a: Dictionary in GameAPI.available_actions():
		if a["id"] != &"use_last_chance":
			continue
		var pv: Dictionary = a.get("preview", {})
		var why := str(a.get("why_disabled", ""))
		var state := "buy"
		if not bool(a.get("enabled", false)):
			state = {"armed": "armed", "limit": "used", "no_currency": "no_years"}.get(why,
				"armed" if bool(pv.get("armed", false)) else "no_years")
		return {"state": state, "years": int((a.get("cost", {}) as Dictionary).get("years", 0)),
			"sand_s": float(pv.get("sand_s", 0.0)), "visible": Hourglass.alarm}
	return {"visible": false}  # nakładka Lat – available_actions daje tylko jej akcje


func _process(delta: float) -> void:
	if disabled or not visible or Settings.reduce_motion:
		return
	_pulse_t += delta
	if _pulse_t >= PULSE_S:
		_pulse_t = fmod(_pulse_t, PULSE_S)
		_set_pulse(not _pulse_on)


## Puls: drugi stan = styl `dim` (tło `blood`, dół `scab`) – te same tekstury Theme, bez nowych kolorów.
func _set_pulse(on: bool) -> void:
	_pulse_on = on
	if on:
		add_theme_stylebox_override(&"normal", get_theme_stylebox(&"disabled"))
		add_theme_stylebox_override(&"hover", get_theme_stylebox(&"disabled"))
	else:
		remove_theme_stylebox_override(&"normal")
		remove_theme_stylebox_override(&"hover")


func _on_pressed() -> void:
	GameAPI.decide({"id": "use_last_chance"})
