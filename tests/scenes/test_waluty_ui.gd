# Waluty 15.11 (Q-317, D255–D256): UI bez pełnej gry.
# - CogBits.cost_row: chip waluty gałęzi (+ osobny chip dopłaty piasku), brak środków – liczba `alarm`,
# - J4DemonBar: rząd Nadpłaty `PAY ×2` (kwota `overpay_*`, dostępność `can_overpay_*`),
# - J4TributeBadge.debt_text: `DEBT ×1.5 · 2` / `DEBT ×1.5 · NOW` / brak długu.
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


func test_overpay_row() -> void:
	var b := (load("res://scenes/ui/hud/j4f/demon_bar_j4.tscn") as PackedScene).instantiate() as J4DemonBar
	b.v4 = true
	add_child_autofree(b)
	b.sync({"tribute": {"state": "demanded", "blood": 40, "souls": 25, "can_blood": true, "can_souls": true,
		"overpay_blood": 80, "overpay_souls": 50, "can_overpay_blood": true, "can_overpay_souls": false,
		"overpay_mult": 2.0, "overpay_sand_s": 10.0, "overpaid": 0, "overpay_limit": 6,
		"left_s": 10.0, "total_s": 15.0, "deadline_s": 10.0}}, 0.0)
	var ob := b.find_child("Overpay_blood", true, false) as Button
	var os := b.find_child("Overpay_souls", true, false) as Button
	assert_true(ob.is_visible_in_tree(), "żądanie – rząd PAY ×2")
	assert_string_contains(ob.text, "80")
	assert_string_contains(ob.text, "0:10")
	assert_false(ob.disabled)
	assert_true(os.disabled, "can_overpay_souls false – wyłączony")


func test_debt_text() -> void:
	assert_eq(J4TributeBadge.debt_text({"debt_left": 0, "debt_next_mult": 1.0}), "")
	assert_string_contains(J4TributeBadge.debt_text({"debt_left": 2, "debt_next_mult": 1.5}), "1.5")
	assert_string_contains(J4TributeBadge.debt_text({"debt_left": 2, "debt_next_mult": 1.5}), "2")
	assert_ne(J4TributeBadge.debt_text({"debt_left": 0, "demanded": true, "debt_mult": 1.5}), "",
		"żądanie z narzutem – DEBT ×1.5 · NOW")
