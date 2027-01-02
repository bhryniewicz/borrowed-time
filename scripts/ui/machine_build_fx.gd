# Wbudowanie Maszyny w gniazdo (prośba autora 01.01.2027): klapa się rozsuwa, z szybu wyjeżdża podest na śrubach,
# cztery kotwy wbijają się w posadzkę, biały błysk obrysu, Maszyna osiada. Dwie taśmy z three.js
# (art/v3/three/machine_build/): `machine_build_back` pod Maszyną i `machine_build_front` nad nią; między nimi sama
# Maszyna (dowolna, po id definicji), prowadzona polem `lift` wpisu taśmy i przycięta krawędzią otworu.
# Użycie: dodaj węzeł nad posadzką, play(punkt podstawy Maszyny w układzie rodzica, id) → `finished`, węzeł znika sam.
# Prawdziwą Maszynę na ten czas chowa wołający. „Ogranicz ruch”: Maszyna stoi od razu, sam krótki błysk obrysu.
# Czasy: balance `ui.machine_build`. Rysuje i gra dźwięki wbudowania (`cues`: klatka taśmy → id z data/audio.json).
extends Control

signal finished

const BACK := &"machine_build_back"
const FRONT := &"machine_build_front"
const RING := &"nest_pad_ring"
const NEST := preload("res://scripts/ui/nests/nest_view.gd")
const CLIP := preload("res://shaders/machine_build_clip.gdshader")
const CFG := "ui.machine_build."
const TILT := 0.5  # skrót głębi posadzki (kamera taśm 30°)
const RIM := 4.0  # grubość obręczy: widoczna krawędź otworu leży wyżej niż posadzka

var frame := -1
var playing := false

var _t := 0.0
var _reduced := false
var _art := &""
var _lift: Array = []
var _hit := 0
var _count := 0
var _len := 1.0  # czas całości (s)
var _squash: Array = []
var _cues: Array = []  # [klatka, id dźwięku] – jeszcze nie zagrane, rosnąco
var _tape: Dictionary = {}  # taśma → TextureRect
var _ring: TextureRect
var _body: TextureRect
var _outline: TextureRect
var _mat := ShaderMaterial.new()
var _rest := Vector2.ZERO  # miejsce grafiki Maszyny po osadzeniu


func _init() -> void:
	name = "MachineBuildFx"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## `slot_position` – punkt podstawy Maszyny (`floor.cells[i].base_x/base_y`) w układzie rodzica.
func play(slot_position: Vector2, machine_id: String) -> void:
	position = slot_position.round()
	_reduced = Settings.reduce_motion
	var e := UiAssets.entry(BACK)
	_lift = e.get("lift", [])
	_count = mini(int(e.get("frames", 0)), _lift.size())
	_hit = int(e.get("hit_frame", 0))
	_squash = DB.balance.get_value(CFG + "squash", [])
	if _count == 0 or UiAssets.sprite_frames(BACK) == null or UiAssets.sprite_frames(FRONT) == null:
		_reduced = true  # brak taśm: sam błysk
	_cues = cues(_reduced, _hit)
	_len = _cfg("reduced_s" if _reduced else "duration_s", 0.5)
	if not _reduced:
		_add_tape(BACK, e)
	else:
		_add_ring()
	_add_machine(machine_id, float(e.get("hole", 0.0)))
	if not _reduced:
		_add_tape(FRONT, UiAssets.entry(FRONT))
	playing = true
	_step()


func _process(delta: float) -> void:
	if not playing:
		return
	_t += delta
	if _t < _len:
		_step()
		return
	playing = false
	finished.emit()
	queue_free()


func _step() -> void:
	if _reduced:
		_sound(0)
		var a := 1.0 - _t / _len
		_ring.self_modulate.a = a
		_flash(a)
		return
	var f := mini(int(_t / _len * _count), _count - 1)
	if f != frame:
		frame = f
		_sound(f)
		for id: StringName in _tape:
			var fr := UiAssets.sprite_frames(id)
			(_tape[id] as TextureRect).texture = fr.get_frame_texture(UiAssets.anim_name(id), f)
		_pose(float(_lift[f]), float(_squash[f - _hit]) if f >= _hit and f - _hit < _squash.size() else 1.0)
	# taśma kończy się podestem, sala ma tam `nest_pad` – przenikają się
	var k := clampf(_t / _cfg("fade_in_s", 0.05), 0.0, 1.0) * clampf((_len - _t) / _cfg("fade_out_s", 0.2), 0.0, 1.0)
	for id: StringName in _tape:
		(_tape[id] as TextureRect).self_modulate.a = k
	var since := _t - _len * _hit / _count
	_flash(clampf(1.0 - since / _cfg("flash_s", 0.2), 0.0, 1.0) if since >= 0.0 else 0.0)


