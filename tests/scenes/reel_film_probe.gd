# Sonda filmu automatu – całość (Grafik, 16.12.2026): prawdziwa gra (main.tscn), sztuczny kursor klika gałkę wajchy
# (wstrzyknięte zdarzenia myszy – ten sam kod co prawdziwy klik). `--plan=a,b,c` – numery pociągnięć pokazanych na
# filmie (zwykłe i bonusowe – ta sama wajcha); pociągnięcia pomiędzy sonda przewija prawdziwym GameAPI.decide
# pull_lever z chwilowo włączonym „Ogranicz ruch” (jak reel_spin_probe). Przed kolejnym kliknięciem czeka, aż wajcha
# jest wolna, a maszyna bonusowa w spoczynku albo gotowa na spin (wtedy jeszcze `--wait` s pętli oczekiwania).
# Po ostatnim pociągnięciu czeka na powrót zwykłej maszyny. Wyniki PRAWDZIWE (seed życia), poza `--inject=jackpot_line`
# (jak reel_bonus_probe – podmiana payloadu spinu bonusowego tylko w sondzie, na filmik `_pokaz`).
# Na stdout `MARK <nazwa> <klatka>` (klatka filmu) – chwile do cięcia klipów; `--lang=pl|en`, `--rm`.
# Wybór losu Ocalonego (ReelSurvivorChoice, 17.12.2026): gdy papirusy są otwarte, kursor jedzie nad kolejne papirusy
# (najechanie) i klika `--pick=executioner|confessor|alembic` (domyślnie confessor); przy przewijaniu pociągnięć
# zaległych Ocalonych wybiera pierwsza dostępna opcja (GameAPI.decide reels_survivor_pick).
# `--override=ścieżka=wartość` (wiele razy; wartość JSON) – DB.balance.override przed startem życia, np. częstszy
# wild: --override=reels.symbols.wild.weight=40 (wyniki dalej prawdziwe z seeda, tylko inny worek).
# Użycie: xvfb-run -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --path . \
#   res://tests/scenes/reel_film_probe.tscn --write-movie <out>.avi --fixed-fps 60 -- --seed=1812 --plan=1,11,61,62
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
const BONUS_PROBE := preload("res://tests/scenes/reel_bonus_probe.gd")
const FIRST_WAIT_S := 1.0
const AFTER_S := 0.6
const MOVE_S := 0.6
const CLICK_S := 0.12
const END_S := 1.2
const REST := Vector2(1240, 640)
## kolejność papirusów (cele akcji reels_survivor_pick z logiki: Kat, Spowiednik, Alembik)
const ROLES: Array[String] = ["executioner", "confessor", "alembic"]

var _seed := 1
var _plan: Array[int] = []
var _plan_i := 0
var _wait_s := 1.5
## `--skip=S` – pomijanie pokazu: kursor rusza do wajchy S s po starcie pokazu zwykłej wygranej (ReelGrid.skippable),
## bez czekania na koniec pokazu (-1 – czeka jak dotąd)
var _skip_s := -1.0
var _inject := ""
var _lever: ReelLever
var _reels: ReelGrid
var _bonus: ReelBonus
var _cursor: Node2D
var _phase := 0  # 0 czekanie, 1 dojazd, 2 klik, 3 powrót kursora, 4 koniec
var _t := 0.0
var _from := REST
var _last_state := -1
var _was_busy := false
var _helper: Node
var _choice: ReelSurvivorChoice
var _pick := "confessor"
var _hover_i := 0


