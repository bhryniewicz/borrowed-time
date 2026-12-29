# Bęben destylacji (AlembicDistillDrum): ten sam walec, tabliczki i ruch co w bonusie automatu (StoneDrum, autor
# 30.12.2026), w malowanej obudowie Alembiku – rama i zapadka `alembic_drum_*` (art/v3/three/alembik_beben/, 2 px
# pliku = 1 px ekranu) oraz malowane kryształy.
extends StoneDrum

const FILE_K := 0.5  # px ekranu na px pliku
const SYM_DOTS := 3  # px rysunku kryształu na kratkę bębna – 1 : 1 z ekranem, jak symbole bonusu
const PAWL_OFFSET := Vector2(-36, 0)  # środek klatki od sworznia (px pliku)
const PAWL_K := 0.8  # wychylenie zapadki (rad na jednostkę zgięcia)
const DIM := 0.4  # tyle ciemnieje rama, gdy wnętrze gaśnie


func _init() -> void:
	super()
	front.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_dress(front.get_node(^"Housing") as Sprite2D, &"alembic_drum_frame")
	_pawl_node.hframes = 1
	_pawl_node.centered = true
	_pawl_node.offset = PAWL_OFFSET
	_dress(_pawl_node, &"alembic_drum_pawl")


func _dress(s: Sprite2D, id: StringName) -> void:
	s.texture = UiAssets.texture(id)
	s.scale = Vector2.ONE * FILE_K


## Kryształy w px pliku, zmniejszone do px ekranu.
func set_symbols(list: Array[Texture2D], _px := 1) -> void:
	var out: Array[Texture2D] = []
	for tex in list:
		if tex == null:
			out.append(null)
			continue
		var img := tex.get_image().duplicate() as Image
		if img.is_compressed():
			img.decompress()
		img.clear_mipmaps()
		img.convert(Image.FORMAT_RGBA8)
		var px := Vector2i(Vector2(img.get_size()) * FILE_K)
		img.resize(px.x, px.y, Image.INTERPOLATE_LANCZOS)
		out.append(ImageTexture.create_from_image(img))
	super(out, SYM_DOTS)


func push() -> void:
	super()
	front.modulate = Color.WHITE.darkened((1.0 - power) * DIM)


func _pose_pawl() -> void:
	_pawl_node.rotation = -_pawl * PAWL_K