## Dźwięki wbudowania: [klatka, id] rosnąco. „Ogranicz ruch” – jeden, od razu.
static func cues(reduced: bool, hit: int) -> Array:
	var out: Array = []
	if reduced:
		out.append([0, str(DB.balance.get_value(CFG + "reduced_cue", ""))])
		return out
	for c: Dictionary in DB.balance.get_value(CFG + "cues", []):
		out.append([int(c.get("frame", hit + int(c.get("after_hit", 0)))), str(c.get("sound", ""))])
	out.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) < int(b[0]))
	return out


func _sound(f: int) -> void:
	while not _cues.is_empty() and int(_cues[0][0]) <= f:
		AudioHub.play(str(_cues.pop_front()[1]))


## Maszyna na podeście: `lift` px nad posadzką (ujemny – w szybie), `sy` – ugięcie przy osiadaniu.
func _pose(lift: float, sy: float) -> void:
	if _body == null:
		return
	_body.visible = lift > float(_lift[0])  # klapa jeszcze zamknięta
	_body.position = _rest - Vector2(0, lift)
	_body.scale = Vector2(2.0 - sy, sy)
	_mat.set_shader_parameter(&"sink", maxf(0.0, -lift))
	_outline.position = _outline.get_meta(&"rest") - Vector2(0, lift)
	_outline.scale = _body.scale


func _flash(a: float) -> void:
	if _body == null:
		return
	_mat.set_shader_parameter(&"flash", a * a * _cfg("flash_power", 0.5))
	_outline.visible = a > 0.0
	_outline.self_modulate.a = a


func _cfg(key: String, fallback: float) -> float:
	return maxf(0.001, float(DB.balance.get_value(CFG + key, fallback)))


func _add_tape(id: StringName, e: Dictionary) -> void:
	var r := TextureRect.new()
	r.name = String(id).to_pascal_case()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiAssets.apply_filter(r, id)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	var k := UiAssets.display_scale(id)
	var foot: Array = e["anchor"]
	r.size = Vector2(UiAssets.frame_size(id)) * k
	r.position = -Vector2(float(foot[0]), float(foot[1])) * k - Vector2(0, NEST.SINK)
	add_child(r)
	_tape[id] = r


func _add_ring() -> void:
	_ring = UiAssets.sprite(RING)
	_ring.position = (-_ring.size * 0.5 - Vector2(0, NEST.SINK)).round()
	_ring.self_modulate = Pal.BONE
	add_child(_ring)


## Ta sama grafika i to samo miejsce co w MachineView (v6: płótno 128×128 ×`floor_scale`, podstawa na V6_BASE).
func _add_machine(machine_id: String, hole: float) -> void:
	var def := DB.machine(StringName(machine_id)) as MachineDef
	if def == null:
		return
	_art = def.art_id
	_body = _sprite(_art)
	_outline = _sprite(StringName("%s_outline" % _art))
	move_child(_outline, _body.get_index())
	_rest = _body.position
	_outline.set_meta(&"rest", _outline.position)
	_outline.self_modulate = Color.WHITE
	_outline.visible = false
	_mat.shader = CLIP
	_mat.set_shader_parameter(&"foot", -_rest)
	_mat.set_shader_parameter(&"hole", Vector2(hole, hole * TILT))
	_mat.set_shader_parameter(&"centre", Vector2(0, -NEST.SINK - RIM))
	_mat.set_shader_parameter(&"dim", _cfg("shaft_dim", 0.5))
	_mat.set_shader_parameter(&"shade", Pal.VOID)
	_mat.set_shader_parameter(&"light", Color.WHITE)
	_body.material = _mat


func _sprite(id: StringName) -> TextureRect:
	var r := TextureRect.new()
	r.texture = UiAssets.texture(id)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiAssets.apply_filter(r, id)
	var e := UiAssets.entry(_art)
	var px := float(e.get("display_scale", 1.0)) * float(e.get("floor_scale", 1.0))
	var ts := Vector2(r.texture.get_size()) * float(e.get("display_scale", 1.0))
	var pad := (ts - Vector2.ONE * MachineView.V6_FRAME) * 0.5
	var base := MachineView.V6_BASE - Vector2(MachineView.SIZE.x * 0.5, MachineView.SIZE.y)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.size = (Vector2(r.texture.get_size()) * px).round()
	r.position = (base - (MachineView.V6_FOOT + pad) * float(e.get("floor_scale", 1.0))).round()
	r.pivot_offset = -r.position
	if String(e.get("floor_filter", "")) == "linear":
		r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(r)
	return r
