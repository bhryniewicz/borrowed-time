# M9: wspolne klocki ekranow menu, ustawien, intro, pauzy i samouczkow (docs/grafika/ekrany/main_menu.md).
# Tylko kolory Pal, bez AA i zaokraglen; Theme bez zmian (style drugorzednych przyciskow jako override w kodzie).
class_name MenuUi
extends RefCounted

## Szybkosc pisania dymka (jak dymek demona w Piwnicy – cellar.gd TYPE_CPS).
const TYPE_CPS := 40.0


## Przycisk menu. primary = przycisk Theme (BLOOD, jak ROZPOCZNIJ ZYCIE na planszy 09); drugorzedny =
## VOID-2 z ramka ASH-LIGHT, hover ramka BONE; danger = DangerButton (tylko utrata postepu / zycia).
static func button(text_key: String, kind: StringName = &"secondary", width: int = 150, height: int = 18) -> Button:
	var b := Button.new()
	b.text = text_key
	b.focus_mode = Control.FOCUS_ALL
	b.custom_minimum_size = Vector2(width, height)
	b.size = Vector2(width, height)
	match kind:
		&"primary":
			pass
		&"danger":
			b.theme_type_variation = &"DangerButton"
		_:
			style_secondary(b)
	# Fokus z klawiatury (strzalki/Enter): ramka BONE jak hover – bez osobnego wariantu Theme.
	b.add_theme_stylebox_override(&"focus", UiUtil.frame(Pal.BONE, 1))
	return b


static func style_secondary(b: Button) -> void:
	var normal := UiUtil.box(Pal.VOID_2, Pal.ASH_LIGHT, 1, 0)
	_margins(normal)
	var hover := UiUtil.box(Pal.ASH, Pal.BONE, 1, 0)
	_margins(hover)
	var disabled := UiUtil.box(Pal.VOID, Pal.ASH, 1, 0)
	_margins(disabled)
	b.add_theme_stylebox_override(&"normal", normal)
	b.add_theme_stylebox_override(&"hover", hover)
	b.add_theme_stylebox_override(&"pressed", hover)
	b.add_theme_stylebox_override(&"disabled", disabled)
	b.add_theme_color_override(&"font_color", Pal.BONE_SHADE)
	b.add_theme_color_override(&"font_hover_color", Pal.BONE)
	b.add_theme_color_override(&"font_pressed_color", Pal.BONE)
	b.add_theme_color_override(&"font_focus_color", Pal.BONE_SHADE)
	b.add_theme_color_override(&"font_disabled_color", Pal.ASH_LIGHT)


static func _margins(sb: StyleBoxFlat) -> void:
	sb.content_margin_left = 4
	sb.content_margin_right = 4
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2


## Tlo nakladki: szachownica 1 px VOID na caly ekran (dithering 50 % zamiast polprzezroczystosci – STYL §3),
## to, co pod spodem, przeswituje co drugi piksel. Lapie mysz.
static func backdrop() -> TextureRect:
	var img := Image.create(2, 2, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	img.set_pixel(0, 0, Pal.VOID)
	img.set_pixel(1, 1, Pal.VOID)
	var t := TextureRect.new()
	t.name = "Backdrop"
	t.texture = ImageTexture.create_from_image(img)
	t.stretch_mode = TextureRect.STRETCH_TILE
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.position = Vector2.ZERO
	t.size = Vector2(640, 360)
	t.mouse_filter = Control.MOUSE_FILTER_STOP
	return t


## Panel jak Theme `Panel` (ASH, ramka 2 px, twardy cien 2 px w prawo-dol) wysrodkowany na ekranie 640×360.
## Wlasny StyleBox zamiast Theme: cien Theme (shadow_size 1) rysuje sie z rozmyciem i daje piksele spoza palety
## (#0e0d0f, #121215 na krawedzi) – tu cien to osobny prostokat VOID (show_behind_parent), ramka VOID.
static func centered_panel(size: Vector2) -> Panel:
	var p := Panel.new()
	p.size = size
	p.position = Vector2(floori((640 - size.x) / 2.0), floori((360 - size.y) / 2.0))
	p.add_theme_stylebox_override(&"panel", UiUtil.box(Pal.ASH, Pal.VOID, 2))
	var shadow := ColorRect.new()
	shadow.name = "Shadow"
	shadow.color = Pal.VOID
	shadow.position = Vector2(2, 2)
	shadow.size = size
	shadow.show_behind_parent = true
	shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(shadow)
	return p


## Pisanie literka po literce (jak dymek demona); reduce_motion = od razu caly tekst. Zwraca tween albo null.
static func type_text(host: Node, label: Label, text: String) -> Tween:
	label.text = text
	if bool(FlowUi.setting(&"reduce_motion", false)):
		label.visible_characters = -1
		return null
	label.visible_characters = 0
	var count := label.get_total_character_count()
	var tw := host.create_tween()
	tw.tween_property(label, "visible_characters", count, maxf(count / TYPE_CPS, 0.05))
	return tw


## Ramka portretu demona: InnerPanel + demon.png w calkowitej skali.
static func demon_portrait(scale: int) -> PanelContainer:
	var p := PanelContainer.new()
	p.name = "Portrait"
	p.theme_type_variation = &"InnerPanel"
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var face := UiUtil.sprite(preload("res://assets/sprites/board/demon.png"), scale)
	face.name = "Face"
	p.add_child(face)
	p.custom_minimum_size = Vector2(20 * scale + 2, 20 * scale + 2)
	p.size = p.custom_minimum_size
	return p
