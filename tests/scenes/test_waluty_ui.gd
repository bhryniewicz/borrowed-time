# Waluty 15.11 (Q-317, D255–D256): UI bez pełnej gry.
# - CogBits.cost_row: chip waluty gałęzi (+ osobny chip dopłaty piasku), brak środków – liczba `alarm`,
extends GutTest


func before_all() -> void:
	Settings.set(&"persist", false)


func test_cost_row_currency_and_surcharge() -> void:
	var one := CogBits.cost_row({"cost": {"blood": 20, "souls": 0, "sand_s": 0}, "currency": "blood"})
	add_child_autofree(one)
	assert_eq(one.get_child_count(), 1, "zwykła zębatka – sam chip Krwi")
	var two := CogBits.cost_row({"cost": {"blood": 0, "souls": 145, "sand_s": 15}, "currency": "souls"}, "need_souls")
	add_child_autofree(two)
	assert_eq(two.get_child_count(), 2, "NOTABLE – chip Dusz + chip dopłaty piasku")
	var souls_l := two.get_child(0).find_children("*", "Label", true, false)[0] as Label
	assert_eq(souls_l.text, "145")
	assert_eq(souls_l.get_theme_color(&"font_color"), Pal.ALARM, "brak Dusz – liczba alarm")
	var sand_l := two.get_child(1).find_children("*", "Label", true, false)[0] as Label
	assert_eq(sand_l.text, "+0:15")
	var formula := CogBits.cost_row({"cost": {"blood": 0, "souls": 0, "sand_s": 40}, "currency": "sand"})
	add_child_autofree(formula)
	assert_eq((formula.get_child(0).find_children("*", "Label", true, false)[0] as Label).text, "0:40",
		"tryb formula – cena w piasku bez plusa")
