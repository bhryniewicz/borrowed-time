# BloodStain (system designu, Maszyny/Gore): plama krwi na posadzce – osobny węzeł, nigdy wtopiona w sprite Maszyny.
# 3 kształty `stain_1..3` ×3, obrót 0/90/180/270 (obrót obrazu o 90° – piksele zostają ostre). Wariant i obrót
# deterministycznie z hash(id ofiary) – bez generatora (nie z Rng – strumienie gry zostają nietknięte, Q-043 p. 4).
# Widoczna tylko przy Settings.blood_mode == full; zmiana ustawienia działa natychmiast. Leży do końca życia.
class_name BloodStain
extends TextureRect

const VARIANTS: Array[StringName] = [&"stain_1", &"stain_2", &"stain_3"]

static var _cache: Dictionary = {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	EventBus.settings_changed.connect(_on_settings)
	_apply_mode()


## Ustawia kształt i obrót z id ofiary. `center` – środek plamy w układzie rodzica.
func setup(victim_id: int, center: Vector2) -> void:
	var id: StringName = VARIANTS[absi(hash("%d:shape" % victim_id)) % VARIANTS.size()]
	var quarter := absi(hash("%d:rot" % victim_id)) % 4
	var tex := _rotated(id, quarter)
	var s := UiAssets.scale_of(id)
	texture = tex
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	# v3 (G5): plama v3 64×48… × display_scale (CellarArt), obrót o 90° zamienia boki; filtr liniowy
	var sz := UiAssets.screen_size(id)
	size = Vector2(sz.y, sz.x) if quarter % 2 == 1 else sz
	UiAssets.linear(self, UiAssets.is_art(id))
	if UiAssets.is_art(id):
		s = 1
	position = (center - size * 0.5).floor()
	position = Vector2(position.x - fposmod(position.x, s), position.y - fposmod(position.y, s))


func _on_settings(p: Dictionary) -> void:
	if String(p.get("key", "")) == "blood_mode":
		_apply_mode()


func _apply_mode() -> void:
	visible = Settings.blood_mode == &"full"


static func _rotated(id: StringName, quarter: int) -> Texture2D:
	var key := "%s:%d" % [id, quarter]
	if _cache.has(key):
		return _cache[key]
	var base := UiAssets.texture(id)
	var img := base.get_image()
	if img == null:
		return base
	img = img.duplicate() as Image
	for i in quarter:
		img.rotate_90(CLOCKWISE)
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex
