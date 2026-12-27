extends GutTest
# FloorSystem bez drog (phase.paths.enabled false; gniazda: test_nests).
# M2 §12: siatka 5×3, ksztalty 1 / 2 / 4, zwalnianie, 15 miejsc.

var fl: FloorSystem


func before_each() -> void:
	DB.balance.override("phase.paths.enabled", false)
	fl = FloorSystem.new()


func after_each() -> void:
	DB.reset_overrides()


func test_grid_from_balance() -> void:
	assert_eq(fl.size(), 15)
	assert_eq(fl.cols, 5)
	assert_eq(fl.rows, 3)


func test_find_place_size1_row_major() -> void:
	assert_eq(fl.find_place(1), [0] as Array[int])
	fl.occupy([0, 1] as Array[int], 1)
	assert_eq(fl.find_place(1), [2] as Array[int])


func test_find_place_size2_adjacent() -> void:
	fl.occupy([1] as Array[int], 1)
	assert_eq(fl.find_place(2), [2, 3] as Array[int], "pierwsza wolna para w rzedzie")
	fl.occupy([3] as Array[int], 2)
	assert_eq(fl.find_place(2), [5, 6] as Array[int], "para nie przechodzi przez koniec rzedu")


func test_find_place_size4_square() -> void:
	assert_eq(fl.find_place(4), [0, 1, 5, 6] as Array[int])
	fl.occupy([6] as Array[int], 1)
	assert_eq(fl.find_place(4), [2, 3, 7, 8] as Array[int])


func test_release_frees_cells() -> void:
	fl.occupy([0, 1] as Array[int], 7)
	assert_eq(fl.free_count(), 13)
	assert_eq(fl.release(7), [0, 1] as Array[int])
	assert_eq(fl.free_count(), 15)
	assert_eq(fl.find_place(1), [0] as Array[int])


func test_15_max() -> void:
	for i in 15:
		var p := fl.find_place(1)
		assert_eq(p.size(), 1)
		fl.occupy(p, i + 1)
	assert_true(fl.find_place(1).is_empty(), "16. Maszyna sie nie miesci")


func test_cell_to_px_from_balance() -> void:
	assert_eq(fl.cell_to_px(0), Vector2(400, 440))  # autor 16.11 +60, 19.11 +40: Maszyny niżej
	assert_eq(fl.cell_to_px(6), Vector2(400 + 204, 440 + 180))  # autor 20.11: cell_w_px 204
