# Pole odpowiedzi na druku K-1 (28.12.2026): u góry napis, pod nim puste miejsce na pieczątkę, dookoła obrys kreskowany
# jak pole do podbicia. Klik i klawisze jak w PaperChoice; `imprint` to odcisk, który zostaje w polu.
extends PaperChoice

const DASH := Vector2(16, 10)  # kreska, przerwa
const LINE_W := 3.0
const LINE_LIT := 5.0
const WORD_ROW := Rect2(0, 12, 0, 40)
const STAMP_ROOM := Rect2(16, 60, 32, 78)  # lewy i górny margines odcisku, potem zapas w szerokości i wysokości
const TINT := 0.12
const CROSS := Rect2(114, 26, 252, 152)  # sam X z odcisku „odrzucone”, bez ramki

var imprint: TextureRect


func _init(r: Rect2, text: String, px: int, yes: bool) -> void:
	super(r, WORD_ROW, px, Rect2(), 22, yes)
	word.uppercase = false
	word.text = text
	var room := stamp_room()
	imprint = LevelPaper.stamp(room, -4.0) if yes else _cross(room)
	imprint.name = "Stamp"
	imprint.visible = false
	add_child(imprint)


## Miejsce na odcisk (w polu).
func stamp_room() -> Rect2:
	return Rect2(STAMP_ROOM.position, size - STAMP_ROOM.size)


func close(chosen: bool) -> void:
	super(chosen)
	mouse_default_cursor_shape = Control.CURSOR_ARROW


static func _cross(room: Rect2) -> TextureRect:
	var a := AtlasTexture.new()
	a.atlas = UiAssets.texture(&"stamp_denied")
	a.region = CROSS
	a.filter_clip = true
	var px := (CROSS.size * minf(room.size.x / CROSS.size.x, room.size.y / CROSS.size.y)).round()
	return LevelPaper.art(a, Rect2((room.get_center() - px * 0.5).round(), px))


func _draw() -> void:
	var lit := not _done and (_hover or has_focus())
	var col := Pal.SCAB if _accent else Pal.VOID
	if lit:
		draw_rect(Rect2(Vector2.ZERO, size), Color(col, TINT))
	var w := LINE_LIT if lit else LINE_W
	_dashes(size.x, w, col, true)
	_dashes(size.y, w, col, false)


## Dwa równoległe boki; kreski rozłożone tak, że w każdym rogu schodzą się dwie.
func _dashes(length: float, w: float, col: Color, horiz: bool) -> void:
	var n := roundi((length + DASH.y) / (DASH.x + DASH.y))
	var step := (length - DASH.x) / (n - 1)
	var far := (size.y if horiz else size.x) - w
	for i in n:
		var p := roundf(i * step)
		for q: float in [0.0, far]:
			var at := Vector2(p, q) if horiz else Vector2(q, p)
			draw_rect(Rect2(at, Vector2(DASH.x, w) if horiz else Vector2(w, DASH.x)), col)
