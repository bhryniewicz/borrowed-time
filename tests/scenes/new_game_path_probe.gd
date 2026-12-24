# Sonda nagrania ścieżki „New Game” na czystym zapisie: startuje prawdziwy boot.tscn i klika myszą po kolei
# (menu → NEW LIFE → postać → stempel → Piwnica → pierwsza ofiara na Maszynę). Niczego nie ustawia
# w Settings/Meta – czysty stan daje osobny katalog użytkownika (XDG_DATA_HOME). Log kroków: linie `NGP t=…`.
# Użycie: XDG_DATA_HOME=<pusty> xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --path . \
#   res://tests/scenes/new_game_path_probe.tscn --write-movie X.avi --fixed-fps 30 \
#   [-- --locale=pl] [--play=<s>] [--shots=<katalog>]
#   --quick – życie od razu z menu, bez wyboru postaci na początku (krótsze nagranie)
#   --skip-logo – menu od razu gotowe (bez czerni i lotu znaku)
#   --flow=enter|abandon|abandon_pause|track|report – inne ścieżki (stan ekranów do pokazania autorowi, także 60 kl./s):
#     enter – jak wyżej, ale z najechaniem / zmianą postaci, bez grania; abandon – Piwnica → pauza → menu główne →
#     „Nowe zlecenie” → druk porzucenia → wybór postaci; abandon_pause – pauza → „Porzuć zlecenie” → druk →
#     rezygnacja → druk → stempel → wybór postaci; track – menu → Kurs udziałów → wstecz; report – życie
#     z obciętym piaskiem → raport → Kurs udziałów (linia od --seen) → wybór postaci
#   --shares=N [--seen=M] – łączne Udziały i ostatnio widziany kurs, ustawiane w pamięci po pokazaniu menu
#   --play – sekundy gry w Piwnicy (0 – koniec po wejściu); --shots – zrzuty kluczowych kroków
extends Node

const BOOT := "res://scenes/main/boot.tscn"
const FPS := 30.0

var _f0 := 0
var _cursor: Polygon2D
var _play_s := 16.0
var _speed := 1.0
var _shots := ""
var _failed := false
var _flow := &""
var _shares := -1
var _seen := -1
var _quick := false
var _t := 0.0


func _process(delta: float) -> void:
	_t += delta


func _ready() -> void:
	# sonda przestaje być bieżącą sceną, żeby przeżyła change_scene_to_file (boot → main)
	_move.call_deferred()


func _move() -> void:
	var tree := get_tree()
	var root := tree.root
	if get_parent() != root:
		get_parent().remove_child(self)
		root.add_child(self)
	if tree.current_scene == self:
		tree.current_scene = null
	_f0 = Engine.get_process_frames()
	_t = 0.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--locale="):
			Settings.set_value(&"locale", a.get_slice("=", 1))
		elif a.begins_with("--speed="):
			_speed = float(a.get_slice("=", 1))
		elif a.begins_with("--play="):
			_play_s = float(a.get_slice("=", 1))
		elif a.begins_with("--shots="):
			_shots = a.get_slice("=", 1)
		elif a.begins_with("--flow="):
			_flow = StringName(a.get_slice("=", 1))
		elif a.begins_with("--shares="):
			_shares = int(a.get_slice("=", 1))
		elif a.begins_with("--seen="):
			_seen = int(a.get_slice("=", 1))
		elif a == "--quick":
			_quick = true
		elif a == "--skip-logo":
			MainMenuScreen.skip_intro = true
	var layer := CanvasLayer.new()
	layer.layer = SceneTransition3D.LAYER + 1
	add_child(layer)
	_cursor = Polygon2D.new()
	_cursor.polygon = PackedVector2Array([Vector2(0, 0), Vector2(0, 30), Vector2(8, 23), Vector2(14, 36),
		Vector2(19, 34), Vector2(13, 21), Vector2(23, 21)])
	_cursor.color = Color.WHITE
	var edge := Line2D.new()
	edge.points = _cursor.polygon
	edge.closed = true
	edge.width = 2.0
	edge.default_color = Color.BLACK
	_cursor.add_child(edge)
	_cursor.position = Vector2(1500, 900)
	layer.add_child(_cursor)
	for sig: StringName in [&"screen_changed", &"life_started", &"victim_arrived",
			&"machine_cycle_started", &"menu_opened", &"screen_opened", &"screen_closed"]:
		EventBus.connect(sig, _on_event.bind(sig))
	_log("start boot")
	tree.change_scene_to_file(BOOT)
	_run.call_deferred()


