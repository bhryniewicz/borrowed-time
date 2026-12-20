# Sonda Sklepu Demona (Grafik): Piwnica (main.tscn) ze stanem – kilka schematów, Krew / Dusze / Złom – potem sklep
# otwarty tak jak otworzy go przycisk prawego panelu (instancja + add_child), przegląd półek, zakup schematu, budowa
# Maszyny, towar Lady, strona 2, zamknięcie (Esc). Bez zapisu Meta. Kroki co ~1,2 s (film `--write-movie`).
# Użycie: godot --path . res://tests/scenes/shop_probe.tscn --write-movie <out>.avi --fixed-fps 60 \
#   [-- --locale=pl] [--still=schematics|machines|wares]
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
const SHOP := preload("res://scenes/screens/shop/shop_screen.tscn")

var _still := ""
var _shop: ShopScreen

var _locale := ""


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--locale="):
			_locale = a.get_slice("=", 1)
		elif a.begins_with("--still="):
			_still = a.get_slice("=", 1)
	Save.enabled = false
	Meta.tutorial_flags = {}
	Settings.persist = false
	if _locale != "":
		Settings.set_value(&"locale", _locale)  # po persist = false – nie zapisuje ustawień gracza
	Settings.set_value(&"tutorial_skip", true)  # samouczek modalny blokuje akcje (D250)
	add_child(MAIN.instantiate())
	_run.call_deferred()


func _run() -> void:
	GameAPI.start_life({"seed": 3})
	Run.earn(&"blood", 900, &"probe")
	Run.earn(&"souls", 400, &"probe")
	Run.scrap = 30
	for i in 6:
		GameAPI.decide({"id": "debug_add_sand"})
	GameAPI.decide({"id": "debug_add_crystals"})
	Run.schematics.progress[&"verdict"] = {"victims": 34, "loot": 0}
	Run.schematics.progress[&"trial"] = {"victims": 18, "loot": 1}
	Run.schematics.grant(&"iron_maiden", &"debug")
	Run.schematics.grant(&"sand_cage", &"debug")
	await _wait(1.0)
	# jak przycisk SHOP prawego panelu: PanelTabs.open("shop") (przejście + instancja); bez panelu – wprost
	var tabs := find_children("*", "PanelTabs", true, false)
	if _still == "" and not tabs.is_empty():
		(tabs[0] as PanelTabs).open(&"shop")
		await _wait(0.1)
		var found := find_children("*", "ShopScreen", true, false)
		_shop = found[0] as ShopScreen if not found.is_empty() else null
	if _shop == null:  # bez hosta: własna warstwa jak PanelTabs (CanvasLayer 2), zamknięcie zwalnia sonda
		_shop = SHOP.instantiate() as ShopScreen
		if _still != "":
			_shop.setup({"tab": _still})
		var layer := CanvasLayer.new()
		layer.layer = PanelTabs.LAYER
		add_child(layer)
		layer.add_child(_shop)
		_shop.close_requested.connect(func() -> void: _shop.queue_free())
	_shop.close_requested.connect(func() -> void: print("shop_probe: close_requested"))
	if _still != "":
		await _wait(1.5)
		get_tree().quit()
		return
	await _wait(1.6)
	_shop.call(&"_on_hover", "s:iron_maiden")
	await _wait(0.6)
	_shop.select("s:iron_maiden")
	await _wait(1.2)
	await _press_first_buy()
	await _wait(1.8)
	_shop.call(&"_set_tab", &"machines")
	await _wait(1.4)
	await _press_first_buy()
	await _wait(1.8)
	_shop.call(&"_set_tab", &"wares")
	await _wait(1.4)
	await _press_first_buy()
	await _wait(1.6)
	_shop.call(&"_turn", 1)
	await _wait(1.4)
	var esc := InputEventAction.new()
	esc.action = &"ui_cancel"
	esc.pressed = true
	Input.parse_input_event(esc)
	await _wait(1.5)
	get_tree().quit()


## Pierwszy towar do kupienia na bieżącej półce: klik w slot (wybór → karta na Ladzie), potem BUY na karcie.
func _press_first_buy() -> void:
	var n := _shop.find_children("Item_*", "Button", true, false).size()
	for i in n:
		var hits := _shop.find_children("Item_*", "Button", true, false)  # wybór przebudowuje sloty
		if i >= hits.size():
			break
		var hit := hits[i] as Button
		var hit_name := String(hit.name)
		hit.pressed.emit()
		await _wait(0.5)
		var buy := _shop.find_children("Buy", "Button", true, false)
		if not buy.is_empty() and not (buy[0] as Button).disabled:
			print("shop_probe: buy ", hit_name)
			(buy[0] as Button).pressed.emit()
			return
	print("shop_probe: nothing to buy")


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout
