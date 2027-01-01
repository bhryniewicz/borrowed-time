# Posiadane przedmioty (GearItems) i ich kafelki w Sklepie (GearShelf); pasek perków bez teczki (01.01.2027).
extends GutTest

const Calm := preload("res://tests/fixtures/calm.gd")
const SHOP := preload("res://scenes/screens/shop/shop_screen.tscn")

var _host: Control


func before_each() -> void:
	EventBus.disable_log()
	Meta.reset()
	Settings.persist = false
	Settings.set_value(&"reduce_motion", true)
	GearItems.sample = []
	Calm.apply()  # towary na czas i za czas sa w Sklepie tylko ze zrodlem counter
	GameAPI.start_life({"seed": 3})
	_host = Control.new()
	_host.size = Vector2(1920, 1080)
	add_child_autofree(_host)


func after_each() -> void:
	GearItems.sample = []
	GameAPI.end_life(&"test")
	DB.reset_overrides()
	Settings.set_value(&"reduce_motion", false)
	Meta.reset()


func _buy(id: String) -> void:
	Run.counter.shelf.assign([StringName(id)])
	Run.earn(&"blood", 2000, &"test")
	Run.earn(&"souls", 2000, &"test")
	assert_true(GameAPI.decide({"id": "buy_counter", "params": {"item": id}}).get("ok"), "kupno %s" % id)


func test_list_reads_kept_items_only() -> void:
	assert_eq(GearItems.list().size(), 0, "nowe życie – nic")
	_buy("hour_vial")
	assert_eq(GearItems.list().size(), 0, "piasek zużyty od razu – nie ma czego nosić")
	_buy("bloodletting")
	_buy("bloodletting")
	Run.effects.unlocked_items[&"grace"] = &"test"  # od 25.12.2026 poza pula (Laska bez skutku na pulapki)
	_buy("grace")
	var l := GearItems.list()
	assert_eq(l.map(func(i: Dictionary) -> String: return i["id"]), ["bloodletting", "grace"])
	assert_eq(int(l[0]["count"]), 2, "dwie sztuki w jednym wierszu")
	assert_eq(str(l[0]["scope"]), "life")
	for it in l:
		assert_false(str(it["desc"]).contains("{"), "liczby wstawione: %s" % it["desc"])


func test_shop_tiles_follow_purchases() -> void:
	if not GearShelf.ENABLED:
		pass_test("wyłączone")
		return
	var s := SHOP.instantiate() as ShopScreen
	add_child_autofree(s)
	await wait_process_frames(3)
	assert_eq(s._gear.tiles().size(), 0, "nic nie kupione – bez kafelków")
	_buy("bloodletting")
	await wait_process_frames(3)
	assert_eq(s._gear.tiles().size(), 1, "kupiony przedmiot dostaje kafelek")
	s._gear.point(0)
	assert_not_null(s._gear.find_child("Tip", false, false), "dymek po najechaniu")


## Bez teczki pasek perków stoi na środku pola i się w nim mieści.
func test_perk_strip_is_centered_in_field() -> void:
	var strip := PerkStrip.new()
	_host.add_child(strip)
	var field := 1920.0 - SidePanelJ4.frame_width()
	strip.place(field)
	for n: int in [1, 10, 12]:
		strip.set_items(PerkStrip.demo_items(n))
		var t := strip.tiles()
		assert_eq(t.size(), n)
		var mid := (t[0].position.x + t[-1].position.x + PerkStrip.TILE.x + PerkStrip.OUTLINE * 2.0) * 0.5
		assert_almost_eq(mid, field * 0.5, 3.0, "%d płytek: na środku pola" % n)
		assert_gte(t[0].position.x, PerkStrip.EDGE_KEEP, "%d płytek: odstęp od lewej" % n)
		assert_lte(t[-1].position.x + PerkStrip.TILE.x + 4.0, field - 20.0, "%d płytek: w polu" % n)
		if n > 1:
			assert_gte(t[1].position.x - t[0].position.x, PerkStrip.TILE.x + 4.0, "%d płytek: bez nakładania" % n)
		if n == 10:  # maksimum na bieg – równy odstęp
			var step := t[1].position.x - t[0].position.x
			for i in range(2, n):
				assert_eq(t[i].position.x - t[i - 1].position.x, step, "odstęp %d" % i)
