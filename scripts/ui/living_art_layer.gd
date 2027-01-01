# Jeden wycinek ożywionej ilustracji (LivingArt): siatka w px ilustracji poruszana w stawach. Bez `file` to sam staw
# (niewidoczny), za którym idą dzieci. Pola wpisu `layers`: art/v3/living_art/README.md. Ruch liczy living_art_moves.gd,
# zgina living_art_layer.gdshader.
extends MeshInstance2D

const SHADER := preload("res://shaders/living_art_layer.gdshader")
const MOVES := preload("res://scripts/ui/living_art_moves.gd")
const CELL := 5.0  # oczko siatki (px ilustracji); duże wycinki dostają rzadszą siatkę
const MAX_CELLS := 90.0
const BENDS := 4
const SOFT := [-9.0, 11.0]  # px wzdłuż kości, na których staw się zgina

var layer: Dictionary
var mat := ShaderMaterial.new()
var depth := 0.5
var _over: MeshInstance2D  # rodzic (ten sam skrypt)
var _motion: Array
var _pivot := Vector2.ZERO
var _attach := Vector2.ZERO
var _hinge: Array
var _soft: Array
var _bones: Array[Vector4] = []  # staw x, y, kierunek x, y
var _own := Transform2D.IDENTITY
var _carry := Transform2D.IDENTITY
var _angles := PackedFloat32Array()


func _init(values: Dictionary, parent: MeshInstance2D, motions: Dictionary, default_depth: float) -> void:
	layer = values
	name = str(values["name"]).to_pascal_case()
	_over = parent
	depth = float(values.get("depth", parent.depth if parent != null else default_depth))
	var motion: Variant = values.get("motion", [])
	_motion = motions[motion] if motion is String else motion
	_hinge = values.get("hinge", [])
	_soft = values.get("soft", SOFT)
	_angles.resize(BENDS)
	var chain: Array = values.get("chain", [])
	for i in chain.size() - 1:
		var at := _point(chain[i])
		var way := (_point(chain[i + 1]) - at).normalized()
		if i > 0:
			way = (way + (at - _point(chain[i - 1])).normalized()).normalized()
		_bones.append(Vector4(at.x, at.y, way.x, way.y))
	if values.has("pivot"):
		_pivot = _point(values["pivot"])
	elif not _bones.is_empty():
		_pivot = Vector2(_bones[0].x, _bones[0].y)
	_attach = _point(values["attach"]) if values.has("attach") else _pivot


## `tex` – wycinek, `box` – jego miejsce na ilustracji [x, y, szer., wys.].
func show_art(tex: Texture2D, box: Array, rig: Texture2D) -> void:
	texture = tex
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var cell := float(layer.get("cell", maxf(CELL, maxf(box[2], box[3]) / MAX_CELLS)))
	var plane := PlaneMesh.new()
	plane.orientation = PlaneMesh.FACE_Z
	plane.size = Vector2(box[2], box[3])
	plane.subdivide_width = int(box[2] / cell)
	plane.subdivide_depth = int(box[3] / cell)
	plane.center_offset = Vector3(box[0] + box[2] * 0.5, box[1] + box[3] * 0.5, 0.0)
	mesh = plane
	mat.shader = SHADER
	material = mat
	mat.set_shader_parameter(&"box", Vector4(box[0], box[1], box[2], box[3]))
	mat.set_shader_parameter(&"depth", depth)
	if not _hinge.is_empty():
		mat.set_shader_parameter(&"hinge", Vector4(_hinge[0], _hinge[1], _hinge[2], _hinge[3]))
	if layer.has("breath_at"):
		mat.set_shader_parameter(&"breath_at", _point(layer["breath_at"]))
	if layer.has("piece"):
		mat.set_shader_parameter(&"piece", int(layer["piece"]))
		mat.set_shader_parameter(&"rig_map", rig)
	var bones := PackedVector4Array(_bones)
	bones.resize(BENDS)
	mat.set_shader_parameter(&"bones", bones)
	mat.set_shader_parameter(&"bone_count", _bones.size())
	mat.set_shader_parameter(&"soft", _point(_soft))
	var cloth: Dictionary = layer.get("cloth", {})
	if not cloth.is_empty():
		var pin: Array = cloth["pin"]
		mat.set_shader_parameter(&"cloth_pin", Vector4(pin[0], pin[1], pin[2], pin[3]))
		mat.set_shader_parameter(&"cloth", Vector4(cloth["px"][0], cloth["px"][1], float(cloth["every_s"]),
			float(cloth.get("waves", 0.6))))


## Liczy ułożenie w tej chwili. Rodzic musi być policzony wcześniej (stoi wcześniej na liście).
func pose(moves: MOVES, amount: float) -> void:
	var gain := float(layer.get("gain", 1.0))
	var late := float(layer.get("late", 0.0))
	var go := Vector2.ZERO
	var deg := 0.0
	var size := Vector2.ONE
	var bends := PackedFloat32Array()
	bends.resize(BENDS)
	var eyes := 0.0
	var light := 0.0
	var alpha := float(layer.get("alpha", 1.0))
	for m: Dictionary in _motion:
		var v := moves.value(m, late) * gain
		if m.has("px"):
			var vy := moves.value(m, late, 1) * gain if str(m.get("do", "")) == "roam" else v
			go += Vector2(m["px"][0] * v, m["px"][1] * vy)
		deg += float(m.get("deg", 0.0)) * v
		if m.has("grow"):
			var g: Variant = m["grow"]
			size += (_point(g) if g is Array else Vector2.ONE * float(g)) * v
		var bend: Array = m.get("bend", [])
		for i in bend.size():
			bends[i] += deg_to_rad(float(bend[i])) * v * amount
		eyes = maxf(eyes, float(m.get("eyes", 0.0)) * v)
		light += float(m.get("light", 0.0)) * v
		alpha += float(m.get("alpha", 0.0)) * v
	_angles = bends
	_own = Transform2D(0.0, _pivot + go * amount) * Transform2D(deg_to_rad(deg) * amount,
		Vector2.ONE.lerp(size, amount), 0.0, Vector2.ZERO) * Transform2D(0.0, -_pivot)
	_carry = _over.carry_at(_attach) if _over != null else Transform2D.IDENTITY
	if texture == null:
		return
	mat.set_shader_parameter(&"own", _basis(_own))
	mat.set_shader_parameter(&"carry", _basis(_carry))
	mat.set_shader_parameter(&"bend", Vector4(bends[0], bends[1], bends[2], bends[3]))
	mat.set_shader_parameter(&"flare", eyes)
	mat.set_shader_parameter(&"bright", light * amount)
	mat.set_shader_parameter(&"alpha", clampf(lerpf(float(layer.get("alpha", 1.0)), alpha, amount), 0.0, 1.0))


## Jak porusza się punkt `p` tego wycinka (dzieci, światła i emitery przyczepione do niego).
func carry_at(p: Vector2) -> Transform2D:
	var out := Transform2D.IDENTITY
	var loose := 1.0
	for i in _bones.size():
		var at := Vector2(_bones[i].x, _bones[i].y)
		loose = minf(loose, smoothstep(float(_soft[0]), float(_soft[1]), (p - at).dot(Vector2(_bones[i].z, _bones[i].w))))
		out = out * Transform2D(0.0, at) * Transform2D(_angles[i] * loose, Vector2.ZERO) * Transform2D(0.0, -at)
	var w := 1.0
	if not _hinge.is_empty():
		var a := Vector2(_hinge[0], _hinge[1])
		var way := Vector2(_hinge[2], _hinge[3]) - a
		w = smoothstep(0.0, 1.0, (p - a).dot(way) / way.length_squared())
	var own := Transform2D(Vector2.RIGHT.lerp(_own.x, w), Vector2.DOWN.lerp(_own.y, w), _own.origin * w)
	return _carry * own * out


static func _point(v: Array) -> Vector2:
	return Vector2(v[0], v[1])


static func _basis(t: Transform2D) -> Basis:
	return Basis(Vector3(t.x.x, t.x.y, 0.0), Vector3(t.y.x, t.y.y, 0.0), Vector3(t.origin.x, t.origin.y, 1.0))
