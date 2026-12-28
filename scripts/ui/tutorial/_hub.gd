# Samouczek „Szkolenie wstępne” – ekran (26.12.2026). main.gd dokłada ten węzeł i włącza logikę (GameAPI.tutorial_ui).
# Czyta run.tutorial (Run.tutorial.to_json) i GameAPI.between_screen, a decyzje woła tylko przez GameAPI.decide:
#   tutorial_ask  → druk pytania (TAK / NIE, odcisk w polu); po TAK pieczątka jak przy wyborze postaci, pod nią
#   rusza zlecenie; `ringing` → po planszy piętra połączenie przychodzące (tylko ODBIERZ), `call` → duże okno,
#   prowadząca od razu mówi pierwszą kwestię,
#   `live` → kamerka w lewym górnym rogu z drukiem + czerwone kółka (pointer.gd), `hold` → sama kamerka.
# Teksty pisze logika (`text_key`), tu dochodzą tylko: zadanie (`<klucz>_DO`), linie na bezczynność (`<klucz>_IDLE`)
# i na inną czynność niż trzeba (`<klucz>_WRONG`), jeśli są w strings.csv. Krok budowy ma trzy etapy (zakładka, druk,
# gniazdo; targets.part): własna kwestia `<klucz>_PERMIT` / `_NEST`, a druk staje tak, by nic nie zasłaniać.
# Zrobione zadanie najpierw dostaje ptaszek (CHEER_S), dopiero potem idzie następna kwestia. Nowa kwestia czeka,
# aż skończą się bębny, sztandar i przejścia (targets.game_busy, najwyżej WAIT_MAX).
# W menu pauzy i na raporcie z kolejką plansz okno znika.
# Enter: gdy DALEJ jest czynne, bierze go rozmowa (PhaseHud startuje nim falę); spacja zostaje dla wajchy.
# Pytanie pada tylko przy pierwszej nowej grze; powtórka z Ustawień rusza od razu, sama pieczątka (27.12.2026).
extends CanvasLayer

const GROUP := &"tutorial_hub"
const CALL := preload("res://scenes/ui/tutorial/call_screen.tscn")
const LIVE := preload("res://scenes/ui/tutorial/live_window.tscn")
const MARK := preload("res://scripts/ui/tutorial/pointer.gd")
const TARGETS := preload("res://scripts/ui/tutorial/targets.gd")
const VIEWS := preload("res://scripts/ui/tutorial/call_screen.gd").View
const LIVE_MODE := preload("res://scripts/ui/tutorial/live_window.gd").Mode
const LAYER := 49  # nad drukami wyboru (48), pod przejściami (50)
const LAYER_VISIT := ControllerVisitFx.TOP_LAYER + 1  # kartki kontrolera leżą wyżej
const POLL_S := 0.1
const WAIT_MAX := 9.0
const BYE_S := 5.0
const CHEER_S := 0.65  # ptaszek przed następną kwestią
const ASIDE_S := 1.0
const CHEER_SFX := "papyrus_line"
const NESTS_WEIGHT := 4  # gniazda ważniejsze od paska trasy i teczki
const NEST_ROOM := 24.0
## Czynności, które nie są pomyłką w kroku.
const NEUTRAL: Array[String] = ["open_menu", "resume", "main_menu", "quit", "schematics_mark_seen", "noop",
	"reels_survivor_pick", "crest_power"]

var call_screen: Control
var live: Control
var mark: Control
var targets := TARGETS.new()
var _poll := 0.0
var _sig := ""  # pokazana kwestia
var _spot := ""  # co decydowało o miejscu okna
var _part := ""  # etap kroku (targets.part)
var _wait := 0.0
var _wait_id := ""
var _idle_t := 0.0
var _idle_said := false
var _wrong_said := false
var _bye := ""  # pożegnanie czekające na wolny ekran
var _bye_t := 0.0
var _cheer := 0.0
var _aside_t := 0.0
var _forms := ""  # gdzie leżą druki na ekranie
var _dodged := ""
var _ended := false
var _passage: SceneTransition3D  # pieczątka na start zlecenia; wczytuje się, gdy leży pytanie


