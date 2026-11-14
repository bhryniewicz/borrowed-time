# Drewniany słup Piwnicy v4 (Z22, D222; makieta ScreenCellar-v4 `.beam`, `.chain`): jedyny podział między polem gry
# a prawym panelem – 32 px (ekran x 1532…1564, pełna wysokość), na nim łańcuch z hakami (x 1536, y 0…500).
# Grafiki z manifestu (`cellar_beam_v4` kafelkowany w pionie przy wyższym ekranie, `cellar_beam_chain`) – dziś
# placeholdery w tokenach palety (art/v3/gen_cellar_v4.py) do czasu ilustracji v3. Tylko rysuje.
class_name J4Beam
extends Control

const W := 32
const CHAIN_AT := Vector2(4, 0)

var _beam: TextureRect
var _chain: TextureRect


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_beam = TextureRect.new()
	_beam.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_beam.texture = UiAssets.texture(&"cellar_beam_v4")
	_beam.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_beam.stretch_mode = TextureRect.STRETCH_TILE
	_beam.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UiAssets.apply_filter(_beam, &"cellar_beam_v4")
	add_child(_beam)
	_chain = UiAssets.sprite(&"cellar_beam_chain")
	_chain.position = CHAIN_AT
	add_child(_chain)