func _ready() -> void:
	var lang := "en"
	for a in OS.get_cmdline_user_args():
		var v := a.get_slice("=", 1)
		if a.begins_with("--seed="):
			_seed = int(v)
		elif a.begins_with("--plan="):
			for x in v.split(",", false):
				_plan.append(int(x))
		elif a.begins_with("--wait="):
			_wait_s = float(v)
		elif a.begins_with("--skip="):
			_skip_s = float(v)
		elif a.begins_with("--inject="):
			_inject = v
		elif a.begins_with("--lang="):
			lang = v
		elif a.begins_with("--pick="):
			_pick = v
		elif a == "--rm":
			Settings.reduce_motion = true
		elif a.begins_with("--trial-layout="):  # układ planszy Próby (TrialTitle.IDS), domyślnie „inter”
			ReelBonusBanner.layout_id = v
		elif a.begins_with("--override="):  # balans w pamięci, np. --override=reels.symbols.wild.weight=40
			var kv := a.trim_prefix("--override=")
			var parsed: Variant = JSON.parse_string(kv.get_slice("=", 1))
			DB.balance.override(kv.get_slice("=", 0), parsed if parsed != null else kv.get_slice("=", 1))
	TranslationServer.set_locale(lang)
	(load("res://scripts/systems/tutorial_system.gd") as GDScript).set(&"modal_enabled", false)
	Save.enabled = false
	Settings.persist = false
	if _inject != "":  # podmiana payloadu – kod sondy bonusu (przed main.tscn, żeby zobaczyć payload przed UI)
		_helper = BONUS_PROBE.new()
		_helper.set(&"_inject", _inject)
		EventBus.reels_bonus_spun.connect(Callable(_helper, &"_on_bonus_spun"))
	EventBus.reels_spun.connect(func(p: Dictionary) -> void:
		if not Settings.reduce_motion:
			print("reel_film_probe: spin %d tier %d wins %s total %s bonus %s" % [int(p.get("spin_n", 0)),
				int(p.get("tier", 0)), (p.get("wins", []) as Array).map(func(w: Dictionary) -> String:
					return "%s/%d/g%d" % [w.get("sym", ""), int(w.get("line", -1)), int(w.get("grade", 0))]),
				p.get("total", {}), p.get("bonus_triggered", false)]))
	EventBus.reels_bonus_spun.connect(func(p: Dictionary) -> void:
		print("reel_film_probe: bonus prizes %s total %s" % [(p.get("prizes", []) as Array).map(
			func(x: Dictionary) -> String: return "%s/%d" % [x.get("sym", ""), int(x.get("line", -1))]),
			p.get("total", {})]))
	add_child(MAIN.instantiate())
	var layer := CanvasLayer.new()
	layer.layer = 120
	add_child(layer)
	_cursor = Node2D.new()
	_cursor.position = REST
	_cursor.draw.connect(_draw_cursor)
	layer.add_child(_cursor)
	_setup.call_deferred()


func _exit_tree() -> void:
	if _helper != null:
		_helper.free()


func _setup() -> void:
	GameAPI.start_life({"seed": _seed})
	for a in GameAPI.available_actions():
		if a["id"] == &"skip_tutorial" and bool(a.get("enabled", false)):
			GameAPI.decide({"id": "skip_tutorial", "params": a.get("params", {})})


func _mark(n: String) -> void:
	print("MARK %s %d" % [n, Engine.get_frames_drawn()])


func _process(delta: float) -> void:
	if Engine.get_process_frames() % 10 == 0:
		for n in find_children("*", "Control", true, false):
			if n is TutorialHint:
				(n as CanvasItem).visible = false
	if _lever == null:
		for n in get_tree().get_nodes_in_group(&"hint_lever"):
			_lever = n as ReelLever
		if _lever != null:
			_reels = _lever.get_parent().find_child("Reels", false, false) as ReelGrid
			_bonus = _lever.get_parent().find_child("ReelBonus", false, false) as ReelBonus
			_choice = _lever.get_parent().find_child("ReelSurvivorChoice", true, false) as ReelSurvivorChoice
		return
	if _choice != null and _choice.state == ReelSurvivorChoice.St.OPEN and _phase == 0:
		_mark("choice_open")
		_hover_i = 0
		_from = _cursor.position
		_next(5)
	if _bonus != null and int(_bonus.state) != _last_state:
		_last_state = int(_bonus.state)
		_mark("state_%s" % ReelBonus.St.keys()[_last_state])
	var busy := _busy()
	if busy != _was_busy:
		_was_busy = busy
		_mark("busy" if busy else "free")
	_t += delta
	match _phase:
		0:
			if busy:
				_t = 0.0
				return
			var need := FIRST_WAIT_S if _plan_i == 0 else AFTER_S
			if _skipping():
				need = 0.0
			if _bonus != null and _bonus.state == ReelBonus.St.WAIT:
				need = _wait_s
			if _t < need:
				return
			if _plan_i >= _plan.size():
				_mark("end")
				_next(4)
				return
			_skip_to(_plan[_plan_i] - 1)
			_plan_i += 1
			_from = _cursor.position
			_next(1)
		1:
			var x := clampf(_t / MOVE_S, 0.0, 1.0)
			_move(_from.lerp(_target(), 1.0 - pow(1.0 - x, 3.0)))
			if x >= 1.0:
				_click(true)
				_mark("click_%d" % _plan[_plan_i - 1])
				_next(2)
		2:
			if _t >= CLICK_S:
				_click(false)
				_next(3)
		3:
			var x2 := clampf(_t / MOVE_S, 0.0, 1.0)
			_move(_target().lerp(REST, x2 * x2))
			if x2 >= 1.0:
				_next(0)
		4:
			if _t >= END_S and (_choice == null or _choice.state == ReelSurvivorChoice.St.HIDDEN):
				get_tree().quit()
		5:  # najechanie po kolei na papirusy, potem wybrany
			var order := _hover_order()
			var x3 := clampf(_t / MOVE_S, 0.0, 1.0)
			_move(_from.lerp(_scroll_at(order[_hover_i]), 1.0 - pow(1.0 - x3, 3.0)))
			if _t >= MOVE_S + 0.55:
				_hover_i += 1
				_from = _cursor.position
				_t = 0.0
				if _hover_i >= order.size():
					_click(true)
					_mark("pick_%s" % _pick)
					_next(6)
		6:
			if _t >= CLICK_S:
				_click(false)
				_from = _cursor.position
				_next(7)
		7:
			var x4 := clampf(_t / MOVE_S, 0.0, 1.0)
			_move(_from.lerp(REST, x4 * x4))
			if x4 >= 1.0:
				_next(0)
	_cursor.queue_redraw()