func _init() -> void:
	name = "TutorialHub"
	layer = LAYER
	add_to_group(GROUP)


func _ready() -> void:
	mark = MARK.new()
	add_child(mark)
	live = LIVE.instantiate() as Control
	add_child(live)
	call_screen = CALL.instantiate() as Control
	add_child(call_screen)
	call_screen.answered.connect(func(yes: bool) -> void:
		if yes:
			start_training()
		else:
			_decide(&"tutorial_refuse"))
	call_screen.taken.connect(_decide.bind(&"tutorial_answer_call"))
	for s: Signal in [call_screen.next_pressed, live.next_pressed]:
		s.connect(_decide.bind(&"tutorial_next"))
	for s: Signal in [EventBus.tutorial_step, EventBus.menu_opened, EventBus.menu_closed, EventBus.screen_opened,
			EventBus.screen_closed]:
		s.connect(func(_p: Dictionary) -> void: _poll = 0.0)
	EventBus.tutorial_call.connect(_on_call)
	EventBus.tutorial_done.connect(_on_done)
	EventBus.tutorial_step_done.connect(_on_step_done)
	EventBus.action.connect(_on_action)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_sig = ""
		_poll = 0.0


static func data() -> Dictionary:
	return Run.tutorial.to_json()


func _decide(id: StringName) -> void:
	for a: Dictionary in GameAPI.available_actions():
		if a["id"] == id and bool(a["enabled"]):
			GameAPI.decide({"id": id, "params": a.get("params", {})})
			break
	_poll = 0.0


## Druk pytania schodzi i zostaje samo biuro (teczka pieczątki pokazuje jako zdjęcie to, co jest na ekranie).
## Dalej ta sama kolejność co przy zwykłej nowej grze: pieczątka zakrywa ekran, pod nią rusza zlecenie, potem
## plansza piętra.
func start_training() -> void:
	if _passage != null and is_instance_valid(_passage) and _passage.active():
		return
	_arm()
	call_screen.show_scene(func() -> void:
		_passage.play(SceneTransition3D.STAMP, _decide.bind(&"tutorial_start")))


func _arm() -> void:
	if _passage == null or not is_instance_valid(_passage):
		_passage = SceneTransition3D.arm(self, SceneTransition3D.STAMP)


## Pytanie zamknięte bez szkolenia – taśmy pieczątki niepotrzebne.
func _disarm() -> void:
	if _passage != null and is_instance_valid(_passage) and not _passage.active():
		_passage.queue_free()
		_passage = null


## Dzwonek czeka, aż zejdzie pieczątka i plansza piętra.
func _start_covered() -> bool:
	return GameAPI.menu_open or SceneTransition3D.covering(get_tree()) \
		or Hourglass.is_paused_by(Hourglass.PAUSE_CLOCK_START) \
		or targets.bind(get_parent()) and targets.covered()


# --- obraz ---------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	_poll -= delta
	_bye_t -= delta
	_cheer = maxf(0.0, _cheer - delta)
	_idle_t += delta
	_aside_t -= delta
	var fresh := _poll <= 0.0
	if fresh:
		_poll = POLL_S
		_sync()
	if _wait > 0.0 and not targets.bonus_playing():
		_wait -= delta


func _sync() -> void:
	var d := data()
	var state := str(d["call_state"])
	if GameAPI.between_screen == Run.TutorialSystem.SCREEN_ASK:
		_leave_live()
		_take_keys()
		if call_screen.view == VIEWS.SCENE:  # pieczątka w toku
			return
		if Meta.tutorial_replay:
			start_training()
			return
		call_screen.open(VIEWS.ASK)
		_arm()
		return
	if GameAPI.main_menu_open and Meta.tutorial_replay:
		_arm()
	else:
		_disarm()
	match state:
		"ringing":
			_leave_live()
			if _start_covered():
				call_screen.open(VIEWS.NONE)
				return
			_take_keys()
			call_screen.open(VIEWS.RING)
			return
		"call":
			_leave_live()
			_take_keys()
			call_screen.open(VIEWS.CALL)
			_say_call(d)
			return
	if call_screen.view != VIEWS.NONE:
		call_screen.leave(live.window_rect(_area([])) if Run.is_alive else Rect2())
	if state == "none":
		_sync_bye()
	else:
		_sync_live(d)


