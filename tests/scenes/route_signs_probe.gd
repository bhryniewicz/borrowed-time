# Plansza znaków paska trasy: każdy przystanek we wszystkich stanach, ×4, rysowany przez RouteBar i RouteGate.
#   LP_NATIVE_VECTOR_WIDTH=256 xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3
#     --audio-driver Dummy --path . res://tests/scenes/route_signs_probe.tscn -- --out=<plik.png>
#     [--only=mini_boss,floor_boss,boss] (tylko te rodzaje) [--bosses=skull] (zestaw znaków bossów)
extends Node

const BAR := preload("res://scenes/ui/route/route_bar.tscn")
const ROUTE := preload("res://scripts/ui/route/route_bar.gd")
const ZOOM := 4.0
const CELL := Vector2(100, 92)  # px paska widoczne w kafelku
const GAP := 12.0
const LEFT := 400.0
const TOP := 150.0
const FONT_PX := 32
## [podpis, miejsce znaku na trasie, miejsce wózka, świeci, pod kursorem]
const COLS := [["ZALICZONY", 1, 2, false, false], ["BIEŻĄCY", 1, 1, false, false],
	["NASTĘPNY\n(trwa walka)", 1, 0, false, false], ["NASTĘPNY\n(świeci, klik)", 1, 0, true, false],
	["POD KURSOREM", 1, 0, true, true], ["DALSZY", 2, 0, false, false]]
const FLOOR := "floor_boss"  # mini-boss na końcu trasy
const ROWS := [["Walka", "battle", ""], ["MINI-BOSS", "mini_boss", ""], ["BOSS\nPIĘTRA", FLOOR, ""],
	["BOSS", "boss", ""],
	["CO DALEJ?", "choice", ""], ["Sklep", "shop", ""],
	["Pokój „?”", "mystery", ""],
	["KRYSZTAŁARZ", "crystal", ""], ["ZAKŁAD", "wager", ""], ["DOBRY – A\npodkowa\n(wpięta)", "gift", "good_horseshoe"],
	["DOBRY – B\nkoniczyna", "gift", "good_clover"], ["DOBRY – C\npieczęć\nz aureolą", "gift", "good_halo"],
	["ZŁY – A\nczarny kot\n(wpięty)", "saboteur", "bad_cat"], ["ZŁY\nkruk", "saboteur", "bad_raven"],
	["ZŁY\npęknięta\npodkowa", "saboteur", "bad_horseshoe"], ["ZŁY\nzgasła\nświeca", "saboteur", "bad_candle"],
	["ZŁY\nkrwawe oko", "saboteur", "bad_eye"],
	["ZŁY\nklepsydra", "saboteur", "bad_hourglass"], ["ZŁY\nzębatka", "saboteur", "bad_gear"],
	["ZŁY\nrozdarty druk", "saboteur", "bad_claw"], ["ZŁY\nostrzeżenie", "saboteur", "bad_warning"],
	["ZŁY – B\nczaszka", "saboteur", "bad_skull"], ["ZŁY – C\nzłamana\npieczęć", "saboteur", "bad_seal"]]

var _view := SubViewport.new()
var _rows: Array = ROWS


func _ready() -> void:
	var out := "user://znaki.png"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		elif a.begins_with("--only="):
			var only := a.trim_prefix("--only=").split(",")
			_rows = ROWS.filter(func(row: Array) -> bool: return row[1] in only)
		elif a.begins_with("--bosses="):
			var tail := "_" + a.trim_prefix("--bosses=")
			ROUTE.GATE.mini_boss_look = "mini_boss" + tail
			ROUTE.GATE.floor_boss_look = FLOOR + tail
			ROUTE.GATE.boss_look = "boss" + tail
	Settings.persist = false
	Settings.reduce_motion = true
	var step := CELL * ZOOM + Vector2.ONE * GAP
	_view.size = Vector2i(Vector2(LEFT, TOP) + step * Vector2(COLS.size(), _rows.size()))
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_view)
	var bg := ColorRect.new()
	bg.color = Pal.VOID_DEEP
	bg.size = _view.size
	_view.add_child(bg)
	for c in COLS.size():
		_label(COLS[c][0], Vector2(LEFT + step.x * c, 40))
	for r in _rows.size():
		_label(_rows[r][0], Vector2(24, TOP + step.y * r + 110))
		for c in COLS.size():
			_cell(_rows[r], COLS[c], Vector2(LEFT, TOP) + step * Vector2(c, r))
			for i in 3:
				await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_view.get_texture().get_image().save_png(out)
	get_tree().quit()


func _cell(row: Array, col: Array, at: Vector2) -> void:
	var clip := Control.new()
	clip.clip_contents = true
	clip.position = at
	clip.size = CELL * ZOOM
	_view.add_child(clip)
	if row[1] == "gift":
		ROUTE.GATE.good_look = row[2]
	elif row[2] != "":
		ROUTE.GATE.bad_look = row[2]
	var spot := int(col[1])
	var route: Array = []
	for i in spot + 1 if row[1] == FLOOR else 4:
		var st := "done" if i < col[2] else ("current" if i == col[2] else ("next" if i == col[2] + 1 else "locked"))
		var kind: String = row[1].replace(FLOOR, ROUTE.MINI) if i == spot else "battle"
		route.append({"index": i, "kind": kind, "mystery": kind == "mystery", "state": st})
	var bar: ROUTE = BAR.instantiate()
	clip.add_child(bar)
	bar.visible = true
	bar.sync({"depth": 1, "route": route}, 0.0, 0.0)
	bar.scale = Vector2.ONE * ZOOM
	var box := bar.node_rect(spot)
	bar.position = Vector2(CELL.x * 0.5 - box.get_center().x, 2.0) * ZOOM
	if col[3]:
		var gate := bar.gate
		gate._node = route[spot]
		gate._tex = UiAssets.texture(bar._node_id(spot))
		gate._over = ROUTE.GATE.over_of(route[spot], spot == route.size() - 1)
		gate._k = ROUTE.SC
		gate.position = box.position
		gate.size = box.size
		gate._hover = col[4]
		gate._grow = 1.0 if col[4] else 0.0
		gate.visible = true
		gate.queue_redraw()


func _label(text: String, at: Vector2) -> void:
	var l := Label.new()
	l.text = text
	l.position = at
	l.add_theme_font_size_override("font_size", FONT_PX)
	l.add_theme_color_override("font_color", Pal.BONE)
	_view.add_child(l)
