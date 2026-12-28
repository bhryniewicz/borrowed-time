# Uszkodzona pułapka (29.12.2026): nakładka wspólna dla wszystkich brył, sama gra taśmy `trap_dmg_*` z manifestu
# (three.js, art/v3/three/trap_damage/). Stopnie z `run.machines[i].damage_stage`:
#   light – ślad osmalenia, strużka dymu, co parę sekund iskra albo mały przeskok prądu;
#   heavy – osmalona i popękana, dym z żarem, częste łuki, po łuku bryła na chwilę przygasa; drżenie daje `tremble()`;
#   broken – bez świateł, czarna od sadzy, szczątki u stóp, gęsty stały dym, rzadka iskra.
# `repair()` – zawór dokręcony kluczem, iskry spawu i pas, który od góry zmywa uszkodzenia.
# Użycie: `bind(art, id)` raz, `set_level(m.damage_stage)` co snapshot, `repair()` po `machine_repaired`. Dodawać za
# bryłą, przed paskiem życia (dym pod paskiem). Rozmiar bierze z `art` (sala i karta), piksele równe pikselom bryły.
# „Ogranicz ruch”: dym stoi na klatce `still`, bez łuków, iskier, przygasania i drżenia. Nic nie liczy.
extends Control

const SHADER := preload("res://shaders/machine_damage.gdshader")
const ID := "trap_dmg_%s"
const GRID := 120.0  # px sztuki w płótnie pułapki (plik 240 = ×2)
const FOOT := Vector2(60, 118)
const TARGETS: Array[Vector2] = [Vector2(47, 50), Vector2(78, 72), Vector2(66, 34), Vector2(36, 80), Vector2(88, 48)]
const ARCS: Array[StringName] = [&"arc_a", &"arc_b", &"arc_c"]
## Wygląd stopnia: osmalenie i pęknięcia (progi maski), dym, szczątki, przerwa między przeskokami [od, do] s,
## część iskier wśród przeskoków, ile łuków z listy ARCS.
const LOOK := {
	&"none": {"soot": 0.0, "crack": 0.0},
	&"light": {"soot": 0.17, "crack": 0.12, "smoke": &"wisp", "gap": [1.8, 3.6], "sparks": 0.55, "arcs": 1},
	&"heavy": {"soot": 0.4, "crack": 0.4, "smoke": &"smoke", "gap": [0.35, 0.95], "sparks": 0.3, "arcs": 3},
	&"broken": {"soot": 0.5, "crack": 0.62, "smoke": &"wreck", "gap": [2.2, 4.6], "sparks": 1.0, "arcs": 0,
		"dead": 1.0, "debris": true},
}
const DIM_S := 0.22  # przygaśnięcie po łuku
const DIM: Array[float] = [0.0, 0.5, 0.15, 0.4]  # kolejne części DIM_S (błysk łuku pada na pierwszą)
const TREMBLE_S := 0.3
const TREMBLE: Array[float] = [0.8, -0.8, 0.5, -0.4]  # stopnie
const EMBER_HZ := 0.7
const WIPE_FROM := 7  # klatka drugiego dokręcenia: rusza pas
const WIPE_S := 0.45
const STILL_S := 0.5  # „Ogranicz ruch”: tyle stoi klatka naprawy

static var _spots: Dictionary = {}  # tekstura → punkty trafień (px sztuki)

var level := &"none"
var paused := false

var _art: TextureRect
var _seed := 0
var _skin := TextureRect.new()
var _fx := Control.new()
var _mat := ShaderMaterial.new()
var _t := 0.0
var _next := 0.6
var _count := 0
var _shots: Array[Dictionary] = []  # {tape, spot, t, flip}
var _arc_t := INF
var _fix_t := INF
var _from := &"none"  # wygląd zmywany naprawą


func _init() -> void:
	name = "DamageFx"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	process_priority = 10  # po UiAnim: kopia bierze bieżącą klatkę bryły
	for c: Control in [_skin, _fx]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(c)
	_skin.name = "Skin"
	_skin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_skin.material = _mat
	_skin.visible = false
	_fx.name = "Fx"
	_fx.draw.connect(_draw_fx)
	_mat.shader = SHADER
	_mat.set_shader_parameter(&"soot_color", Pal.VOID_DEEP)
	_mat.set_shader_parameter(&"crack_color", Pal.INK)
	_mat.set_shader_parameter(&"ember_color", Pal.ALARM)
	_mat.set_shader_parameter(&"band_color", Pal.BONE)


