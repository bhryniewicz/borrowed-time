extends GutTest
## UiBits.short_num – skracanie liczb w licznikach prawego panelu (18.12.2026): k / M, zawsze w dół.


func test_short_num() -> void:
	var cases := {0: "0", 6: "6", 110: "110", 999: "999", 1000: "1k", 1100: "1.1k", 1199: "1.1k", 1999: "1.9k",
		12345: "12.3k", 25400: "25.4k", 99999: "99.9k", 100000: "100k", 125400: "125k", 999999: "999k",
		1000000: "1M", 1250000: "1.2M", 45600000: "45.6M", 2000000000: "2B", -1100: "-1.1k"}
	for n: int in cases:
		assert_eq(UiBits.short_num(n), cases[n], "short_num(%d)" % n)


func test_short_num_fits_five_chars() -> void:
	for n: int in [6, 110, 1100, 25400, 99999, 125400, 999999, 1250000, 999999999]:
		assert_lte(UiBits.short_num(n).length(), 5, "short_num(%d)" % n)
