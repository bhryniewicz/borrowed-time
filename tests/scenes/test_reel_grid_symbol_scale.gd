extends GutTest
# Skala symboli na bebnach: korona i pieczec dodatkowo mniejsze (SYM_FIT), wszystkie w jednej skali dla postoju
# i ruchu (sym_texture), symbole bojowe bez dopasowania.

var _grid: ReelGrid


func before_each() -> void:
	Save.enabled = false
	GameAPI.start_life({"seed": 11})
	_grid = ReelGrid.new()
	add_child_autofree(_grid)


func test_crown_and_seal_are_smaller_than_other_symbols() -> void:
	for id: String in ["crown", "seal"]:
		assert_lt(ReelGrid.sym_scale(id), ReelGrid.SYM_SCALE, id)
	for id: String in ["key", "hourglass", "soul", "survivor", "bolt", "repair"]:
		assert_eq(ReelGrid.sym_scale(id), ReelGrid.SYM_SCALE, id)


func test_symbol_texture_uses_the_symbol_scale() -> void:
	for id: String in ["crown", "seal", "key", "bolt"]:
		var full := UiAssets.texture(StringName("reel_sym_%s" % id)).get_size()
		assert_eq(_grid.sym_texture(id).get_size(), (full * ReelGrid.sym_scale(id)).round(), id)
