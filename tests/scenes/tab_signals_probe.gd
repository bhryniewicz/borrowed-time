# Sonda zakładek prawego panelu (Grafik, 24.12.2026): prawdziwa gra (main.tscn) i PRAWDZIWY stan (naczynie gotowe,
# schemat z `grant`, sklep nieodwiedzony) – kadry 1920×1080 albo film.
# Użycie: xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --path . \
#   res://tests/scenes/tab_signals_probe.tscn -- --shots=<katalog> [--rm] [--motion]
# Kadry: `zwykle`, `sygnal`, z `--motion` `sygnal_0…23` (trzy sygnały, co FRAME_S), `akt_<id>` (otwarta <id>, pozostałe
# dwie czekają), `akt_gotowe` (jestem w Alembiku i tam dochodzi naczynie), `po_wyjsciu` (z niego), `zablokowane`.
# Film (z --write-movie): `--film` – kolejno Alembik, Maszyny, Sklep, wszystkie trzy (po SEGMENT_S);
# `--film-open` – czeka tylko Alembik, otwierane kolejno Maszyny, Sklep, Alembik, potem zamknięcie.
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
const IDS: Array[StringName] = [&"alembic", &"machines", &"shop"]
const SEGMENT_S := 3.0
const FRAMES := 24
const FRAME_S := 0.12

var _shots := ""
var _film := false
var _film_open := false
var _motion := false
var _tabs: PanelTabs


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			_shots = a.get_slice("=", 1)
		elif a == "--rm":
			Settings.reduce_motion = true
		elif a == "--motion":
			_motion = true
		elif a == "--film-open":
			_film_open = true
		elif a == "--film":
			_film = true
	Save.enabled = false
	Settings.persist = false
	TranslationServer.set_locale("pl")
	add_child(MAIN.instantiate())
	(_run_film_open if _film_open else (_run_film if _film else _run_shots)).call_deferred()


func _run_film() -> void:
	await _life([])
	print("PROBE film_from %d" % Engine.get_process_frames())
	for id in IDS:
		_want([id])
		await _wait(SEGMENT_S)
	_want(IDS)
	await _wait(SEGMENT_S + 1.0)
	print("PROBE film_to %d" % Engine.get_process_frames())
	get_tree().quit()


func _run_film_open() -> void:
	await _life([&"alembic"])
	print("PROBE film_from %d" % Engine.get_process_frames())
	await _wait(1.5)
	for id: StringName in [&"machines", &"shop", &"alembic"]:
		_tabs.open(id)
		await _wait(SEGMENT_S)
	_tabs.close()
	await _wait(SEGMENT_S * 0.7)
	print("PROBE film_to %d" % Engine.get_process_frames())
	get_tree().quit()


func _run_shots() -> void:
	await _life([])
	_shot("zwykle")
	await _life(IDS)
	await _wait(1.0)
	_shot("sygnal")
	for i in FRAMES if _motion else 0:
		await _wait(FRAME_S)
		_shot("sygnal_%d" % i)
	for id in IDS:
		await _life(IDS)
		_tabs.open(id)
		await _wait(2.5)
		_shot("akt_%s" % id)
	await _life([])
	_tabs.open(&"alembic")
	await _wait(1.5)
	_want([&"alembic"])
	await _wait(1.5)
	_shot("akt_gotowe")
	_tabs.close()
	await _wait(2.5)
	_shot("po_wyjsciu")
	_tabs.set_process(false)
	for id in IDS:
		_tabs.button(id).disabled = true
	await _wait(0.3)
	_shot("zablokowane")
	get_tree().quit()


## Świeże życie z sygnałami `ids`.
func _life(ids: Array[StringName]) -> void:
	await _wait(0.3)
	GameAPI.start_life({"seed": 2})
	await _wait(1.0)
	_tabs = find_children("*", "PanelTabs", true, false)[0] as PanelTabs
	_tabs.refresh()
	_want(ids)
	await _wait(1.0)


## Zostawia tylko sygnały `ids`: nowe rzeczy dodaje naprawdę, resztę oznacza jako widzianą.
func _want(ids: Array[StringName]) -> void:
	var sv := Run.survivors
	if ids.has(&"alembic"):
		if not sv.cauldrons[0].ready:
			sv.brew(sv.spawn(15))
			sv.cauldrons[0].left_ticks = 1
			sv.tick(1)
		if _tabs.open_tab != &"alembic":
			PanelTabs._seen_ready = {}
	else:
		PanelTabs._seen_ready = {0: true}
	if ids.has(&"machines"):
		PanelTabs._seen_schem = {}
		if Run.schematics.new_ids.is_empty():
			_grant()
	else:
		for s: StringName in Run.schematics.new_ids:
			PanelTabs._seen_schem[s] = true
	PanelTabs._seen_shop = {}
	if not ids.has(&"shop"):
		for item in Run.counter.shelf:
			PanelTabs._seen_shop[item] = true
	_tabs.refresh()
	for id in IDS:
		print("PROBE %s fresh=%s active=%s" % [id, _tabs.button(id).fresh, _tabs.button(id).active])


func _grant() -> void:
	for n: Dictionary in (Run.snapshot().get("schematics", {}) as Dictionary).get("nodes", []):
		if str(n.get("state", "")) != "bought" and str(n.get("machine", "")) != "":
			Run.schematics.grant(StringName(str(n["id"])), SchematicSystem.SOURCE_DEBUG)
			return


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _shot(n: String) -> void:
	if _shots != "":
		get_viewport().get_texture().get_image().save_png(_shots.path_join(n + ".png"))
