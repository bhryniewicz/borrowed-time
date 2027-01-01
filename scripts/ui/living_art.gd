# LivingArt – ożywia ilustrację w dowolnym TextureRect, nie zmieniając samego obrazu (autor 1.01.2027: „spróbujmy
# zanimować jedną z grafik na eventy”, potem „żeby dym był bardziej animowany, żeby potwór ruszał ręką”).
# Obraz porusza shaders/living_art.gdshader z map `<mapy>_depth/_move/_light`; części postaci (`parts`: ramię, głowa,
# łapa) to wycinki nad domalowanym tłem `<mapy>_plate`, zginane przez living_art_layer.gdshader; dym rysuje
# living_art_smoke.gd. Następna ilustracja = jej mapy i wycinki (generator w art/v3/living_art/) i wpis
# w balance.json → ui.living_art.pictures; wpis może nadpisać każdą liczbę wspólną.
#   LivingArt.attach(obraz, &"encounter_bad_escape_bg")  – null, gdy ilustracja nie ma wpisu albo ruch jest wyłączony
# „Ogranicz ruch”: obraz bez materiału i bez warstw, dokładnie jak plik. Nic nie liczy, nie czyta stanu gry.
extends Control

const SHADER := preload("res://shaders/living_art.gdshader")
const LAYER := preload("res://shaders/living_art_layer.gdshader")
const SMOKE := preload("res://scripts/ui/living_art_smoke.gd")
const CFG := "ui.living_art"
const FOG := &"boss_splash_fog"
const MAPS: Array[String] = ["depth", "move", "light", "plate", "rig", "smoke", "puffs", "hand", "arm", "head"]
const NUMBERS: Array[String] = ["loop_s", "breath_px", "breath_s", "sway_px", "sway_s", "flow_px", "flow_s", "mist",
	"mist_back", "glow", "glow_s", "shafts", "bubbles", "ripple_px", "eye_glow", "blink_s"]
const POINTS := {"sparks": 4, "eyes": 4}  # listy [x, y, …] w px ilustracji i ich miejsca w shaderze
const PARTS := {"arm": Vector3(0, 1, 0), "head": Vector3(0, 0, 1), "hand": Vector3(1, 0, 0)}  # kanał mapy rig
const CELL := 5.0  # oczko siatki wycinka (px ilustracji)
# uderzenie w szkło: chwile (s) od początku zamachu
const WIND := 0.9
const HIT := 1.02
const SCRATCH := Vector2(1.3, 2.3)
const BACK := Vector2(2.7, 4.3)

## Zegar wspólny: po powrocie na ekran ruch idzie dalej.
static var clock := 0.0

## Siła ruchu narasta od 0, więc na wejściu nic nie przeskakuje.
var amount := 0.0
var _set: Dictionary
var _pic: TextureRect
var _mat := ShaderMaterial.new()
var _look := Vector2.ZERO
var _parts: Dictionary[String, ShaderMaterial] = {}  # arm, head, hand0…hand5 (łapa to siatka na palec)
var _smoke: Array[Control] = []


func _init(pic: TextureRect, values: Dictionary) -> void:
	name = "LivingArt"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pic = pic
	_set = values


## Ustawia zegar pętli (sondy).
static func seek(s: float) -> void:
	clock = s


static func attach(pic: TextureRect, id: StringName) -> Node:
	var all: Dictionary = DB.balance.get_value(CFG, {})
	var own: Variant = (all.get("pictures", {}) as Dictionary).get(String(id))
	if not bool(all.get("on", false)) or not own is Dictionary:
		return null
	var n := new(pic, all.merged(own, true))
	pic.add_child(n)
	return n


func _ready() -> void:
	_mat.shader = SHADER
	_fill(_mat)
	_mat.set_shader_parameter(&"light_map", _map("light"))
	_mat.set_shader_parameter(&"fog", UiAssets.texture(FOG))
	_mat.set_shader_parameter(&"hit_at", _pair("hit_at"))
	_add_smoke(false)
	for part: String in PARTS:
		if part != "hand":
			_add_part(part)
			continue
		for i in (_set["fingers"] as Array).size():
			_add_part(part, i)
	_add_smoke(true)
	_process(0.0)


## Wspólne dla obrazu i wycinków.
func _fill(mat: ShaderMaterial) -> void:
	for m: String in ["depth", "move"]:
		mat.set_shader_parameter(StringName(m + "_map"), _map(m))
	mat.set_shader_parameter(&"plate", _map("plate"))
	mat.set_shader_parameter(&"art_px", _pic.texture.get_size())
	mat.set_shader_parameter(&"air_at", _pair("air_at"))
	for k in NUMBERS:
		mat.set_shader_parameter(StringName(k), float(_set[k]))
	for k: String in POINTS:
		var at := PackedVector4Array()
		for p: Array in _set.get(k, []):
			at.append(Vector4(p[0], p[1], p[2], p[3]))
		at.resize(POINTS[k])
		mat.set_shader_parameter(StringName(k), at)


