# Stół kreślarski i oferta schematu – klikalność (zgłoszenie autora 19.11: „nic nie da się kliknąć”).
# Przyczyna: od D237 (czas leci zawsze) odliczania `next_offer_s` / `offer.left_s` zmieniały się co tik, a były
# w sygnaturze odświeżenia → ekran przebudowywał przyciski co klatkę i klik (wciśnięcie → puszczenie) ginął.
# Test: po upływie czasu węzeł / karta oferty to te same węzły; BUY (zakup usunięty 21.12.2026) niczego nie daje.
extends GutTest

const DRAFTING := preload("res://scenes/screens/schematics/drafting_screen.tscn")
const OFFER := preload("res://scenes/screens/schematics/offer_screen.tscn")


func before_each() -> void:
	Settings.set(&"persist", false)
	Settings.set(&"tutorial_skip", true)
	Save.enabled = false
	GameAPI.start_life({"seed": 3})
	Run.earn(&"blood", 260, &"test")
	Run.earn(&"souls", 120, &"test")
	Run.scrap = 9
	GameAPI.decide({"id": "debug_add_crystals"})


func after_each() -> void:
	Settings.set(&"tutorial_skip", false)


func _buy_button(d: Control) -> Button:
	for n: Node in d.get_tree().get_nodes_in_group(&"hint_schematic_buy"):
		if d.is_ancestor_of(n) and not n.is_queued_for_deletion():
			return n as Button
	return null


## 21.12.2026: zakupu schematu nie ma (schematy z bonusu automatu) – akcji buy_schematic brak; przycisk BUY (jesli
## UI go jeszcze rysuje) nie moze niczego przyznac. Stabilnosc wezlow przy uplywie czasu zostaje.
func test_drafting_survives_time_flow_and_buy_grants_nothing() -> void:
	var d := DRAFTING.instantiate() as Control
	add_child_autofree(d)
	var buy := _buy_button(d)
	var node_art: Node = (d.get("_labels") as Control).get_child(0)
	GameAPI.advance(DB.balance.s_to_ticks(2.0))
	d.call(&"refresh")
	assert_true(is_instance_valid(node_art) and not node_art.is_queued_for_deletion(),
		"upływ czasu nie przebudowuje węzłów schematów")
	watch_signals(EventBus)
	if buy != null and is_instance_valid(buy):
		buy.pressed.emit()
	assert_signal_not_emitted(EventBus, "schematic_bought", "Stół niczego nie sprzedaje")


func test_offer_cards_survive_time_flow() -> void:
	Run.schematics.grant(&"sand_cage", &"debug")
	Run.schematics.progress[&"penance"] = {"victims": 30, "loot": 0}
	Run.schematics.make_offer()
	var o := OFFER.instantiate() as Control
	add_child_autofree(o)
	o.call(&"refresh")
	var root := o.get("_cards_root") as Control
	assert_gt(root.get_child_count(), 0, "karty oferty")
	var card: Node = root.get_child(0)
	GameAPI.advance(DB.balance.s_to_ticks(1.0))
	o.call(&"refresh")
	assert_true(is_instance_valid(card) and not card.is_queued_for_deletion(),
		"odliczanie oferty nie przebudowuje kart")
