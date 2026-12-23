# AlembicDistillForm – PROPOZYCJA (23.12.2026): jeden z dwóch druków przy odbiorze naczynia (wygląd i stempel –
# SurvivorForm). `take` – ODBIERZ: na zdjęciu kamień, który gracz ma, pod tytułem co i ile. `more` – DESTYLUJ DALEJ:
# na zdjęciu wielki bęben, pod tytułem duża szansa i kamień o poziom wyższy, niżej wprost, co przepada przy porażce.
# Dane gotowe od rodzica: opt = {key, no, name, enabled, why_text, gem, line, note, pct}.
class_name AlembicDistillForm
extends SurvivorForm

const GEM_PX := 192.0
const GEM_C := Vector2(221, 226)
const PIC_DIM := 0.45
const BIG := Rect2(36, 458, 370, 58)
const NOTE := Rect2(36, 518, 370, 42)
const PCT_PX := 58
const LINE_PX := 40
const NOTE_PX := 22
const NEXT_ICON := 64.0


func _doc_text(no: int) -> String:
	return tr("UI_DISTILL_DOC_FMT").format({"n": no})


func _photo_texture() -> Texture2D:
	return UiAssets.texture(&"distill_photo_wheel") if _more() else UiAssets.texture(&"form_photo_alembic")


func _more() -> bool:
	return str(opt.get("key", "")) == "more"


func _build() -> void:
	super()
	var photo := _sheet.get_node("Photo") as TextureRect
	photo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _more():
		return
	photo.modulate = LevelPaper.shade(PIC_DIM)
	var at := photo.get_index() + 1
	for i in 2:  # twardy cień i kamień na zdjęciu, pod wydartym brzegiem papieru
		var g := _gem(str(opt["gem"]), GEM_C + Vector2(6, 9) * float(1 - i), GEM_PX)
		g.self_modulate = Color.WHITE if i == 1 else Color(0, 0, 0, 0.7)
		_sheet.add_child(g)
		_sheet.move_child(g, at + i)


func _gem(key: String, c: Vector2, px: float) -> TextureRect:
	var native := 28.0 if key == AlembicStore.SOULS else 32.0
	var s := Vector2.ONE * native * roundf(px / 32.0)
	var g := LevelPaper.art(UiAssets.texture(AlembicStore.icon_id(key)), Rect2((c - s * 0.5).round(), s))
	UiAssets.apply_filter(g, AlembicStore.icon_id(key))
	return g


func _desc(_r: Rect2) -> void:
	var line := str(opt["line"])
	var x := 0.0
	if _more():
		var pct := "%d%%" % int(opt["pct"])
		_put(pct, PCT_PX, Pal.BLOOD, Rect2(BIG.position + Vector2(0, 4), BIG.size))
		x = roundf(_text_w(DocFont.BOLD, pct, PCT_PX)) + 14.0
		var c := BIG.position + Vector2(x + NEXT_ICON * 0.5, BIG.size.y * 0.5 - 6.0)  # nad wierszem straty
		_sheet.add_child(_gem(str(opt["gem"]), c, NEXT_ICON))
		x += NEXT_ICON + 10.0
	var px := LINE_PX
	while px > 20 and _text_w(DocFont.BOLD, line, px) > BIG.size.x - x:
		px -= 1
	_put(line, px, Pal.INK, Rect2(BIG.position + Vector2(x, 3), BIG.size - Vector2(x, 0)))
	var note := str(opt["note"])
	var l := LevelPaper.body(note, Pal.BLOOD if _more() else Pal.SCAB_DEEP, NOTE)
	_fit(l, note, NOTE_PX, 15, _more(), NOTE.size)
	_sheet.add_child(l)


func _put(s: String, px: int, col: Color, r: Rect2) -> void:
	var l := LevelPaper.ink(s, px, col, r)
	DocFont.apply(l, px, true)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_sheet.add_child(l)
