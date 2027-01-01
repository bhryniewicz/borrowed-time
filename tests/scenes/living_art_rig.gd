# Rysunek kontrolny do sondy ożywionej ilustracji (--rig), w px ilustracji: ramki wycinków, środki obrotu (kółko),
# zawiasy (linia od zszytego końca do kropki), łańcuchy kości, przypięcia materiału, światła i źródła dymu.
extends Node2D  # Control o rozmiarze 0 nie rysuje się wcale

var living: Control


func _init(target: Control) -> void:
	living = target


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var cfg: Dictionary = living.get(&"cfg")
	for node: MeshInstance2D in living.get(&"layers"):
		var l: Dictionary = node.get(&"layer")
		if node.mesh != null:
			var b: Vector4 = (node.material as ShaderMaterial).get_shader_parameter(&"box")
			draw_rect(Rect2(b.x, b.y, b.z, b.w), Color(1, 1, 1, 0.35), false, 1.0)
			_text(Vector2(b.x, b.y - 4), l["name"], Color.WHITE)
		if l.has("hinge"):
			_span(l["hinge"], Color.CYAN)
		if l.has("cloth"):
			_span(l["cloth"]["pin"], Color.ORANGE)
		var chain := PackedVector2Array()
		for p: Array in l.get("chain", []):
			chain.append(node.call(&"carry_at", _vec(p)) * _vec(p))
		if chain.size() > 1:
			draw_polyline(chain, Color.YELLOW, 1.5)
		if l.has("pivot"):
			draw_arc(node.call(&"carry_at", _vec(l["pivot"])) * _vec(l["pivot"]), 5.0, 0, TAU, 16, Color.LIME, 2.0)
	for s: Dictionary in cfg.get("lights", []):
		draw_arc(_vec(s["at"]), float(s["r"]), 0, TAU, 32, Color.GOLD, 1.5)
	for list: String in ["smoke", "bits"]:
		for i in (cfg.get(list, []) as Array).size():
			var f: Array = cfg[list][i]["from"]
			draw_rect(Rect2(f[0] - f[2], f[1] - f[3], f[2] * 2, f[3] * 2), Color.VIOLET, false, 1.0)
			_text(Vector2(f[0], f[1]), "%s %d" % [list, i], Color.VIOLET)


func _span(p: Array, color: Color) -> void:
	draw_line(Vector2(p[0], p[1]), Vector2(p[2], p[3]), color, 2.0)
	draw_circle(Vector2(p[2], p[3]), 4.0, color)


func _text(at: Vector2, what: String, color: Color) -> void:
	draw_string(ThemeDB.fallback_font, at, what, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, color)


static func _vec(p: Array) -> Vector2:
	return Vector2(p[0], p[1])
