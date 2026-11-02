# Profil runu (K3, W3): liczniki ofiar per tag + Waga z proporcji zarobionej Krwi i Dusz. Tylko widok – bez bonusow.
# scales: bloody (Krew >= profile.scales_threshold lupu), soulful (Dusze >= prog), even. Nastroj demona:
# hungry (bloody) / intrigued (soulful) / neutral. Zmiana Wagi -> scales_changed. Instancja: Run.profile.
# Specyfikacja: docs/mechaniki/02_krew_i_dusze.md §1, 13_piwnica_hud_demon.md (tablica).
class_name RunProfile
extends RefCounted

const TAGS: Array[StringName] = [&"kill", &"spare", &"gamble", &"automation", &"time", &"economy"]

var counts: Dictionary = {}
var _scales: StringName = &"even"


func _init() -> void:
	for t in TAGS:
		counts[t] = 0


func runs_in_pause() -> bool:
	return false


func dispose() -> void:
	pass


func tick(_ticks: int = 1) -> void:
	pass


func add(tag: StringName, n: int = 1) -> void:
	counts[tag] = int(counts.get(tag, 0)) + n


## Udzial tagu wsrod ofiar (kill + spare); 0 gdy brak.
func share(tag: StringName) -> float:
	var total := int(counts.get(&"kill", 0)) + int(counts.get(&"spare", 0))
	if total <= 0:
		return 0.0
	return float(counts.get(tag, 0)) / float(total)


## Udzial Krwi w zarobionym lupie (0.5 gdy nic jeszcze nie zarobiono).
func blood_share() -> float:
	var total := Run.blood_total_earned + Run.souls_total_earned
	if total <= 0:
		return 0.5
	return float(Run.blood_total_earned) / float(total)


func scales_state() -> StringName:
	var th := float(DB.balance.get_value("profile.scales_threshold", 1.0))
	var b := blood_share()
	if Run.blood_total_earned + Run.souls_total_earned <= 0:
		return &"even"
	if b >= th:
		return &"bloody"
	if 1.0 - b >= th:
		return &"soulful"
	return &"even"


func mood() -> StringName:
	match scales_state():
		&"bloody":
			return &"hungry"
		&"soulful":
			return &"intrigued"
	return &"neutral"


## Wolane po kazdym zarobku waluty (Run.earn_*). Zmiana stanu Wagi -> scales_changed.
func refresh() -> void:
	var s := scales_state()
	if s == _scales:
		return
	var prev := _scales
	_scales = s
	EventBus.emit(&"scales_changed", {
		"scales": String(s), "prev": String(prev), "mood": String(mood()), "blood_share": blood_share(),
	})


func to_json() -> Dictionary:
	var c := {}
	for k: StringName in counts:
		c[String(k)] = counts[k]
	return {"counts": c, "blood_share": blood_share(), "scales": String(scales_state()), "mood": String(mood())}
