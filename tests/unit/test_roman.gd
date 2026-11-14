extends GutTest
# Wybór postaci v6 (14.11.2026): numer życia w `BEGIN LIFE <n>` cyframi rzymskimi – CharBits.to_roman.


func test_to_roman_samples() -> void:
	var cases := {1: "I", 3: "III", 4: "IV", 9: "IX", 14: "XIV", 40: "XL"}
	for n: int in cases:
		assert_eq(CharBits.to_roman(n), cases[n], "to_roman(%d)" % n)


func test_to_roman_1_to_40_round_trip() -> void:
	var digits := {"I": 1, "V": 5, "X": 10, "L": 50}
	for n in range(1, 41):
		var r := CharBits.to_roman(n)
		var total := 0
		for i in r.length():
			var v: int = digits[r[i]]
			var nxt: int = digits[r[i + 1]] if i + 1 < r.length() else 0
			total += -v if v < nxt else v
		assert_eq(total, n, "%d → %s" % [n, r])


func test_roman_alias() -> void:
	assert_eq(CharBits.roman(5), "V")
