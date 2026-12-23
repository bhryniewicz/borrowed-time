# Sonda „Gorącej serii” (ReelHotView, dopisek w ReelWinBoard): Hazardzista, prawdziwe pociągnięcia z dobranym
# ziarnem strumienia automatu (nic nie jest wstrzykiwane – UI dostaje zwykły payload `reels_spun`).
# `--plan=` – kolejne wyniki po przecinku: `blood` / `soul` (dokładnie jedna linia tego symbolu), `blood2` (dwie linie),
# `dud` (pudło bez „prawie trafione”), `near` (pudło z „prawie trafione”),
# `bonus` (wejście do maszyny bonusowej – tylko na końcu planu). `--tail=S` – ile s po ostatnim pokazie.
# `--main` – cała gra zamiast panelu na pustym tle, `--rm` – „Ogranicz ruch”, `--lang=pl|en`.
# Na stdout `PULL <i> <wynik> frame <klatka>` i `SHOWN …` (koniec pokazu).
# Użycie: xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --path . \
#   res://tests/scenes/hot_streak_probe.tscn --write-movie <out>.avi --fixed-fps 60 -- --plan=blood,soul,blood,dud
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
const SEEDS := 200000
const START_S := 1.0
const GAP_S := 1.0

var _plan: PackedStringArray = ["blood", "soul", "blood", "soul", "blood2", "blood", "dud"]
var _tail := 3.4
var _i := 0
var _wait := START_S
var _panel: SidePanelJ4
var _frame := 0


func _ready() -> void:
	var main := false
	var lang := "pl"
	for a in OS.get_cmdline_user_args():
		var v := a.get_slice("=", 1)
		if a.begins_with("--plan="):
			_plan = v.split(",", false)
		elif a.begins_with("--tail="):
			_tail = float(v)
		elif a.begins_with("--lang="):
			lang = v
		elif a == "--main":
			main = true
		elif a == "--rm":
			Settings.reduce_motion = true
	TranslationServer.set_locale(lang)
	Save.enabled = false
	Settings.persist = false
	GameAPI.allow_locked = true
	if main:
		add_child(MAIN.instantiate())
	else:
		_bare()
	_begin.call_deferred()


func _bare() -> void:
	var bg := ColorRect.new()
	bg.color = Pal.VOID_DEEP
	bg.size = Vector2(1920, 1080)
	add_child(bg)
	var p := SidePanelJ4.new()
	p.size = Vector2(SidePanelJ4.frame_width(), 1080)
	p.position = Vector2(1920.0 - p.size.x, 0)
	add_child(p)
	var board := ReelWinBoard.new()
	board.panel = p
	add_child(board)


func _begin() -> void:
	GameAPI.start_life({"seed": 1, "character": &"gambler"})
	Run.sand_ticks = DB.balance.s_to_ticks(600.0)
	_panel = find_children("*", "SidePanelJ4", true, false)[0] as SidePanelJ4


func _process(delta: float) -> void:
	_frame += 1
	if _panel == null or _panel.reels().busy():
		return
	_wait -= delta
	if _wait > 0.0:
		return
	if _i >= _plan.size():
		get_tree().quit()
		return
	print("SHOWN %s frame %d" % [_panel.hot_view().look(), _frame])
	_aim(_plan[_i])
	print("PULL %d %s frame %d" % [_i, _plan[_i], _frame])
	GameAPI.decide({"id": "pull_lever"})
	_i += 1
	_wait = GAP_S if _i < _plan.size() else _tail


## Ustawia strumień automatu na ziarno, z którego wypadnie `want`.
func _aim(want: String) -> void:
	var st := Rng.stream(ReelSystem.STREAM)
	for s in range(1 + _i * 1000, SEEDS):
		st.seed = s
		if _fits(_draw(), want):
			st.seed = s
			return
	push_error("hot_streak_probe: brak %s" % want)


func _draw() -> Array[String]:
	var g: Array[String] = []
	for _k in ReelSystem.cols() * ReelSystem.rows():
		g.append(str(Rng.pick_weighted(ReelSystem.STREAM, Run.reels.symbol_ids(), Run.reels.symbol_weights())))
	return g


func _fits(g: Array[String], want: String) -> bool:
	var wins: Array = Run.reels.wins_for(g)
	var near := not ReelNearMiss.from_payload({"grid": g}).is_empty()
	if not ControllerVisit.cells_in(g, ReelSystem.cols()).is_empty():
		return false
	if want == "bonus":
		return Run.reels.bonus_triggered_by(wins)
	if want == "dud" or want == "near":
		return wins.is_empty() and near == (want == "near")
	return not near and wins.size() == maxi(1, int(want.right(1))) \
		and wins.all(func(w: Dictionary) -> bool: return str(w["sym"]) == want.rstrip("0123456789"))
