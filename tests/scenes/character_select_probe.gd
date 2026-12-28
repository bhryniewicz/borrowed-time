# Sonda ekranu wyboru postaci i planszy odblokowania (Grafik, 21.12.2026 – ilustracja na cały ekran, sztandar,
# kamienie postaci, cięcie w motywie postaci). Ekran stawiany wprost (bez main.tscn), Meta ustawiona z argumentów.
# Użycie: xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --path . \
#   res://tests/scenes/character_select_probe.tscn --write-movie <out>.png --fixed-fps 5 --quit-after 8 -- \
#   [--char=<id>] [--locked=<id,id>] [--unlock=<id>] [--tour=<id,id,…>] [--hold=<s>] [--hover=<id>] \
#   [--locale=pl] [--motion=reduced]
#   [--alive=0|1] [--confirm-fx=0|1] [--begin=1] [--press=<s>]
#   [--hover-begin=1]
#   [--no-begin=1]
#   --levels=1 – otwiera okno poziomów; --level=<id> – klik w druk tego poziomu; --hover-tag=1 – kursor na pasku
#   --hover-begin=1 – kursor na przycisku startu
#   --no-begin – bez przycisku startu (czyste tło do projektu przycisku)
#   --alive   – żywa ilustracja, --confirm-fx=1 zasłona
#   --begin   – po trasie naciśnij start (film zatwierdzenia), wyjście 0,5 s po rozpoczęciu życia
#   --press   – odstęp klików trasy (domyślnie jak --hold; mały = przerywanie wejść)
#   --burst   – po trasie szybka seria klików (co BURST_S) w te postacie, potem --hold s spokoju
#   --char    – postać wybrana na starcie (domyślnie condemned)
#   --locked  – postacie zablokowane (domyślnie żadna; „all” = wszystkie poza condemned)
#   --unlock  – zamiast wyboru plansza odblokowania tej postaci
#   --tour    – po kolei klik w kamienie tych postaci co --hold s (film przejść), na końcu wyjście
#   --style=a|b – wersja przejść między postaciami (a – ostra, b – malowana)
#   --mem=1   – po każdej zmianie wypisuje pamięć tekstur
#   --done=<0|1|2> – poziom ukończenia postaci --char (odznaka)
#   --marks=<clean,nimbus,sulphur> – zdobyte znaki klasy postaci --char; --hover-mark=<id> – kursor nad znakiem
#   --hover-done=1 – kursor nad odznaką ukończenia; --tone=1 – znaki i odznaka w kolorze
#   --banner=a|b|c – układ sztandaru (ui.hero_banner.variant)
#   --hover   – kursor nad kamieniem tej postaci (stan najechania)
extends Node

const SELECT := preload("res://scenes/screens/character_select/character_select.tscn")
const UNLOCK := preload("res://scenes/screens/character_unlock/character_unlock.tscn")
const ALL: Array[StringName] = [&"condemned", &"butcher", &"penitent", &"gambler", &"clockmaker"]

const BURST_S := 0.1

var _hold := 1.0
var _burst: PackedStringArray = []
var _tour: PackedStringArray = []
var _hover := ""
var _hover_done := false
var _hover_mark := ""
var _begin := false
var _hover_begin := false
var _no_begin := false
var _press := -1.0
var _levels := false
var _level := ""
var _hover_tag := false
var _mem := false
var _screen: Control


