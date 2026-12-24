extends GutTest
# Awaria silnika (sygnal 11): czekajacy ResourceLoader.load_threaded_get oproznia kolejke wywolan odroczonych; odroczone
# rysowanie bebnow (_draw_tape) odbieralo wtedy ten sam plik tasm i zwalnialo zeton spod zewnetrznego wywolania.

var _grid: ReelGrid


func _loading() -> bool:
	return ResourceLoader.load_threaded_get_status(_grid._frames_path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS


## Samo opoznienie: watek konczy wczytywanie w srodku oprozniania kolejki, tuz przed rysowaniem bebnow.
func _wait_loaded() -> void:
	while _loading():
		OS.delay_msec(1)


func test_draw_inside_tape_wait_does_not_collect_the_tapes() -> void:
	Save.enabled = false
	GameAPI.start_life({"seed": 11})
	_grid = ReelGrid.new()
	add_child_autofree(_grid)
	_grid.process_mode = Node.PROCESS_MODE_DISABLED
	await get_tree().process_frame
	if not _loading():
		gut.p("tasmy juz w pamieci (inny test) – brak czekania, test nie wymusza awarii")
	_wait_loaded.call_deferred()
	_grid._redraw_cells()
	assert_not_null(_grid._sf_get(), "tasmy odebrane mimo rysowania w srodku czekania")
	assert_true(_grid._sf_ready())
	GameAPI.end_life(&"test")