func _on_event(p: Dictionary, sig: StringName) -> void:
	var keep := {}
	for k: String in ["id", "from", "flag", "index", "count", "key", "hint_target", "kind", "character", "machine"]:
		if p.has(k):
			keep[k] = p[k]
	_log("event %s %s" % [sig, keep])


func _log(s: String) -> void:
	print("NGP t=%.2f %s" % [_t, s])


func _run() -> void:
	# 1. menu główne
	var menu := await _wait_for(MainMenuScreen, 5.0) as MainMenuScreen
	if menu == null:
		_log("main_menu NOT shown")
		get_tree().quit()
		return
	_log("SCREEN main_menu; buttons=%s" % [menu._buttons.get_children().map(func(c: Node) -> String: return c.name)])
	if _flow != &"":
		while menu._intro:  # animacja nabicia logo połyka pierwszy klik
			await _wait(0.02)
		_log("menu gotowe (koniec wejścia znaku)")
		await _wait(1.0)
	else:
		await _wait(2.5)  # jw.
	if _shares >= 0:
		Meta.scars = _shares
		Meta.shares_seen = _shares if _seen < 0 else _seen
		CharacterSystem.check_unlocks()
	_shot("1_menu")
	if _flow != &"":
		await _run_flow(menu)
		_log("KONIEC ekran=%s stan=%s" % [GameAPI.between_screen, GameAPI.state])
		get_tree().quit(int(_failed))
		return
	var nl := menu._buttons.get_node_or_null("NewLife") as Control
	await _press(nl)
	_log("clicked NEW LIFE; state=%s between=%s alive=%s" % [GameAPI.state, GameAPI.between_screen, Run.is_alive])
	await _choose_path()
	if _failed:
		_log("STOP: ścieżka przerwana")
		get_tree().quit(1)
		return
	if _play_s <= 0.0:
		await _wait(1.0)
		get_tree().quit()
		return
	# 5. Piwnica + pierwsze decyzje
	var placed := 0
	var play_t := 0.0
	var first_free_t := -1.0
	while play_t < _play_s:
		if first_free_t < 0.0 and Run.is_alive:
			first_free_t = (Engine.get_process_frames() - _f0) / FPS
			_log("FIRST FREE CONTROL sand=%s" % [GameAPI.snapshot().get("sand", "?")])
		# pierwsza decyzja: Maszyna → ofiara
		if placed < 2 and _has_place():
			var m := _first_visible("MachineView")
			var v := _first_visible("Damned")
			if m != null and v != null:
				await _wait(0.8)
				await _click_at(m.get_global_rect().get_center())
				await _wait(0.9)
				v = _first_visible("Damned")
				if v != null:
					await _click_at((v as Damned)._sprite.get_global_rect().get_center())
					placed += 1
					_log("DECISION place attempt %d" % placed)
				await _wait(0.5)
				play_t += 2.2
				continue
		await _wait(0.25)
		play_t += 0.25
	_log("END placed=%d" % placed)
	await _wait(0.5)
	get_tree().quit()


# --- ścieżki `--flow` ---

func _run_flow(menu: MainMenuScreen) -> void:
	if _flow == &"track":
		await _press(menu._buttons.get_node_or_null("ShareTrack") as Control)
		await _watch_track()
		return
	if _quick:
		GameAPI.decide({"id": "next_life"})
		GameAPI.decide({"id": "begin_life", "params": {"seed": 7}})
	else:
		await _press(menu._buttons.get_node_or_null("NewLife") as Control)
		_log("klik NOWE ZLECENIE")
	if not _quick and not await _pick_character():
		return
	var guard := 0.0
	while not Run.is_alive and guard < 8.0:
		await _wait(0.02)
		guard += 0.02
	if not Run.is_alive:
		_fail("życie nie ruszyło")
		return
	_log("życie ruszyło (pod przejściem)")
	await _wait(4.5 if _flow == &"enter" else 2.6)
	_shot("4_piwnica")
	match _flow:
		&"enter":
			await _wait(1.0)
		&"abandon", &"abandon_pause":
			await _abandon_path()
		&"report":
			Hourglass.remove_sand(maxi(0, DB.balance.s_to_ticks(Hourglass.sand_s() - 3.0)), &"debug")
			_log("piasek obcięty do 3 s")
			await _report()


