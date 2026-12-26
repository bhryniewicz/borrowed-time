# ZIMNA MGŁA (Kompresor mgły): zawory puszczają, zielonkawoszara mgła rozpełza się od kompresora pod objęte pułapki.
# Kto w niej stoi (przydział stworów do pułapek – także ci, którzy przyjdą w trakcie, i boss), brodzi w kłębach do pasa
# i ma nad głową znaki: ślepota (słabszy cios) i spowolnienie. Strefa nie nadaje stanów, więc znaków nie rysuje rama.
# Koniec: mgła spełza z powrotem i sprężarka ją wciąga; zepsuty kompresor nie wciąga – mgła rzednie w miejscu.
# Taśmy i czasy: data/trap_ability_fx/mist_compressor.json.
extends "res://scripts/ui/trap_abilities/_base.gd"


func play_cast(ctx: RefCounted) -> void:
	ctx.tape("cast", ctx.trap_at()["feet"])
	ctx.impact()


func zone_view(_ctx: RefCounted, _z: Dictionary) -> Control:
	return Fog.new()


## Mgła: po jednej taśmie na objętą pułapkę, kłęby i znaki na stworach w środku.
class Fog:
	extends "res://scripts/ui/trap_abilities/_zone.gd"

	const SLOW_MARK := &"fx_trap_slow"
	const MARK_PX := 2.0
	const ROW_PX := 28.0  # wysokość rzędu znaków
	const MARK_UP := 6.0
	const MARK_SIDE := 15.0  # od osi stwora, gdy znaki są dwa
	const FROM := 0.35  # skąd wypełza: część drogi od kompresora do sąsiada

	var _banks: Array[Dictionary] = []  # {node, from, to, delay}
	var _front: Control  # kłęby bossa
	var _wisps := {}  # id stwora → {node, k, inside}

	func _init() -> void:
		super()
		layer = "over"  # sam rysuje tylko znaki; taśmy mają swoje warstwy
		show_meter = false

	func on_start() -> void:
		out_s = ctx.param("fade_s", 0.3) + ctx.param("spread_s", 0.5)
		var me: Dictionary = ctx.trap_at()
		for g in traps:
			var to: Vector2 = g["feet"]
			var from: Vector2 = me.get("feet", to)
			if int(g["id"]) == ctx.machine:
				_bank(to, to, ctx.param("own_delay_s"))
				continue
			_bank(from, (from + to) * 0.5, ctx.param("fog_delay_s"))  # kłąb pośredni: pas bez dziur
			_bank(from, to, ctx.param("fog_delay_s"))

	func _bank(from: Vector2, to: Vector2, delay: float) -> void:
		var node: Control = _loop("fog", to, _banks.size())
		node.modulate.a = 0.0
		_banks.append({"node": node, "to": to, "from": from, "delay": delay})

	func on_end(reason: String) -> void:
		if reason == "broken" or reason == "gone":
			for b in _banks:
				b["from"] = b["to"]
		elif not ctx.still and not ctx.trap_at().is_empty():
			ctx.tape("cast", ctx.trap_at()["feet"], {"backward": true, "delay": ctx.param("suck_delay_s")})

	func _exit_tree() -> void:
		for b in _banks:
			_free(b["node"])
		for id: int in _wisps:
			_free(_wisps[id]["node"])
		_free(_front)

	func _process(delta: float) -> void:
		super(delta)
		for b in _banks:
			_move(b)
		var inside := _inside() if ending == "" and t >= ctx.param("fog_delay_s") else {}
		for id: int in inside:
			if not _wisps.has(id):
				_wade(id, bool(inside[id]))
		for id: int in _wisps.keys():
			var w: Dictionary = _wisps[id]
			if not is_instance_valid(w["node"]):
				_wisps.erase(id)
				continue
			w["inside"] = inside.has(id)
			var step := 1.0 if ctx.still else delta / maxf(ctx.param("fade_s", 0.3), 0.01)
			w["k"] = move_toward(float(w["k"]), 1.0 if w["inside"] else 0.0, step)
			(w["node"] as Control).modulate.a = _steps(float(w["k"]))
			if not w["inside"] and float(w["k"]) <= 0.0:
				_free(w["node"])
				_wisps.erase(id)

	func paint() -> void:
		for id: int in _wisps:
			if _wisps[id]["inside"] and float(_wisps[id]["k"]) >= 0.5:
				_marks(id)

	## Kłąb pełznie od kompresora na swoje miejsce, a na końcu z powrotem.
	func _move(b: Dictionary) -> void:
		if not is_instance_valid(b["node"]):
			return
		var spread: float = ctx.param("spread_s", 0.5)
		var go := 1.0 if ctx.still else clampf((t - float(b["delay"])) / spread, 0.0, 1.0)
		var show := 1.0 if ctx.still else clampf((t - float(b["delay"])) / ctx.param("fade_s", 0.3), 0.0, 1.0)
		var k := 1.0 - pow(1.0 - go, 2.0)
		if ending != "":
			k *= 1.0 - pow(minf(end_t / spread, 1.0), 2.0)
			show *= clampf((out_s - end_t) / ctx.param("fade_s", 0.3) - 0.5, 0.0, 1.0)
		var node := b["node"] as Control
		node.position = ctx.snapped2((b["from"] as Vector2).lerp(b["to"], lerpf(FROM, 1.0, k)))
		node.modulate.a = _steps(show)

	## Stwory stojące teraz przy objętych pułapkach: id → czy boss.
	func _inside() -> Dictionary:
		var out := {}
		for a in MachineHealth.assignments():
			if traps.any(func(m: Dictionary) -> bool: return int(m["id"]) == a["machine"].id):
				var g: Dictionary = ctx.victim_at(a["victim"].id)
				if not g.is_empty():
					out[a["victim"].id] = g["boss"]
		return out

	func _wade(id: int, boss: bool) -> void:
		var opts := {"scale": ctx.param("boss_scale", 2.0), "layer": "under"} if boss else {}
		var node: Control = _loop("wisp", ctx.victim_at(id)["feet"], id, opts)
		node.modulate.a = 0.0
		if boss:
			node.reparent(_boss_layer(), false)
		ctx.follow_victim(node, id, {"at": "feet", "offset": Vector2(0, -ctx.param("wisp_up"))})
		_wisps[id] = {"node": node, "k": 0.0, "inside": true}

	## Boss jest dzieckiem posadzki tuż pod pułapkami, a rama nie ma warstwy między nimi: jego kłęby wchodzą przed
	## figurę, ale za pułapki, żeby nie zasłaniały kompresora i paska życia.
	func _boss_layer() -> Control:
		if not is_instance_valid(_front):
			_front = Control.new()
			_front.size = size  # węzeł bez rozmiaru wypada z rysowania pod FieldClip
			_front.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var figure := get_tree().get_first_node_in_group(BossFigure.GROUP) as Node
			figure.add_sibling(_front)
		return _front

	## Pętla z własną klatką startu (ujemne opóźnienie) i co druga odbita – sąsiednie kłęby nie kłębią się równo.
	func _loop(tape: String, at: Vector2, nr: int, opts := {}) -> Control:
		var c: Dictionary = ctx.cfg["tapes"][tape]
		var start := float(nr * 5 % int(c["frames"])) / float(c["fps"])
		return ctx.tape(tape, at, {"loop": true, "flip": nr % 2 == 1, "delay": -start}.merged(opts))

	## Ślepota i spowolnienie nad głową, nad znakami, które rysuje już rama (TrapFx i hub).
	func _marks(id: int) -> void:
		var v: Dictionary = ctx.victim_json(id)
		var g: Dictionary = ctx.victim_at(id)
		if v.is_empty() or g.is_empty():
			return
		var ids: Array = (v.get("statuses", []) as Array).map(func(s: Dictionary) -> StringName:
			return StringName(str(s["id"])))
		var row := int(bool(v.get("weakened", false)) or bool(v.get("slowed", false)))
		row += int(ids.any(func(s: StringName) -> bool: return ctx.hub.MARKS.has(s)))
		var blind := not ids.has(&"blind")
		var slow := not bool(v.get("slowed", false))
		var at: Vector2 = g["head"] - Vector2(0, MARK_UP + ROW_PX * row)
		var side := MARK_SIDE if blind and slow else 0.0
		if blind:
			_blind(ctx.snapped2(at - Vector2(side, 0)))
		if slow:
			var tex := UiAssets.texture(SLOW_MARK)
			var size := tex.get_size()
			draw_texture(tex, ctx.snapped2(at + Vector2(side - size.x * 0.5, -size.y)))

	## Ten sam znak co przy stanie `blind` (wzór z huba); `at` = środek dolnej krawędzi.
	func _blind(at: Vector2) -> void:
		var spec: Array = ctx.hub.MARKS[&"blind"]
		var lines: Array = spec[2]
		var from: Vector2 = ctx.snapped2(at - Vector2(str(lines[0]).length() * 0.5, lines.size()) * MARK_PX)
		for pass_i in 2:
			for y in lines.size():
				for x in str(lines[y]).length():
					var c := str(lines[y])[x]
					if c == ".":
						continue
					var px := Rect2(from + Vector2(x, y) * MARK_PX, Vector2.ONE * MARK_PX)
					if pass_i == 0:
						draw_rect(px.grow(MARK_PX), Pal.VOID)
					else:
						draw_rect(px, spec[0] if c == "#" else spec[1])

	## Krycie skokami, nie płynnie.
	func _steps(k: float) -> float:
		var n: float = ctx.param("fade_steps", 4.0)
		return floorf(k * n + 0.001) / n

	static func _free(n: Variant) -> void:
		if is_instance_valid(n):
			(n as Node).queue_free()
