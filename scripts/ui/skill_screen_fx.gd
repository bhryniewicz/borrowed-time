# Umiejętności automatu bojowego na CAŁĄ salę (autor 27.12.2026). Jeden moduł, wszystkie parametry w danych:
# data/balance.json → ui.skill_fx.<id>. Woła go hub zaklęć (scripts/ui/j4/spell_fx/_hub.gd) w chwili rzucenia, a on
# zostawia swoim skryptom taśmy (pocisk, uderzenie w cel). Fazy: `lead` (krawędzie się zbierają) → uderzenie w chwili
# ctx.impacted, najpóźniej po enter_s (błysk flash_s) → `main_s` → wygaszenie `out_s`.
# Czytelność: gęste jest tylko przy krawędziach i na posadzce POD pułapkami; nad salą krycie w środku ≤ cap,
# a przy pułapkach i stworach rzednie (shaders/skill_screen.gdshader).
# Nowa umiejętność wygasza poprzednią, więc się nie sumują.
# Nic nie wchodzi na prawy panel (autor 28.12.2026).
# „Ogranicz ruch”: jeden łagodny błysk w barwie umiejętności i jej ikona.
# Bez losowania: rozrzut z haszu numeru drobiny i chwili rzutu. Niczego nie liczy i nie zmienia w grze.
extends Node

const SHADER := preload("res://shaders/skill_screen.gdshader")
const ARC_SHADER := preload("res://shaders/skill_bolt.gdshader")
const ARC: StringName = &"skill_bolt_arc"
const N := 16  # = N w shaderze
const FLOOR := 0
const VEIL := 1
const STILL_T := 3.0  # klatka szumu przy „Ogranicz ruch”
const LOOK_S := 0.2  # co tyle sprawdza, gdzie stoją stwory
const TARGET_TOP := 0.35  # łuk trafia w pierś, nie w stopy

var hub: Control
var _shows: Array[Dictionary] = []
var _salt := 0
var _noise: NoiseTexture2D
var _dot: GradientTexture2D


## Szum wspólny (także dla mgły Czyszczenia): powtarzalny kafel, bez pliku.
func noise() -> NoiseTexture2D:
	if _noise == null:
		var f := FastNoiseLite.new()
		f.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		f.frequency = 0.012
		f.fractal_octaves = 4
		f.fractal_gain = 0.4
		_noise = NoiseTexture2D.new()
		_noise.width = 512
		_noise.height = 512
		_noise.seamless = true
		_noise.noise = f
	return _noise


func _soft_dot() -> GradientTexture2D:
	if _dot == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
		g.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.45), Color(1, 1, 1, 0)])
		_dot = GradientTexture2D.new()
		_dot.gradient = g
		_dot.fill = GradientTexture2D.FILL_RADIAL
		_dot.fill_from = Vector2(0.5, 0.5)
		_dot.fill_to = Vector2(1.0, 0.5)
	return _dot


func _ready() -> void:
	name = "SkillScreenFx"
	noise()


## Parametry umiejętności: wspólne `base` i jej własne; {} = nie ma efektu na salę.
static func config(id: String) -> Dictionary:
	var all: Dictionary = DB.balance.get_value("ui.skill_fx", {})
	if id.begins_with("_") or id == "base" or not all.has(id):
		return {}
	return (all["base"] as Dictionary).merged(all[id], true)


func running() -> Array[String]:
	var out: Array[String] = []
	for s in _shows:
		out.append(str(s["id"]))
	return out


## Bieżący pokaz (sonda, testy): {id, phase (lead|main|out), level, …}; {} = nic.
func current() -> Dictionary:
	return {} if _shows.is_empty() else _shows.back()


func clear() -> void:
	for s in _shows:
		_free(s)
	_shows.clear()


## Uderzenia nie będzie (koniec walki przed wybuchem bomby): pokaz gaśnie bez błysku.
func drop(id: String) -> void:
	for s in _shows:
		if str(s["id"]) == id:
			s["cut"] = true


func play(ctx: RefCounted) -> void:
	var cfg := config(str(ctx.id))
	if cfg.is_empty():
		return
	for s in _shows:
		s["cut"] = true
	_salt += 1
	var show := {"id": ctx.id, "ctx": ctx, "cfg": cfg, "still": bool(ctx.still), "applied": bool(ctx.applied), "t": 0.0,
		"hit": -1.0, "phase": "lead", "level": 0.0, "from": 0.0, "u": 0.0, "cut": false, "look": 0.0, "salt": _salt,
		"targets": [] as Array[Rect2], "traps": [] as Array[Rect2], "focus": Vector2.ZERO, "nodes": [] as Array[Node]}
	_build(show)
	_look(show)
	_shows.append(show)
	if show["still"]:
		_hit(show)
	else:
		ctx.impacted.connect(_hit.bind(show), CONNECT_ONE_SHOT)
	_apply(show)


func _hit(show: Dictionary) -> void:
	if float(show["hit"]) >= 0.0 or bool(show["cut"]):
		return
	show["hit"] = show["t"]
	show["phase"] = "main"
	_look(show)


# --- czas ------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	for s: Dictionary in _shows.duplicate():
		s["t"] = float(s["t"]) + delta
		s["look"] = float(s["look"]) + delta
		if float(s["look"]) >= LOOK_S:
			_look(s)
		if float(s["hit"]) < 0.0 and float(s["t"]) >= _f(s, "enter_s"):
			_hit(s)
		if _step(s, delta):
			_free(s)
			_shows.erase(s)
		else:
			_apply(s)


## Siła pokazu w tej chwili; true = koniec.
func _step(s: Dictionary, delta: float) -> bool:
	var t: float = s["t"]
	if s["still"]:
		var u := t / _f(s, "still_s")
		s["level"] = sin(PI * minf(u, 1.0)) * _f(s, "still_a")
		return u >= 1.0
	if s["cut"]:
		s["phase"] = "out"
		s["level"] = float(s["level"]) - delta / _f(s, "cut_s")
		return float(s["level"]) <= 0.0
	if float(s["hit"]) < 0.0:
		s["level"] = _f(s, "lead") * smoothstep(0.0, 1.0, t / _f(s, "rise_s"))
		return false
	var since := t - float(s["hit"])
	var main_s := _f(s, "main_s") if s["applied"] else 0.0
	s["u"] = clampf(since / maxf(main_s, 0.01), 0.0, 1.0)
	if since < main_s:
		s["level"] = move_toward(float(s["level"]), 1.0, delta / _f(s, "flash_s"))
		s["from"] = s["level"]
		return false
	s["phase"] = "out"
	var k := (since - main_s) / _f(s, "out_s")
	s["level"] = maxf(float(s["from"]), _f(s, "lead")) * (1.0 - smoothstep(0.0, 1.0, k))
	return k >= 1.0


func _f(s: Dictionary, key: String) -> float:
	return float((s["cfg"] as Dictionary).get(key, 0.0))


func _color(s: Dictionary, key: String) -> Color:
	var v: Variant = Pal.get(StringName(str((s["cfg"] as Dictionary).get(key, key)).to_upper().replace("-", "_")))
	return v if v is Color else Pal.BONE


# --- węzły -----------------------------------------------------------------------------------------------------

func _build(s: Dictionary) -> void:
	var c: RefCounted = s["ctx"]
	for layer: int in [FLOOR, VEIL]:
		var to: Control = [hub._low, hub._board][layer]
		var r := ColorRect.new()
		r.name = "Skill%s" % ["Floor", "Veil"][layer]
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var box: Rect2 = c.field
		r.position = box.position
		r.size = box.size
		r.material = _material(s, layer, box)
		_put(s, r, to, 0)
		if not s["still"]:
			_canvas(s, to, layer, false)
			_canvas(s, to, layer, true)
	if s["still"]:
		_icon(s)


