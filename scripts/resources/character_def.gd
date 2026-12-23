# Postac (data/characters/*.tres) – H1–H4, D22, D22b. Plus i minus to listy efektow z effects_catalog.json
# (EffectSystem, zrodlo character:<id>); liczby jako sciezki balance.json (characters.*) – --override dziala.
# Klase pisze Mechanik, liczby/teksty plusa i minusa – Projektant perkow (D38). Stan: CharacterSystem, Meta.
# Specyfikacja: docs/mechaniki/12_postacie.md §2, §5; kamien M11 §5–6.
class_name CharacterDef
extends Resource

const MODES: Array[String] = ["any", "all"]
## Rodzaje warunkow odblokowania (CharacterSystem.goal_current): lives_played – AFTER LIVES (Meta.lives_played),
## recruited_total – zrekrutowani Ocaleni lacznie (Meta.character_goals), best_life_s – najdluzsze zycie (s),
## lives_as – zycia rozegrane postacia z pola
## character (21.12.2026: poprzednia w kolejnosci). text_key warunku = tekst dla gracza (args {n, name}).
const GOAL_KINDS: Array[String] = ["lives_played", "recruited_total", "best_life_s", "lives_as"]

@export var id: StringName = &""
## Kolejnosc na ekranie wyboru (CHARACTER n / 5) i w miniaturach.
@export var order: int = 0
@export var name_key: String = ""
@export var motto_key: String = ""
## Tag stylu (np. VERDICTS) i krotka linijka zablokowanej (???).
@export var style_key: String = ""
@export var locked_hint_key: String = ""
## Teksty kart plusa i minusa (EN/PL – Projektant).
@export var boon_key: String = ""
@export var bane_key: String = ""
## Liczby w opisach plusa/minusa (TextFmt): {nazwa: [zrodlo, format]}, np. {"pct": ["@boon.0.value", "under_pct"]}.
@export var boon_args: Dictionary = {}
@export var bane_args: Dictionary = {}
## Maszyna startowa (seria B, H2; data/machines/<id>.tres) – darmowa na start zycia.
@export var start_machine: StringName = &""
## Efekty plusa i minusa (typy z effects_catalog.json). Postac startowa (unlock {}) moze nie miec zadnego.
@export var boon: Array[Dictionary] = []
@export var bane: Array[Dictionary] = []
## Cecha dodatkowa poza plusem i minusem (23.12.2026: goraca seria Hazardzisty) – efekty z katalogu i teksty.
@export var traits: Array[Dictionary] = []
@export var trait_name_key: String = ""
@export var trait_key: String = ""
@export var trait_args: Dictionary = {}
## Odblokowanie: {} = od startu (Skazaniec). Inaczej {mode: "any"|"all", goals: [{kind, target}]};
## target = liczba albo sciezka balance.json (characters.unlock.*). Sprawdzane tylko na life_settled (H3).
@export var unlock: Dictionary = {}
## Grafika po id z data/assets.json (Grafik): miniatura glowy, ikony kart.
@export var thumb_id: StringName = &""
@export var boon_icon: StringName = &""
@export var bane_icon: StringName = &""
@export var note: String = ""


## Postac dostepna od startu (bez warunkow odblokowania).
func is_starter() -> bool:
	return unlock.is_empty()


func mode() -> String:
	return str(unlock.get("mode", "all"))


## Warunki [{kind, target}] (target nierozwiazany – CharacterSystem.goal_target).
func goals() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var list: Variant = unlock.get("goals", [])
	if list is Array:
		for g: Variant in list:
			if g is Dictionary:
				out.append(g)
	return out


## Wszystkie efekty postaci (plus, minus, potem cecha).
func effects() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	out.append_array(boon)
	out.append_array(bane)
	out.append_array(traits)
	return out


func _validate() -> PackedStringArray:
	var out := PackedStringArray()
	if id == &"":
		out.append("brak id")
	if name_key == "":
		out.append("brak name_key")
	if start_machine == &"":
		out.append("brak start_machine")
	if not is_starter():
		# H2: kazda postac poza startowa ma dokladnie 1 plus i 1 minus (kamien M11 §5, Recenzent).
		if boon.size() != 1:
			out.append("plus: %d efektow (ma byc dokladnie 1 – H2)" % boon.size())
		if bane.size() != 1:
			out.append("minus: %d efektow (ma byc dokladnie 1 – H2)" % bane.size())
		if not MODES.has(mode()):
			out.append("unlock.mode '%s' spoza %s" % [mode(), MODES])
		var gs := goals()
		if gs.is_empty():
			out.append("unlock bez goals (postac startowa ma unlock {})")
		for g in gs:
			if not GOAL_KINDS.has(str(g.get("kind", ""))):
				out.append("unlock: rodzaj '%s' spoza %s" % [g.get("kind", ""), GOAL_KINDS])
			if str(g.get("kind", "")) == "lives_as" and str(g.get("character", "")) in ["", String(id)]:
				out.append("unlock: lives_as bez poprawnej postaci (character)")
			if not g.has("target"):
				out.append("unlock: warunek '%s' bez target" % g.get("kind", ""))
	elif not boon.is_empty() or not bane.is_empty():
		out.append("UWAGA: postac startowa z plusem/minusem (H2: Skazaniec brak/brak)")
	if not traits.is_empty() and (trait_name_key == "" or trait_key == ""):
		out.append("cecha (traits) bez trait_name_key / trait_key")
	for e in effects():
		if str(e.get("type", "")) == "":
			out.append("efekt bez type")
	return out
