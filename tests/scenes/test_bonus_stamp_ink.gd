# BonusStampInk: nazwa bonusu wbita w stempel – tekst z tr(), w osi odcisku, z równymi kreskami po bokach.
extends GutTest


func test_word_fits_in_the_middle_of_the_line() -> void:
	var ink := BonusStampInk.new()
	add_child_autofree(ink)
	for title in [tr(BonusStampEntry.NAME_KEY), "BONUS", "GODZINY NADLICZBOWE", "ŻÓŁĆ"]:
		ink.setup(title)
		assert_gt(ink.text_width(), 0.0)
		assert_lte(ink.text_width(), BonusStampInk.MAX_W + 0.01, title)
		var r := ink.rule_spans()
		var half := ink.text_width() * 0.5 + BonusStampInk.GAP
		assert_gt(r[0].y, 80.0, title)
		assert_almost_eq(r[0].y, r[1].y, 0.01, "kreski równe: " + title)
		assert_almost_eq(r[0].x + r[0].y, BonusStampInk.PX.x * 0.5 - half, 0.01, "odstęp z lewej: " + title)
		assert_almost_eq(r[1].x, BonusStampInk.PX.x * 0.5 + half, 0.01, "odstęp z prawej: " + title)


func test_font_has_polish_letters() -> void:
	for ch in "ĄĆĘŁŃÓŚŹŻ":
		assert_true(BonusStampInk.FONT.has_char(ch.unicode_at(0)), ch)
