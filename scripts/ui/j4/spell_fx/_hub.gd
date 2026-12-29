# Dyspozytor efektów zaklęć automatu bitewnego (25.12.2026). Skrypt zaklęcia: scripts/ui/j4/spell_fx/<spell_id>.gd
# (`func play(ctx) -> void`, dziedziczy po RefCounted), taśmy i liczby: data/spell_fx/<spell_id>.json. Bez rejestru –
# liczy się sama nazwa pliku; brak skryptu = zostaje dotychczasowy pokaz (rozbłysk wnęki, nazwa pod licznikiem fal).
# * Logika rzuca zaklęcie w chwili pociągnięcia; efekt rusza dopiero, gdy bębny staną i symbole dolecą do komór
#   (razem z rozbłyskiem wnęki). Nowe pociągnięcie od razu puszcza to, co jeszcze czekało.
# * Zabici zaklęciem stoją na pierścieniach (WallView.keep) do chwili ctx.impact(), a następni czekają z wejściem.
# * _pull.gd – przy każdym pociągnięciu w trybie bitewnym; _screen.gd – ekran bębnów przy każdym rzuconym zaklęciu.
#   Ten sam kontrakt; nowe pociągnięcie kończy poprzednie _pull.
# * Czytelność (26.12.2026): poświaty pól i lecące kopie idą POD symbolami bębnów (_syms), tarcza i fale POD pułapkami
#   (_low), a gdy kilka pułapek odpala umiejętności naraz, plansza zaklęcia przygasa do CROWD_ALPHA.
# * Efekt na całą salę: scripts/ui/skill_screen_fx.gd (27.12.2026); „Ogranicz ruch” – tylko on i ekran bębnów.
# Nic nie liczy i niczego nie wstrzymuje w logice. Koniec życia i początek nowego czyszczą wszystko.
extends Control

## Nigdy nie pada: czeka na nią skrypt pokazu, który już skończono (_ctx.wait).
@warning_ignore("unused_signal")
signal never

const CTX := preload("res://scripts/ui/j4/spell_fx/_ctx.gd")
const HALL_SMOKE := preload("res://scripts/ui/j4/spell_fx/_hall_smoke.gd")
const HALL_BONDS := preload("res://scripts/ui/j4/spell_fx/_hall_bonds.gd")
const HALL_BOMB := preload("res://scripts/ui/j4/spell_fx/_hall_bomb.gd")
const SKILL_SCREEN := preload("res://scripts/ui/skill_screen_fx.gd")
const PULL := "_pull"
const SCREEN := "_screen"
const STAGGER_S := 0.35  # kolejne zaklęcia tego samego kręcenia
const LATE_S := 1.5  # zapas, po którym zaklęcie rusza mimo zajętych bębnów
const MAX_S := 8.0  # efekt, który się nie skończył, znika
const CROWD_S := 1.6  # tyle po odpaleniu umiejętności pułapki sala jest „zajęta”
const CROWD_N := 2  # od tylu pułapek naraz
const CROWD_ALPHA := 0.75
const CROWD_FADE := 5.0  # zmiana krycia na sekundę
const FEET_BAND := 60.0  # px poniżej linii stóp w pasie `ground`

var panel_node: SidePanelJ4
var floor_view: FloorView
var wall: WallView
var skin: BattleSkin
var smoke := HALL_SMOKE.new()  # zielony dym na sali (trwa dłużej niż pokaz)
var bonds := HALL_BONDS.new()  # szarpaniny i łańcuchy przez cały czas zaklęcia
var bomb := HALL_BOMB.new()  # bomba zegarowa od lądowania do osmalonej posadzki
var screen := SKILL_SCREEN.new()  # efekt umiejętności na całą salę
## Katalogi (sonda i testy podstawiają własne).
var script_dir := "res://scripts/ui/j4/spell_fx/"
var data_dir := "res://data/spell_fx/"

var _low := _make_layer("SpellGround")
var _board := _make_layer("SpellBoard")
var _panel := _make_layer("SpellPanel")
var _syms := _make_layer("SpellSymbols")
var _sky := _make_layer("SpellSky")
var _wait: Array[Dictionary] = []  # zaklęcia czekające na bębny: {payload, shot, at}
var _shot := {}  # cele i siatka z chwili pociągnięcia
var _to_cast := 0
var _wait_t := 0.0
var _crowd := {}  # id pułapki → s od odpalenia umiejętności
var _runs: Array[Dictionary] = []  # {name, ctx, fx, t, done}
var _dying: Array[int] = []  # zabici przez zaklęcia bieżącego kręcenia


## Posadzka idzie do FloorView (nad znaki, pod bossa i pułapki), plansza do PlayField pod `under`, reszta nad panel.
static func attach(cellar: Control, under: Node, above: Node, to: SidePanelJ4, f: FloorView, w: WallView) -> Control:
	var h: Control = (load("res://scripts/ui/j4/spell_fx/_hub.gd") as GDScript).new()
	h.panel_node = to
	h.floor_view = f
	h.wall = w
	under.get_parent().add_child(h._board)
	under.get_parent().move_child(h._board, under.get_index())
	f.add_child(h._low)
	f.move_child(h._low, f.decal_layer().get_index() + 1)
	cellar.add_child(h)
	cellar.move_child(h, above.get_index() + 1)
	return h


func _init() -> void:
	name = "SpellFxHub"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_panel)
	add_child(_syms)
	add_child(_sky)
	_syms.draw.connect(_draw_symbols)
	smoke.hub = self
	add_child(smoke)
	bonds.hub = self
	add_child(bonds)
	bomb.hub = self
	add_child(bomb)
	screen.hub = self
	add_child(screen)


func _ready() -> void:
	skin = panel_node.get_node_or_null(^"BattleSkin") as BattleSkin
	EventBus.battle_reels_spun.connect(_on_spun)
	EventBus.action.connect(_on_action)
	EventBus.enemy_killed.connect(_on_killed)
	EventBus.spell_cast.connect(_on_cast)
	EventBus.trap_ability_cast.connect(func(p: Dictionary) -> void: _crowd[int(p["machine"])] = 0.0)
	for s: Signal in [EventBus.life_started, EventBus.life_ended, EventBus.run_loaded]:
		s.connect(func(_p: Dictionary) -> void: clear())


func _exit_tree() -> void:
	for r in _runs:
		(r["ctx"] as CTX).dead = true


static func _make_layer(n: String) -> Control:
	var c := Control.new()
	c.name = n
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	return c


## Trwające efekty (nazwy skryptów) – sonda, testy.
func running() -> Array[String]:
	var out: Array[String] = []
	for r in _runs:
		out.append(str(r["name"]))
	return out


func has_fx(id: String) -> bool:
	return ResourceLoader.exists(script_dir + id + ".gd")


func clear() -> void:
	_crowd.clear()
	_wait.clear()
	_dying.clear()
	_to_cast = 0
	screen.clear()
	for r in _runs.duplicate():
		_finish(r)
	wall.keep = {}
	if skin != null and skin.battle != null:
		skin.battle.pay_sand()


# --- zdarzenia -------------------------------------------------------------------------------------------------

## Przychodzi przed ciosami zaklęć – cele stoją jeszcze na miejscach.
func _on_spun(p: Dictionary) -> void:
	_flush()
	_to_cast = (p.get("spells", []) as Array).size()
	_dying = []
	_wait_t = 0.0
	_shot = {"targets": _targets(), "grid": p.get("grid", [])}
	for r in _runs.duplicate():
		if r["name"] == PULL:
			_finish(r)
	_start(PULL, _context("", p, _shot))


## Gracz rzuca gotowe zaklęcie (akcja battle_cast; zdarzenie przychodzi przed ciosem): bez bębnów, ale figury tak
## samo czekają na uderzenie.
func _on_action(p: Dictionary) -> void:
	if str(p["id"]) != String(BattleReelSystem.BattleTrigger.ACTION) or not bool(p["ok"]):
		return
	_to_cast = 1
	_dying = []
	_wait_t = 0.0
	_shot = {"targets": _targets(), "grid": []}


## Tylko ciosy zaklęć tego kręcenia (między battle_reels_spun a ostatnim spell_cast); figura czeka na uderzenie.
func _on_killed(p: Dictionary) -> void:
	if _to_cast <= 0 or Settings.reduce_motion:
		return
	var vid := int(p.get("victim", -1))
	_dying.append(vid)
	wall.keep[vid] = true


func _on_cast(p: Dictionary) -> void:
	if _to_cast <= 0:  # rzucone poza kręceniem (sonda)
		_shot = {"targets": _targets(), "grid": []}
		_dying = []
	_to_cast = maxi(0, _to_cast - 1)
	_wait.append({"payload": p, "shot": _shot, "dying": _dying})
	_dying = []
	if _gives_sand(str(p["id"])):
		skin.battle.late_sand = true
	if str(p.get("trigger", "")) == BattleReelSystem.BattleTrigger.BY_MANUAL:  # klik gracza nie czeka na bębny
		_flush()


## Zaklęcie dolewa czas i ma własny pokaz – licznik zegara skacze dopiero w jego klatce uderzenia.
func _gives_sand(id: String) -> bool:
	if Settings.reduce_motion or skin == null or skin.battle == null or not has_fx(id):
		return false
	return str(DB.balance.get_value("battle_reels.spells.%s.effect.type" % id, "")) == "add_sand_instant"


func _process(delta: float) -> void:
	_step_crowd(delta)
	_place_low()
	_syms.queue_redraw()
	_wait_t += delta
	var grid := panel_node.reels()
	var busy := grid != null and grid.busy() or skin != null and skin.gathering()
	if not _wait.is_empty() and (not busy or _wait_t > PhaseSpellHold.reel_s() + LATE_S):
		_flush()
	for r in _runs.duplicate():
		r["t"] = float(r["t"]) + delta
		var ctx: CTX = r["ctx"]
		if bool(r["done"]) and ctx.live <= 0 or float(r["t"]) > MAX_S and not ctx.endless:
			_finish(r)


## Kilka umiejętności pułapek naraz – efekty zaklęć na planszy przygasają, żeby stwory i paski życia było widać.
func _step_crowd(delta: float) -> void:
	for id: int in _crowd.keys():
		_crowd[id] = float(_crowd[id]) + delta
		if float(_crowd[id]) > CROWD_S:
			_crowd.erase(id)
	_board.modulate.a = move_toward(_board.modulate.a, CROWD_ALPHA if _crowd.size() >= CROWD_N else 1.0,
		CROWD_FADE * delta)


## Warstwa posadzki siedzi w świecie, a efekty liczą w px ekranu – dosuwa ją do układu huba (wstrząs, inne proporcje).
func _place_low() -> void:
	var t := floor_view.get_global_transform().affine_inverse() * get_global_transform()
	_low.position = t.origin
	_low.scale = t.get_scale()


## Symbole stojących bębnów jeszcze raz, nad poświatą zaklęcia i kopiami w locie.
func _draw_symbols() -> void:
	var grid := panel_node.reels()
	if _runs.is_empty() or grid == null or grid.busy() or skin == null or not skin.shown() or skin.morphing():
		return
	for i in ReelGrid.COLS * ReelGrid.ROWS:
		grid.draw_symbol(_syms, i, _point(grid, grid.cell_center(i)))


func _flush() -> void:
	var list := _wait.duplicate()
	_wait.clear()
	for i in list.size():
		var w: Dictionary = list[i]
		var p: Dictionary = w["payload"]
		var ctx := _context(str(p["id"]), p, w["shot"])
		for t in ctx.targets:
			t["dies"] = int(t["id"]) in w["dying"]
		ctx.impacted.connect(_let_go.bind(w["dying"]), CONNECT_ONE_SHOT)
		if _gives_sand(ctx.id):
			ctx.impacted.connect(skin.battle.pay_sand, CONNECT_ONE_SHOT)
		_cast(ctx, 0.0 if Settings.reduce_motion else STAGGER_S * i)


func _let_go(ids: Array) -> void:
	for vid: int in ids:
		wall.keep.erase(vid)


func _cast(ctx: CTX, delay: float) -> void:
	if delay > 0.0:
		await get_tree().create_timer(delay).timeout
	var scr := _context(ctx.id, ctx.payload, {"targets": ctx.targets})
	scr.hit_cells = ctx.hit_cells  # siatka z chwili rzutu, nie z następnego pociągnięcia
	scr.main = ctx
	_start(SCREEN, scr)
	screen.play(ctx)
	if ctx.still and not SKILL_SCREEN.config(ctx.id).is_empty() or not _start(ctx.id, ctx):
		ctx.impact()


# --- pokaz -----------------------------------------------------------------------------------------------------

func _start(script: String, ctx: CTX) -> bool:
	if not has_fx(script):
		return false
	var src := load(script_dir + script + ".gd") as GDScript
	if src == null or not src.can_instantiate():
		push_warning("spell_fx: %s.gd się nie wczytuje" % script)
		return false
	ctx.cfg = _config(script)
	_place_low()
	var run := {"name": script, "ctx": ctx, "fx": src.new(), "t": 0.0, "done": false}
	_runs.append(run)
	_play(run)
	return true


func _play(run: Dictionary) -> void:
	@warning_ignore("redundant_await")
	await run["fx"].play(run["ctx"])
	run["done"] = true


func _finish(run: Dictionary) -> void:
	_runs.erase(run)
	var ctx: CTX = run["ctx"]
	ctx.dead = true
	ctx.impact()
	for n: Variant in ctx.owned:
		if is_instance_valid(n):
			(n as Node).queue_free()
	ctx.owned.clear()


func _config(script: String) -> Dictionary:
	var path := data_dir + script + ".json"
	if not FileAccess.file_exists(path):
		return {}
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if d is Dictionary:
		return d
	push_warning("spell_fx: nieczytelny %s" % path)
	return {}


# --- kontekst --------------------------------------------------------------------------------------------------

## Samo pole gry i pas stworów (bez celów i bębnów).
func field_box() -> CTX:
	var c := CTX.new()
	c.panel_rect = _box(panel_node, Rect2(Vector2.ZERO, panel_node.size))
	c.field = Rect2(0, 0, c.panel_rect.position.x, size.y)
	var lane := _box(wall, WallView.lane())
	c.ground = lane.grow_individual(0, 0, 0, maxf(0.0, FEET_BAND - lane.size.y)).intersection(c.field)
	return c


func _context(id: String, p: Dictionary, shot: Dictionary) -> CTX:
	var c := field_box()
	c.hub = self
	c.id = id
	c.payload = p
	c.count = int(p.get("count", 1))
	c.overload = bool(p.get("overload", false))
	c.applied = bool(p.get("applied", true))
	c.duration_s = float(p.get("duration_s", 0.0))
	c.still = Settings.reduce_motion
	c.low = _low
	c.board = _board
	c.panel = _panel
	c.sky = _sky
	var grid := panel_node.reels()
	if grid != null:
		c.reels = _box(grid, grid.grid_rect())
		var syms: Array = shot.get("grid", [])
		for i in ReelGrid.COLS * ReelGrid.ROWS:
			c.cells.append(_box(grid, grid.cell_rect(i)))
			if i < syms.size() and id != "" and BattleReelSystem._spell_of(str(syms[i])) == id:
				c.hit_cells.append(i)
	c.chamber = _point(skin, skin.niche_center(id)) if skin != null else c.reels.get_center()
	var lv := panel_node.lever()
	if lv != null:
		c.lever = _box(lv, Rect2(Vector2.ZERO, lv.size)).get_center()
	for t: Dictionary in shot.get("targets", []):
		c.targets.append(t.duplicate())
	c.traps = _traps()
	return c


func _targets() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for vid in wall.victim_ids():
		var r := wall.victim_box(vid)
		if not r.has_area() or wall.keep.has(vid):
			continue
		var b := _box(wall, r)
		out.append({"id": vid, "rect": b, "chest": b.position + b.size * Vector2(0.5, 1.0 - TrapFx.CHEST),
			"feet": Vector2(b.get_center().x, b.end.y), "boss": wall.is_boss(vid), "dies": false})
	return out


func _traps() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for m: MachineSystem.MachineInst in Run.machines.instances:
		var v := floor_view.view(m.id)
		if v == null:
			continue
		var art := v.art_node()
		var b := _box(art, Rect2(Vector2.ZERO, art.size))
		out.append({"id": m.id, "def": str(m.def_id), "rect": b, "center": b.get_center(),
			"feet": _point(v, MachineView.V6_BASE), "muzzle": _point(v.get_parent() as Control, v.muzzle_point())})
	return out


func _point(from: Control, p: Vector2) -> Vector2:
	return get_global_transform().affine_inverse() * (from.get_global_transform() * p)


func _box(from: Control, r: Rect2) -> Rect2:
	return get_global_transform().affine_inverse() * (from.get_global_transform() * r)
