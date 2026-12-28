# Dwa druki po bokach drzwi firmy (SideDealDoors): z lewej ulotka firmy na jej papierze (hasło, warunki, kto przyjmuje,
# ile umów, pieczęć), z prawej okólnik UNDEVIL INC. o ryzyku kontroli (liczby z run.side_deals.doors).
# Tylko wygląd i teksty, nic nie liczy.
extends Control

const Bits := preload("res://scripts/ui/side_deal/side_deal_bits.gd")
const Paper := preload("res://scripts/ui/side_deal/side_deal_paper.gd")
const NOTICE := &"form_worker"
const NOTICE_SIZE := Vector2(436, 500)
const NOTICE_HEAD := Rect2(28, 20, 384, 20)
const NOTICE_X := 28.0
const NOTICE_W := 384.0
const STAMP := Rect2(222, 408, 184, 84)
const STAMP_DEG := -5.0
const SEAL_PX := 200.0
const FINE_PX := 16


## Ulotka firmy; `d` – wpis drzwi.
func setup_firm(d: Dictionary) -> void:
	var firm := str(d["firm"])
	var about: Dictionary = Run.side_deals.firm_def(firm)
	name = "Leaflet"
	_sheet(UiAssets.texture(Bits.art(firm, "paper")), Paper.SIZE)
	Bits.paper_head(self, firm, 0)
	var at: Dictionary = Paper.AREAS[firm]
	var slogan := Bits.typed(tr(str(about["slogan_key"])), 24, Pal.INK, at["title"], true, 17)
	slogan.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(slogan)
	Bits.field(self, at["gain"], "SIDE_DOOR_TERMS", tr("SIDE_DOOR_%s_HINT" % firm.to_upper()), firm)
	Bits.field(self, at["pay"], "SIDE_DOOR_REP", tr(str(about["rep_key"])), firm)
	var risk: Rect2 = at["risk"]
	add_child(Bits.typed(Bits.text("SIDE_DOOR_DEALS_FMT", {"n": int(d["deals"])}), Paper.RISK_PX, Pal.INK,
		Rect2(risk.position, Vector2(risk.size.x, 32)), true))
	add_child(Bits.typed(Bits.line(firm, "FINE", 0), FINE_PX, Bits.accent(firm),
		Rect2((at["sign"] as Vector2) + Vector2(4, 4), Vector2(204, 62)), false, 12))
	var px := SEAL_PX * float(Paper.SEAL_SCALE[firm])
	var seal := LevelPaper.art(Bits.frame(Bits.art(firm, "seal"), 2),
		Rect2((at["seal"] as Vector2) - Vector2.ONE * px * 0.5, Vector2.ONE * px))
	seal.name = "FirmSeal"
	add_child(seal)


## Okólnik Undevil: czym grozi jeden podpis u tej firmy.
func setup_notice(d: Dictionary) -> void:
	name = "Notice"
	_sheet(LevelPaper.scaled(NOTICE, Vector2i(NOTICE_SIZE)), NOTICE_SIZE)
	Bits.band(self, tr("UI_FORM_COMPANY"), tr("SIDE_DOOR_NOTICE_CODE"), NOTICE_HEAD)
	_line(tr("SIDE_DOOR_NOTICE_TITLE"), 30, Pal.INK, Rect2(NOTICE_X, 56, NOTICE_W, 40), true)
	_line(Bits.risk(float(d["risk_pct"])), 26, Pal.BLOOD, Rect2(NOTICE_X, 106, NOTICE_W, 36), true)
	_line(Bits.text("SIDE_DOOR_CHANCE_FMT", {"a": Bits.chance(float(d["chance_before"])),
		"b": Bits.chance(float(d["chance_after"]))}), 21, Pal.INK, Rect2(NOTICE_X, 146, NOTICE_W, 56))
	_line("(%s)" % tr("SIDE_UI_CHANCE_NOTE"), Paper.NOTE_PX, Pal.INK, Rect2(NOTICE_X, 204, NOTICE_W, 24))
	_line(tr("SIDE_DOOR_NOTICE_BODY"), 22, Pal.INK, Rect2(NOTICE_X, 246, NOTICE_W, 164))
	var stamp := LevelPaper.stamp(STAMP, STAMP_DEG)
	add_child(stamp)


func _line(s: String, px: int, col: Color, r: Rect2, bold := false) -> void:
	add_child(Bits.typed(s, px, col, r, bold))


func _sheet(tex: Texture2D, px: Vector2) -> void:
	size = px
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shade := LevelPaper.art(tex, Rect2(Paper.SHADOW, px))
	shade.self_modulate = Color(Pal.VOID, Paper.SHADOW_A)
	add_child(shade)
	add_child(LevelPaper.art(tex, Rect2(Vector2.ZERO, px)))