func _material(s: Dictionary, layer: int, box: Rect2) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter(&"noise", noise())
	m.set_shader_parameter(&"layer", layer)
	m.set_shader_parameter(&"field", (s["ctx"].field as Rect2).size)
	m.set_shader_parameter(&"rect_at", box.position)
	m.set_shader_parameter(&"rect_px", box.size)
	m.set_shader_parameter(&"floor_y", s["ctx"].ground.position.y + _f(s, "floor_dy"))
	for k: String in ["c_dark", "c_main", "c_light"]:
		m.set_shader_parameter(k, _color(s, k))
	for k: String in ["cap", "edge", "edge_px", "edge_lit", "noise_px", "sweep_w", "ring_w", "rain_tilt", "focus_r",
			"glint"]:
		m.set_shader_parameter(k, _f(s, k))
	var e: Array = s["cfg"]["edge_side"]
	m.set_shader_parameter(&"edge_side", Vector4(e[0], e[1], e[2], e[3]))
	var w: Array = s["cfg"]["flow"]
	m.set_shader_parameter(&"flow", Vector2(w[0], w[1]))
	return m


## Drobiny (miękkie plamki) i łuki prądu – dodawane do obrazu, osobno na posadzce i nad salą.
func _canvas(s: Dictionary, to: Control, layer: int, arcs: bool) -> void:
	if arcs and int(_f(s, "arcs")) <= 0:
		return
	var c := Control.new()
	c.name = "Skill%s%d" % ["Arcs" if arcs else "Motes", layer]
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.size = (s["ctx"].field as Rect2).size  # bez rozmiaru wypada z rysowania pod FieldClip
	c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	if arcs:
		var m := ShaderMaterial.new()
		m.shader = ARC_SHADER
		m.set_shader_parameter(&"c_core", _color(s, "c_light"))
		m.set_shader_parameter(&"c_halo", _color(s, "c_main"))
		c.material = m
		c.draw.connect(_draw_arcs.bind(s, c, layer))
	else:
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		c.material = m
		c.draw.connect(_draw_motes.bind(s, c, layer))
	_put(s, c, to, 1)


func _icon(s: Dictionary) -> void:
	var id := StringName(BattleReelSystem.spell_icon(str(s["id"])))
	if not UiAssets.has(id):
		return
	var tex := UiAssets.texture(id)
	var r := TextureRect.new()
	r.name = "SkillIcon"
	r.texture = tex
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiAssets.apply_filter(r, id)
	r.scale = Vector2.ONE * _f(s, "still_icon_scale")
	var field: Rect2 = s["ctx"].field
	r.position = (field.position + Vector2(field.size.x * 0.5, _f(s, "still_icon_y"))
		- tex.get_size() * r.scale * 0.5).round()
	_put(s, r, hub._board, -1)


func _put(s: Dictionary, n: Control, to: Control, at: int) -> void:
	to.add_child(n)
	if at >= 0:
		to.move_child(n, mini(at, to.get_child_count() - 1))  # pod taśmami zaklęcia
	(s["nodes"] as Array[Node]).append(n)


func _free(s: Dictionary) -> void:
	for n: Variant in s["nodes"]:
		if is_instance_valid(n):
			(n as Node).queue_free()
	(s["nodes"] as Array[Node]).clear()


# --- obraz -----------------------------------------------------------------------------------------------------

## Gdzie teraz stoją stwory i pułapki.
func _look(s: Dictionary) -> void:
	s["look"] = 0.0
	var foes: Array[Rect2] = []
	var focus: Vector2 = s["ctx"].ground.get_center()
	var big := 0.0
	for d: Dictionary in hub._targets():
		var r: Rect2 = d["rect"]
		foes.append(r)
		if r.get_area() > big:  # najwyższy stwór (boss) – na nim skupia się Piętno, gdy nie ma innej wskazówki
			big = r.get_area()
			focus = d["chest"]
	if foes.is_empty():
		for d: Dictionary in s["ctx"].targets:
			foes.append(d["rect"])
	var traps: Array[Rect2] = []
	for d: Dictionary in hub._traps():
		traps.append(d["rect"])
	s["targets"] = foes
	s["traps"] = traps
	var marked: Vector2 = _marked()
	s["focus"] = marked if marked != Vector2.INF else focus


