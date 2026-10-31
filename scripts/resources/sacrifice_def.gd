# Czesc ciala do oddania w Pokoju Ofiary (M8, D-084, KONCEPT §10). Instancje: res://data/sacrifice/<id>.tres.
# Daje piasek od razu (ulamek start_sand) i jedna kare statu do konca zycia (Run.add_modifier, zrodlo sacrifice:<id>).
# Specyfikacja: docs/mechaniki/rooms.md. Logika: SacrificeSystem.
class_name SacrificeDef
extends Resource

@export var id: StringName
@export var name_key: String                                  # SACRIFICE_<ID> w strings.csv
@export var desc_key: String                                  # SACRIFICE_<ID>_DESC (opis na przycisku)
@export var penalty_key: String                               # SACRIFICE_<ID>_PENALTY (kara: plakietka HUD / przycisk)
## Kolejnosc na liscie (rosnaco).
@export_range(0, 99) var order: int = 0
## Piasek od razu = sand_ratio * Run.stat(start_sand) * mnoznik Pokoju (Balance.sacrifice_*).
@export_range(0.01, 5.0) var sand_ratio: float = 0.25         # ROBOCZE
## Kara do konca zycia: modyfikator statu Balance (add, potem mult).
@export var penalty_stat: StringName
@export var penalty_add: float = 0.0                          # ROBOCZE
@export_range(0.01, 10.0) var penalty_mult: float = 1.0       # ROBOCZE
## Ikona przy krwi pelnej (rana) i ograniczonej (opatrunek). Wybiera UI wg Settings.blood_full; logika nie czyta krwi.
@export var icon: Texture2D
@export var icon_reduced: Texture2D


## Zrodlo modyfikatora kary w Run (np. &"sacrifice:finger").
func source() -> StringName:
	return StringName("sacrifice:%s" % id)


## Ikona dla trybu krwi (wola UI z Settings.blood_full; brak icon_reduced = icon).
func icon_for(blood_full: bool) -> Texture2D:
	if blood_full or icon_reduced == null:
		return icon
	return icon_reduced


func _validate() -> PackedStringArray:
	var out := PackedStringArray()
	if id == &"":
		out.append("brak id")
	if name_key == "" or desc_key == "" or penalty_key == "":
		out.append("brak name_key / desc_key / penalty_key")
	if sand_ratio <= 0.0:
		out.append("sand_ratio <= 0")
	if penalty_stat == &"":
		out.append("brak penalty_stat (kazda czesc ma kare)")
	elif not Balance.new().stat_ranges().has(penalty_stat):
		out.append("penalty_stat '%s' nie jest polem Balance" % penalty_stat)
	if penalty_mult <= 0.0:
		out.append("penalty_mult <= 0")
	if is_zero_approx(penalty_add) and is_equal_approx(penalty_mult, 1.0):
		out.append("kara nic nie zmienia (add 0, mult 1)")
	if icon == null or icon_reduced == null:
		out.append("UWAGA: brak ikony icon / icon_reduced (Grafik)")
	return out
