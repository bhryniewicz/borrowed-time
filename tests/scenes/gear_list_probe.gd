# Sonda teczki przedmiotów i druku „Wykaz wyposażenia” (GearFolder, GearSheet) i kafelków w Sklepie (GearShelf) na
# prawdziwej grze (main.tscn). Bez zapisu.
# Użycie: godot --path . res://tests/scenes/gear_list_probe.tscn --fixed-fps 60 [--write-movie <out>.avi] -- \
#   [--items=n] [--locale=en] [--perks=n] [--film] [--shots=<katalog>]
#   --items=n – tyle przykładowych przedmiotów (z puli Sklepu); brak – prawdziwy stan gry (kupione przez GameAPI);
#   --perks=n – tyle pokazowych płytek na pasku perków (0 – pasek jak w grze);
#   --shots – komplet zrzutów PNG; --film – najechanie, otwarcie, dymek, zamknięcie.
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
## Przykładowe przedmioty: towary Sklepu, a dalej perki udające przedmioty (nazwy i opisy z danych gry).
const SAMPLE_WARES: Array[StringName] = [&"bloodletting", &"frenzy", &"grace"]
const SAMPLE_PERKS: Array[StringName] = [&"clockwork_heart", &"richer_damned", &"quick_recruit", &"mercy_ledger",
	&"prayer_bones", &"turned_glass", &"slow_grains", &"borrowed_minute", &"steady_hand"]

var _items := -1
var _perks := 10
var _film := false
var _shots := ""
var _folder: GearFolder


func _ready() -> void:
	Save.enabled = false
	Settings.persist = false
	var loc := "pl"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--items="):
			_items = int(a.get_slice("=", 1))
		elif a.begins_with("--locale="):
			loc = a.get_slice("=", 1)
		elif a.begins_with("--perks="):
			_perks = int(a.get_slice("=", 1))
		elif a.begins_with("--shots="):
			_shots = a.get_slice("=", 1)
		elif a == "--film":
			_film = true
	Settings.set_value(&"locale", loc)
	add_child(MAIN.instantiate())
	_run.call_deferred()


func _exit_tree() -> void:
	GearItems.sample = []


## Przykładowe wpisy; dopisek „na to piętro” jak po zmianie zasad (dziś żaden towar tak nie działa).
static func sample(n: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id in SAMPLE_WARES:
		var e := GearItems.entry(DB.counter_item(id), 2 if id == &"bloodletting" else 1)
		if e["scope"] == "":
			e["scope"] = "floor"
		out.append(e)
	for id in SAMPLE_PERKS:
		var p := PerkStrip.perk_item(DB.perk(id))
		out.append({"id": p["id"], "icon_id": p["icon_id"], "name": TranslationServer.translate(p["name_key"]),
			"desc": p["desc"], "count": 1, "limit": 0, "scope": "floor"})
	return out.slice(0, n)


func _run() -> void:
	GameAPI.start_life({"seed": 3})
	Run.earn(&"blood", 900, &"probe")
	Run.earn(&"souls", 400, &"probe")
	if _items >= 0:
		GearItems.sample = sample(_items)
	else:
		Run.counter.shelf.assign([&"bloodletting", &"grace"])
		for id: String in ["bloodletting", "bloodletting", "grace"]:
			print("kupno ", id, " ", GameAPI.decide({"id": "buy_counter", "params": {"item": id}}).get("ok"))
	await _wait(0.4)
	_folder = _first("GearFolder") as GearFolder
	if _perks > 0:
		(_first("PerkStrip") as PerkStrip).set_items(PerkStrip.demo_items(_perks))
	await _wait(1.8)
	if _film:
		await _run_film()
	elif _shots != "":
		await _run_shots()
	else:
		_folder.open()
		await _wait(5.0)
	get_tree().quit()


func _run_film() -> void:
	_folder.hover(true)
	await _wait(0.7)
	_folder.open()
	await _wait(1.2)
	_folder.sheet.point(1)
	await _wait(1.2)
	_folder.sheet.point(-1)
	_folder.sheet.close()
	await _wait(0.8)


func _run_shots() -> void:
	var tag := "" if _items >= 0 else "_gra"
	await _shot("piwnica_z_teczka" + tag)
	_folder.hover(true)
	await _shot("teczka_najechana" + tag)
	_folder.open()
	await _wait(0.4)
	await _shot("wykaz" + tag)
	var x := _folder.sheet.close_button
	var mm := InputEventMouseMotion.new()
	mm.position = x.global_position + x.size * 0.5
	mm.global_position = mm.position
	get_viewport().push_input(mm, true)
	await _wait(0.4)
	await _shot("wykaz_x_najechany" + tag)
	if not _folder.sheet.rows.is_empty():
		_folder.sheet.point(0)
		await _shot("wykaz_dymek" + tag)
	_folder.sheet.close()
	await _wait(0.2)
	(_first("PanelTabs") as PanelTabs).open(&"shop")
	await _wait(1.6)
	await _shot("sklep" + tag)
	var shelf := _first("GearShelf") as GearShelf
	if shelf != null and not shelf.tiles().is_empty():
		shelf.point(0)
		await _shot("sklep_kafelki" + tag)


func _first(cls: String) -> Node:
	var f := get_tree().root.find_children("*", cls, true, false)
	return f[0] if not f.is_empty() else null


func _shot(n: String) -> void:
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_shots.path_join(n + ".png"))


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout
