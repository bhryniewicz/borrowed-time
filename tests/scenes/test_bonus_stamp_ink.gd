# BonusStampInk: nazwa bonusu wbita w stempel – tekst z tr(), mieści się na końcu linii niezależnie od długości.
extends GutTest


func test_word_fits_at_the_end_of_the_line() -> void:
	var ink := BonusStampInk.new()
	add_child_autofree(ink)
	for title in [tr(BonusStampEntry.NAME_KEY), "BONUS", "GODZINY NADLICZBOWE", "ŻÓŁĆ"]:
		ink.setup(title)
		assert_gt(ink.text_width(), 0.0)
		assert_lte(ink.text_width(), BonusStampInk.MAX_W + 0.01, title)


func test_font_has_polish_letters() -> void:
	for ch in "ĄĆĘŁŃÓŚŹŻ":
		assert_true(BonusStampInk.FONT.has_char(ch.unicode_at(0)), ch)
