# Sonda Sklepu Demona v3 (Grafik, 21.12.2026): Piwnica (main.tscn) ze stanem – Krew / Dusze / Złom – i sklep otwarty
# tak jak na przystanku trasy (sonda ustawia fazę `shop` wprost; zakładki Sklepu nie ma od 28.12.2026). Jeden stały
# rząd towarów z półki (bez zakładek i schematów). Bez zapisu Meta.
# Użycie: godot --path . res://tests/scenes/shop_probe.tscn --write-movie <out>.avi --fixed-fps 60 \
#   [-- --locale=pl] [--still] [--hover=i|reset] [--reset] [--target] [--reset-film] [--poor]
#   [--shot=<png>] [--note=wall] [--hold=<s>]
#   --hold=<s> – film: po zakupach sonda stoi w sklepie jeszcze <s> sekund (odsłuch tła zakładki), potem Esc.
#   bez --still – film: wejście z Piwnicy (przystanek otwiera Sklep), najechanie po ramkach, kupno towaru, najechanie na
#   towar, którego nie stać, wyjście Esc (pikselowy kursor rysowany przez sondę).
#   --still – sam sklep (zrzut); --hover=i – najechana i-ta ramka; --reset – po 1 s
#   reset sklepu (podmiana półki); --target – z --reset: okienko wyboru Maszyny dla Szału.
#   --reset-film – film: najechanie na kamień resetu, klik, wymiana półki; --poor – bez Krwi (kamień wyszarzony);
#   --note=wall – druczek opisu w stałym miejscu na ścianie (domyślnie pod kamieniem);
#   --reset-film: wejście z Piwnicy, dwa towary, reset, powrót;
#   --s=<s> – z --still: tło żyje <s> sekund (film), po drodze najechane dwa towary; --clock=<s> – sekunda pętli tła;
#   --shots=<katalog> --at=<s,s,…> – z --still: klatki z tych sekund pętli tła;  --reduced – „Ogranicz ruch”;
#   --shot – z --still: zapis klatki końcowej do pliku.
extends Node

const LIVING := preload("res://scripts/ui/living_art.gd")
const MAIN := preload("res://scenes/main/main.tscn")

var _still := ""
var _hover := -1
var _reset := false
var _reset_film := false
var _hover_reset := false
var _poor := false
var _reduced := false
var _sold := false  # --sold: pierwszy towar kupiony do limitu
var _blood := -1  # --blood=<n>: tyle Krwi (część towarów za droga)
var _shot := ""
var _target_pick := false
var _locale := ""
var _hold := 0.0
var _live_s := 0.0
var _clock := 0.0
var _shots := ""
var _at: PackedFloat64Array = []
var _shop: ShopScreen
var _tabs: PanelTabs
var _cursor: _Cursor
var _target := Vector2(900, 900)


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--locale="):
			_locale = a.get_slice("=", 1)
		elif a.begins_with("--s="):
			_live_s = float(a.get_slice("=", 1))
		elif a.begins_with("--clock="):
			_clock = float(a.get_slice("=", 1))
		elif a.begins_with("--shots="):
			_shots = a.get_slice("=", 1)
		elif a.begins_with("--at="):
			_at = a.get_slice("=", 1).split_floats(",")
		elif a == "--reduced":
			_reduced = true
		elif a.begins_with("--hold="):
			_hold = float(a.get_slice("=", 1))
		elif a == "--target":
			_target_pick = true
		elif a == "--reset":
			_reset = true
		elif a.begins_with("--still"):
			_still = "wares"
		elif a == "--reset-film":
			_reset_film = true
		elif a == "--poor":
			_poor = true
		elif a == "--sold":
			_sold = true
		elif a.begins_with("--blood="):
			_blood = int(a.get_slice("=", 1))
		elif a.begins_with("--shot="):
			_shot = a.get_slice("=", 1)
		elif a == "--note=wall":
			ShopScreen.note_place = &"wall"
		elif a == "--hover=reset":
			_hover_reset = true
		elif a.begins_with("--hover="):
			_hover = int(a.get_slice("=", 1))
	Save.enabled = false
	Settings.persist = false
	Settings.reduce_motion = _reduced
	if _locale != "":
		Settings.set_value(&"locale", _locale)  # po persist = false – nie zapisuje ustawień gracza
	add_child(MAIN.instantiate())
	_run.call_deferred()


func _process(d: float) -> void:
	if _cursor != null:
		_cursor.position = _cursor.position.lerp(_target, clampf(d * 9.0, 0.0, 1.0)).round()


