# Malowany bęben destylacji (AlembicDistillDrum): napęd, czas i zapadka ze StoneDrum, własny wygląd (27.12.2026) –
# grafiki `alembic_drum_*` (art/v3/three/alembik_beben/, 2 px pliku = 1 px ekranu), walec, smuga ruchu i zielone światło
# wnętrza: shaders/alembic_drum.gdshader. Na wierzchu szyba, rama z uszczelką i zaciekami, dwa koła napędu kręcone
# bębnem oraz zapadka. „Ogranicz ruch” – światło nie oddycha, koła stoją razem z bębnem.
extends StoneDrum

const SHADER := preload("res://shaders/alembic_drum.gdshader")
const FILE_K := 0.5  # px ekranu na px pliku
const SYM_PX := 216  # komórka symbolu (px pliku)
const SHUTTER := 0.85  # część klatki 1/60 s, przez którą smuży obraz
const GEAR_AT := Vector2(-145, 0)
const PINION_AT := Vector2(-148, -40)
const GEAR_TEETH := 14.0
const PINION_TEETH := 8.0
const PAWL_OFFSET := Vector2(-36, 0)  # środek klatki od sworznia (px pliku)
const PAWL_K := 0.8  # wychylenie zapadki (rad na jednostkę zgięcia)
## sprężyste dobicie: pola, 1/s, rad/s
const SPRING := Vector3(0.085, 5.5, 26.0)
const SPRING_S := 1.1
const BREATH := Vector2(0.14, 2.6)  # oddech światła: siła, okres (s)
const DIM := 0.4  # tyle ciemnieje rama, gdy wnętrze gaśnie

var _gear: Sprite2D
var _pinion: Sprite2D


func _init() -> void:
	super()
	_mat.shader = SHADER
	_mat.set_shader_parameter(&"plate", UiAssets.texture(&"alembic_drum_field"))
	_mat.set_shader_parameter(&"plate_x", UiAssets.texture(&"alembic_drum_field_x"))
	_mat.set_shader_parameter(&"ring", UiAssets.texture(&"alembic_drum_ring"))
	_mat.set_shader_parameter(&"ecto", Pal.GRACE)
	_mat.set_shader_parameter(&"blood", Pal.ALARM)
	front.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_dress(front.get_node(^"Housing") as Sprite2D, &"alembic_drum_frame", Vector2.ZERO)
	front.move_child(_part("Glass", &"alembic_drum_glass", Vector2.ZERO), 0)
	_pinion = _part("Pinion", &"alembic_drum_pinion", PINION_AT)
	_gear = _part("Gear", &"alembic_drum_gear", GEAR_AT)
	_pawl_node.hframes = 1
	_pawl_node.centered = true
	_pawl_node.offset = PAWL_OFFSET
	_dress(_pawl_node, &"alembic_drum_pawl", PAWL_AT)
	front.move_child(_pawl_node, -1)


func _part(n: String, id: StringName, at: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.name = n
	_dress(s, id, at)
	front.add_child(s)
	return s


func _dress(s: Sprite2D, id: StringName, at: Vector2) -> void:
	s.texture = UiAssets.texture(id)
	s.scale = Vector2.ONE * FILE_K
	s.position = at


func set_symbols(list: Array[Texture2D], _px := 1) -> void:
	var out := Image.create_empty(SYM_PX * maxi(1, list.size()), SYM_PX, false, Image.FORMAT_RGBA8)
	for i in list.size():
		if list[i] == null:
			continue
		var img := list[i].get_image().duplicate() as Image
		if img.is_compressed():
			img.decompress()
		img.clear_mipmaps()
		img.convert(Image.FORMAT_RGBA8)
		out.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()),
			Vector2i(SYM_PX * i, 0) + (Vector2i(SYM_PX, SYM_PX) - img.get_size()) / 2)
	out.generate_mipmaps()
	_mat.set_shader_parameter(&"sym_count", maxi(1, list.size()))
	_mat.set_shader_parameter(&"syms", ImageTexture.create_from_image(out))


func push() -> void:
	super()
	_mat.set_shader_parameter(&"smear", vel * SHUTTER / 60.0 if spinning else 0.0)
	_mat.set_shader_parameter(&"glow",
		1.0 if Settings.reduce_motion else 1.0 + BREATH.x * sin(TAU * _clock / BREATH.y))
	front.modulate = Color.WHITE.darkened((1.0 - power) * DIM)
	_gear.rotation = turn * PEGS / GEAR_TEETH * TAU
	_pinion.rotation = -turn * PEGS / PINION_TEETH * TAU


func _settle(t: float) -> float:
	if Settings.reduce_motion or t > SPRING_S:
		return 0.0
	return SPRING.x * exp(-t * SPRING.y) * sin(t * SPRING.z)


func _pose_pawl() -> void:
	_pawl_node.rotation = -_pawl * PAWL_K