## `art` – bryła pułapki (TextureRect z bieżącą klatką), `id` – pułapka: inne miejsca i chwile przeskoków.
func bind(art: TextureRect, id: int) -> void:
	_art = art
	_seed = id
	_mat.set_shader_parameter(&"mask", UiAssets.texture(&"trap_dmg_mask"))
	_mat.set_shader_parameter(&"mask_side", Vector2(-1, 1) if id % 2 else Vector2(1, 0))
	_t = 3.0 * _rnd(7)


## none | light | heavy | broken (`damage_stage` ze snapshotu).
func set_level(p_level: StringName) -> void:
	if p_level == level:
		return
	level = p_level if LOOK.has(p_level) else &"none"
	_next = _t + 0.25 * _gap(0.0)
	if level == &"none":
		_shots.clear()


## Jednorazowa naprawa; stare uszkodzenia zostają na bryle, aż pas je zmyje. Wołać przed `set_level` z nowym stopniem
## albo z `from` – stopniem sprzed naprawy.
func repair(from := &"") -> void:
	_from = from if from != &"" else level
	_fix_t = 0.0
	_shots.clear()


func repairing() -> bool:
	return _fix_t < (STILL_S if Settings.reduce_motion else _seconds(&"repair"))


## Wychylenie (stopnie) mocno uszkodzonej po łuku – dodać do obrotu bryły.
func tremble() -> float:
	if level != &"heavy" or Settings.reduce_motion or _arc_t >= TREMBLE_S:
		return 0.0
	return TREMBLE[int(_arc_t / TREMBLE_S * TREMBLE.size())]


func _process(delta: float) -> void:
	var on := _art != null and _art.texture != null and _art.is_visible_in_tree() \
		and (level != &"none" or repairing())
	_skin.visible = on
	_fx.visible = on
	if not on:
		_fix_t = INF
		return
	if not paused:
		_t += delta
		_arc_t += delta
		_fix_t += delta
		for s in _shots:
			s["t"] = float(s["t"]) + delta
	_shots = _shots.filter(func(s: Dictionary) -> bool: return float(s["t"]) < _seconds(s["tape"]))
	if Settings.reduce_motion:
		_shots.clear()
	elif level != &"none" and not repairing() and _t >= _next:
		_shoot()
	_sync_skin()
	_fx.queue_redraw()


func _shoot() -> void:
	_count += 1
	_next = _t + _gap(_rnd(_count))
	var look: Dictionary = LOOK[level]
	var tape := &"spark"
	if _rnd(_count + 40) >= float(look["sparks"]):
		tape = ARCS[int(_rnd(_count + 80) * int(look["arcs"]))]
		_arc_t = 0.0
	_shots.append({"tape": tape, "spot": 1 + int(_rnd(_count + 120) * (TARGETS.size() - 1)), "t": 0.0,
		"flip": _rnd(_count + 160) < 0.5})


func _gap(k: float) -> float:
	var g: Array = (LOOK[level] as Dictionary).get("gap", [1.0, 1.0])
	return lerpf(float(g[0]), float(g[1]), k)


func _sync_skin() -> void:
	_skin.texture = _art.texture
	_skin.flip_h = _art.flip_h
	_skin.position = _art.position
	_skin.size = _art.size
	_skin.pivot_offset = _art.pivot_offset
	_skin.rotation = _art.rotation
	var calm := Settings.reduce_motion
	var wipe := -1.0
	var look: Dictionary = LOOK[level]
	if repairing() and not calm:
		look = LOOK[_from]
		wipe = (_fix_t - _frame_s(&"repair", WIPE_FROM)) / WIPE_S
		if wipe < 0.0:
			wipe = -1.0
		elif wipe > 1.0:
			look = LOOK[level]
			wipe = -1.0
	var dim := 0.0
	if level == &"heavy" and not calm and _arc_t < DIM_S:
		dim = DIM[int(_arc_t / DIM_S * DIM.size())]
	_mat.set_shader_parameter(&"rect_size", _art.size)
	_mat.set_shader_parameter(&"soot", look["soot"])
	_mat.set_shader_parameter(&"crack", look["crack"])
	_mat.set_shader_parameter(&"dead", look.get("dead", 0.0))
	_mat.set_shader_parameter(&"dim", dim)
	_mat.set_shader_parameter(&"ember", 0.0 if level == &"light" else (
		0.5 if calm else roundf((0.5 + 0.5 * sin(_t * TAU * EMBER_HZ)) * 3.0) / 3.0))
	_mat.set_shader_parameter(&"wipe", wipe)


func _draw_fx() -> void:
	if _art == null or _art.texture == null:
		return
	var calm := Settings.reduce_motion
	var fixing := repairing()
	var swept := not calm and _fix_t > _frame_s(&"repair", WIPE_FROM)
	var look: Dictionary = LOOK[_from if fixing and not calm and not swept else level]
	if look.has("debris"):
		_blit(&"debris", 0, FOOT, _seed % 2 == 1)
	if look.has("smoke") and not (fixing and swept):
		var tape: StringName = look["smoke"]
		var e := _entry(tape)
		var i := int(e.get("still", 0)) if calm else int(_t * float(e.get("fps", 10))) % int(e.get("frames", 1))
		_blit(tape, i, _spot(0), false)
	for s in _shots:
		_blit(s["tape"], int(float(s["t"]) * float(_entry(s["tape"]).get("fps", 16))), _spot(int(s["spot"])), s["flip"])
	if fixing:
		var r := _entry(&"repair")
		_blit(&"repair", int(r.get("still", 0)) if calm else int(_fix_t * float(r.get("fps", 18))), FOOT, false)


## Klatka taśmy kotwicą w punkcie bryły (px sztuki).
func _blit(tape: StringName, i: int, at: Vector2, flip: bool) -> void:
	var e := _entry(tape)
	if e.is_empty():
		return
	var size_px: Array = e["size"]
	var cell := Vector2(float(size_px[0]), float(size_px[1]))
	var anchor: Array = e["anchor"]
	var k := _art.size.x / (GRID * 2.0)  # px pliku → ekran
	var pos := (_art.get_transform() * (at / GRID * _art.size)).round()
	var off := Vector2(float(anchor[0]), float(anchor[1]))
	if flip:
		off.x = cell.x - off.x
	var r := Rect2(pos - off * k, cell * k)
	if flip:
		r.size.x = -r.size.x
	_fx.draw_texture_rect_region(UiAssets.texture(StringName(ID % tape)), r,
		Rect2(Vector2(cell.x * clampi(i, 0, int(e["frames"]) - 1), 0), cell))


func _entry(tape: StringName) -> Dictionary:
	return UiAssets.entry(StringName(ID % tape))


func _seconds(tape: StringName) -> float:
	return _frame_s(tape, int(_entry(tape).get("frames", 1)))


func _frame_s(tape: StringName, i: int) -> float:
	return i / maxf(float(_entry(tape).get("fps", 1)), 1.0)


## Punkt na bryle: najbliższy nieprzezroczysty celowi z TARGETS (dym i przeskoki nie wiszą w powietrzu).
func _spot(i: int) -> Vector2:
	var key := _art.texture.resource_path if _art.texture.resource_path != "" else str(_art.texture.get_instance_id())
	if _art.texture is AtlasTexture:
		key = (_art.texture as AtlasTexture).atlas.resource_path
	if not _spots.has(key):
		_spots[key] = _find_spots(_art.texture.get_image())
	var p: Vector2 = _spots[key][i]
	return Vector2(GRID - p.x, p.y) if _art.flip_h else p


static func _find_spots(img: Image) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for want in TARGETS:
		var best := want
		var near := INF
		if img != null and not img.is_empty() and not img.is_compressed():
			var k := img.get_width() / GRID
			for y in range(24, 104, 2):
				for x in range(12, 109, 2):
					var d := want.distance_squared_to(Vector2(x, y))
					if d < near and img.get_pixelv(Vector2i(Vector2(x, y) * k)).a > 0.9:
						near = d
						best = Vector2(x, y)
		out.append(best)
	return out


## Stały „los” przeskoku (bez Rng – tylko obraz).
func _rnd(i: int) -> float:
	return fposmod(sin((i + _seed * 17) * 12.9898) * 43758.5453, 1.0)