## Pierś stwora z trwającym Piętnem (tylko odczyt); nikt = INF.
func _marked() -> Vector2:
	var until := Run.life_time_ticks
	var id := Run.phase.boss_id if Run.phase.boss_hp > 0 else -1
	if id < 0:
		for v: VictimSystem.VictimInst in Run.chute.waiting():
			if v.mark_until > until:
				until = v.mark_until
				id = v.id
	for d: Dictionary in hub._targets():
		if int(d["id"]) == id:
			return d["chest"]
	return Vector2.INF


func _apply(s: Dictionary) -> void:
	var lv: float = s["level"]
	var since := float(s["t"]) - float(s["hit"]) if float(s["hit"]) >= 0.0 else -1.0
	var flash := 0.0
	if since >= 0.0 and not s["still"]:
		flash = _f(s, "flash_a") * pow(1.0 - clampf(since / _f(s, "flash_s"), 0.0, 1.0), 2.0)
	var on := 0.0 if since < 0.0 or s["still"] or not s["applied"] else 1.0
	var field: Rect2 = s["ctx"].field
	var pass_u := clampf(maxf(since, 0.0) / maxf(_f(s, "sweep_s"), 0.01), 0.0, 1.0)
	var span := field.size.x + _f(s, "sweep_w") * 4.0
	var sweep_x := pass_u * span - _f(s, "sweep_w") * 2.0
	if _f(s, "sweep_dir") < 0.0:
		sweep_x = field.size.x - sweep_x
	var ring_u := clampf(maxf(since, 0.0) / maxf(_f(s, "ring_s"), 0.01), 0.0, 1.0)
	var set_to := {
		&"t": STILL_T if s["still"] else float(s["t"]) * _f(s, "tempo") + STILL_T, &"level": lv, &"flash": flash,
		&"sweep": _f(s, "sweep") * on * (0.0 if pass_u >= 1.0 else 1.0), &"sweep_x": sweep_x,
		&"ring": _f(s, "ring") * on * pow(1.0 - ring_u, 0.8), &"ring_at": _middle(s),
		&"ring_r": (1.0 - pow(1.0 - ring_u, 2.0)) * _f(s, "ring_r"),
		&"veins": _f(s, "veins") * on, &"rain": _f(s, "rain") * (0.0 if s["still"] else 1.0),
		&"focus": _f(s, "focus"), &"focus_at": s["focus"],
		&"halos": _halos(s, since, sweep_x) if on > 0.0 else _spots([], 1.0, 0.0),
		&"calm_at": _spots(s["targets"] + s["traps"], _f(s, "calm_r"), _f(s, "calm")),
	}
	for n in s["nodes"] as Array[Node]:
		var m := (n as Control).material as ShaderMaterial
		if m != null and m.shader == SHADER:
			for k: StringName in set_to:
				m.set_shader_parameter(k, set_to[k])
		elif n is TextureRect:
			(n as TextureRect).modulate.a = clampf(lv / maxf(_f(s, "still_a"), 0.01), 0.0, 1.0)
		else:
			(n as Control).queue_redraw()


## Środek uderzenia: między stworami, a bez nich – środek ich pasa.
func _middle(s: Dictionary) -> Vector2:
	if (s["ctx"].center as Vector2).is_finite():
		return s["ctx"].center
	var list: Array[Rect2] = s["targets"]
	if list.is_empty():
		return s["ctx"].ground.get_center()
	var out := Vector2.ZERO
	for r in list:
		out += Vector2(r.get_center().x, r.end.y) / list.size()
	return out


static func _spots(list: Array, k: float, a: float) -> PackedVector4Array:
	var out := PackedVector4Array()
	for r: Rect2 in list.slice(0, N):
		var c := r.get_center()
		out.append(Vector4(c.x, c.y, maxf(r.size.x, r.size.y) * k, a))
	while out.size() < N:
		out.append(Vector4.ZERO)
	return out