func _run() -> void:
	GameAPI.start_life({"seed": 3})
	Run.earn(&"blood", 900, &"probe")
	Run.earn(&"souls", 400, &"probe")
	Run.scrap = 30
	if _poor or _blood >= 0:
		Run.spend(&"blood", Run.blood - maxi(_blood, 0), &"probe")
	var found := find_children("*", "PanelTabs", true, false)
	_tabs = found[0] as PanelTabs if not found.is_empty() else null
	if _still != "":
		await _wait(0.4)
		_open({})
		await _wait(0.3)
		if _sold:
			Run.counter.shelf[0] = &"trigger_coil"
			_shop.refresh()
			_shop.buy("w:trigger_coil")
		if _hover >= 0:
			_shop.hover(_key(_hover))
		if _hover_reset:
			_shop.hover(ShopScreen.RESET_KEY)
		if _reset:
			await _wait(1.0)
			_shop.press(ShopScreen.RESET_KEY)
		if _target_pick:
			for m: StringName in [&"salt_pump", &"fear_condenser"]:
				Run.machines.build(m, true)
			_shop.refresh()
			_shop.buy("w:frenzy")
		await _live()
		await _wait(1.5)
		if _shot != "":
			get_viewport().get_texture().get_image().save_png(_shot)
		get_tree().quit()
		return
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	_cursor = _Cursor.new()
	_cursor.position = Vector2(760, 900)
	layer.add_child(_cursor)
	await _enter()
	if _reset_film:
		await _film_reset()
		return
	for i in [0, 1, 2]:
		await _hover_at(i, 0.9)
	await _click_slot(2)  # kupno towaru
	await _wait(1.4)
	await _hover_at(4, 0.9)
	await _hover_at(5, 0.9)
	Run.spend(&"blood", maxi(0, Run.blood - 50), &"probe")  # brak środków: cena `alarm`, klik nic nie kupuje
	await _wait(0.4)
	await _hover_at(3, 0.9)
	await _hover_at(4, 1.2)
	await _click_slot(4)
	await _wait(1.0)
	if _hold > 0.0:
		_shop.hover("")
		await _wait(_hold)
	await _leave()


## Ożywione tło pod towarami: klatki z podanych sekund pętli albo odcinek filmu.
func _live() -> void:
	LIVING.seek(_clock)
	var living := _shop.find_child("LivingArt", true, false)
	for s in _at:
		if living != null:
			living.set(&"amount", 1.0)
			living.set(&"age", s)
			LIVING.seek(s)
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(_shots.path_join("%06.2f.png" % s))
	if _live_s > 0.0:
		for i: int in [0, 2]:
			await _wait(_live_s * 0.3)
			_shop.hover(_key(i))
		await _wait(_live_s * 0.3)
		_shop.hover("")
		await _wait(maxf(_live_s * 0.1 - 1.5, 0.0))


## Wejście: zaczyna się przystanek, Sklep otwiera się sam.
func _enter() -> void:
	await _wait(1.0)
	Run.phase.phase = PhaseSystem.SHOP
	await _wait(0.4)
	_shop = _find_shop()
	await _wait(1.0)


func _leave() -> void:
	_shop.hover("")
	_target = Vector2(760, 900)
	await _wait(0.6)
	var esc := InputEventAction.new()
	esc.action = &"ui_cancel"
	esc.pressed = true
	Input.parse_input_event(esc)
	await _wait(1.5)
	get_tree().quit()


func _film_reset() -> void:
	for i in [0, 4]:
		await _hover_at(i, 1.4)
	var c := _shop._reset["ctrl"] as Button
	_target = _center(c) + Vector2(14, -6)
	await _wait(0.3)
	_shop.hover(ShopScreen.RESET_KEY)
	await _wait(1.4)
	c.pressed.emit()
	await _wait(1.8)
	await _leave()


func _open(args: Dictionary) -> void:
	if _tabs != null:
		Run.phase.phase = PhaseSystem.SHOP
		_tabs.open(PanelTabs.SHOP, args)
	_shop = _find_shop()


func _find_shop() -> ShopScreen:
	var s := find_children("*", "ShopScreen", true, false)
	return s[0] as ShopScreen if not s.is_empty() else null


func _slots() -> Array[Node]:
	var a := _shop.find_children("Item_*", "Button", true, false)
	a.sort_custom(func(x: Node, y: Node) -> bool: return (x as Control).position.x < (y as Control).position.x)
	return a


func _key(i: int) -> String:
	var s := _slots()
	if i < 0 or i >= s.size():
		return ""
	var n := String(s[i].name).trim_prefix("Item_")
	return n.substr(0, 1) + ":" + n.substr(2)


func _hover_at(i: int, hold: float) -> void:
	var s := _slots()
	if i >= s.size():
		return
	_target = _center(s[i] as Control) + Vector2(14, -6)
	await _wait(0.3)
	_shop.hover(_key(i))
	await _wait(hold)


func _click_slot(i: int) -> void:
	var s := _slots()
	if i >= s.size():
		return
	print("shop_probe: buy ", s[i].name)
	(s[i] as Button).pressed.emit()
	await _wait(0.05)


static func _center(c: Control) -> Vector2:
	return c.get_global_rect().get_center() if c != null else Vector2(760, 900)


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


## Pikselowa strzałka kursora (tylko film sondy): bone z obrysem void, ×3.
class _Cursor extends Control:
	const ROWS := ["X", "XX", "XOX", "XOOX", "XOOOX", "XOOOOX", "XOOOOOX", "XOOOXXXX", "XOXOX", "XX XOX", "X  XOX",
		"    XX"]

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		z_index = 50

	func _draw() -> void:
		for y in ROWS.size():
			var r: String = ROWS[y]
			for x in r.length():
				var ch := r[x]
				if ch == "X":
					draw_rect(Rect2(x * 3, y * 3, 3, 3), Pal.VOID)
				elif ch == "O":
					draw_rect(Rect2(x * 3, y * 3, 3, 3), Pal.BONE)
