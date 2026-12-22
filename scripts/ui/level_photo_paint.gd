# LevelPhotoPaint – pędzel CharPaintStage na wykadrowanym zdjęciu druku zlecenia (LevelOrderForm): maluje podany
# kadr zamiast całej ilustracji z manifestu. Shader pędzla nie zna `modulate` rodzica, więc przygaszenie druku oddaje
# ciemna zasłona. Tylko wygląd.
class_name LevelPhotoPaint
extends CharPaintStage

var _photo: Texture2D
var _veil: ColorRect


func paint_photo(art_id: StringName, photo: Texture2D) -> void:
	_photo = photo
	paint_art(art_id, Vector2i(size))
	texture = photo
	_veil = LevelPaper.rect(Rect2(Vector2.ZERO, size), Color(Pal.INK, 0.0))
	add_child(_veil)
	_dim()


func _process(delta: float) -> void:
	super(delta)
	_dim()


func _dim() -> void:
	if _veil != null:
		_veil.color.a = 1.0 - (get_parent() as CanvasItem).modulate.g


func _set_under(width: int) -> void:
	texture = _photo
	super(width)