## Poświata na posadzce pod pułapkami: puls (halo_hz) albo zapala się, gdy przejdzie smuga (sweep > 0).
func _halos(s: Dictionary, since: float, sweep_x: float) -> PackedVector4Array:
	var out := _spots(s["traps"], _f(s, "halo_r"), _f(s, "halo"))
	var list: Array[Rect2] = s["traps"]
	for i in mini(N, list.size()):
		var at := Vector2(list[i].get_center().x, list[i].end.y - list[i].size.y * 0.12)
		var a := _f(s, "halo")
		if _f(s, "sweep") > 0.0:
			var passed := (sweep_x - at.x) * _f(s, "sweep_dir") / _f(s, "sweep_w")
			a *= smoothstep(-0.6, 0.3, passed)
		if _f(s, "halo_hz") > 0.0:
			a *= 0.62 + 0.38 * sin(TAU * (since * _f(s, "halo_hz") - i * 0.17))
		out[i] = Vector4(at.x, at.y, out[i].z, a)
	return out


# --- drobiny i łuki --------------------------------------------------------------------------------------------

static func _h(a: int, b: int) -> float:
	return ReelWinFxKit.hash01(a * 7 + 11, b * 13 + 7)


## Opis drobin w danych: layer (board|ground), kind (fall|rise|converge|spark), n, life_s, size [od, do] px, len
## (wydłużenie w kierunku lotu), dist px, color (c_*), a, tumble (obrót monety), sway px.
func _draw_motes(s: Dictionary, ci: Control, layer: int) -> void:
	var lv: float = s["level"]
	if lv <= 0.0 or float(s["hit"]) < 0.0 or not s["applied"]:
		return
	var mine := "ground" if layer == FLOOR else "board"
	var list: Array = s["cfg"].get("motes", [])
	for g in list.size():
		var m: Dictionary = list[g]
		if str(m["layer"]) == mine:
			for i in int(m["n"]):
				_mote(s, ci, m, i, int(s["salt"]) * 31 + g * 7)
	ci.draw_set_transform(Vector2.ZERO)


func _mote(s: Dictionary, ci: Control, m: Dictionary, i: int, salt: int) -> void:
	var life := float(m["life_s"]) * lerpf(0.75, 1.25, _h(i, salt))
	var since := float(s["t"]) - float(s["hit"]) - life * float(m.get("spread", 1.0)) * _h(i, salt + 1)
	if since < 0.0 or (since >= life and not bool(m.get("loop", true))):
		return
	var round_n := int(since / life)
	var u := fposmod(since, life) / life
	var path := _mote_path(s, m, i, salt + 101 * round_n)
	var at := _mote_at(m, path, u)
	var dir := _mote_at(m, path, minf(u + 0.02, 1.0)) - _mote_at(m, path, maxf(u - 0.02, 0.0))
	var sz: float = lerpf(float(m["size"][0]), float(m["size"][1]), _h(i, salt + 3))
	var wide := sz
	if bool(m.get("tumble", false)):
		wide = sz * lerpf(0.25, 1.0, absf(sin(since * 7.0 + i)))
	var a := float(m["a"]) * float(s["level"]) * smoothstep(0.0, 0.12, u) * (1.0 - smoothstep(0.7, 1.0, u))
	ci.draw_set_transform(at, dir.angle(), Vector2.ONE)
	var box := Vector2(sz * float(m.get("len", 1.0)), wide)
	ci.draw_texture_rect(_soft_dot(), Rect2(-box * 0.5, box), false, Color(_color(s, str(m["color"])), a))


