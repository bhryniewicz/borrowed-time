# Neonowy znak na karcie pracownika (CharInfoBody): zielony plus przy zalecie, czerwony minus przy wadzie.
# Rurka z jasnym rdzeniem i poświatą w barwie znaku; obraz liczony raz na znak. Bez ruchu.
extends TextureRect

const PX := 40  # pole znaku razem z poświatą
const ARM := 6.5  # pół długości ramienia
const TUBE := 3.2  # promień rurki
const CORE := 0.8  # promień jasnego rdzenia
const GLOW := 10.0  # zasięg poświaty
const GLOW_A := 0.8

static var _cache: Dictionary = {}

var plus := true


func _init(p_plus: bool) -> void:
	plus = p_plus
	name = "Plus" if plus else "Minus"
	texture = _tex(plus)
	size = Vector2(PX, PX)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	mouse_filter = Control.MOUSE_FILTER_IGNORE


static func _tex(p_plus: bool) -> Texture2D:
	if _cache.has(p_plus):
		return _cache[p_plus]
	var col := Pal.GRACE if p_plus else Pal.ALARM
	var img := Image.create(PX, PX, false, Image.FORMAT_RGBA8)
	for y in PX:
		for x in PX:
			var p := (Vector2(x, y) + Vector2(0.5, 0.5) - Vector2(PX, PX) * 0.5).abs()
			var d := Vector2(maxf(p.x - ARM, 0.0), p.y).length()
			if p_plus:
				d = minf(d, Vector2(p.x, maxf(p.y - ARM, 0.0)).length())
			var halo := GLOW_A * pow(clampf(1.0 - (d - TUBE) / GLOW, 0.0, 1.0), 2.0)
			var tube := clampf(TUBE + 0.5 - d, 0.0, 1.0)
			var core := clampf(CORE + 0.5 - d, 0.0, 1.0)
			img.set_pixel(x, y, Color(col.lerp(Pal.BONE, core * 0.8), maxf(halo, tube)))
	_cache[p_plus] = ImageTexture.create_from_image(img)
	return _cache[p_plus]
