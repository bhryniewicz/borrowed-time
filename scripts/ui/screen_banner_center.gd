# ScreenBannerCenter – sztandar tytułu na środku (menu pauzy, Ustawienia, twórcy): ta sama tkanina i krój co
# ScreenBanner, w skali ×2, ale oba końce postrzępione – lewy to osobny kawałek (BannerCloth.draw_left), więc fałdy
# biegną przez cały sztandar w jedną stronę, bez odbicia. Napis rysowany literami. Nieruchomy – ekran sam go odsłania.
# Jeden rozmiar na wszystkich ekranach, niezależnie od napisu (autor 24.12.2026; wzór – Ustawienia).
#
# API:  ScreenBannerCenter.attach_center(parent, "UI_PAUSE_TITLE") → `size` = cały sztandar, `position` ustawia ekran
class_name ScreenBannerCenter
extends ScreenBanner

const SC := 2.0  # krotność grafiki
const HALF_W := 85  # połowa pasa tkaniny bez końca (px grafiki) – „Ustawienia” z odstępem
const FONT := 67
const OUTLINE := 11
const TEXT_SHADOW := Vector2(0, 16.0 / 3.0)
const CLOTH_SHADOW := Vector2(0, 8)

var _char_x: PackedFloat32Array = []  # lewa krawędź liter od środka sztandaru (px ekranu)


static func attach_center(parent: Node, key: String) -> ScreenBannerCenter:
	var b := ScreenBannerCenter.new()
	b.name = "ScreenBanner"
	parent.add_child(b)
	b.z_index = 0
	b.set_title(key)
	return b


func _ready() -> void:
	super()
	_label.visible = false


## Połowa długości sztandaru z końcem (px grafiki).
static func half_len() -> int:
	return HALF_W + BannerCloth.TAIL


static func _text_w(t: String) -> float:
	return BannerCloth.font().get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT).x


func _relayout() -> void:
	if _label == null:
		return
	var text := _label.text
	var mid := _text_w(text) * 0.5
	_char_x.clear()
	for i in text.length():
		_char_x.append(roundf(_text_w(text.left(i + 1)) - _text_w(text[i]) - mid))  # z kerningiem
	size = Vector2(half_len() * SC * 2.0, BannerCloth.HEIGHT * SC + CLOTH_SHADOW.y)
	custom_minimum_size = size
	queue_redraw()


func _draw() -> void:
	for pass_i in 2:  # 0 – cień, 1 – tkanina
		var off := CLOTH_SHADOW if pass_i == 0 else Vector2.ZERO
		var col := Color(Pal.INK, SHADOW_A) if pass_i == 0 else Color.WHITE
		BannerCloth.draw(self, half_len() * 2.0, SC, off, col, BannerCloth.TAIL)
		BannerCloth.draw_left(self, SC, off, col, pass_i == 1)
	draw_set_transform(Vector2(size.x * 0.5, 0))
	_draw_text()


## Litery warstwami (cień, obrys, litera), żeby obrys nie wchodził na sąsiada.
func _draw_text() -> void:
	var font := BannerCloth.font()
	var y := baseline(BannerCloth.HEIGHT * SC, FONT)
	for pass_i in 3:
		for i in _char_x.size():
			var at := Vector2(_char_x[i], y)
			var ch := _label.text[i]
			match pass_i:
				0:
					draw_string_outline(font, at + TEXT_SHADOW, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT, OUTLINE, Pal.INK)
				1:
					draw_string_outline(font, at, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT, OUTLINE, Pal.VOID_DEEP)
				2:
					draw_string(font, at, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT, Pal.FLESH)
