# Definicja perka (data/perks/<id>.tres; dane – Projektant perkow, klasa – Mechanik). Pula perkow zdobywanych W BIEGU
# (druki wyboru, pasek perkow w Piwnicy); Akta pracownika usuniete 24.12.2026 – bez cen, galezi i wymagan.
# Efekty w formacie katalogu: [{"type": "<id z data/effects_catalog.json>", …}] – EffectSystem.apply_life_start()
# naklada Run.perks ze zrodlem perk:<id>.
# Poziomy (decyzja autora 31.12.2026): levels = {sciezka liczby w perku: [wartosc na poziomie 1, 2, …]}, np.
# {"effects.0.value": [0.5, 0.75, 1.0]}. Kazda lista ma tyle pozycji, ile perk poziomow; pozycja pierwsza = liczba
# wpisana w effects; {} = perk bez poziomow. Sciezka jest ta sama co w desc_args (tam z @), wiec opis pokazuje liczby
# danego poziomu. Efekt jednorazowy (ONE_OFF): lista to suma od poziomu 1, awans daje roznice.
class_name PerkDef
extends Resource

## implemented – efekty dzialaja; waiting_for_effect – typ/stat jeszcze bez czytelnika.
const STATUSES: Array[StringName] = [&"implemented", &"waiting_for_effect"]
## Efekty jednorazowe -> pole z iloscia.
const ONE_OFF := {"add_sand_instant": "value", "add_blood": "value", "add_souls": "value", "add_scrap": "value",
	"add_crystal": "count", "add_crystal_start": "count"}
## Pozostale typy, ktore perk z poziomami moze miec w effects (awans zdejmuje stary poziom i naklada nowy).
const LEVELED_TYPES: Array[String] = ["stat_mod", "flag_set", "event_hook", "periodic", "extra_life_minute_once"]
const PATH_ROOT := "effects."

@export var id: StringName = &""
@export var name_key: String = ""
@export var desc_key: String = ""
## Q-111 (M8): liczby w opisie (TextFmt, jak MachineDef) – {nazwa: [zrodlo, format]}, np.
## {"pct": ["@effects.0.value", "inv_pct"]}; {} = opis bez liczb z danych. UI: TextFmt.text(def).
@export var desc_args: Dictionary = {}
## [{"type": "stat_mod", "stat": "start_sand", "op": "add", "value": 30}, …]
@export var effects: Array[Dictionary] = []
@export var levels: Dictionary = {}
## id ikony 24×24 w data/assets.json (icon_perk_<id>).
@export var icon_id: StringName = &""
@export var status: StringName = &"implemented"
@export_multiline var note: String = ""


func max_level() -> int:
	return (levels.values()[0] as Array).size() if not levels.is_empty() else 1


## Ten sam perk z liczbami poziomu `level` (kopia; poziom 1 = sama definicja).
func at_level(level: int) -> PerkDef:
	var n := clampi(level, 1, max_level())
	if n == 1:
		return self
	var out := duplicate() as PerkDef
	out.effects = effects.duplicate(true)
	for path: String in levels:
		var keys := path.split(".")
		var node: Variant = TextFmt.value("@" + ".".join(keys.slice(0, -1)), out)
		node[keys[-1]] = levels[path][n - 1]
	return out


func _validate() -> PackedStringArray:
	var out := PackedStringArray()
	if id == &"":
		out.append("brak id")
	if not STATUSES.has(status):
		out.append("status '%s' spoza %s" % [status, STATUSES])
	if effects.is_empty():
		out.append("brak efektow")
	if name_key == "" or desc_key == "":
		out.append("brak name_key/desc_key")
	for e in effects:
		if not e.has("type"):
			out.append("efekt bez pola type: %s" % e)
	if not levels.is_empty() and out.is_empty():
		out.append_array(_level_errors())
	return out


func _level_errors() -> PackedStringArray:
	var out := PackedStringArray()
	for e in effects:
		var type := str(e["type"])
		if not LEVELED_TYPES.has(type) and not ONE_OFF.has(type) or int(e.get("charges", 0)) > 0:
			out.append("levels: efekt '%s' (albo na ladunki) nie moze byc w perku z poziomami" % type)
	var shown := desc_args.values().map(func(a: Variant) -> String: return str(a[0]) if a is Array else "")
	var size := -1
	for path: Variant in levels:
		var row: Variant = levels[path]
		if not row is Array or not (row as Array).all(func(v: Variant) -> bool: return v is int or v is float):
			out.append("levels '%s': lista liczb" % path)
			continue
		var first: Variant = TextFmt.value("@%s" % path, self) if str(path).begins_with(PATH_ROOT) else null
		if not (first is int or first is float) or (row as Array).is_empty() or not is_equal_approx(first, row[0]):
			out.append("levels '%s': sciezka do liczby w effects, pierwsza pozycja rowna tej liczbie" % path)
		if (row as Array).size() < 2 or size >= 0 and (row as Array).size() != size:
			out.append("levels '%s': co najmniej 2 poziomy, wszystkie listy tej samej dlugosci" % path)
		size = (row as Array).size()
		if not shown.has("@%s" % path):
			out.append("levels '%s': brak w desc_args (gracz musi widziec liczbe)" % path)
	for n in range(1, maxi(size, 1)):
		if out.is_empty() and levels.values().all(func(r: Array) -> bool: return is_equal_approx(r[n], r[n - 1])):
			out.append("levels: poziom %d nic nie zmienia" % (n + 1))
	return out
