# ScreenBannerCenter – duży sztandar tytułu na środku (menu pauzy, 22.12.2026): ta sama tkanina, krój i napis co
# ScreenBannerBig, ale oba końce postrzępione – prawa połowa rysowana drugi raz w odbiciu, więc wzór tkaniny schodzi
# się na środku bez szwu. Bez wjazdu z lewej (`play_in` / `play_out` nie używać) – ekran sam go odsłania.
# „Ogranicz ruch” – końce nieruchome (ScreenBanner).
#
# API:  ScreenBannerCenter.attach_center(parent, "UI_PAUSE_TITLE"[, SMALL]) → `size` = cały sztandar,
#       `position` ustawia ekran
class_name ScreenBannerCenter
extends ScreenBannerBig

const PAD := 34.0  # px ekranu: napis od początku postrzępionego końca (z obu stron)
const SMALL := 2.0  # mniejszy sztandar (Ustawienia, twórcy – autor 24.12.2026)
const MIN_W := 300.0  # najkrótszy pas tkaniny bez końców


static func attach_center(parent: Node, key: String, scale_px := SC) -> ScreenBannerCenter:
	var b := ScreenBannerCenter.new()
	b.sc = scale_px
	b.name = "ScreenBanner"
	parent.add_child(b)
	b.z_index = 0
	b.set_title(key)
	return b


## `_mid_w` = połowa pasa tkaniny (px grafiki), litery liczone od środka sztandaru.
func _relayout() -> void:
	super()
	if _label == null:
		return
	var w := _width(title_font(), _label.text)
	for i in _char_x.size():
		_char_x[i] = roundf(_char_x[i] - BIG_PAD_L * _k() - w * 0.5)
	_mid_w = ceili(maxf(MIN_W * _k(), w + PAD * _k() * 2.0) * 0.5 / sc)
	size = Vector2(_len() * sc * 2.0, _big_h() + CLOTH_SHADOW.y * _k())
	custom_minimum_size = size
	queue_redraw()


func _draw() -> void:
	var mid := Vector2(size.x * 0.5, 0)
	for pass_i in 2:  # 0 – cień, 1 – tkanina
		var off := CLOTH_SHADOW * _k() if pass_i == 0 else Vector2.ZERO
		var col := Color(Pal.INK, SHADOW_A) if pass_i == 0 else Color.WHITE
		for side: float in [1.0, -1.0]:
			draw_set_transform(mid, 0.0, Vector2(side, 1.0))
			_strips(_mid, 0, _mid_w, off, col)
			_strips(_tail, _mid_w, _len(), off, col)
			if pass_i == 1:
				_seam()
	draw_set_transform(mid)
	_draw_text()