## Skąd i dokąd leci drobina: [od, do].
func _mote_path(s: Dictionary, m: Dictionary, i: int, salt: int) -> Array[Vector2]:
	var f: Rect2 = s["ctx"].field
	var floor_y: float = s["ctx"].ground.position.y
	var dist := float(m["dist"])
	var x := f.size.x * _h(i, salt + 11)
	var v := _h(i, salt + 12)
	match str(m["kind"]):
		"fall":
			var y := lerpf(floor_y, f.size.y, v)
			return [Vector2(x + dist * 0.12, y - dist), Vector2(x, y)]
		"converge":
			var a := TAU * _h(i, salt + 13)
			var to: Vector2 = s["focus"]
			return [to + Vector2(cos(a), sin(a) * 0.7) * dist * lerpf(0.7, 1.2, v), to + Vector2(cos(a), sin(a)) * 46.0]
		"spark":
			var traps: Array[Rect2] = s["traps"]
			if traps.is_empty():
				return [Vector2(x, floor_y), Vector2(x, floor_y)]
			var r := traps[i % traps.size()]
			var from := r.position + r.size * Vector2(lerpf(0.25, 0.75, v), 0.55)
			return [from, from + Vector2((_h(i, salt + 13) - 0.5) * 2.0 * dist, r.size.y * 0.5)]
	# rise: gęściej przy krawędziach sali, środek zostaje wolny
	var side := pow(_h(i, salt + 11), 1.8) * 0.5
	var from := Vector2(f.size.x * (side if i % 2 == 0 else 1.0 - side), lerpf(floor_y + 80.0, f.size.y, v))
	return [from, from - Vector2((v - 0.5) * 60.0, dist)]


func _mote_at(m: Dictionary, path: Array[Vector2], u: float) -> Vector2:
	var k := u
	match str(m["kind"]):
		"fall", "converge":
			k = u * u
		"rise":
			k = 1.0 - (1.0 - u) * (1.0 - u)
	var at := path[0].lerp(path[1], k)
	if str(m["kind"]) == "spark":
		at.y -= sin(u * PI) * float(m["dist"]) * 0.7
	at.x += sin(u * TAU + path[0].x) * float(m.get("sway", 0.0))
	return at


## Łuki od krawędzi sali do stworów: z góry i z boków nad salą, z dołu – na posadzce, pod pułapkami.
func _draw_arcs(s: Dictionary, ci: Control, layer: int) -> void:
	var since := float(s["t"]) - float(s["hit"])
	if float(s["hit"]) < 0.0 or not s["applied"]:
		return
	var tapes := {ARC: UiAssets.texture(ARC)}
	var count := int(_f(s, "arcs"))
	var each := _f(s, "arc_s")
	for i in count:
		var from_low := i % 3 == 2
		if from_low != (layer == FLOOR):
			continue
		var at := since - _f(s, "arc_every_s") * i
		if at < 0.0 or at >= each:
			continue
		var ends := _arc_ends(s, i, from_low)
		var power := pow(1.0 - at / each, 1.4) * float(s["level"]) * _f(s, "arc_a")
		var frame := int(_h(i, int(s["salt"])) * 2.0) * 8 + mini(7, int(at / each * 8.0))
		ReelSkillTape.link(ci, tapes, ARC, frame, ends[0], ends[1], power, _f(s, "arc_fat"))


func _arc_ends(s: Dictionary, i: int, from_low: bool) -> Array[Vector2]:
	var f: Vector2 = (s["ctx"].field as Rect2).size
	var foes: Array[Rect2] = s["targets"]
	var h := _h(i, int(s["salt"]) + 5)
	var from := Vector2(f.x * lerpf(0.06, 0.94, h), f.y + 20.0)
	if not from_low:
		from = [Vector2(-20.0, f.y * lerpf(0.05, 0.5, h)), Vector2(f.x + 10.0, f.y * lerpf(0.05, 0.5, h)),
			Vector2(f.x * h, -20.0)][(i / 3 + i % 3) % 3]
	if foes.is_empty():
		return [from, s["ctx"].ground.get_center()]
	var r := foes[int(_h(i, int(s["salt"]) + 9) * foes.size()) % foes.size()]
	return [from, r.position + r.size * Vector2(0.5, 0.95 if from_low else TARGET_TOP)]
