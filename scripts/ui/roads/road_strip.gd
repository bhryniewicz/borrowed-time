# Jedna wstęga światła albo farby wzdłuż krzywej (shaders/path_glow.gdshader): neon trasy i szara linia fali. Zamiast
# jednego wielkiego prostokąta rysuje tylko kratki leżące przy drodze, a każda kratka zna odcinki, które do niej sięgają
# (kolor wierzchołka = dwa zakresy numerów) – gęsta, gładka krzywa kosztuje mniej niż dawna łamana.
# Linię liczy shader, nie Line2D: projekt przyciąga wierzchołki do pikseli i cienka krzywa by falowała.
extends Control

const MAX_POINTS := 256  # jak w shaderze

var mat := ShaderMaterial.new()

var _cells: PackedVector2Array = []
var _spans: PackedColorArray = []
var _uvs: PackedVector2Array = []


## `points`: x, y, przebyta droga, siła poświaty 0–1; `reach` – zasięg światła w px, `cell` – bok kratki.
func setup(shader: Shader, points: PackedVector4Array, reach: float, cell: float) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	points = points.duplicate()  # ta sama tablica idzie do neonu i do szarej linii
	if points.size() > MAX_POINTS:
		push_warning("road_strip: %d punktów, limit %d" % [points.size(), MAX_POINTS])
		points = points.slice(0, MAX_POINTS)
	var box := Rect2(points[0].x, points[0].y, 0.0, 0.0)
	for p in points:
		box = box.expand(Vector2(p.x, p.y))
	position = box.grow(reach).position.floor()
	var near := {}  # kratka -> numery odcinków, rosnąco
	for i in range(1, points.size()):
		var a := Vector2(points[i - 1].x, points[i - 1].y) - position
		var b := Vector2(points[i].x, points[i].y) - position
		var r := Rect2(a, Vector2.ZERO).expand(b).grow(reach)
		for y in range(floori(r.position.y / cell), floori(r.end.y / cell) + 1):
			for x in range(floori(r.position.x / cell), floori(r.end.x / cell) + 1):
				(near.get_or_add(Vector2i(x, y), []) as Array).append(i)
	for c: Vector2i in near:
		var at := Vector2(c) * cell
		var span := _span(near[c])
		for k: Vector2 in [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.ZERO, Vector2.ONE, Vector2.DOWN]:
			_cells.append(at + k * cell)
			_uvs.append(at + k * cell)
			_spans.append(span)
	for i in points.size():
		points[i] -= Vector4(position.x, position.y, 0.0, 0.0)
	var count := points.size()
	points.resize(MAX_POINTS)
	mat.shader = shader
	mat.set_shader_parameter(&"pts", points)
	mat.set_shader_parameter(&"count", count)
	material = mat
	# silnik nie liczy obrysu siatki trójkątów: bez tego droga zaczynająca się za krawędzią ekranu znikała cała
	RenderingServer.canvas_item_set_custom_rect(get_canvas_item(), true, Rect2(Vector2.ZERO, box.grow(reach + cell).size))


func _draw() -> void:
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), PackedInt32Array(range(_cells.size())), _cells,
		_spans, _uvs)


## Numery odcinków jako dwa zakresy od–do, rozcięte w największej przerwie (skrzyżowanie, szew obchodu).
static func _span(ids: Array) -> Color:
	var cut := 0
	for i in range(1, ids.size()):
		if ids[i] - ids[i - 1] > 1 and (cut == 0 or ids[i] - ids[i - 1] > ids[cut] - ids[cut - 1]):
			cut = i
	if cut == 0:
		return Color(ids[0], ids[-1], 1.0, 0.0)
	return Color(ids[0], ids[cut - 1], ids[cut], ids[-1])
