extends GutTest
# Skala symboli na bebnach: pieczec mniejsza, zawor 1:1 (SYM_FIT), wszystkie w jednej skali dla postoju
# i ruchu (sym_texture), symbole bojowe bez dopasowania.

var _grid: ReelGrid


func before_each() -> void:
	Save.enabled = false
	GameAPI.start_life({"seed": 11})
	_grid = ReelGrid.new()
	add_child_autofree(_grid)


func test_seal_is_smaller_than_other_symbols() -> void:
	assert_lt(ReelGrid.sym_scale("seal"), ReelGrid.SYM_SCALE)
	assert_almost_eq(ReelGrid.sym_scale("scrap"), 1.0, 0.001, "ikona licznika 1:1")
	assert_almost_eq(ReelGrid.sym_scale("skull"), 1.0, 0.001, "odcisk firmy 1:1 (ostry napis)")
	for id: String in ["wanted", "hourglass", "soul", "survivor", "bolt", "repair"]:
		assert_eq(ReelGrid.sym_scale(id), ReelGrid.SYM_SCALE, id)


func test_symbol_texture_uses_the_symbol_scale() -> void:
	for id: String in ["seal", "scrap", "wanted", "bolt"]:
		var full := UiAssets.texture(StringName("reel_sym_%s" % id)).get_size()
		assert_eq(_grid.sym_texture(id).get_size(), (full * ReelGrid.sym_scale(id)).round(), id)