func _add_part(part: String, finger := -1) -> void:
	var box: Array = _set["parts"][part]
	var mesh := PlaneMesh.new()
	mesh.orientation = PlaneMesh.FACE_Z
	mesh.size = Vector2(box[2], box[3])
	mesh.subdivide_width = int(box[2] / CELL)
	mesh.subdivide_depth = int(box[3] / CELL)
	mesh.center_offset = Vector3(box[0] + box[2] * 0.5, box[1] + box[3] * 0.5, 0.0)
	var mat := ShaderMaterial.new()
	mat.shader = LAYER
	_fill(mat)
	mat.set_shader_parameter(&"rig_map", _map("rig"))
	mat.set_shader_parameter(&"box", Vector4(box[0], box[1], box[2], box[3]))
	mat.set_shader_parameter(&"follow", PARTS[part])
	mat.set_shader_parameter(&"depth", float(_set["head_depth" if part == "head" else "hand_depth"]))
	if part != "head":
		mat.set_shader_parameter(&"eyes", PackedVector4Array([Vector4(), Vector4(), Vector4(), Vector4()]))
	if finger >= 0:
		var f: Array = _set["fingers"][finger]
		mat.set_shader_parameter(&"finger", finger)
		mat.set_shader_parameter(&"joints", Vector4(f[0], f[1], f[2], f[3]))
		mat.set_shader_parameter(&"tip", Vector2(f[4], f[5]))
	var node := MeshInstance2D.new()
	node.name = part.capitalize() + ("" if finger < 0 else str(finger))
	node.mesh = mesh
	node.texture = _map(part)
	node.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	node.material = mat
	_parts[part if finger < 0 else part + str(finger)] = mat
	add_child(node)


func _add_smoke(over: bool) -> void:
	var own := (_set["smoke"] as Array).filter(func(s: Dictionary) -> bool: return bool(s.get("over", false)) == over)
	_smoke.append(SMOKE.new(_map("puffs"), own, {&"smoke_map": _map("smoke"), &"plate": _map("plate"),
		&"art_px": _pic.texture.get_size(), &"air_at": _pair("air_at")}))
	add_child(_smoke[-1])


func _map(tag: String) -> Texture2D:
	return UiAssets.texture(StringName("%s_%s" % [_set["maps"], tag]))


func _process(delta: float) -> void:
	visible = not Settings.reduce_motion
	if Settings.reduce_motion:
		_pic.material = null
		amount = 0.0
		return
	_pic.material = _mat
	scale = _pic.size / _pic.texture.get_size()
	var loop_s := float(_set["loop_s"])
	clock = fposmod(clock + delta, loop_s)
	amount = minf(amount + delta / maxf(float(_set["fade_s"]), 0.01), 1.0)
	var view := _pic.get_viewport_rect().size
	var mouse := (_pic.get_viewport().get_mouse_position() / view * 2.0 - Vector2.ONE).clampf(-1.0, 1.0)
	_look = _look.lerp(-mouse, 1.0 - exp(-delta * float(_set["look_ease"])))
	var turn := TAU * clock / _every("drift_s")
	var drift := Vector2(sin(turn), sin(turn * 2.0 + 0.8)) * _pair("drift_px")
	var age := _strike() - HIT
	var flash := 0.0
	if age >= 0.0:
		flash = float(_set["flash"]) * exp(-age * 3.4) * minf(age * 30.0, 1.0)
		drift += Vector2(sin(age * 61.0), cos(age * 47.0)) * float(_set["shake_px"]) * exp(-age * 7.0)
	for mat: ShaderMaterial in [_mat] + _parts.values():
		mat.set_shader_parameter(&"loop", clock / loop_s)
		mat.set_shader_parameter(&"amount", amount)
		mat.set_shader_parameter(&"look", _look * _pair("look_px") + drift)
		mat.set_shader_parameter(&"push", float(_set["push"]) * (0.5 - 0.5 * cos(turn)))
		mat.set_shader_parameter(&"flash", flash * amount)
	_mat.set_shader_parameter(&"hit_age", age)
	for s in _smoke:
		s.call(&"show_at", clock, loop_s, float(_set["smoke_force"]) * smoothstep(0.0, 1.0, amount), flash * amount)
	_pose_hand()
	_pose_head()


