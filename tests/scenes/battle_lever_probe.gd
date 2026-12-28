# Sonda dźwigni automatu bojowego (`ui.battle_panel.lever`): w jednej walce kolejno każda z --levers (domyślnie
# old,a,b): spoczynek → najechanie → pociągnięcie (na dole, w powrocie) → brak ektoplazmy. Zrzuty samego panelu:
# godot --path . res://tests/scenes/battle_lever_probe.tscn --fixed-fps 10 -- --variant=a --out=<katalog> [--rm]
extends "res://tests/scenes/battle_panel_probe.gd"

const PANEL_W := 519
const SLOW := 0.5  # ruch dźwigni gęściej niż 10 klatek na s


func _horda() -> void:
	DB.balance.override("phase.boss.mini_hp", 5000)
	DB.balance.override("phase.boss.random_hp", 5000)
	_skip_to(PhaseSystem.HORDE_READY, 4, 1)
	_hud.sign_view.clear()
	while not _hud.visible or SceneTransition3D.covering(get_tree()) \
			or Hourglass.is_paused_by(Hourglass.PAUSE_CLOCK_START):
		await get_tree().process_frame
	Run.sand_ticks = DB.balance.s_to_ticks(float(_arg["clock"]))
	GameAPI.decide({"id": PhaseSystem.ACTION_START_HORDE})
	await _wait(3.2)
	for kind: String in str(_arg.get("levers", "old,a,b")).split(","):
		await _show(kind)
	get_tree().quit()


func _show(kind: String) -> void:
	var lv := _lever()
	DB.balance.override(BattleLever.KEY, kind)
	var view := lv.get_node(^"BattleLever") as BattleLever
	view.visible = false  # widok wybiera się od nowa
	lv.show_classic(true)
	Run.souls = int(_arg["souls"])
	get_viewport().warp_mouse(Vector2(700, 700))
	await _wait(1.0)
	await _shot(kind, "1_spoczynek")
	get_viewport().warp_mouse(lv.get_global_rect().get_center() + Vector2(0, 30))
	await _wait(0.5)
	await _shot(kind, "2_najechanie")
	get_viewport().warp_mouse(Vector2(700, 700))
	Engine.time_scale = SLOW
	print("PULL %s %s" % [kind, lv.pull()])
	await _frames(3)
	await _shot(kind, "3_ruch")
	await _frames(1)
	await _shot(kind, "4_dol")
	await _frames(3)
	await _shot(kind, "5_powrot")
	Engine.time_scale = 1.0
	await _wait(0.6)
	_reels().skip_play()
	while _reels().busy():
		await get_tree().process_frame
	Run.souls = 0
	await _wait(1.2)
	print("PULL-EMPTY %s %s" % [kind, lv.pull()])
	await _wait(0.4)
	await _shot(kind, "6_pusty")


func _reels() -> ReelGrid:
	return (_lever().get_parent() as SidePanelJ4).reels()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(kind: String, state: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img = img.get_region(Rect2i(img.get_width() - PANEL_W, 0, PANEL_W, img.get_height()))
	img.save_png("%s/%s_%s.png" % [_arg["out"], kind, state])
	print("SHOT %s %s" % [kind, state])