## Maszyna zajęta: wajcha w ruchu / zablokowana, bębny grają, maszyna bonusowa w przemianie, spinie albo powrocie.
func _busy() -> bool:
	if _choice != null and _choice.state != ReelSurvivorChoice.St.HIDDEN:
		return _phase == 0 and _choice.state != ReelSurvivorChoice.St.OPEN
	if _lever.is_moving() or _lever.busy or (_reels != null and _reels.busy() and not _skipping()):
		return true
	return _bonus != null and _bonus.state != ReelBonus.St.IDLE and _bonus.state != ReelBonus.St.WAIT


func _skipping() -> bool:
	if _skip_s < 0.0 or _reels == null or not _reels.skippable():
		return false
	var p := _reels.play()
	return _reels.play_time() >= float(p.shows[0]["t0"]) + _skip_s


func _skip_to(done: int) -> void:
	var rm := Settings.reduce_motion
	Settings.reduce_motion = true
	var guard := 0
	while _spin_count() < done and guard < 500:
		guard += 1
		var ok := false
		for a in GameAPI.available_actions():
			if a["id"] == &"pull_lever" and bool(a.get("enabled", false)):
				GameAPI.decide({"id": "pull_lever", "params": a.get("params", {})})
				ok = true
		if not ok:
			for a in GameAPI.available_actions():
				if a["id"] == &"reels_survivor_pick" and bool(a.get("enabled", false)):
					GameAPI.decide({"id": "reels_survivor_pick", "params": a.get("params", {})})
					ok = true
					break
		if not ok:
			push_warning("reel_film_probe: pull_lever niedostępne – plan przerwany")
			break
	if _reels != null and guard > 0:  # przewinięte pociągnięcia – bez ich pokazu (bieżący pokaz zostaje: --skip)
		_reels.skip_play()
	Settings.reduce_motion = rm


func _spin_count() -> int:
	return int((Run.snapshot().get("reels", {}) as Dictionary).get("spins", 0)) if Run.is_alive else 0


func _next(p: int) -> void:
	_phase = p
	_t = 0.0


func _target() -> Vector2:
	return _lever.get_global_transform_with_canvas() * (SidePanelSlots.rect("lever_knob_c").position
		- SidePanelSlots.rect("lever").position)


func _move(p: Vector2) -> void:
	_cursor.position = p
	var e := InputEventMouseMotion.new()
	e.position = p
	e.global_position = p
	Input.parse_input_event(e)


func _click(down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = _cursor.position
	e.global_position = _cursor.position
	Input.parse_input_event(e)


func _draw_cursor() -> void:
	var d := Vector2(2, 2) if _phase == 2 else Vector2.ZERO
	var pts := PackedVector2Array([Vector2(0, 0), Vector2(0, 30), Vector2(8, 23), Vector2(13, 34), Vector2(18, 32),
		Vector2(13, 21), Vector2(23, 21)])
	var outer := PackedVector2Array()
	for p in pts:
		outer.append(p + d)
	var g := Geometry2D.offset_polygon(outer, 3.0)
	_cursor.draw_colored_polygon(g[0] if not g.is_empty() else outer, Pal.INK)
	_cursor.draw_colored_polygon(outer, Pal.BONE)


## Kolejność najechań: papirusy od lewej, na końcu wybrany (`--pick`).
func _hover_order() -> Array[int]:
	var out: Array[int] = []
	var want := -1
	for i in ROLES.size():
		if ROLES[i] == _pick:
			want = i
		else:
			out.append(i)
	out.append(maxi(want, 0))
	return out


func _scroll_at(i: int) -> Vector2:
	for n in _choice.find_children("Scroll_*", "ReelScroll", true, false):
		var sc := n as ReelScroll
		if sc.role == ROLES[i]:
			return sc.get_global_transform_with_canvas() * (sc.size * Vector2(0.5, 0.45))
	return REST