## Wybór postaci: najechanie kolejnego kamienia, klik (odblokowany – zmiana postaci), ROZPOCZNIJ.
func _pick_character() -> bool:
	var cs := await _wait_for(CharacterSelectScreen, 4.0) as CharacterSelectScreen
	if cs == null:
		_fail("brak wyboru postaci")
		return false
	_log("EKRAN wybór postaci; %s, odblokowane %s" % [cs._cur().get("id", ""), CharacterSystem.unlocked_ids()])
	if _flow != &"enter":
		await _wait(1.5)
	else:
		await _wait(2.5)
		_shot("2_postac")
		var tiles := cs._stones.tiles()
		for i in tiles.size():
			if i == cs._sel or i > 1:
				continue
			await _move_to(tiles[i].get_global_rect().get_center())
			_log("najechany kamień %d" % i)
			await _wait(1.2)
			_shot("2_postac_najechanie_%d" % i)
			if cs._unlocked(i):
				await _click_at(tiles[i].get_global_rect().get_center())
				_log("klik kamień %d → %s" % [i, cs._cur().get("id", "")])
				await _wait(1.8)
				_shot("3_postac_wybrana_%d" % i)
	await _press(cs.get_node(^"BeginLife") as Control)
	_log("klik ROZPOCZNIJ")
	return true


func _abandon_path() -> void:
	var corner := get_tree().get_first_node_in_group(HudMenuCorner.GROUP) as Control
	await _press(corner)
	var pause := await _wait_for(PauseMenuScreen, 3.0) as PauseMenuScreen
	if pause == null:
		_fail("brak menu pauzy")
		return
	_log("EKRAN pauza; pozycje=%s" % [pause.rows().map(func(b: Button) -> String: return b.text)])
	await _wait(1.6)
	_shot("5_pauza")
	if _flow == &"abandon_pause":
		await _abandon_in_pause(pause)
		return
	await _press(pause._col.get_node_or_null(^"MainMenu") as Control)
	_log("klik ZAPISZ · MENU")
	var menu := await _wait_for(MainMenuScreen, 5.0) as MainMenuScreen
	if menu == null:
		_fail("brak menu głównego po zapisie")
		return
	await _wait(1.8)
	_shot("6_menu_z_zapisem")
	await _press(menu._buttons.get_node_or_null("NewLife") as Control)
	_log("klik NOWE ZLECENIE przy zapisanym")
	var form := await _wait_for(AbandonForm, 3.0) as AbandonForm
	if form == null:
		_fail("brak druku porzucenia")
		return
	await _wait(1.6)
	_shot("7_druk")
	await _move_to(form.seal.get_global_rect().get_center())
	await _wait(0.5)
	_shot("7b_druk_najechany")
	await _press(form.seal)
	_log("klik w pole stempla")
	await _after_abandon()


func _abandon_in_pause(pause: PauseMenuScreen) -> void:
	for back: bool in [true, false]:
		await _press(pause._col.get_node_or_null(^"AbandonRun") as Control)
		_log("klik PORZUĆ ZLECENIE")
		var form := await _wait_for(AbandonForm, 3.0) as AbandonForm
		if form == null:
			_fail("brak druku porzucenia")
			return
		await _wait(1.0)
		_shot("6_druk")
		if back:
			await _click_at(Vector2(300, 900))
			_log("klik obok druku; pozycje widać=%s" % pause.plate().visible)
			await _wait(0.9)
			_shot("6b_po_rezygnacji")
			continue
		await _move_to(form.seal.get_global_rect().get_center())
		await _wait(0.5)
		_shot("7_druk_najechany")
		await _press(form.seal)
		_log("klik w pole stempla")
	await _after_abandon()


## Po stemplu: klatki przejścia i gotowy wybór postaci, bez raportu.
func _after_abandon() -> void:
	var guard := 0.0
	while Run.is_alive and guard < 5.0:
		await get_tree().process_frame
		guard += 1.0 / 60.0
	for i in 5:
		_log("po stemplu %d: ekran %s" % [i, GameAPI.between_screen])
		await _shot("8_po_stemplu_%d" % i)
		await _wait(0.12)
	if await _wait_for(CharacterSelectScreen, 2.0) == null or _find(LifeSummaryScreen) != null:
		_fail("po porzuceniu miał być sam wybór postaci")
		return
	await _wait(1.8)
	_shot("9_wybor_postaci")


