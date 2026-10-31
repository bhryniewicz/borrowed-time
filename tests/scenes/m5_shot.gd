# Scena do zrzutow M5 (regresja wizualna, nie test GUT): ekran 09 „Miedzy zyciami” i podglad grzechow w Piwnicy.
# Dane: prawdziwe perki z data/perks. Zapis idzie do user://shot_save_m5.json (nie rusza zapisu gracza).
# Uzycie: godot --path . res://tests/scenes/m5_<tryb>_shot.tscn --write-movie <plik>.png --fixed-fps 5 --quit-after 8
extends Node

## "first" – po 1. zyciu (2:30, czysta Meta): perki dostepne / za drogie / zablokowane / wkrotce;
## "bought" – po zakupie 2 perkow (blysk na kafelku), nastepny tier dostepny; "years" – 12. zycie,
## premie, pasek Lat 54 > 58 / 100, 8 perkow, czesc tieru II/III za droga; "sins" – Piwnica z perkiem SZEPT ZZA DRZWI (podglad 2 grzechow).
@export var mode: String = "first"
@export var seed_value: int = 7


func _ready() -> void:
	Rng.set_seed(seed_value)
	Save.path = "user://shot_save_m5.json"
	await get_tree().process_frame
	Meta.reset()
	match mode:
		"first":
			_die(150.0, {})
		"bought":
			Meta.scars = 20
			Meta.years = 4
			Meta.lives = 2
			_die(200.0, {})
			LifeSystem.buy_perk(&"spare_sand")
			LifeSystem.buy_perk(&"whispers_at_door")
		"years":
			for id: StringName in [&"spare_sand", &"narrow_neck", &"tempered_steel", &"whispers_at_door",
					&"long_chain", &"soft_words", &"demon_haggle", &"steady_hand"]:
				Meta.add_perk(id)
			Meta.scars = 4
			Meta.years = 54
			Meta.lives = 11
			LifeSystem.start_new_life()
			_die(760.0, {"kills": 4, "saved": 2, "converted": 1})
		"sins":
			Meta.add_perk(&"whispers_at_door")
			LifeSystem.start_new_life()
			Hourglass.add_sand(600.0, &"shot")
	Save.delete_save()


## Konczy zycie po `seconds` przezytego czasu (life_time) z podanymi licznikami -> life_settled.
func _die(seconds: float, counts: Dictionary) -> void:
	for k: String in counts:
		LifeSystem.life_counts[k] = counts[k]
	Hourglass.life_time = seconds
	Hourglass.spend_sand(Hourglass.sand, &"shot")
