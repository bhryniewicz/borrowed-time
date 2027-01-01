# Sonda ekranu Alembiku (makieta A2 bez przycisków; Grafik, 21.12.2026): prawdziwa gra (main.tscn), klik myszą w trzecią
# zakładkę → stan mieszany (gotowa / warzy się / pusta) → klik gotowej przegrody → Esc. Ocaleni na Progu
# podstawieni przez SurvivorSystem (tylko sonda, bez zapisu).
# `--still=start|one|mixed` – stały stan do zrzutu: start (początek życia: trzy puste naczynia), one (jedno zajęte)
# albo mixed (gotowa / warzy się / pusta); `--do=hover|click` (albo `tab` – bez otwierania Alembiku) – dodatkowo ruch
# na komorze `--at=<nr>` (domyślnie 0).
# `--still=levels` – trzy naczynia w toku: 15, 50 i 85%.
# `--still=tiers --tiers=1,0,3` – gotowe naczynia (środek, lewa, prawa) po tylu udanych ponownych destylacjach;
#   b = warzy się w 60%, e = puste.
# `--still=brew` – film: jedna komora warzy w przyspieszeniu do gotowej, najechanie, odbiór.
# `--win=quartz|garnet|onyx|opal` – wynik gotowego naczynia (podstawiony tylko w sondzie), `--still=win` – film: gotowe
# naczynie, najechanie, wydobycie; `--stock=n` – zapas kryształów na start, `--all` – po jednym każdym.
# `--glint=n` – zegary błysków na tabliczkach n razy szybsze (krótki film).
# Użycie: godot --path . res://tests/scenes/alembic_tab_probe.tscn \
#   --write-movie <out>.avi --fixed-fps 30 [-- --motion=reduced] [--locale=pl] [--still=mixed]
extends Node

const MAIN := preload("res://scenes/main/main.tscn")

var _t := 0.0
var _steps: Array = []
var _panel: SidePanelJ4
var _still := ""
var _do := ""
var _at := 0
var _win := ""
var _stock := 1
var _all := false
var _tiers: PackedStringArray = ["1", "0", "2"]
var _rush := false  # przyspieszone warzenie (film)


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "--motion=reduced":
			Settings.reduce_motion = true
		elif a.begins_with("--locale="):
			TranslationServer.set_locale(a.get_slice("=", 1))
		elif a.begins_with("--still="):
			_still = a.get_slice("=", 1)
		elif a.begins_with("--do="):
			_do = a.get_slice("=", 1)
		elif a.begins_with("--win="):
			_win = a.get_slice("=", 1)
		elif a.begins_with("--stock="):
			_stock = int(a.get_slice("=", 1))
		elif a.begins_with("--tiers="):
			_tiers = a.get_slice("=", 1).split(",")
		elif a == "--all":
			_all = true
		elif a.begins_with("--glint="):
			AlembicStore.glint_speed = float(a.get_slice("=", 1))
		elif a.begins_with("--at="):
			_at = int(a.get_slice("=", 1))
	Save.enabled = false
	Settings.persist = false
	add_child(MAIN.instantiate())
	_setup.call_deferred()
	_steps = [
		[0.4, "film"], [1.0, "hover_tab"], [1.6, "click_tab"], [5.0, "hover", "Chamber_0"], [6.2, "click", "Chamber_0"],
		[12.4, "esc"], [13.2, "quit"],
	]
	if _still != "":
		_steps = [[0.8, "click_tab"], [1.6, "still"]]
		var target := "Chamber_%d" % _at
		if _still == "brew":
			_steps = [[0.2, "still"], [0.5, "click_tab"], [1.4, "hover", target], [2.6, "away"], [2.8, "rush"],
				[9.0, "hover", target], [10.6, "click", target], [14.0, "quit"]]
		elif _still == "win":
			_steps = [[0.2, "still"], [0.5, "click_tab"], [1.6, "hover", target], [2.1, "click", target], [2.3, "away"],
				[5.4, "quit"]]
		elif _do == "tab":  # Alembik zamknięty – sam rząd zakładek
			_steps = [[0.2, "still"]]
		elif _do == "store":
			_steps.append([2.2, "hover", "Store_%s" % (_win if _win != "" else "garnet")])
		elif _do != "":
			_steps.append([2.2, "hover", target])
			if _do == "click":
				_steps.append([2.5, "click", target])


func _setup() -> void:
	GameAPI.start_life({"seed": 1})
	Run.sand_ticks = DB.balance.s_to_ticks(3600.0)
	Run.souls = 900


func _process(delta: float) -> void:
	if SceneTransition3D.covering(get_tree()) or Hourglass.is_paused_by(Hourglass.PAUSE_CLOCK_START):
		return  # start piętra: plansza i wlot czasu do licznika
	_t += delta
	if _rush:  # film: cały wsad w ok. 5 s
		var c := Run.survivors.cauldrons[0]
		if c.left_ticks > 1:
			c.left_ticks = maxi(1, c.left_ticks - int(ceilf(float(c.total_ticks) * delta / 5.0)))
	while not _steps.is_empty() and _t >= float(_steps[0][0]):
		_run(_steps.pop_front())


func _run(s: Array) -> void:
	if _panel == null:
		_panel = _find(get_tree().root)
	match str(s[1]):
		"hover_tab":
			_move(_tab_center())
		"click_tab":
			_move(_tab_center())
			_click(_tab_center())
		"hover", "click":
			var n := get_tree().root.find_child(str(s[2]), true, false) as Control
			if n != null:
				var at := n.get_global_rect().get_center()
				_move(at)
				if str(s[1]) == "click":
					_click(at)
			else:
				push_warning("alembic_tab_probe: brak %s" % s[2])
		"away":
			_move(Vector2(700, 420))
		"rush":
			_rush = true
		"esc":
			var k := InputEventAction.new()
			k.action = &"ui_cancel"
			k.pressed = true
			Input.parse_input_event(k)
		"film", "still":
			_make_still()
		"quit":
			get_tree().quit()


func _make_still() -> void:
	var sv := Run.survivors
	if _still == "start":
		return
	if _still == "brew":
		sv.brew(sv.spawn(15))
		return
	if _still == "tiers":
		var spots: Array[int] = []
		for i in _tiers.size():
			spots.append(sv.brew(sv.spawn(15)))
			var c := sv.cauldrons[spots[i]]
			c.left_ticks = int(c.total_ticks * 0.4) if _tiers[i] == "b" else 1
		sv.tick(1)
		for i in _tiers.size():
			if _tiers[i] == "e":
				sv.cauldrons[spots[i]].clear()
			elif _tiers[i] != "b":
				sv.cauldrons[spots[i]].level = int(_tiers[i])
		return
	if _still == "levels":
		for left: float in [0.5, 0.85, 0.15]:  # środek, lewa, prawa
			var c := sv.cauldrons[sv.brew(sv.spawn(15))]
			c.left_ticks = int(c.total_ticks * left)
		return
	if _still != "one":
		sv.brew(sv.spawn(15))
		sv.cauldrons[0].left_ticks = 1
		sv.tick(1)
		if _win != "":
			sv.cauldrons[0].result = StringName(_win)
	var at := sv.brew(sv.spawn(15))
	sv.cauldrons[at].left_ticks = DB.balance.s_to_ticks(100.0)
	Run.crystals = {&"quartz": 2 * _stock, &"garnet": _stock}
	if _all:
		for d: Resource in DB.all(&"crystals"):
			Run.crystals[StringName(str(d.get("id")))] = _stock


func _tab_center() -> Vector2:
	if _panel == null or _panel.tabs() == null or _panel.tabs().button(&"alembic") == null:
		return Vector2.ZERO
	var b := _panel.tabs().button(&"alembic")
	return b.get_global_transform_with_canvas() * (b.arch.get_center() + Vector2(0, 40))


func _move(at: Vector2) -> void:
	var m := InputEventMouseMotion.new()
	m.position = at
	m.global_position = at
	Input.parse_input_event(m)


func _click(at: Vector2) -> void:
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = at
		e.global_position = at
		e.pressed = down
		Input.parse_input_event(e)


func _find(n: Node) -> SidePanelJ4:
	if n is SidePanelJ4:
		return n
	for c in n.get_children():
		var r := _find(c)
		if r != null:
			return r
	return null