func _ready() -> void:
	var sel := "condemned"
	var locked: PackedStringArray = []
	var unlock := ""
	var done := 0
	var marks: PackedStringArray = []
	for a in OS.get_cmdline_user_args():
		var v := a.get_slice("=", 1)
		if a.begins_with("--locale="):
			TranslationServer.set_locale(v)
		elif a == "--motion=reduced":
			Settings.reduce_motion = true
		elif a.begins_with("--hold="):
			_hold = float(v)
		elif a.begins_with("--char="):
			sel = v
		elif a.begins_with("--locked="):
			locked = PackedStringArray(["butcher", "penitent", "gambler", "clockmaker"]) if v == "all" \
				else v.split(",", false)
		elif a.begins_with("--unlock="):
			unlock = v
		elif a.begins_with("--tour="):
			_tour = v.split(",", false)
		elif a.begins_with("--burst="):
			_burst = v.split(",", false)
		elif a.begins_with("--hover="):
			_hover = v
		elif a.begins_with("--done="):
			done = int(v)
		elif a.begins_with("--marks="):
			marks = v.split(",", false)
		elif a.begins_with("--hover-mark="):
			_hover_mark = v
		elif a == "--hover-done=1":
			_hover_done = true
		elif a.begins_with("--alive="):
			CharEnterFx.alive = v != "0"
		elif a.begins_with("--confirm-fx="):
			CharEnterFx.confirm_fx = v != "0"
		elif a.begins_with("--begin="):
			_begin = v != "0"
		elif a == "--levels=1":
			_levels = true
		elif a.begins_with("--level="):
			_level = v
		elif a == "--hover-tag=1":
			_hover_tag = true
		elif a == "--hover-begin=1":
			_hover_begin = true
		elif a.begins_with("--no-begin="):
			_no_begin = v != "0"
		elif a.begins_with("--tone="):
			DB.balance.override("ui.char_marks.tone", int(v))
		elif a.begins_with("--banner="):
			DB.balance.override("ui.hero_banner.variant", v)
		elif a.begins_with("--style="):
			CharEnter3D.style = v
		elif a == "--mem=1":
			_mem = true
		elif a.begins_with("--press="):
			_press = float(v)
	Settings.persist = false
	Save.enabled = false
	Meta.reset()
	Meta.lives_played = 2
	Meta.best_life_s = 312
	Meta.character_goals = {"recruited_total": 6, "lives_by_character": {"condemned": 1, "penitent": 1},
		CharacterSystem.KEY_MARKS_BY: {sel: Array(marks)}}
	Meta.boss_stamps = {sel: {}}
	for at in PhaseSystem.Depth.boss_floors().slice(0, done):
		Meta.boss_stamps[sel][str(at)] = 1
	var open: Array[StringName] = []
	for id in ALL:
		if not locked.has(String(id)):
			open.append(id)
	Meta.characters_unlocked = open
	if unlock != "":
		_screen = UNLOCK.instantiate()
		_screen.setup({"character": unlock})
	else:
		_screen = SELECT.instantiate()
		_screen.setup({"selected": sel})
	add_child(_screen)
	if _no_begin:
		(_screen.get_node("BeginLife") as Control).visible = false
	_run.call_deferred()


func _run() -> void:
	await _wait(0.4)
	if _hover != "":
		var t := _stone(_hover)
		if t != null:
			_move(t.get_global_rect().get_center())
	if _hover_done:
		await _wait(0.8)  # kartka już leży
		_move((_screen._info.get_node("Page/Body/Done") as Control).get_global_rect().get_center())
	if _hover_mark != "":
		await _wait(0.8)
		_move((_screen._info.get_node("Page/Body/ClassMarks/Mark_" + _hover_mark) as Control).get_global_rect().get_center())
	if _hover_begin:
		_move((_screen.get_node("BeginLife") as Control).get_global_rect().get_center())
	if _hover_tag:
		await _wait(0.6)
		_move((_screen.get_node("LevelTag") as Control).get_global_rect().get_center())
	if _levels:
		_click((_screen.get_node("BeginLife") as Control).get_global_rect().get_center())
		await _wait(0.6)
		if _level != "":
			var sheet := _screen.get_node("LevelModal/Plate/Level_%s" % _level) as Control
			_move(sheet.get_global_rect().get_center())
			_click(sheet.get_global_rect().get_center())
	if _tour.is_empty() and not _begin:
		return
	await _wait(_hold)
	_print_mem("start")
	for id in _tour:
		_pick(id)
		await _wait(_press if _press >= 0.0 else _hold)
		_print_mem(id)
	for id in _burst:
		_pick(id)
		await _wait(BURST_S)
	if not _burst.is_empty():
		await _wait(_hold)
	if _begin:
		var b := _screen.get_node("BeginLife") as Control
		_move(b.get_global_rect().get_center())
		await _wait(_hold)  # widać najechanie i dymek
		var t0 := Engine.get_process_frames()
		EventBus.life_started.connect(func(_p: Dictionary) -> void:
			print("probe character_select: life_started +%d kl." % (Engine.get_process_frames() - t0)))
		_click(b.get_global_rect().get_center())
		await _wait(0.5)
		_click(b.get_global_rect().get_center())  # strzałka okna poziomów stoi w tym samym miejscu
		await _wait(3.0)
	print("probe character_select: tour done, selected=%s" % str((_screen as CharacterSelectScreen)._cur().get("id")))
	get_tree().quit()


func _print_mem(what: String) -> void:
	if _mem:
		print("probe character_select: %s, tekstury %.1f MB" % [what,
			Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0])


func _pick(id: String) -> void:
	var t := _stone(id)
	if t != null:
		var p := t.get_global_rect().get_center()
		_move(p)
		_click(p)


func _stone(id: String) -> Control:
	return _screen.get_node_or_null("Stones/Stone_%s" % id) as Control


func _move(p: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = p
	e.global_position = p
	Input.parse_input_event(e)


func _click(p: Vector2) -> void:
	for pressed in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = p
		e.global_position = p
		e.pressed = pressed
		Input.parse_input_event(e)


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout
