# Dyspozytor wyglądu umiejętności bossów (28.12.2026). Boss <id> = scripts/ui/boss_fx/<id>.gd: węzeł (Control/Node2D,
# bez class_name) z metodami `setup(layer)` i `update(snapshot)`; brak pliku = boss bez efektów. Bez rejestru.
# `layer` = ten węzeł: układ świata Piwnicy, nad stworami. Z niego skrypt bierze też (i sam po sobie sprząta w
# _exit_tree): `under` – posadzka pod Maszynami, `figures` – warstwa stworów i Maszyn (kolejność wg position.y =
# stopy), `hud` – PhaseHud (układ pola, pasek bossa `hud.boss`), `wall`, `floor_view`, `boss()` – figura.
# `snapshot` = cały Run.snapshot(); umiejętność: snapshot.phase.boss.ability. Skrypt żyje od zapowiedzi przed PLAY,
# dopóki wpis ma tego bossa i AFTER_S po walce. Tylko czyta. Zapowiedź przed PLAY dla wszystkich bossów: _preview.gd.
extends Control

const DIR := "res://scripts/ui/boss_fx/%s.gd"
const TOLD := preload("res://scripts/ui/boss_fx/_told.gd")
const PREVIEW := "res://scripts/ui/boss_fx/_preview.gd"
const BOSS_NEAR := 24.0
const HOLD := preload("res://scripts/ui/boss_fx/_hold.gd")
const AFTER_S := 2.0  # po walce resztki efektów jeszcze dogrywają

var floor_view: FloorView
var wall: WallView
var hud: PhaseHud
var under := Control.new()
var figures: Control
var told := TOLD.new()  # zdanie zapowiedzi: `told.say(…)` co klatkę, gdy trwa

var _id := ""
var _fx: Node
var _preview: Control
var _left := 0.0


static func attach(world: Control, p_floor: FloorView, p_wall: WallView, p_hud: PhaseHud) -> Control:
	var h: Control = (load("res://scripts/ui/boss_fx/_hub.gd") as GDScript).new()
	h.floor_view = p_floor
	h.wall = p_wall
	h.hud = p_hud
	h.figures = p_floor.figure_layer()
	world.add_child(h)
	p_floor.add_child(h.under)
	p_floor.move_child(h.under, p_floor.decal_layer().get_index() + 1)
	return h


func _init() -> void:
	name = "BossFx"
	under.name = "BossFxUnder"
	for c: Control in [self, under]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.size = TrapFx.AREA  # węzeł bez rozmiaru wypada z rysowania pod FieldClip


func _ready() -> void:
	told.hub = self
	hud.add_child(told)
	hud.add_child(HOLD.make(told))
	if ResourceLoader.exists(PREVIEW):
		_preview = (load(PREVIEW) as GDScript).new()
		hud.add_child(_preview)
		_preview.call(&"setup", self)
	for s: Signal in [EventBus.life_started, EventBus.life_ended, EventBus.run_loaded]:
		s.connect(func(_p: Dictionary) -> void: clear())


func boss() -> BossFigure:
	return get_tree().get_first_node_in_group(BossFigure.GROUP) as BossFigure


## Znak w `at` (układ świata) wypada na bossie: spokojne znaki przy wejściach wtedy znikają.
func on_boss(at: Vector2) -> bool:
	var fig := boss()
	return fig != null and fig.visible and fig.box().grow(BOSS_NEAR).has_point(at)


## Tabliczki u góry pola (układ świata), którym znaki przy wejściach schodzą z drogi: zdanie zapowiedzi w walce i pasek
## zapowiedzi przed PLAY.
func boards() -> Array[Rect2]:
	var out: Array[Rect2] = []
	var back := get_global_transform().affine_inverse()
	if _preview != null and _preview.visible:
		out.append(back * (_preview.call(&"slim_rect") as Rect2))
	if told.global_box().has_area():
		out.append(back * told.global_box())
	return out


func clear() -> void:
	if _fx != null:
		_fx.queue_free()
	_fx = null
	_id = ""


## Co klatkę z Piwnicy.
func sync(snap: Dictionary, delta: float) -> void:
	var b: Dictionary = (snap.get("phase", {}) as Dictionary).get("boss", {})
	var ability: Variant = b.get("ability")
	var now := str((ability as Dictionary).get("id", "")) if ability is Dictionary else ""
	if now == "" and int(b.get("hp_max", 0)) > 0:
		now = str(b.get("id", ""))
	if now == _id and now != "":
		_left = AFTER_S
	elif now == "" and _fx != null and _left > 0.0:
		_left -= delta
	else:
		_open(now)
	if _fx != null:
		_fx.call(&"update", snap)
	if _preview != null:
		_preview.call(&"update", snap)


func _open(id: String) -> void:
	clear()
	_id = id
	_left = AFTER_S
	if id == "" or not ResourceLoader.exists(DIR % id):
		return
	var s := load(DIR % id) as GDScript
	if s == null or not s.can_instantiate():
		push_error("boss_fx/%s.gd nie kompiluje się – boss bez efektów" % id)
		return
	_fx = s.new()
	if _fx is Control:
		(_fx as Control).size = TrapFx.AREA
	add_child(_fx)
	_fx.call(&"setup", self)
	told.move_to_front()