## Raport: czeka na gotowy, potem DALEJ i kurs udziałów.
func _report() -> void:
	var summ := await _wait_for(LifeSummaryScreen, 20.0) as LifeSummaryScreen
	if summ == null:
		_fail("brak raportu")
		return
	_log("EKRAN raport")
	while is_instance_valid(summ) and summ.busy():
		await _wait(0.05)
	_log("raport gotowy")
	await _wait(2.0)
	_shot("8_raport")
	await _press(summ._next_btn)
	_log("klik DALEJ")
	await _watch_track()


func _watch_track() -> void:
	var track := await _wait_for(ShareTrackScreen, 5.0) as ShareTrackScreen
	if track == null:
		_fail("brak kursu udziałów")
		return
	_log("EKRAN kurs udziałów %s" % [{"shares": Meta.scars, "seen": Meta.shares_seen}])
	await _wait(0.1)
	while track.playing():
		await _wait(0.05)
	_log("linia dorysowana")
	await _wait(1.8)
	_shot("k1_kurs")
	track.scroll_unit(0.0)
	await _wait(1.8)
	_shot("k2_kurs_poczatek")
	track.scroll_unit(1.0)
	await _wait(2.2)
	_shot("k3_kurs_koniec")
	await _press(track._back)
	_log("klik WRÓĆ")
	await _wait(2.5)
	_shot("k4_po_kursie")


## 4. postać → stempel → Piwnica.
func _choose_path() -> void:
	if not await _confirm_character():
		return
	var guard := 0.0
	while not Run.is_alive and guard < 8.0:
		await _wait(0.1)
		guard += 0.1
	_log("LIFE; alive=%s circle=%s character=%s" % [Run.is_alive, Run.circle, Run.character])
	if not Run.is_alive:
		_fail("życie nie ruszyło")
		return
	await _wait(0.5)
	_shot("3_piwnica")


func _confirm_character() -> bool:
	var cs := await _wait_for(CharacterSelectScreen, 4.0) as CharacterSelectScreen
	if cs == null:
		_fail("brak wyboru postaci")
		return false
	_log("SCREEN character_select; %s" % cs._cur().get("id", ""))
	await _wait(1.6)
	_shot("2_postac")
	await _press(cs.get_node(^"BeginLife") as Control)
	return true


func _fail(s: String) -> void:
	_failed = true
	_log("FAIL " + s)


func _shot(shot_name: String) -> void:
	if _shots == "":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [_shots, shot_name, Settings.locale])


func _has_place() -> bool:
	for a in GameAPI.available_actions():
		if a["id"] == &"place_victim" and bool(a.get("enabled", false)):
			return true
	return false


func _first_visible(type_name: String) -> Control:
	for n: Node in get_tree().root.find_children("*", type_name, true, false):
		if n is Control and (n as Control).is_visible_in_tree() and (n as Control).get_global_rect().has_area():
			return n as Control
	return null


func _wait_for(cls: Variant, max_s: float) -> Node:
	var t := 0.0
	while t < max_s:
		var n := _find(cls)
		if n != null and n.is_node_ready():
			return n
		await _wait(0.1)
		t += 0.1
	return null


func _find(cls: Variant) -> Node:
	for n in get_tree().root.find_children("*", "", true, false):
		if is_instance_of(n, cls) and not n.is_queued_for_deletion():
			return n
	return null


func _press(c: Control) -> void:
	if c == null or not is_instance_valid(c):
		_log("press: no control")
		return
	await _click_at(c.get_global_rect().get_center())


func _move_to(at: Vector2) -> void:
	var from := _cursor.position
	for i in 14:
		var k := smoothstep(0.0, 1.0, (i + 1) / 14.0)
		_cursor.position = from.lerp(at, k)
		_motion(_cursor.position)
		await get_tree().process_frame


## Ruch widocznego kursora do punktu (0,45 s) i prawdziwe kliknięcie myszą.
func _click_at(at: Vector2) -> void:
	await _move_to(at)
	await _wait(0.25)
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.position = at
		e.global_position = at
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		get_tree().root.push_input(e)
		_cursor.scale = Vector2(0.8, 0.8) if down else Vector2.ONE
		await _wait(0.08)


func _motion(at: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = at
	e.global_position = at
	get_tree().root.push_input(e)


func _wait(s: float) -> void:
	await get_tree().create_timer(s / _speed).timeout