## Łapa: powoli sięga i cofa się, palce się zaciskają; co `strike_s` zamach, uderzenie w szkło i zjazd pazurami.
func _pose_hand() -> void:
	var s := _strike()
	var away := smoothstep(0.0, WIND, s) * (1.0 - smoothstep(BACK.x, BACK.y, s))
	var wind := smoothstep(0.0, WIND * 0.9, s) * (1.0 - smoothstep(WIND, HIT, s))
	var slam := smoothstep(WIND, HIT, s) * (1.0 - smoothstep(BACK.x, BACK.y, s))
	var rake := smoothstep(SCRATCH.x, SCRATCH.y, s) * (1.0 - smoothstep(BACK.x, BACK.y, s))
	var reach := (0.5 - 0.5 * cos(TAU * clock / _every("reach_s"))) * (1.0 - away)
	var tremble := sin(clock * TAU * 11.0) * rake * (1.0 - smoothstep(SCRATCH.y, BACK.x, s))
	var breath := Vector2(0.0, -0.8 * float(_set["breath_px"]) * (0.5 + 0.5 * sin(TAU * clock / _every("breath_s"))))
	var go := _pair("reach_px") * reach + _pair("hit_px") * (slam - wind * 0.6) + _pair("rake_px") * rake + breath
	go += Vector2(0.0, tremble * 1.2)
	var deg := float(_set["reach_deg"]) * reach + float(_set["hit_deg"]) * (slam - wind) + float(_set["rake_deg"]) * rake
	var grow := 1.0 + float(_set["reach_grow"]) * maxf(reach, slam)
	var at := _pair("wrist")
	var pose := Transform2D(0.0, at + go * amount) * Transform2D(deg_to_rad(deg) * amount,
		Vector2.ONE * lerpf(1.0, grow, amount), 0.0, Vector2.ZERO) * Transform2D(0.0, -at)
	_put("arm", pose)
	var fingers: Array = _set["fingers"]
	for i in fingers.size():
		var way := float(fingers[i][6])
		var late := float(fingers[i][7])
		# powolne zaciśnięcie po wyciągnięciu, palec po palcu, i drobny niepokój
		var wave := 0.5 - 0.5 * cos(TAU * (clock / _every("reach_s") - 0.22 - late))
		var grip := lerpf(-0.35, 1.0, pow(wave, 1.5)) + 0.12 * sin(TAU * (clock / _every("fidget_s") + late * 3.0))
		grip = lerpf(grip, -0.7 * slam + 0.45 * wind + 1.5 * rake, away)
		_put("hand%d" % i, pose)
		_parts["hand%d" % i].set_shader_parameter(&"curl", _pair("curl_deg") * deg_to_rad(grip * way * amount))


func _pose_head() -> void:
	var s := _strike()
	var lunge := smoothstep(WIND * 0.5, HIT, s) * (1.0 - smoothstep(BACK.x, BACK.y + 0.6, s))
	var turn := TAU * clock / _every("head_s")
	var deg := float(_set["head_deg"]) * (0.75 * sin(turn) + 0.25 * sin(turn * 2.0 + 1.0)) * (1.0 - lunge)
	deg += float(_set["lunge_deg"]) * lunge
	var go := _pair("head_px") * Vector2(sin(turn - 0.6), 0.5 + 0.5 * sin(turn * 2.0)) + _pair("lunge_px") * lunge
	var at := _pair("neck")
	_put("head", Transform2D(deg_to_rad(deg) * amount, at + go * amount) * Transform2D(0.0, -at))
	var f := fposmod(clock - float(_set["flare_at"]), _every("flare_s"))
	var flare := smoothstep(0.0, 0.5, f) * (1.0 - smoothstep(0.9, 2.2, f))
	_parts["head"].set_shader_parameter(&"flare", maxf(flare, lunge))


func _put(part: String, pose: Transform2D) -> void:
	_parts[part].set_shader_parameter(&"pose", Basis(Vector3(pose.x.x, pose.x.y, 0.0),
		Vector3(pose.y.x, pose.y.y, 0.0), Vector3(pose.origin.x, pose.origin.y, 1.0)))


## Sekundy od początku zamachu (uderzenie co `strike_s`, pierwsze w `strike_at` sekundzie pętli).
func _strike() -> float:
	return fposmod(clock - float(_set["strike_at"]), _every("strike_s"))


## Okres wyrównany tak, by w pętli mieścił się całą liczbę razy.
func _every(key: String) -> float:
	var loop_s := float(_set["loop_s"])
	return loop_s / maxf(roundf(loop_s / float(_set[key])), 1.0)


func _pair(key: String) -> Vector2:
	return Vector2(_set[key][0], _set[key][1])