## Menu główne zostaje pod spodem – klawisze nie mogą go naciskać.
func _take_keys() -> void:
	var f := get_viewport().gui_get_focus_owner()
	if f != null and not is_ancestor_of(f):
		f.release_focus()


func _say_call(d: Dictionary) -> void:
	var text := _text(d, "")
	call_screen.bubble.set_next(bool(d["next_enabled"]), str(d["next_key"]))
	if text != _sig:
		_sig = text
		call_screen.bubble.set_plan(tr("UI_TUT_PROGRESS_FMT").format({"i": int(d["index"]), "n": int(d["total"])}), "")
		call_screen.bubble.say(text)
		_restart_idle()
	_idle(d, call_screen.bubble)


func _leave_live() -> void:
	_part = ""
	live.hide_all()
	mark.clear(true)
	_spot = ""


func _sync_live(d: Dictionary) -> void:
	if GameAPI.menu_open or call_screen.view != VIEWS.NONE or not targets.bind(get_parent()) \
			or targets.covered():
		live.hide_all()
		mark.clear(true)
		_spot = ""
		if GameAPI.menu_open:
			_sig = ""
		return
	if _cheer > 0.0:
		return
	layer = LAYER_VISIT if str(d["aside"]) == "a_decree" else LAYER
	var names: Array = d["highlight"]
	_part = targets.part(names) if Run.is_alive else ""
	var text := _text(d, "")
	if text == "":
		_sig = ""
		mark.clear()
		_place("mini", names, [])
		return
	var id := "%s|%s|%s" % [d["step"], d["aside"], text]
	if id != _sig:
		if id != _wait_id:
			_wait_id = id
			_wait = WAIT_MAX
		if Run.is_alive and _wait > 0.0 and targets.game_busy() and not (_on_form(names) and targets.form_open()):
			mark.clear()
			_place("mini", names, [])
			return
	var marks: Array[Dictionary] = []
	if Run.is_alive:
		marks = targets.spots(names)
	var spots: Array[Rect2] = []
	for m in marks:
		spots.append(m["rect"])
	if _on_form(names):
		spots.clear()  # druki omija już `_soft`
	if id != _sig:
		_sig = id
		_spot = _spot_key(names, spots)
		live.say(text, d, _task(d), _area(names), spots, _soft(names, spots))
		_restart_idle()
	elif live.mode != LIVE_MODE.FULL or _spot_key(names, spots) != _spot or _step_aside(spots):
		_spot = _spot_key(names, spots)
		live.place(_area(names), spots, _soft(names, spots))
	live.set_next(bool(d["next_enabled"]), str(d["next_key"]))
	live.set_task(_task(d))
	if _on_form(names) or names.has("permits") and PanelTabs.is_open():
		_dodge(names, spots)
	var dim: float = MARK.DIM_STOP if bool(d["pauses"]) and not _on_form(names) else MARK.DIM_RUN
	mark.show_on(marks, dim, not bool(d["next_enabled"]) and _text(d, "_DO") != "" \
		and not names.has("floor"))
	_idle(d, live.bubble)


static func _on_form(names: Array) -> bool:
	return names.any(func(n: String) -> bool: return n in TARGETS.SCREENS)


## Wskazany demon wszedł pod druk – druk się odsuwa, nie częściej niż co ASIDE_S.
func _step_aside(spots: Array[Rect2]) -> bool:
	if _aside_t > 0.0 or not spots.any(func(r: Rect2) -> bool: return r.intersects(live.rects()[-1])):
		return false
	_aside_t = ASIDE_S
	return true


## Druki wjeżdżają: gdy staną, okno schodzi z tych, które zasłoniło.
func _dodge(names: Array, spots: Array[Rect2] = []) -> void:
	var soft := _soft(names, spots)
	var key := str(soft.map(func(r: Rect2) -> Vector2i: return Vector2i(r.position.snapped(Vector2.ONE * 8.0))))
	if key != _forms:
		_dodged = ""
	elif key != _dodged:
		_dodged = key
		live.place(_area(names), spots, soft)
	_forms = key


