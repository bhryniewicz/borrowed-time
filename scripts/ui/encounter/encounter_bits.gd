# Wspólne klocki ekranów spotkań na trasie (scripts/ui/encounter/): kwoty słowami, ikony walut i kryształów, papier
# z paskiem firmy, stempel. Tylko wygląd – nic nie liczy.
extends RefCounted

const Deal := preload("res://scripts/ui/side_deal/side_deal_bits.gd")
const CRYSTAL := "crystal"
const DECREE := "decree"
const CONTROLLER := &"reel_sym_controller"  # znak Kontroli: ten sam kontroler co na automacie
const ICONS := {"blood": &"side_cur_v6_blood", "souls": &"side_cur_v6_soul", "scrap": &"icon_scrap"}
const SHADOW := Vector2(8, 10)
const SHADOW_A := 0.6
const HEAD_PX := 16
const HEAD_X := 34.0
const HEAD_Y := 22.0
const HEAD_H := 25.0
const HEAD_RIGHT := 26.0
## Układ druków na ekranie 1920×1080 (autor 30.12.2026): pojedynczy druk wyraźnie odsunięty od prawej krawędzi,
## rząd druków Pasera co najmniej 100 px (licząc z cieniem).
const SHEETS_RIGHT := 1700.0
const TRADE_RIGHT := 1812.0
const SHEETS_MID := 600.0  # środek w pionie
const SHEET_BOX := Vector2(560, 640)  # jeden druk (wszystko poza Paserem); papier ma 600 px, więc bez rozciągania
const SHEET_PAD := 40.0
const SHEET_W := SHEET_BOX.x - SHEET_PAD * 2.0
const SHEET_COL_W := 232.0  # jedna z dwóch kolumn (pola ze znakami)
const TRADE_BOX := Vector2(340, 400)  # trzy druki Pasera
const TRADE_GAP := 10.0
const TRADE_MID := 520.0
const TAIL := 24  # oderwany brzeg papieru
const TAIL_BLEND := 24

static var _papers: Dictionary = {}


static func text(key: String, args: Dictionary = {}) -> String:
	return String(TranslationServer.translate(key)).format(args)


## „45 monet”, „1 zawór” (biernik – pasuje do „dostajesz”).
static func amount(kind: String, n: int) -> String:
	return text(TextFmt.plural_key("ENCOUNTER_N_" + kind.to_upper(), n), {"n": n})


## „2 × Kwarc”.
static func crystals(id: String, n: int) -> String:
	var what := ScreenBanner.title_case(MachinePanelTray.name_of(StringName(id)))
	return text("ENCOUNTER_CRYSTAL_N_FMT", {"n": n, "what": what})


## Ikona waluty wysoka na `h`, a kryształu i Kontroli – w kadrze `h` × `h`; środek w `mid`. Kryształ bez id: kwarc.
static func icon(kind: String, crystal: String, h: float, mid: Vector2) -> TextureRect:
	var t: TextureRect
	if kind == CRYSTAL:
		t = UiAssets.boxed(StringName("icon_crystal_" + (crystal if crystal != "" else "quartz")), Vector2.ONE * h)
	elif kind == DECREE:
		t = UiAssets.boxed(CONTROLLER, Vector2.ONE * h)
	else:
		t = TextureRect.new()
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ResourceRowJ4.fit_icon(t, CurrencySkin.icon(ICONS[kind]), h)
	t.position = (mid - t.size * 0.5).round()
	return t


## Druk z twardym cieniem; treść dokłada ekran. `cut` – papier nie jest ściskany: nadmiar pliku wycięty.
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


## Papier skrócony do `px` w obu wymiarach, bez zmiany skali: zostaje góra i lewa strona pliku, a przeciwny oderwany
## brzeg wchodzi miękkim przejściem.
static func _cut(id: StringName, px: Vector2i) -> Texture2D:
	var key := "%s@%s" % [id, px]
	if not _papers.has(key):
		var img := LevelPaper.scaled(id, Vector2i(UiAssets.texture(id).get_size())).get_image()
		_papers[key] = ImageTexture.create_from_image(_shorten(_shorten(img, px.x, true), px.y, false))
	return _papers[key]


static func _shorten(full: Image, to: int, wide: bool) -> Image:
	var px := Vector2i(to, full.get_height()) if wide else Vector2i(full.get_width(), to)
	var off := full.get_size() - px
	var img := full.get_region(Rect2i(Vector2i.ZERO, px))
	var edge := to - TAIL
	for y in range(0 if wide else edge - TAIL_BLEND, px.y):
		for x in range(edge - TAIL_BLEND if wide else 0, px.x):
			var t := minf(1.0, float((x if wide else y) - edge + TAIL_BLEND) / TAIL_BLEND)
			img.set_pixel(x, y, img.get_pixel(x, y).lerp(full.get_pixel(x + off.x, y + off.y), t))
	return img


## Napis maszynowy; `align` w poziomie, w pionie środek pola.
static func line(s: String, px: int, col: Color, r: Rect2, bold := false, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Deal.typed(s, px, col, r, bold)
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


## Tekst łamany na wiersze, wyśrodkowany w polu.
static func wrapped(s: String, px: int, r: Rect2) -> Label:
	var l := Deal.typed(s, px, Pal.INK, r)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


## Napisy na czerwonym pasku druku: firma z lewej, kod z prawej.
static func head(to: Control, code: String) -> void:
	var r := Rect2(HEAD_X, HEAD_Y, to.size.x - HEAD_X - HEAD_RIGHT, HEAD_H)
	to.add_child(line(text("UI_FORM_COMPANY"), HEAD_PX, Pal.BONE, r, true))
	to.add_child(line(code, HEAD_PX, Pal.BONE, r, true, HORIZONTAL_ALIGNMENT_RIGHT))


## Gruba strzałka w dół, środek w `mid`; obrót ustala ekran.
static func arrow(mid: Vector2) -> Control:
	var a := Control.new()
	a.name = "Arrow"
	a.position = mid
	a.mouse_filter = Control.MOUSE_FILTER_IGNORE
	a.draw.connect(func() -> void:
		a.draw_rect(Rect2(-4, -20, 8, 24), Pal.SCAB_DEEP)
		a.draw_colored_polygon(PackedVector2Array([Vector2(-14, 4), Vector2(14, 4), Vector2(0, 20)]), Pal.SCAB_DEEP))
	return a


## Lewy górny róg druku (albo rzędu druków) przy prawym brzegu ekranu; `mid` – środek w pionie.
static func sheet_at(box: Vector2, mid := SHEETS_MID, right := SHEETS_RIGHT) -> Vector2:
	return Vector2(right - box.x, roundf(mid - box.y * 0.5))


## Odcisk spadający na druk; `done` – w chwili uderzenia. `still` – stoi od razu (wczytane spotkanie).
static func stamp(to: Control, id: StringName, box: Rect2, still: bool) -> TextureRect:
	var s := LevelPaper.stamp(box, -7.0, id)
	s.name = "Stamp"
	to.add_child(s)
	if not still:
		SummaryGambleField.fall(s, func() -> void: pass)
	return s
