# Wspólne klocki ekranów spotkań na trasie (scripts/ui/encounter/): kwoty słowami, ikony walut i kryształów, papier,
# dymek z kwestią. Tylko wygląd – nic nie liczy.
extends RefCounted

const Deal := preload("res://scripts/ui/side_deal/side_deal_bits.gd")
const CRYSTAL := "crystal"
const ICONS := {"blood": &"side_cur_v6_blood", "souls": &"side_cur_v6_soul", "scrap": &"icon_scrap"}
const SHADOW := Vector2(8, 10)
const SHADOW_A := 0.6
const HEAD_PX := 16
const TAIL := 24  # oderwany brzeg papieru
const TAIL_BLEND := 24

static var _papers: Dictionary = {}


static func text(key: String, args: Dictionary = {}) -> String:
	return String(TranslationServer.translate(key)).format(args)


## „45 monet”, „1 zawór”, „2 kryształy” (biernik – pasuje do „oddajesz”, „wygrywasz”).
static func amount(kind: String, n: int) -> String:
	return text(TextFmt.plural_key("ENCOUNTER_N_" + kind.to_upper(), n), {"n": n})


## „2 × Kwarc”.
static func crystals(id: String, n: int) -> String:
	var what := ScreenBanner.title_case(MachinePanelTray.name_of(StringName(id)))
	return text("ENCOUNTER_CRYSTAL_N_FMT", {"n": n, "what": what})


## „1 × Ametyst, 2 × Kwarc”.
static func crystal_list(list: Dictionary) -> String:
	return ", ".join(list.keys().map(func(id: String) -> String: return crystals(id, int(list[id]))))


## Ikona waluty wysoka na `h`, a kryształu – w kadrze `h` × `h`; środek w `mid`.
static func icon(kind: String, crystal: String, h: float, mid: Vector2) -> TextureRect:
	var t: TextureRect
	if kind == CRYSTAL:
		t = UiAssets.boxed(StringName("icon_crystal_" + crystal), Vector2.ONE * h)
	else:
		t = TextureRect.new()
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ResourceRowJ4.fit_icon(t, CurrencySkin.icon(ICONS[kind]), h)
	t.position = (mid - t.size * 0.5).round()
	return t


## Druk z twardym cieniem; treść dokłada ekran. `cut` – papier nie jest ściskany: nadmiar pliku wycięty ze środka.
static func paper(id: StringName, r: Rect2, cut := false) -> Control:
	var c := Control.new()
	c.position = r.position
	c.size = r.size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tex := _cut(id, Vector2i(r.size)) if cut else LevelPaper.scaled(id, Vector2i(r.size))
	var shade := LevelPaper.art(tex, Rect2(SHADOW, r.size))
	shade.self_modulate = Color(Pal.VOID, SHADOW_A)
	c.add_child(shade)
	var sheet := LevelPaper.art(tex, Rect2(Vector2.ZERO, r.size))
	sheet.name = "Sheet"
	c.add_child(sheet)
	return c


## Papier skrócony do `px` w jednym wymiarze (drugi wyznacza skalę): zostaje góra i lewa strona pliku, a przeciwny
## oderwany brzeg wchodzi miękkim przejściem.
static func _cut(id: StringName, px: Vector2i) -> Texture2D:
	var key := "%s@%s" % [id, px]
	if _papers.has(key):
		return _papers[key]
	var src := UiAssets.texture(id).get_size()
	var k := maxf(px.x / src.x, px.y / src.y)
	var full := LevelPaper.scaled(id, Vector2i((src * k).round())).get_image()
	var img := full.get_region(Rect2i(Vector2i.ZERO, px))
	var off := full.get_size() - px
	var wide := off.x > 0
	var edge := (px.x if wide else px.y) - TAIL
	for y in range(0 if wide else edge - TAIL_BLEND, px.y):
		for x in range(edge - TAIL_BLEND if wide else 0, px.x):
			var t := minf(1.0, float((x if wide else y) - edge + TAIL_BLEND) / TAIL_BLEND)
			img.set_pixel(x, y, img.get_pixel(x, y).lerp(full.get_pixel(x + off.x, y + off.y), t))
	_papers[key] = ImageTexture.create_from_image(img)
	return _papers[key]


## Napis maszynowy; `align` w poziomie, w pionie środek pola.
static func line(s: String, px: int, col: Color, r: Rect2, bold := false, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Deal.typed(s, px, col, r, bold)
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


## Karteczka z kwestią; klin celuje w mówiącego (`tip`, px karteczki). Tekst: dziecko `Say`.
static func speech(r: Rect2, who: String, said: String, tip: Vector2, accent: Color) -> Control:
	var box := Control.new()
	box.name = "Speech"
	box.position = r.position
	box.size = r.size
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var full := Rect2(Vector2.ZERO, r.size)
	var side := tip.x < 0.0
	var root := Vector2(6, clampf(tip.y, 40, r.size.y - 30)) if side else Vector2(tip.x, r.size.y - 6)
	var arm := Vector2(0, 18) if side else Vector2(20, 0)
	box.draw.connect(func() -> void:
		box.draw_rect(Rect2(Vector2(6, 6), r.size), Pal.INK)
		box.draw_rect(full, Pal.VOID)
		box.draw_colored_polygon(PackedVector2Array([root - arm, tip, root + arm]), Pal.VOID)
		box.draw_rect(full.grow(-3), Pal.BONE)
		var inner := arm * 0.72
		box.draw_colored_polygon(PackedVector2Array([root - inner, root + (tip - root) * 0.8, root + inner]), Pal.BONE)
		box.draw_rect(Rect2(3, 3, r.size.x - 6, 10), accent))
	box.add_child(Deal.typed(who, 20, accent, Rect2(24, 20, r.size.x - 48, 28), true))
	var say := Deal.typed(said, 26, Pal.INK, Rect2(24, 50, r.size.x - 48, r.size.y - 60))
	say.name = "Say"
	box.add_child(say)
	return box


## Odcisk spadający na druk; `done` – w chwili uderzenia. `still` – stoi od razu (wczytane spotkanie).
static func stamp(to: Control, id: StringName, box: Rect2, still: bool) -> TextureRect:
	var s := LevelPaper.stamp(box, -7.0, id)
	s.name = "Stamp"
	to.add_child(s)
	if not still:
		SummaryGambleField.fall(s, func() -> void: pass)
	return s