## Miniatura albo okno zmienia miejsce tylko, gdy zmieni się to, co jest na ekranie, nie z każdym ruchem demona.
func _spot_key(names: Array, spots: Array[Rect2]) -> String:
	var tabs := targets.panel.tabs()
	return "%s|%d|%s|%s|%s" % [names, spots.size(), tabs.open_tab if tabs != null else &"", GameAPI.overlay(),
		get_viewport().get_visible_rect().size]


func _place(kind: String, names: Array, spots: Array[Rect2]) -> void:
	var key := kind + _spot_key(names, spots)
	if key == _spot and live.mode == LIVE_MODE.MINI:
		return
	_spot = key
	live.mini(_area(names), _soft(names) + targets.bag())


## Pole gry; przy ekranach wyboru – cały ekran, na raporcie – pod sztandarem.
func _area(names: Array) -> Rect2:
	var view := get_viewport().get_visible_rect()
	if not Run.is_alive:
		return view.grow_side(SIDE_TOP, live.CORNER.y - ScreenBanner.CONTENT_Y)
	if _on_form(names) or targets.panel == null:
		return view
	view.size.x -= SidePanelJ4.frame_width()
	return view


func _soft(names: Array, spots: Array[Rect2] = []) -> Array[Rect2]:
	var room: Array[Rect2] = []
	if names.has("nests"):
		for r in spots:
			room.append(r.grow(NEST_ROOM))
		if not PanelTabs.is_open():
			for i in NESTS_WEIGHT:
				room.append_array(targets.nests_keep())
			room.append_array(targets.bag())
			room.append_array(targets.top_bar())
			room.append_array(targets.signs())
	if TARGETS.PLACE.placing():
		if room.is_empty():
			room = targets.nests_keep() + targets.top_bar() + targets.signs()
		return room
	# Między zleceniami (wybór postaci, raport) omija też napisy na kartach.
	var out := TARGETS.clickable(get_parent(), self, _on_form(names) or not Run.is_alive)
	if PanelTabs.is_open():  # pasek trasy jest pod zakładką
		var under := targets.top_bar()
		out = out.filter(func(r: Rect2) -> bool: return not r in under)
		out.append_array(targets.permit_cards())
	out.append_array(room)
	if Run.is_alive and targets.panel != null and GameAPI.overlay() == &"" and not PanelTabs.is_open():
		out.append_array(targets.rects(["floor", "wall", "plaque"].filter(
			func(n: String) -> bool: return not names.has(n))))
		out.append_array(targets.top_bar())
		out.append_array(targets.signs())
	return out


# --- teksty --------------------------------------------------------------------------------------------------------

func _text(d: Dictionary, suffix: String) -> String:
	var key := str(d["text_key"])
	if key == "":
		return ""
	for k: String in [key + _part + suffix, key + suffix]:  # etap bez własnego tekstu bierze ogólny
		var t := tr(k)
		if t != k:
			return t.format(d["text_args"])
	return ""


## Zadanie na druku.
func _task(d: Dictionary) -> String:
	return _text(d, "_DO")


func _restart_idle() -> void:
	_idle_t = 0.0
	_idle_said = false
	_wrong_said = false


## Długo nic – jedna linia na zachętę, potem wraca właściwa kwestia.
func _idle(d: Dictionary, bubble: Control) -> void:
	if _idle_said or bubble.typing() or _idle_t < _cfg("tutorial_idle_s"):
		return
	_idle_said = true
	var line := _text(d, "_IDLE")
	if line != "":
		bubble.aside(line, _cfg("tutorial_line_s"))


static func _cfg(key: String) -> float:
	return float(DB.balance.get_value("ui.%s" % key, 0.0))


## Udana czynność, która nie skończyła kroku.
func _on_action(p: Dictionary) -> void:
	if not bool(p.get("ok", false)) or str(p["id"]) in NEUTRAL or str(p["id"]).begins_with("tutorial_"):
		return
	if str(p["id"]) != str(data()["step"]):
		_check_wrong.call_deferred(_sig)


func _check_wrong(sig: String) -> void:
	if sig == "" or _wrong_said or _cheer > 0.0 or live.mode != LIVE_MODE.FULL:
		return
	var d := data()
	if "%s|%s|%s" % [d["step"], d["aside"], _text(d, "")] != sig:
		return
	var line := _text(d, "_WRONG")
	if line != "":
		_wrong_said = true
		mark.nudge()
		live.bubble.aside(line, _cfg("tutorial_line_s"))


# --- koniec --------------------------------------------------------------------------------------------------------

func _on_call(_p: Dictionary) -> void:
	_poll = 0.0


## Zadanie kroku zrobione: ptaszek na druku, obrys wsiąka, chwila przerwy.
func _on_step_done(p: Dictionary) -> void:
	if live.mode != LIVE_MODE.FULL or not _sig.begins_with("%s|" % p["step"]) \
			and not _sig.contains("|%s|" % p["step"]):
		return
	mark.finish()
	if str(p["by"]) == Run.TutorialSystem.BY_EVENT and live.bubble.has_task():
		live.tick()
		AudioHub.play(CHEER_SFX)
		_cheer = CHEER_S


func _on_done(p: Dictionary) -> void:
	_cheer = 0.0
	_poll = 0.0
	_bye = "UI_TUT_BYE" if str(p["reason"]) in ["completed", "life_ended"] else ""
	_sig = ""


## Jedno zdanie na koniec, bez przycisków; samo znika.
func _sync_bye() -> void:
	mark.clear()
	layer = LAYER
	if _bye != "":
		if GameAPI.menu_open or GameAPI.main_menu_open:
			_bye = ""
			return
		targets.bind(get_parent())
		live.farewell(tr(_bye), _area([]), _soft([]))
		_bye = ""
		_bye_t = BYE_S
		_ended = true
	elif _ended and (_bye_t <= 0.0 or GameAPI.menu_open or GameAPI.main_menu_open):
		_ended = false
		live.queue_free()  # świeże okno na następne szkolenie
		_renew_live()
	elif not _ended:
		live.hide_all()
	else:
		_dodge([])  # ekran pod spodem dopiero się zbudował
	_spot = ""


func _renew_live() -> void:
	live = LIVE.instantiate() as Control
	add_child(live)
	move_child(live, mark.get_index() + 1)
	live.next_pressed.connect(_decide.bind(&"tutorial_next"))


# --- klawisze ------------------------------------------------------------------------------------------------------

func _input(e: InputEvent) -> void:
	if call_screen.view != VIEWS.NONE and not call_screen.leaving():
		_full_input(e)
		return
	var k := e as InputEventKey
	if k == null or not k.pressed or k.echo or not k.keycode in [KEY_ENTER, KEY_KP_ENTER] \
			or live.mode != LIVE_MODE.FULL or not live.bubble.next.visible:
		return
	get_viewport().set_input_as_handled()
	if live.bubble.typing():
		live.bubble.finish()
	else:
		live.bubble.next.press()


## Na całym ekranie klawisze i pad należą do rozmowy; przechodzą tylko F-klawisze i Esc na pytaniu (main.gd).
func _full_input(e: InputEvent) -> void:
	if not (e is InputEventKey or e is InputEventJoypadButton or e is InputEventJoypadMotion):
		return
	var k := e as InputEventKey
	if k != null and k.keycode >= KEY_F1 and k.keycode <= KEY_F12:
		return
	if e.is_action_pressed(&"ui_cancel") and call_screen.view == VIEWS.ASK and not call_screen.ask.stamped():
		return
	get_viewport().set_input_as_handled()
	if e.is_action_pressed(&"ui_accept"):
		call_screen.accept()
	elif e.is_action_pressed(&"ui_left") or e.is_action_pressed(&"ui_up"):
		call_screen.pick(-1)
	elif e.is_action_pressed(&"ui_right") or e.is_action_pressed(&"ui_down") or e.is_action_pressed(&"ui_focus_next"):
		call_screen.pick(1)
