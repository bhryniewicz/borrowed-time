# Rejestr danych: balance.json, stats.json, effects_catalog.json i definicje .tres z data/<kategoria>/.
# Nadpisania tylko w pamieci (wym. 7): DB.balance.override(path, v), DB.override_def("machines/id", pole, v).
# Specyfikacja: docs/mechaniki/ARCHITEKTURA.md §DB, docs/mechaniki/API.md §Autoloady.
extends Node

const DATA_DIR := "res://data"
## Ostatni kamien z logika w kodzie (M10). Pozycje danych z milestone > tego sa NOT YET, nawet gdy typ efektu jest
## juz implemented (M8: Danina i Klucz +1 YEAR czekaly na M9).
const MILESTONE := 10
## Q-176: techniczne – ulamek -> procent w argumentach tekstow, dokladnosc liczb do tekstu.
const PCT := 100.0
const NUM_SNAP := 0.01
const STATS_PATH := "res://data/stats.json"
const EFFECTS_PATH := "res://data/effects_catalog.json"
const TUTORIAL_PATH := "res://data/tutorial.json"
const COUNTER_ITEMS_PATH := "res://data/counter_items.json"
const SACRIFICES_PATH := "res://data/sacrifices.json"
## M6: tabela Alembiku (P3) i efekty Szczegolnych w Chorze (P2; zrodlo M7).
const ALEMBIC_TABLE_PATH := "res://data/alembic_table.json"
const CHOIR_SPECIALS_PATH := "res://data/choir_specials.json"
## M7: rodzaje Trofeow (Z1, Z2) i poziomy Tlumu/Sita (O2).
const TROPHIES_PATH := "res://data/trophies.json"
const CHUTE_UPGRADES_PATH := "res://data/chute_upgrades.json"
const CHUTE_PATHS: Array[StringName] = [&"crowd", &"sieve"]
## M9: Kregi (L5) – data/circles.json -> "circles"; DB.circle(n) scala dziedziczone pola + balance.json → circles.<n>.
const CIRCLES_PATH := "res://data/circles.json"
## Wynik Alembiku, ktory nie jest krysztalem (Dusze × survivors.alembic_souls_mult).
const ALEMBIC_SOULS: StringName = &"souls_x3"
const ALEMBIC_KINDS: Array[StringName] = [&"common", &"special", &"innocent"]
const STRINGS_PATH := "res://locale/strings.csv"
## M12: mapa dzwiekow (Audio – scripts/main/audio.gd); logika gry jej nie czyta.
const AUDIO_PATH := "res://data/audio.json"
## M12: plansze intro (Q-217 – format Projektanta: {slides: [{id, text_key, art_id}]}).
const INTRO_PATH := "res://data/intro.json"
## Kategorie definicji (= foldery w data/). Puste/nieistniejace foldery sa dozwolone.
const CATEGORIES: Array[StringName] = [
	&"machines", &"crystals", &"parts", &"victims", &"helpers", &"rooms", &"characters",
	&"schematics", &"envelopes", &"fate_cards", &"perks", &"upgrade_nodes", &"shackles", &"pacts",
]

var balance: Balance = null
## kategoria -> {id -> Resource}
var defs: Dictionary = {}
## Wpisy z data/stats.json -> "stats".
var stats: Array = []
## Wpisy z data/effects_catalog.json -> "effects".
var effects: Array = []
## Wpisy z data/tutorial.json -> "entries" (TutorialSystem).
var tutorial: Array = []
## M12: data/audio.json (sounds, music, screen_music, triggers, buses) – tylko Audio/UI.
var audio: Dictionary = {}
## M12: plansze intro (data/intro.json -> slides) – czyta ekran intro (Grafik).
var intro: Array = []
## M4: pozycje Lady (data/counter_items.json -> "items", CounterSystem) i Rzeznia – czesci ciala
## (D249, data/sacrifices.json -> "parts", BackroomSystem).
var counter_items: Array = []
var sacrifices: Array = []
## M6: rodzaj Ocalonego -> {wynik: waga %} (data/alembic_table.json -> "tables"); efekty Szczegolnych w Chorze.
var alembic_tables: Dictionary = {}
var choir_specials: Array = []
## M7: data/trophies.json -> "kinds" (TrophySystem); data/chute_upgrades.json -> {crowd: [poziom], sieve: [poziom]}.
var trophy_kinds: Array = []
var chute_upgrades: Dictionary = {}
## M9: data/circles.json -> "circles" (posortowane po id).
var circles: Array = []
## "kategoria/id" -> {pole -> wartosc}; stosowane po scan().
var _def_overrides: Dictionary = {}


func _ready() -> void:
	reload()


## Wczytuje wszystko od nowa z plikow (kasuje nadpisania balansu; nadpisania definicji stosuje ponownie).
func reload() -> void:
	load_balance()
	stats = _load_list(STATS_PATH, "stats")
	effects = _load_list(EFFECTS_PATH, "effects")
	tutorial = _load_list(TUTORIAL_PATH, "entries")
	audio = _load_whole(AUDIO_PATH)
	intro = _load_list(INTRO_PATH, "slides")
	counter_items = _load_list(COUNTER_ITEMS_PATH, "items")
	sacrifices = _load_list(SACRIFICES_PATH, "parts")
	choir_specials = _load_list(CHOIR_SPECIALS_PATH, "specials")
	alembic_tables = _load_dict(ALEMBIC_TABLE_PATH, "tables")
	trophy_kinds = _load_list(TROPHIES_PATH, "kinds")
	circles = _load_list(CIRCLES_PATH, "circles")
	circles.sort_custom(func(a: Variant, b: Variant) -> bool: return int(a.get("id", 0)) < int(b.get("id", 0)))
	chute_upgrades = {}
	for path in CHUTE_PATHS:
		chute_upgrades[path] = _load_list(CHUTE_UPGRADES_PATH, String(path))
	defs.clear()
	for category: StringName in CATEGORIES:
		scan("%s/%s" % [DATA_DIR, category], category)
	_apply_def_overrides()


func load_balance() -> void:
	balance = Balance.from_json(Balance.PATH)


## Czysci nadpisania definicji i wczytuje dane od nowa (testy, kolejne przebiegi).
func reset_overrides() -> void:
	_def_overrides.clear()
	reload()


## Laduje .tres z folderu po posortowanych nazwach (determinizm). W eksporcie obsluguje .remap.
func scan(folder: String, category: StringName) -> void:
	var bucket: Dictionary = {}
	defs[category] = bucket
	if not DirAccess.dir_exists_absolute(folder):
		return
	var names: Array[String] = []
	for f in DirAccess.get_files_at(folder):
		var file := f.trim_suffix(".remap")
		if (file.ends_with(".tres") or file.ends_with(".res")) and not names.has(file):
			names.append(file)
	names.sort()
	for file in names:
		var res := ResourceLoader.load("%s/%s" % [folder, file], "", ResourceLoader.CACHE_MODE_REPLACE)
		if res == null:
			push_error("DB: nie moge wczytac %s/%s" % [folder, file])
			continue
		var id_value: Variant = res.get("id")
		var id := StringName(str(id_value)) if id_value != null and str(id_value) != "" else StringName(file.get_basename())
		bucket[id] = res


func get_def(category: StringName, id: StringName) -> Resource:
	var bucket: Dictionary = defs.get(category, {})
	return bucket.get(id, null)


func all(category: StringName) -> Array:
	var bucket: Dictionary = defs.get(category, {})
	return bucket.values()


func machine(id: StringName) -> Resource:
	return get_def(&"machines", id)


func victim(id: StringName) -> Resource:
	return get_def(&"victims", id)


func perk(id: StringName) -> Resource:
	return get_def(&"perks", id)


func crystal(id: StringName) -> Resource:
	return get_def(&"crystals", id)


func room(id: StringName) -> Resource:
	return get_def(&"rooms", id)


func schematic(id: StringName) -> Resource:
	return get_def(&"schematics", id)


func helper(id: StringName) -> Resource:
	return get_def(&"helpers", id)


## M6: wagi Alembiku dla rodzaju Ocalonego {wynik: waga} – data/alembic_table.json, a gdy w balance.json jest
## survivors.alembic_weights.<rodzaj>.<wynik> (--override) – ta wartosc ma pierwszenstwo (wym. 7).
func alembic_weights(kind: StringName) -> Dictionary:
	var out: Dictionary = {}
	var table: Variant = alembic_tables.get(String(kind), {})
	if table is Dictionary:
		for r: Variant in table:
			out[String(r)] = float(table[r])
	var ov: Variant = balance.get_value("survivors.alembic_weights.%s" % kind, null) if balance != null else null
	if ov is Dictionary:
		for r2: Variant in ov:
			out[String(r2)] = float(ov[r2])
	return out


## M6: wpis Szczegolnego w Chorze ({} = brak).
func choir_special(special: StringName) -> Dictionary:
	for e: Variant in choir_specials:
		if e is Dictionary and StringName(str(e.get("special", ""))) == special:
			return e
	return {}


## Pozycja Lady po id ({} = brak).
## true = kamien "Mn" (albo n) jest juz w kodzie (n <= MILESTONE); pusty = tak.
static func milestone_ready(m: Variant) -> bool:
	var t := str(m).strip_edges().trim_prefix("M")
	return t == "" or not t.is_valid_int() or t.to_int() <= MILESTONE


## M9: Krag n (1..circle_count) – pola Kregu 1..n scalone (kazdy dziedziczy poprzednie), na wierzch nadpisania
## w pamieci balance.json → circles.<n>.<pole> (--override). n spoza zakresu – przyciete.
func circle(n: int) -> Dictionary:
	var out := {}
	var target := clampi(n, 1, maxi(1, circle_count()))
	for c: Variant in circles:
		if not c is Dictionary or int((c as Dictionary).get("id", 0)) > target:
			continue
		for k: Variant in c:
			if str(k) != "note":
				out[str(k)] = (c as Dictionary)[k]
	var ov: Variant = balance.get_value("circles.%d" % target, null) if balance != null else null
	if ov is Dictionary:
		for k2: Variant in ov:
			out[str(k2)] = ov[k2]
	out["id"] = target
	return out


func circle_count() -> int:
	return circles.size()


## Q-176: argumenty zasady Kregu n do kwestii (CIRCLE_<n>_RULE, DEMON_SCENE_*, NEW CIRCLE UNLOCKED) – liczby z
## circles.json, calkowite jako int (bez ".0"). stage_shift_pp = (pierwszy prog Kregu I − Kregu n) × 100 (5 = progi
## 5 pp wczesniej), scene_pct = scene_pct × 100, marked_cut_pct = (1 − marked_mult) × 100,
## years_price_pct = (years_price_mult − 1) × 100. Opis: API.md §4.7.
func circle_rule_args(n: int) -> Dictionary:
	var c := circle(n)
	var base := circle(1)
	var pcts: Array = c.get("stage_pcts", [])
	var base_pcts: Array = base.get("stage_pcts", [])
	var first := float(pcts[0]) if not pcts.is_empty() else 0.0
	var base_first := float(base_pcts[0]) if not base_pcts.is_empty() else first
	var stage_pct_list: Array = []
	for p: Variant in pcts:
		stage_pct_list.append(whole_num(float(p) * PCT))
	return {
		"circle": int(c.get("id", n)),
		"threshold": whole_num(float(c.get("threshold", 0.0))),
		# E7: gotowy tekst do {stage_pcts} w CIRCLE_<n>_RULE (TextFmt "list": "20 / 45 / 70 / 85", przecinek w PL –
		# UI nic nie liczy); liczby dla botow – stage_pcts_list.
		"stage_pcts": TextFmt.fmt(stage_pct_list, "list"),
		"stage_pcts_list": stage_pct_list,
		"stage_shift_pp": whole_num((base_first - first) * PCT),
		"scene_pct": whole_num(float(c.get("scene_pct", 0.0)) * PCT),
		"shackle_choices": int(c.get("shackle_choices", 0)),
		"marked_cut_pct": whole_num((1.0 - float(c.get("marked_mult", 1.0))) * PCT),
		"years_price_pct": whole_num((float(c.get("years_price_mult", 1.0)) - 1.0) * PCT),
		"final_shackles": int(c.get("final_shackles", 0)),
	}


## Q-176: liczba do tekstu – calkowita (po zaokragleniu do 0,01) jako int, inaczej float z 2 miejscami.
static func whole_num(v: float) -> Variant:
	var s := snappedf(v, NUM_SNAP)
	if is_equal_approx(s, roundf(s)):
		return roundi(s)
	return s


## M7: rodzaj Trofeum z data/trophies.json ({} = nieznany).
func trophy_kind(kind: StringName) -> Dictionary:
	for e: Variant in trophy_kinds:
		if e is Dictionary and StringName(str((e as Dictionary).get("kind", ""))) == kind:
			return e
	return {}


## M7: liczba poziomow sciezki Zsypu (crowd/sieve) – poziom 0 = baza z balance.json.
func chute_max_level(path: StringName) -> int:
	return (chute_upgrades.get(path, []) as Array).size()


## M7: poziom 1..max sciezki Zsypu z chute_upgrades.json + nadpisania w pamieci
## (balance.json → chute_upgrades.<path>.<poziom>.<pole> – --override). {} = poziom 0 albo spoza zakresu.
func chute_level(path: StringName, level: int) -> Dictionary:
	var list: Array = chute_upgrades.get(path, [])
	if level < 1 or level > list.size() or not list[level - 1] is Dictionary:
		return {}
	var out: Dictionary = (list[level - 1] as Dictionary).duplicate(true)
	var over: Variant = balance.get_value("chute_upgrades.%s.%d" % [path, level], null) if balance != null else null
	if over is Dictionary:
		out.merge(over, true)
	return out


func counter_item(id: StringName) -> Dictionary:
	for e: Variant in counter_items:
		if e is Dictionary and StringName(str(e.get("id", ""))) == id:
			return e
	return {}


## Czesc ciala Rzezni po id ({} = brak).
func sacrifice(part: StringName) -> Dictionary:
	for e: Variant in sacrifices:
		if e is Dictionary and StringName(str(e.get("part", ""))) == part:
			return e
	return {}


func machines_by_family(family: StringName) -> Array:
	var out: Array = []
	for m: Resource in all(&"machines"):
		if StringName(str(m.get("family"))) == family:
			out.append(m)
	return out


## Nadpisanie pola definicji w pamieci: path = "kategoria/id". Zwraca true, gdy definicja jest juz wczytana.
func override_def(path: String, field: String, value: Variant) -> bool:
	if not _def_overrides.has(path):
		_def_overrides[path] = {}
	(_def_overrides[path] as Dictionary)[field] = value
	return _apply_one_override(path, field, value)


## Jak override_def, ale scisle (CLI runnera, Q-019a): nieznana kategoria, id albo pole = komunikat bledu
## i brak zmian. "" = OK.
func try_override_def(path: String, field: String, value: Variant) -> String:
	var parts := path.split("/")
	if parts.size() != 2 or parts[0] == "" or parts[1] == "":
		return "nadpisanie definicji '%s': sciezka ma byc 'kategoria/id'" % path
	if not CATEGORIES.has(StringName(parts[0])):
		return "nadpisanie definicji '%s': nieznana kategoria '%s' (DB.CATEGORIES)" % [path, parts[0]]
	var res := get_def(StringName(parts[0]), StringName(parts[1]))
	if res == null:
		return "nadpisanie definicji '%s': brak definicji '%s' w data/%s/" % [path, parts[1], parts[0]]
	var err := set_def_field(res, field, value)
	if err != "":
		return "nadpisanie definicji '%s': %s" % [path, err]
	if not _def_overrides.has(path):
		_def_overrides[path] = {}
	(_def_overrides[path] as Dictionary)[field] = value
	return ""


## Ustawia pole definicji w pamieci (Q-078). field = "pole" albo "pole.<indeks|klucz>…" (wnetrze listy/slownika,
## np. "effects.0.effect.value"; klucz musi istniec). Lista typowana (Array[Dictionary], Array[StringName]) dostaje
## elementy przepisane do jej typu (JSON z CLI daje Array bez typu – Godot po cichu odrzucal set). Wartosc, ktorej
## pole nie przyjmie, = blad. Zwraca "" albo komunikat; definicja bez zmian przy bledzie.
static func set_def_field(res: Resource, field: String, value: Variant) -> String:
	var keys := field.split(".")
	var prop := keys[0]
	if prop == "" or not prop in res:
		return "definicja nie ma pola '%s'" % prop
	var cur: Variant = res.get(prop)
	var new_value: Variant = value
	if keys.size() > 1:
		if not (cur is Array or cur is Dictionary):
			return "pole '%s' nie jest lista ani slownikiem – sciezka '%s' niedozwolona" % [prop, field]
		new_value = cur.duplicate(true)
		var err := _set_nested(new_value, keys.slice(1), value, prop)
		if err != "":
			return err
	elif cur is Array:
		if not value is Array:
			return "pole '%s' to lista – wartosc ma byc lista JSON (np. '[{...}]')" % prop
		var typed := (cur as Array).duplicate()
		typed.clear()
		var builtin := (cur as Array).get_typed_builtin()
		for x: Variant in value:
			var item: Variant = x
			if (cur as Array).is_typed() and typeof(item) != builtin:
				if builtin == TYPE_STRING_NAME and item is String:
					item = StringName(item)
				elif builtin == TYPE_INT and item is float and is_equal_approx(item, roundf(item)):
					item = int(item)
				else:
					return "pole '%s': element %s nie pasuje do typu listy (%s)" % [prop, str(x), type_string(builtin)]
			typed.append(item)
		new_value = typed
	res.set(prop, new_value)
	if res.get(prop) != new_value:
		return "pole '%s' nie przyjelo wartosci %s (typ %s)" % [prop, str(value), type_string(typeof(value))]
	return ""


static func _set_nested(container: Variant, keys: PackedStringArray, value: Variant, prefix: String) -> String:
	var node: Variant = container
	for i in keys.size():
		var k := keys[i]
		var here := prefix + "." + ".".join(keys.slice(0, i + 1))
		var last := i == keys.size() - 1
		if node is Array:
			if not k.is_valid_int() or int(k) < 0 or int(k) >= (node as Array).size():
				return "'%s': indeks poza lista (rozmiar %d)" % [here, (node as Array).size()]
			if last:
				(node as Array)[int(k)] = value
			else:
				node = (node as Array)[int(k)]
		elif node is Dictionary:
			if not (node as Dictionary).has(k):
				return "'%s': brak klucza '%s' (klucze: %s)" % [here, k, str((node as Dictionary).keys())]
			if last:
				(node as Dictionary)[k] = value
			else:
				node = (node as Dictionary)[k]
		else:
			return "'%s': %s nie jest lista ani slownikiem" % [here, prefix]
	return ""


func def_overrides() -> Dictionary:
	return _def_overrides.duplicate(true)


## Bledy danych (puste = OK). Wpisy z prefiksem "UWAGA:" to ostrzezenia.
func validate() -> Array[String]:
	var out: Array[String] = []
	if balance == null:
		out.append("balance: nie wczytany")
	else:
		for msg in balance._validate():
			out.append("balance.json: " + msg)
	out.append_array(_validate_stats())
	out.append_array(_validate_tutorial())
	out.append_array(_validate_audio())
	out.append_array(_validate_intro())
	out.append_array(_validate_m2())
	out.append_array(_validate_perks())
	out.append_array(_validate_m4())
	out.append_array(_validate_m5())
	out.append_array(_validate_m6())
	out.append_array(_validate_m7())
	out.append_array(_validate_m8())
	out.append_array(_validate_m9())
	out.append_array(_validate_m10())
	out.append_array(_validate_m11())
	for category: StringName in defs:
		var bucket: Dictionary = defs[category]
		for id: StringName in bucket:
			var res: Resource = bucket[id]
			if res.has_method("_validate"):
				for msg: String in res.call("_validate"):
					out.append("%s/%s: %s" % [category, id, msg])
	return out


## Rejestr statow: baza w balance.json (pole `balance`) zgodna z `default` (chyba ze sciezka nadpisana w pamieci).
func _validate_stats() -> Array[String]:
	var out: Array[String] = []
	for e: Variant in stats:
		if not e is Dictionary:
			continue
		var path: Variant = (e as Dictionary).get("balance", null)
		if not path is String or path == "" or balance == null:
			continue
		var v: Variant = balance.get_value(path, null)
		if v == null:
			out.append("stats.json '%s': brak %s w balance.json" % [e.get("id"), path])
		elif not balance.overrides.has(path) and not is_equal_approx(float(v), float(e.get("default", 0.0))):
			out.append("stats.json '%s': default %s != balance.json %s = %s" % [e.get("id"), e.get("default"), path, v])
	return out


## data/tutorial.json: flaga i klucz unikalne, klucz w strings.csv, zdarzenie ma sygnal w EventBus.
func _validate_tutorial() -> Array[String]:
	var out: Array[String] = []
	var keys := _string_keys()
	var seen: Dictionary = {}
	for e: Variant in tutorial:
		if not e is Dictionary:
			out.append("tutorial.json: wpis nie jest obiektem")
			continue
		var flag := str(e.get("flag", ""))
		if flag == "" or seen.has(flag):
			out.append("tutorial.json: pusta albo zdublowana flaga '%s'" % flag)
		seen[flag] = true
		if e.has("key") or not e.has("steps"):
			if not keys.has(str(e.get("key", ""))):
				out.append("tutorial.json '%s': klucz '%s' nie istnieje w strings.csv" % [flag, e.get("key")])
		# D250: okno samouczka – modal bool, steps [{key, hint_target}] (niepuste, klucze w strings.csv).
		if e.has("modal") and typeof(e["modal"]) != TYPE_BOOL:
			out.append("tutorial.json '%s': modal nie jest bool" % flag)
		if e.has("steps"):
			if not e["steps"] is Array or (e["steps"] as Array).is_empty():
				out.append("tutorial.json '%s': steps nie jest niepusta lista" % flag)
			else:
				for st: Variant in e["steps"]:
					if not st is Dictionary:
						out.append("tutorial.json '%s': krok nie jest obiektem" % flag)
						continue
					if not keys.has(str((st as Dictionary).get("key", ""))):
						out.append("tutorial.json '%s': klucz kroku '%s' nie istnieje w strings.csv"
							% [flag, (st as Dictionary).get("key")])
					if typeof((st as Dictionary).get("hint_target", "")) != TYPE_STRING:
						out.append("tutorial.json '%s': hint_target kroku nie jest tekstem" % flag)
		if not EventBus.has_signal(StringName(str(e.get("event", "")))):
			out.append("tutorial.json '%s': zdarzenie '%s' bez sygnalu w EventBus" % [flag, e.get("event")])
		# M12: pola kolejki z priorytetem (mechaniki/14 §10.2).
		if e.has("priority") and typeof(e["priority"]) != TYPE_INT and typeof(e["priority"]) != TYPE_FLOAT:
			out.append("tutorial.json '%s': priority nie jest liczba" % flag)
		if str(e.get("once_per", "game")) != "game":
			out.append("tutorial.json '%s': once_per = '%s' – tylko game (T1)" % [flag, e.get("once_per")])
		if e.has("skippable") and typeof(e["skippable"]) != TYPE_BOOL:
			out.append("tutorial.json '%s': skippable nie jest bool" % flag)
		if e.has("hint_target") and typeof(e["hint_target"]) != TYPE_STRING:
			out.append("tutorial.json '%s': hint_target nie jest tekstem" % flag)
	return out


## M2: udzialy Ciezarow sumuja sie do 1 (O3), klucze tekstow Maszyn/Ciezarow/grzechow w strings.csv,
## Maszyna startowa istnieje.
func _validate_m2() -> Array[String]:
	var out: Array[String] = []
	var keys := _string_keys()
	var victims_list := all(&"victims")
	if not victims_list.is_empty():
		# M7: zwykli = wagi wzgledne puli zwyklych (> 0); rzadcy = informacyjnie Σ = victims.rare_pct_base / 100.
		var common := 0.0
		var rare := 0.0
		for v: Resource in victims_list:
			if bool(v.get(&"is_rare")):
				rare += float(v.get(&"weight_share"))
			else:
				common += float(v.get(&"weight_share"))
		if common <= 0.0:
			out.append("victims: suma weight_share zwyklych = 0 (O3)")
		var rare_base := float(balance.get_value("victims.rare_pct_base", 0.0)) / 100.0 if balance != null else 0.0
		if rare > 0.0 and not balance.overrides.has("victims.rare_pct_base") and absf(rare - rare_base) > 0.0001:
			out.append("victims: suma weight_share rzadkich %s != victims.rare_pct_base / 100 = %s (O5)" % [rare, rare_base])
	for category: StringName in [&"machines", &"victims"]:
		for res: Resource in all(category):
			for field: StringName in [&"name_key", &"desc_key", &"rule_key"]:
				if not field in res:
					continue
				var key := str(res.get(field))
				if key != "" and not keys.has(key):
					out.append("%s/%s: klucz '%s' nie istnieje w strings.csv" % [category, res.get(&"id"), key])
	var start := str(balance.get_value("machines.start_machine", "")) if balance != null else ""
	if start != "" and machine(StringName(start)) == null:
		out.append("balance.json machines.start_machine '%s' bez definicji w data/machines/" % start)
	return out


## M3: perki – requires istnieja, efekty z katalogu (stat_mod na znanym stacie nie-flagowym, flag_set na fladze,
## event_hook na zdarzeniu z sygnalem), status implemented tylko z typami implemented, klucze tekstow.
func _validate_perks() -> Array[String]:
	var out: Array[String] = []
	var keys := _string_keys()
	var catalog := {}
	for e: Variant in effects:
		if e is Dictionary:
			catalog[str(e.get("id", ""))] = str(e.get("status", ""))
	var stat_kinds := {}
	for e: Variant in stats:
		if e is Dictionary:
			stat_kinds[str(e.get("id", ""))] = str(e.get("kind", ""))
	for res: Resource in all(&"perks"):
		var pid := str(res.get(&"id"))
		var where := "perks/%s" % pid
		for r: Variant in res.get(&"requires"):
			if perk(StringName(str(r))) == null:
				out.append("%s: requires '%s' – brak perka" % [where, r])
		var waiting := false
		var list: Array = []
		list.append_array(res.get(&"effects"))
		list.append_array(res.get(&"price_effects"))
		for e: Variant in list:
			for msg in _validate_effect(e, catalog, stat_kinds):
				out.append("%s: %s" % [where, msg])
			if e is Dictionary:
				for t in _effect_types(e):
					if catalog.get(t, "") != "implemented":
						waiting = true
		if str(res.get(&"status")) == "implemented" and waiting:
			out.append("%s: status implemented, a efekt ma typ planned/nieznany (ustaw waiting_for_effect)" % where)
		for field: StringName in [&"name_key", &"desc_key"]:
			var key := str(res.get(field))
			if key != "" and not keys.has(key):
				out.append("%s: klucz '%s' nie istnieje w strings.csv" % [where, key])
	return out


## Twardy limit (F9): stat `*_cap` z min = max w stats.json – efekt go nie zmienia (trial_survive_cap,
## survivor_chance_cap). `*_cap` z zakresem (ransom_cap od M9 – Q-180, P-063 B) to zwykly stat.
func is_hard_cap(stat_id: StringName) -> bool:
	if not String(stat_id).ends_with("_cap"):
		return false
	for e: Variant in stats:
		if e is Dictionary and StringName(str((e as Dictionary).get("id", ""))) == stat_id:
			var mn: Variant = (e as Dictionary).get("min")
			var mx: Variant = (e as Dictionary).get("max")
			return mn != null and mx != null and is_equal_approx(float(mn), float(mx))
	return true


## Bledy jednego efektu z danych zawartosci (rekurencyjnie dla event_hook).
func _validate_effect(e: Variant, catalog: Dictionary, stat_kinds: Dictionary) -> Array[String]:
	var out: Array[String] = []
	if not e is Dictionary:
		return ["efekt nie jest slownikiem"]
	var d: Dictionary = e
	var type := str(d.get("type", ""))
	if not catalog.has(type):
		out.append("typ efektu '%s' spoza effects_catalog.json" % type)
		return out
	match type:
		"stat_mod":
			var st := str(d.get("stat", ""))
			if not stat_kinds.has(st):
				out.append("stat_mod: nieznany stat '%s' (stats.json)" % st)
			elif stat_kinds[st] == "flag":
				out.append("stat_mod: '%s' to flaga – uzyj flag_set" % st)
			elif is_hard_cap(StringName(st)):
				out.append("stat_mod: '%s' to twardy limit – efekt go nie zmienia" % st)
			if not str(d.get("op", "add")) in ["add", "mult", "layer", "set"]:
				out.append("stat_mod: op '%s' spoza add|mult|layer|set" % d.get("op"))
			if int(d.get("charges", 0)) > 0 and not EffectSystem.CHARGE_EVENTS.has(StringName(str(d.get("on", "")))):
				out.append("stat_mod: charges bez 'on' z %s" % [EffectSystem.CHARGE_EVENTS])
		"set", "next_trial_points", "next_n_loot_mult", "timed_stat_mod":
			var st2 := str(d.get("stat", "card_loot_mult" if type == "next_n_loot_mult" else "trial_survive_add"))
			if not stat_kinds.has(st2):
				out.append("%s: nieznany stat '%s' (stats.json)" % [type, st2])
		"delayed":
			var inner2: Variant = d.get("effect", {})
			if not inner2 is Dictionary or (inner2 as Dictionary).is_empty():
				out.append("delayed: brak effect")
			else:
				out.append_array(_validate_effect(inner2, catalog, stat_kinds))
		"flag_set":
			if stat_kinds.get(str(d.get("flag", "")), "") != "flag":
				out.append("flag_set: '%s' nie jest flaga w stats.json" % d.get("flag"))
		"event_hook":
			if not EventBus.has_signal(StringName(str(d.get("event", "")))):
				out.append("event_hook: zdarzenie '%s' bez sygnalu w EventBus" % d.get("event"))
			var inner: Variant = d.get("effect", {})
			if inner is Dictionary and str((inner as Dictionary).get("type", "")) == "event_hook":
				out.append("event_hook: zagniezdzony event_hook")
			else:
				out.append_array(_validate_effect(inner, catalog, stat_kinds))
	return out


## M4: pozycje Lady (unikalne id, efekt z katalogu, sciezki balance.json istnieja, klucze tekstow), Kaplica (stat
## istnieje), klucze tekstow krysztalow, czesci i pomieszczen.
func _validate_m4() -> Array[String]:
	var out: Array[String] = []
	var keys := _string_keys()
	var catalog := {}
	for e: Variant in effects:
		if e is Dictionary:
			catalog[str(e.get("id", ""))] = true
	var stat_ids := {}
	for e: Variant in stats:
		if e is Dictionary:
			stat_ids[str(e.get("id", ""))] = true
	var seen := {}
	for it: Variant in counter_items:
		if not it is Dictionary:
			out.append("counter_items.json: wpis nie jest obiektem")
			continue
		var id := str(it.get("id", ""))
		var where := "counter_items.json '%s'" % id
		if id == "" or seen.has(id):
			out.append("%s: puste albo zdublowane id" % where)
		seen[id] = true
		var eff: Variant = it.get("effect", {})
		if not eff is Dictionary or not catalog.has(str((eff as Dictionary).get("type", ""))):
			out.append("%s: efekt spoza effects_catalog.json" % where)
		out.append_array(_validate_paths(where, it))
		for field: String in ["name_key", "desc_key", "say_key"]:
			var key := str(it.get(field, ""))
			if key != "" and not keys.has(key):
				out.append("%s: klucz '%s' nie istnieje w strings.csv" % [where, key])
		var offer := str(it.get("offer", ""))
		if offer != "" and crystal(StringName(offer)) == null:
			out.append("%s: offer '%s' – brak krysztalu w data/crystals/" % [where, offer])
	for sp: Variant in sacrifices:
		if not sp is Dictionary:
			continue
		var where2 := "sacrifices.json '%s'" % sp.get("part", "")
		var st := str((sp.get("effect", {}) as Dictionary).get("stat", ""))
		var head := bool(sp.get("head", false))
		if not stat_ids.has(st) and not (head and st == ""):
			out.append("%s: nieznany stat '%s'" % [where2, st])
		if head and not (sp.get("effect", {}) as Dictionary).is_empty():
			out.append("%s: glowa (head: true) bez efektu kary (D249)" % where2)
		for num: Variant in [sp.get("sand_s", 0), sp.get("count", 1), (sp.get("effect", {}) as Dictionary).get("value", 0)]:
			if (num is String or num is StringName) and not balance.has_value(String(num)):
				out.append("%s: sciezka '%s' nie istnieje w balance.json" % [where2, num])
		for field: String in ["name_key", "penalty_key"]:
			if not keys.has(str(sp.get(field, ""))):
				out.append("%s: klucz '%s' nie istnieje w strings.csv" % [where2, sp.get(field, "")])
	for category: StringName in [&"crystals", &"parts", &"rooms"]:
		for res: Resource in all(category):
			for field: StringName in [&"name_key", &"desc_key"]:
				if not field in res:
					continue
				var key := str(res.get(field))
				if key != "" and not keys.has(key):
					out.append("%s/%s: klucz '%s' nie istnieje w strings.csv" % [category, res.get(&"id"), key])
			if category == &"rooms":
				for e: Variant in res.get(&"on_open_effects"):
					out.append_array(_validate_paths("rooms/%s" % res.get(&"id"), e))
				out.append_array(_validate_paths("rooms/%s" % res.get(&"id"), res.get(&"build_cost")))
				out.append_array(_validate_paths("rooms/%s" % res.get(&"id"), res.get(&"produce")))
	return out


## M5: schematy (Maszyna istnieje i zgadza sie rodzina/tier, poprzednicy istnieja, sciezki ceny/celu w balance.json,
## kazda Maszyna ma schemat, Maszyna startowa ma schemat); Q-095: kazde {x} w EN i PL ma wpis desc_args, zrodla
## istnieja, formaty znane (Maszyny, Lada, Kaplica).
func _validate_m5() -> Array[String]:
	var out: Array[String] = []
	var has_schem := {}
	for res: Resource in all(&"schematics"):
		var d := res as SchematicDef
		if d == null:
			continue
		var where := "schematics/%s" % d.id
		for r in d.requires:
			if get_def(&"schematics", r) == null:
				out.append("%s: requires '%s' – brak schematu" % [where, r])
		if d.legendary:
			continue
		var md := machine(d.machine_id) as MachineDef
		if md == null:
			out.append("%s: brak Maszyny '%s' w data/machines/" % [where, d.machine_id])
			continue
		has_schem[d.machine_id] = true
		if md.family != d.family or md.tier != d.tier:
			out.append("%s: rodzina/tier rozne od Maszyny (%s %d)" % [where, md.family, md.tier])
		for k: Variant in d.cost:
			if d.cost[k] is String and not balance.has_value(d.cost[k]):
				out.append("%s: cost.%s – brak sciezki '%s' w balance.json" % [where, k, d.cost[k]])
		for k2: Variant in d.goal:
			if k2 != "kind" and d.goal[k2] is String and not balance.has_value(d.goal[k2]):
				out.append("%s: goal.%s – brak sciezki '%s' w balance.json" % [where, k2, d.goal[k2]])
	if not all(&"schematics").is_empty():
		for m: Resource in all(&"machines"):
			if not has_schem.has(m.get(&"id")):
				out.append("machines/%s: brak schematu w data/schematics/" % m.get(&"id"))
	for h in _desc_holders():
		out.append_array(_validate_desc(h[0], h[1], h[2], h[3]))
	return out


## [opis, holder, pole klucza, pole desc_args] – teksty z liczbami z danych
## (Q-095 M5; M6 – Q-125: Szczegolni Choru, pomocnicy).
func _desc_holders() -> Array:
	var out: Array = []
	for m: Resource in all(&"machines"):
		for f: String in ["desc_key", "rule_key"]:
			if str(m.get(f)) != "":
				out.append(["machines/%s" % m.get(&"id"), m, f, "desc_args"])
	for it: Variant in counter_items:
		if it is Dictionary:
			out.append(["counter_items.json '%s'" % it.get("id", ""), it, "desc_key", "desc_args"])
	for sp: Variant in sacrifices:
		if sp is Dictionary:
			out.append(["sacrifices.json '%s'" % sp.get("part", ""), sp, "penalty_key", "desc_args"])
	for e: Variant in tutorial:
		if e is Dictionary:
			out.append(["tutorial.json '%s'" % e.get("flag", ""), e, "key", "args"])
			# D250: kazdy krok okna z args wpisu.
			var steps: Variant = (e as Dictionary).get("steps", [])
			if steps is Array:
				for st: Variant in steps:
					if st is Dictionary and str((st as Dictionary).get("key", "")) != str(e.get("key", "")):
						out.append(["tutorial.json '%s' krok" % e.get("flag", ""),
							{"key": (st as Dictionary).get("key", ""), "args": (e as Dictionary).get("args", {})},
							"key", "args"])
	for cs: Variant in choir_specials:
		if cs is Dictionary:
			out.append(["choir_specials.json '%s'" % cs.get("special", ""), cs, "desc_key", "desc_args"])
	for hd: Resource in all(&"helpers"):
		if str(hd.get(&"desc_key")) != "":
			out.append(["helpers/%s" % hd.get(&"id"), hd, "desc_key", "desc_args"])
	for tk: Variant in trophy_kinds:
		if tk is Dictionary:
			out.append(["trophies.json '%s'" % tk.get("kind", ""), tk, "desc_key", "desc_args"])
	# Q-111 (M8): perki i krysztaly (opis per rodzina – holder CrystalDef.desc_holder).
	for pd: Resource in all(&"perks"):
		if str(pd.get(&"desc_key")) != "":
			out.append(["perks/%s" % pd.get(&"id"), pd, "desc_key", "desc_args"])
	for cd: Resource in all(&"crystals"):
		var c := cd as CrystalDef
		if c == null:
			continue
		for fam: Variant in c.desc_key_by_family:
			out.append(["crystals/%s/%s" % [c.id, fam], c.desc_holder(StringName(str(fam))), "desc_key", "desc_args"])
	# M8: Karty Losu i Koperty.
	for fc: Resource in all(&"fate_cards"):
		if str(fc.get(&"desc_key")) != "":
			out.append(["fate_cards/%s" % fc.get(&"id"), fc, "desc_key", "desc_args"])
	# M9: Kajdany.
	for sd: Resource in all(&"shackles"):
		if str(sd.get(&"desc_key")) != "":
			out.append(["shackles/%s" % sd.get(&"id"), sd, "desc_key", "desc_args"])
	return out


func _validate_desc(where: String, holder: Variant, key_field: String, args_field: String) -> Array[String]:
	var out: Array[String] = []
	var key := str(TextFmt.field_of(holder, key_field, ""))
	var spec: Variant = TextFmt.field_of(holder, args_field, {})
	var texts: Array = _string_row(key)
	for t: Variant in texts:
		for ph in TextFmt.placeholders(str(t)):
			if not spec is Dictionary or not (spec as Dictionary).has(ph):
				out.append("%s: %s ma {%s} bez wpisu w %s" % [where, key, ph, args_field])
	if spec is Dictionary and not (spec as Dictionary).is_empty():
		for e in TextFmt.spec_errors(spec, holder):
			out.append("%s: %s" % [where, e])
	return out


## Ostrzezenia Q-095 (nie bledy): cyfry wpisane na sztywno poza {…} w tekstach z _desc_holders (EN albo PL).
## Harness: tools/harness/validate_data.gd moze je drukowac jako WARN (prosba do Rezysera w KOLEJKA).
func desc_warnings() -> Array[String]:
	var out: Array[String] = []
	for h: Array in _desc_holders():
		var key := str(TextFmt.field_of(h[1], h[2], ""))
		for t: Variant in _string_row(key):
			if TextFmt.has_literal_digits(str(t)):
				out.append("UWAGA: %s: %s ma liczbe wpisana na sztywno – uzyj {nazwa} + desc_args (Q-095)" % [h[0], key])
				break
	# M10: nazwy wezlow drzewka Maszyny (NODE_*_NAME – teksty pisze Projektant; wezly generowane) – jedno zbiorcze.
	var keys := _string_keys()
	var no_text: Array[String] = []
	for r: Resource in all(&"upgrade_nodes"):
		var nk := str(r.get(&"name_key"))
		if nk != "" and not keys.has(nk):
			no_text.append(nk)
	if not no_text.is_empty():
		out.append("UWAGA: upgrade_nodes: %d kluczy NODE_* bez wiersza w strings.csv (np. %s) – teksty pisze Projektant" % [
			no_text.size(), no_text[0]])
	return out


## [en, pl] dla klucza ([] = brak).
func _string_row(key: String) -> Array:
	if key == "":
		return []
	var f := FileAccess.open(STRINGS_PATH, FileAccess.READ)
	if f == null:
		return []
	while not f.eof_reached():
		var row := f.get_csv_line()
		if row.size() > 2 and row[0] == key:
			return [row[1], row[2]]
	return []


## Wartosci tekstowe zaczynajace sie od sekcji balance.json (counter., backroom., crystals.) musza istniec.
func _validate_paths(where: String, v: Variant) -> Array[String]:
	var out: Array[String] = []
	if v is Dictionary:
		for k: Variant in v:
			out.append_array(_validate_paths(where, v[k]))
	elif v is Array:
		for x: Variant in v:
			out.append_array(_validate_paths(where, x))
	elif v is String and balance != null:
		var head := (v as String).get_slice(".", 0)
		if (v as String).contains(".") and head in ["counter", "backroom", "crystals"] and not balance.has_value(v):
			out.append("%s: brak sciezki '%s' w balance.json" % [where, v])
	return out


## M8: Karty Losu i Koperty – efekty z katalogu (status implemented, inaczej UWAGA), klucze tekstow, fallback_card,
## clause_cards, cap_stat istnieja; kazdy kubelek (Koperta, rzadkosc z waga > 0, dobra/zla) ma karte; regula glebokosci
## D107 (>= 4 przy wadze >= 25%, >= 3 przy 5–25%, >= 1 przy < 5%) – UWAGA (Projektant rozbudowuje pule).
func _validate_m8() -> Array[String]:
	var out: Array[String] = []
	var keys := _string_keys()
	var catalog := {}
	for e: Variant in effects:
		if e is Dictionary:
			catalog[str(e.get("id", ""))] = str(e.get("status", ""))
	var stat_kinds := {}
	for e: Variant in stats:
		if e is Dictionary:
			stat_kinds[str(e.get("id", ""))] = str(e.get("kind", ""))
	for res: Resource in all(&"fate_cards"):
		var c := res as FateCardDef
		if c == null:
			continue
		var where := "fate_cards/%s" % c.id
		for e2: Dictionary in c.effects:
			for msg in _validate_effect(e2, catalog, stat_kinds):
				out.append("%s: %s" % [where, msg])
			for t in _effect_types(e2):
				if catalog.get(t, "") != "implemented":
					out.append("UWAGA: %s: typ '%s' nie jest implemented – efekt pominiety" % [where, t])
		for field: StringName in [&"name_key", &"desc_key"]:
			var key := str(c.get(field))
			if key != "" and not keys.has(key):
				out.append("%s: klucz '%s' nie istnieje w strings.csv" % [where, key])
		if c.fallback_card != &"" and get_def(&"fate_cards", c.fallback_card) == null:
			out.append("%s: fallback_card '%s' – brak karty" % [where, c.fallback_card])
		if c.cap_stat != &"" and not stat_kinds.has(String(c.cap_stat)):
			out.append("%s: cap_stat '%s' – brak statu" % [where, c.cap_stat])
	for res2: Resource in all(&"envelopes"):
		var env := res2 as EnvelopeDef
		if env == null:
			continue
		var where2 := "envelopes/%s" % env.id
		for field2: StringName in [&"name_key", &"desc_key", &"say_key"]:
			var key2 := str(env.get(field2))
			if key2 != "" and not keys.has(key2):
				out.append("%s: klucz '%s' nie istnieje w strings.csv" % [where2, key2])
		for cc in env.clause_cards:
			if get_def(&"fate_cards", cc) == null:
				out.append("%s: clause_cards '%s' – brak karty" % [where2, cc])
		if all(&"fate_cards").is_empty():
			continue
		for b: Array in envelope_buckets(env):
			var need := depth_needed(float(b[2]))
			var have := bucket_size(env.id, int(b[0]), bool(b[1]))
			if have <= 0:
				out.append("UWAGA: %s: pusty kubelek rz. %d (%s) – losowanie zejdzie do sasiedniej rzadkosci" % [
					where2, b[0], "zle" if b[1] else "dobre"])
			elif have < need:
				out.append("UWAGA: %s: kubelek rz. %d (%s) ma %d kart, D107 wymaga %d" % [
					where2, b[0], "zle" if b[1] else "dobre", have, need])
	return out


## Kubelki Koperty: [rzadkosc, zla, udzial wagi 0–1] (wagi > 0).
func envelope_buckets(env: EnvelopeDef) -> Array:
	var out: Array = []
	var tables: Array = []
	if not env.outcomes.is_empty():
		for o: Dictionary in env.outcomes:
			tables.append([bool(o.get("bad", false)), EnvelopeDef.weights_of(o.get("rarities", {}))])
	elif env.pick == &"all_or_nothing":
		tables.append([false, env.good_weights()])
		var sr := {}
		for k: Variant in env.seal_rarities:
			for r: Variant in env.seal_rarities[k]:
				sr[int(r)] = 1.0
		tables.append([true, sr])
	else:
		tables.append([false, env.good_weights()])
		if env.bad_chance > 0.0:
			tables.append([true, env.bad_weights()])
	for t: Array in tables:
		var w: Dictionary = t[1]
		var total := 0.0
		for k2: Variant in w:
			total += float(w[k2])
		for k3: Variant in w:
			if float(w[k3]) > 0.0 and total > 0.0:
				out.append([int(k3), t[0], float(w[k3]) / total])
	return out


## D107: minimalna liczba kart w kubelku o danym udziale wagi.
static func depth_needed(share: float) -> int:
	if share >= 0.25:
		return 4
	return 3 if share >= 0.05 else 1


func bucket_size(env_id: StringName, rarity: int, bad: bool) -> int:
	var n := 0
	for res: Resource in all(&"fate_cards"):
		var c := res as FateCardDef
		if c != null and c.rarity == rarity and c.is_bad == bad and c.pool_tags.has(env_id):
			n += 1
	return n


## Typy efektu z typami zagniezdzonymi (event_hook → effect).
static func _effect_types(e: Dictionary) -> Array[String]:
	var out: Array[String] = [str(e.get("type", ""))]
	var inner: Variant = e.get("effect", null)
	if inner is Dictionary:
		out.append_array(_effect_types(inner))
	return out


func _string_keys() -> Dictionary:
	var out: Dictionary = {}
	var f := FileAccess.open(STRINGS_PATH, FileAccess.READ)
	if f == null:
		return out
	while not f.eof_reached():
		var row := f.get_csv_line()
		if row.size() > 0 and row[0] != "":
			out[row[0]] = true
	return out


func _apply_def_overrides() -> void:
	for path: String in _def_overrides:
		var fields: Dictionary = _def_overrides[path]
		for field: String in fields:
			_apply_one_override(path, field, fields[field])


func _apply_one_override(path: String, field: String, value: Variant) -> bool:
	var parts := path.split("/")
	if parts.size() != 2:
		push_error("DB.override_def: sciezka '%s' ma byc 'kategoria/id'" % path)
		return false
	var res := get_def(StringName(parts[0]), StringName(parts[1]))
	if res == null:
		return false
	var err := set_def_field(res, field, value)
	if err != "":
		push_error("DB.override_def: %s: %s" % [path, err])
		return false
	return true


## Caly obiekt JSON z pliku ({} = brak / nie obiekt).
func _load_whole(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary:
		push_error("DB: %s nie jest obiektem JSON" % path)
		return {}
	return parsed


## M12: data/audio.json – kazdy trigger ma sygnal i wskazuje istniejacy dzwiek (szablon {pole} – wszystkie
## warianty z danych Maszyn), szyna dzwieku na liscie buses, muzyka ekranow istnieje. Brak pliku dzwieku nie
## jest bledem (status missing – cisza, Animator).
func _validate_audio() -> Array[String]:
	var out: Array[String] = []
	if audio.is_empty():
		return out
	var sounds: Dictionary = audio.get("sounds", {})
	var music: Dictionary = audio.get("music", {})
	var buses: Array = audio.get("buses", [])
	for id: Variant in sounds:
		var snd: Variant = sounds[id]
		if not snd is Dictionary or str((snd as Dictionary).get("file", "")) == "":
			out.append("audio.json: dzwiek '%s' bez pliku" % id)
			continue
		if not buses.has(str((snd as Dictionary).get("bus", ""))):
			out.append("audio.json: dzwiek '%s' – szyna '%s' spoza buses" % [id, (snd as Dictionary).get("bus")])
	for scr: Variant in audio.get("screen_music", {}):
		if not music.has(str(audio["screen_music"][scr])):
			out.append("audio.json: screen_music '%s' -> nieznana petla '%s'" % [scr, audio["screen_music"][scr]])
	var triggers: Dictionary = audio.get("triggers", {})
	for ev: Variant in triggers:
		if not EventBus.has_signal(StringName(str(ev))):
			out.append("audio.json: trigger '%s' bez sygnalu w EventBus" % ev)
		for sid in audio_trigger_sounds(triggers[ev]):
			if not sounds.has(sid):
				out.append("audio.json: trigger '%s' -> nieznany dzwiek '%s'" % [ev, sid])
	# Q-226: petle – id w sounds, zdarzenia z sygnalem, warunek while ze znanej listy (AudioHub.LOOP_CONDITIONS).
	var loops: Dictionary = audio.get("loop_triggers", {})
	for lid: Variant in loops:
		if not sounds.has(str(lid)):
			out.append("audio.json: loop_triggers '%s' -> nieznany dzwiek" % lid)
		if not loops[lid] is Dictionary:
			out.append("audio.json: loop_triggers '%s' nie jest obiektem" % lid)
			continue
		var spec: Dictionary = loops[lid]
		for kind: String in ["start", "stop", "recheck"]:
			for ev2: Variant in spec.get(kind, []):
				if not EventBus.has_signal(StringName(str(ev2))):
					out.append("audio.json: loop_triggers '%s'.%s '%s' bez sygnalu" % [lid, kind, ev2])
		if not ["", "alarm"].has(str(spec.get("while", ""))):
			out.append("audio.json: loop_triggers '%s' – nieznany warunek while '%s'" % [lid, spec.get("while")])
	return out


## M12 (Q-217): data/intro.json – id unikalne, text_key w strings.csv, art_id niepusty.
func _validate_intro() -> Array[String]:
	var out: Array[String] = []
	var keys := _string_keys()
	var ids := {}
	for s: Variant in intro:
		if not s is Dictionary:
			out.append("intro.json: plansza nie jest obiektem")
			continue
		var d: Dictionary = s
		var id := str(d.get("id", ""))
		if id == "" or ids.has(id):
			out.append("intro.json: pusty albo zdublowany id '%s'" % id)
		ids[id] = true
		if not keys.has(str(d.get("text_key", ""))):
			out.append("intro.json '%s': klucz '%s' nie istnieje w strings.csv" % [id, d.get("text_key")])
		if str(d.get("art_id", "")) == "":
			out.append("intro.json '%s': brak art_id" % id)
	return out


## Wszystkie id dzwiekow, ktore moze dac spec triggera (szablon machine_{def}_work – dla kazdej Maszyny).
func audio_trigger_sounds(spec: Variant) -> Array[String]:
	var out: Array[String] = []
	if spec is String:
		out.append(spec)
	elif spec is Array:
		for x: Variant in spec:
			out.append_array(audio_trigger_sounds(x))
	elif spec is Dictionary:
		var d: Dictionary = spec
		if d.has("sound"):
			out.append(str(d["sound"]))
		if d.has("default"):
			out.append(str(d["default"]))
		if d.get("map", null) is Dictionary:
			for k: Variant in d["map"]:
				out.append(str(d["map"][k]))
		if d.has("template"):
			for m: Resource in all(&"machines"):
				out.append(str(d["template"]).format({"def": String(m.get(&"id"))}))
	return out


func _load_list(path: String, key: String) -> Array:
	if not FileAccess.file_exists(path):
		return []
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary:
		push_error("DB: %s nie jest obiektem JSON" % path)
		return []
	var list: Variant = (parsed as Dictionary).get(key, [])
	return list if list is Array else []


func _load_dict(path: String, key: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary:
		push_error("DB: %s nie jest obiektem JSON" % path)
		return {}
	var d: Variant = (parsed as Dictionary).get(key, {})
	return d if d is Dictionary else {}


## M9: Kregi (7 wpisow – L5; id 1..n po kolei; Krag 1 ma wszystkie pola; listy progow 4 rosnace < 1; rule_key
## w strings.csv) i Kajdany (efekty z katalogu – implemented, inaczej UWAGA; klucze tekstow; Ostatnie: targets_profile,
## years.final_default istnieje i jest Ostatnimi). Pusta pula Kajdan (data/shackles – Projektant) = UWAGA.
func _validate_m9() -> Array[String]:
	var out: Array[String] = []
	var keys := _string_keys()
	var required := ["threshold", "stage_pcts", "stage_counts", "scene_pct", "shackle_choices", "final_shackles",
		"marked_mult", "years_price_mult"]
	for i in circles.size():
		var c: Dictionary = circles[i] if circles[i] is Dictionary else {}
		if int(c.get("id", 0)) != i + 1:
			out.append("circles.json: id %s na pozycji %d (oczekiwane %d)" % [c.get("id"), i, i + 1])
		if i == 0:
			for f: String in required:
				if not c.has(f):
					out.append("circles.json: Krag 1 bez pola '%s'" % f)
		var rk := str(c.get("rule_key", ""))
		if rk != "" and not keys.has(rk):
			out.append("circles.json %d: klucz '%s' nie istnieje w strings.csv" % [i + 1, rk])
	for n in range(1, circles.size() + 1):
		var cd := circle(n)
		var pcts: Variant = cd.get("stage_pcts", [])
		var counts: Variant = cd.get("stage_counts", [])
		if not pcts is Array or not counts is Array or (pcts as Array).size() != (counts as Array).size():
			out.append("circles.json %d: stage_pcts i stage_counts roznej dlugosci" % n)
			continue
		var prev := 0.0
		for v: Variant in pcts:
			if float(v) <= prev or float(v) >= 1.0:
				out.append("circles.json %d: stage_pcts musza rosnac w (0, 1) – %s" % [n, pcts])
				break
			prev = float(v)
	if circles.is_empty():
		out.append("circles.json: brak Kregow")
	var finals_tags := {}
	for res: Resource in all(&"shackles"):
		var d := res as ShackleDef
		if d == null:
			continue
		var where := "shackles/%s" % d.id
		for f: String in [d.name_key, d.desc_key]:
			if f != "" and not keys.has(f):
				out.append("%s: klucz '%s' nie istnieje w strings.csv" % [where, f])
		for e in d.effects:
			var t := StringName(str(e.get("type", "")))
			if not _effect_known(t):
				out.append("%s: typ efektu '%s' spoza effects_catalog.json" % [where, t])
			elif not EffectSystem.is_implemented(t):
				out.append("UWAGA: %s: typ efektu '%s' nie jest implemented" % [where, t])
		if d.is_final:
			finals_tags[d.targets_profile] = true
	if not all(&"shackles").is_empty():
		var fb := get_def(&"shackles", StringName(str(balance.get_value("years.final_default", "")))) as ShackleDef
		if fb == null or not fb.is_final:
			out.append("balance.json years.final_default '%s' – brak Ostatnich Kajdan o tym id" % \
				balance.get_value("years.final_default", ""))
	return out


func _effect_known(t: StringName) -> bool:
	for e: Variant in effects:
		if e is Dictionary and StringName(str(e.get("id", ""))) == t:
			return true
	return false


## M6: tabela Alembiku (rodzaje, wyniki = souls_x3 albo krysztal, suma 100), pomocnicy (2 klasy, pozycja Lady
## z typem hire_helper), Szczegolni w Chorze (typy efektow z katalogu), klucze tekstow pomocnikow.
func _validate_m6() -> Array[String]:
	var out: Array[String] = []
	var keys := _string_keys()
	for kind in ALEMBIC_KINDS:
		var w := alembic_weights(kind)
		if w.is_empty():
			out.append("alembic_table.json: brak tabeli '%s'" % kind)
			continue
		var total := 0.0
		for r: Variant in w:
			total += float(w[r])
			if StringName(str(r)) != ALEMBIC_SOULS and crystal(StringName(str(r))) == null:
				out.append("alembic_table.json %s: wynik '%s' – ani %s, ani krysztal" % [kind, r, ALEMBIC_SOULS])
		var overridden := balance.overrides.keys().any(func(k: Variant) -> bool:
			return str(k).begins_with("survivors.alembic_weights"))
		if not overridden and absf(total - 100.0) > 0.001:
			out.append("alembic_table.json %s: suma wag %s != 100" % [kind, total])
	var catalog := {}
	for e: Variant in effects:
		if e is Dictionary:
			catalog[str(e.get("id", ""))] = true
	for sp: Variant in choir_specials:
		if not sp is Dictionary:
			out.append("choir_specials.json: wpis nie jest obiektem")
			continue
		for e2: Variant in (sp as Dictionary).get("effects", []):
			if not e2 is Dictionary or not catalog.has(str((e2 as Dictionary).get("type", ""))):
				out.append("choir_specials.json '%s': efekt spoza effects_catalog.json" % sp.get("special", ""))
	for res: Resource in all(&"helpers"):
		for field: StringName in [&"name_key", &"desc_key"]:
			var key := str(res.get(field))
			if key != "" and not keys.has(key):
				out.append("helpers/%s: klucz '%s' nie istnieje w strings.csv" % [res.get(&"id"), key])
	return out


## M7: Trofea (rodzaje unikalne, efekty spalenia z katalogu implemented, liczby = liczba albo sciezka balance.json,
## klucze tekstow, Szczegolni maja rodzaj), poziomy Tlumu/Sita (pola, ceny = chute.ring_prices), grupy Ciezarow Sita.
func _validate_m7() -> Array[String]:
	var out: Array[String] = []
	var keys := _string_keys()
	var seen := {}
	for e: Variant in trophy_kinds:
		if not e is Dictionary:
			out.append("trophies.json: wpis nie jest obiektem")
			continue
		var kind := str((e as Dictionary).get("kind", ""))
		if kind == "" or seen.has(kind):
			out.append("trophies.json: pusty albo zdublowany rodzaj '%s'" % kind)
		seen[kind] = true
		for f: String in ["name_key", "desc_key"]:
			if not keys.has(str((e as Dictionary).get(f, ""))):
				out.append("trophies.json '%s': klucz '%s' nie istnieje w strings.csv" % [kind, e.get(f, "")])
		var burn: Variant = (e as Dictionary).get("burn", [])
		if not burn is Array or (burn as Array).is_empty():
			out.append("trophies.json '%s': brak efektow burn" % kind)
			continue
		for b: Variant in burn:
			if not b is Dictionary or not EffectSystem.is_implemented(StringName(str((b as Dictionary).get("type", "")))):
				out.append("trophies.json '%s': efekt spoza katalogu albo nie implemented" % kind)
				continue
			for k: Variant in b:
				var v: Variant = (b as Dictionary)[k]
				if k != "type" and v is String and not balance.has_value(v):
					out.append("trophies.json '%s': brak sciezki '%s' w balance.json" % [kind, v])
		if not EffectSystem.is_implemented(StringName("trophy_burn:%s" % kind)):
			out.append("trophies.json '%s': brak trophy_burn:%s (implemented) w effects_catalog.json" % [kind, kind])
	for v2: Resource in all(&"victims"):
		var ts := str(v2.get(&"trophy_special"))
		if ts != "" and not seen.has(ts):
			out.append("victims/%s: trophy_special '%s' spoza trophies.json" % [v2.get(&"id"), ts])
	var need := {&"crowd": ["cost", "currency", "rings", "wave", "interval_s", "value_mult"],
		&"sieve": ["cost", "currency", "value_mult", "rare_pct", "light_pct", "interval_s"]}
	for path in CHUTE_PATHS:
		for lv in range(1, chute_max_level(path) + 1):
			var d := chute_level(path, lv)
			for f2: String in need[path]:
				if not d.has(f2):
					out.append("chute_upgrades.json %s[%d]: brak pola '%s'" % [path, lv, f2])
	var prices: Variant = balance.get_value("chute.ring_prices", [])
	if prices is Array:
		for i in mini((prices as Array).size(), chute_max_level(&"crowd")):
			if int(prices[i]) != int(chute_level(&"crowd", i + 1).get("cost", -1)):
				out.append("chute.ring_prices[%d] != chute_upgrades.json crowd[%d].cost (D28)" % [i, i + 1])
	for g: String in ["victims.light_group", "victims.heavy_group"]:
		for id: Variant in balance.get_value(g, []):
			var vd := victim(StringName(str(id)))
			if vd == null or bool(vd.get(&"is_rare")):
				out.append("balance.json %s: '%s' nie jest zwyklym Ciezarem" % [g, id])
	return out


## M10: drzewko Maszyny (data/upgrade_nodes – generowane, D39): jeden hub, sasiedzi istnieja i sa obustronni, kazdy
## wezel osiagalny z huba, mody na staty z rejestru (nie flagi, nie twarde limity), op add|mult|set; nazwy w
## strings.csv – desc_warnings (teksty NODE_* pisze Projektant); pola cen (cost_blood/cost_souls/cost_sand_s) = wzor
## trybu currency (D255), gdy price_mode != node (blad – regeneracja);
## upgrade_tree.cost_5 = wzor (bez --override); D269: ring_cost_blood / ring_cost_souls maja wpis na kazdy pierscien;
## wezly planowane moga miec staty spoza rejestru (efekty – MachineNodeDef._validate).
func _validate_m10() -> Array[String]:
	var out: Array[String] = []
	var nodes: Dictionary = defs.get(&"upgrade_nodes", {})
	if nodes.is_empty():
		return out
	var stat_kinds := {}
	for e: Variant in stats:
		if e is Dictionary:
			stat_kinds[str(e.get("id", ""))] = str(e.get("kind", ""))
	var hubs := 0
	var formula := str(balance.get_value("upgrade_tree.price_mode", "formula")) != UpgradeTreeSystem.MODE_NODE
	var field_names: Array[String] = ["blood", "souls", "sand_s"]
	for id: StringName in nodes:
		var d := nodes[id] as MachineNodeDef
		if d == null:
			out.append("upgrade_nodes/%s: nie jest MachineNodeDef" % id)
			continue
		var where := "upgrade_nodes/%s" % id
		if d.is_hub():
			hubs += 1
		for n in d.neighbors:
			var nd := nodes.get(n, null) as MachineNodeDef
			if nd == null:
				out.append("%s: sasiad '%s' nie istnieje" % [where, n])
			elif not nd.neighbors.has(id):
				out.append("%s: sasiad '%s' nie ma go w neighbors (rury obustronne)" % [where, n])
		# Z1: wymagania wezla istnieja; Z2: efekty z katalogu.
		for r in d.requires_all:
			if not nodes.has(r):
				out.append("%s: requires_all '%s' nie istnieje" % [where, r])
		for e in d.effects:
			var et := str(e.get("type", ""))
			if not _effect_known(et):
				out.append("%s: efekt '%s' spoza effects_catalog.json" % [where, et])
		for m in d.mods():
			var st := str(m["stat"])
			if not stat_kinds.has(st):
				# D269 etap 1: wezel planowany moze nazywac stat zamowiony (jeszcze bez rejestru) – i tak niekupowalny.
				if not d.planned:
					out.append("%s: nieznany stat '%s' (stats.json) – albo planned (D269)" % [where, st])
			elif stat_kinds[st] == "flag" or is_hard_cap(StringName(st)):
				out.append("%s: stat '%s' to flaga albo twardy limit" % [where, st])
		# D255: pola cen (.tres) = wzor trybu currency (generator), chyba ze tryb node (ceny z pol) albo --override.
		if formula and not d.is_hub() and not _upgrade_overridden():
			var want := UpgradeTreeSystem.cost_in_mode(id, UpgradeTreeSystem.MODE_CURRENCY)
			var have := {"blood": d.cost_blood, "souls": d.cost_souls, "sand_s": d.cost_sand_s}
			for k: String in field_names:
				if int(have[k]) != int(want[k]):
					out.append("%s: cost_%s %d != wzor %d (uruchom tools/data/gen_upgrade_nodes.py)" % [
						where, k, int(have[k]), int(want[k])])
	# D269: cena currency na kazdy pierscien (ring_cost_<waluta>[k]).
	var max_ring := -1
	for id3: StringName in nodes:
		var d3 := nodes[id3] as MachineNodeDef
		if d3 != null and d3.kind != UpgradeTreeSystem.KIND_KEYSTONE and not d3.is_hub():
			max_ring = maxi(max_ring, d3.ring)
	for cur: String in ["blood", "souls"]:
		var rc: Variant = balance.get_value("upgrade_tree.ring_cost_%s" % cur, [])
		if not rc is Array or (rc as Array).size() <= max_ring:
			out.append("balance.json upgrade_tree.ring_cost_%s: brak ceny dla pierscienia %d (D269)" % [cur, max_ring])
	if hubs != 1:
		out.append("upgrade_nodes: %d hubow (ma byc 1)" % hubs)
	elif nodes.has(UpgradeTreeSystem.HUB):
		var seen := {UpgradeTreeSystem.HUB: true}
		var queue: Array[StringName] = [UpgradeTreeSystem.HUB]
		while not queue.is_empty():
			var cur: StringName = queue.pop_front()
			for n2 in (nodes[cur] as MachineNodeDef).neighbors:
				# Z1: tylko rury wchodzace do n2 (one_way_to).
				if nodes.has(n2) and not seen.has(n2) and not (nodes[n2] as MachineNodeDef).one_way_to.has(cur):
					seen[n2] = true
					queue.append(n2)
		for id2: StringName in nodes:
			if not seen.has(id2):
				out.append("upgrade_nodes/%s: nieosiagalny z huba" % id2)
	else:
		out.append("upgrade_nodes: brak wezla 'hub'")
	if not _upgrade_overridden():
		# Podglad wzoru: cost_5 (piasek, tryb formula).
		for pair: Array in [["cost_5", "cost_base"]]:
			var key := String(pair[0])
			var lst: Variant = balance.get_value("upgrade_tree.%s" % key, [])
			if lst is Array:
				for k in (lst as Array).size():
					if int(lst[k]) != UpgradeTreeSystem.ring_price(k, String(pair[1])):
						out.append("balance.json upgrade_tree.%s[%d] = %s != wzor %d" % [key, k, lst[k],
							UpgradeTreeSystem.ring_price(k, String(pair[1]))])
	return out


func _upgrade_overridden() -> bool:
	for path: Variant in balance.overrides:
		if str(path).begins_with("upgrade_tree."):
			return true
	return false


## M11: postacie – dokladnie jedna startowa (= Meta.DEFAULT_CHARACTER), unikalne order, Maszyna startowa istnieje,
## efekty z katalogu (staty znane, nie flagi/twarde limity), sciezki balance.json w efektach i celach istnieja,
## klucze tekstow w strings.csv.
func _validate_m11() -> Array[String]:
	var out: Array[String] = []
	var chars: Dictionary = defs.get(&"characters", {})
	if chars.is_empty():
		return out
	var keys := _string_keys()
	var catalog := {}
	for e: Variant in effects:
		if e is Dictionary:
			catalog[str(e.get("id", ""))] = str(e.get("status", ""))
	var stat_kinds := {}
	for e: Variant in stats:
		if e is Dictionary:
			stat_kinds[str(e.get("id", ""))] = str(e.get("kind", ""))
	var starters: Array[String] = []
	var orders := {}
	for id: StringName in chars:
		var d := chars[id] as CharacterDef
		var where := "characters/%s" % id
		if d == null:
			out.append("%s: nie jest CharacterDef" % where)
			continue
		if d.is_starter():
			starters.append(String(id))
		if orders.has(d.order):
			out.append("%s: order %d jak %s" % [where, d.order, orders[d.order]])
		orders[d.order] = String(id)
		if d.start_machine != &"" and machine(d.start_machine) == null:
			out.append("%s: start_machine '%s' – brak w data/machines/" % [where, d.start_machine])
		for e in d.effects():
			for msg in _validate_effect(e, catalog, stat_kinds):
				out.append("%s: %s" % [where, msg])
			for t in _effect_types(e):
				if catalog.get(t, "") != "implemented":
					out.append("%s: efekt '%s' nie jest implemented" % [where, t])
			for k: String in EffectSystem.NUMERIC_KEYS:
				var v: Variant = e.get(k, null)
				if (v is String or v is StringName) and not balance.has_value(str(v)):
					out.append("%s: brak %s w balance.json" % [where, v])
		for g in d.goals():
			var t2: Variant = g.get("target", null)
			if (t2 is String or t2 is StringName) and not balance.has_value(str(t2)):
				out.append("%s: cel – brak %s w balance.json" % [where, t2])
		for field: StringName in [&"name_key", &"motto_key", &"style_key", &"locked_hint_key", &"boon_key", &"bane_key"]:
			var key := str(d.get(field))
			if key != "" and not keys.has(key):
				out.append("%s: klucz '%s' nie istnieje w strings.csv" % [where, key])
	if starters != [String(Meta.DEFAULT_CHARACTER)]:
		out.append("characters: postac startowa (unlock {}) ma byc dokladnie '%s' (jest %s)" % [
			Meta.DEFAULT_CHARACTER, starters])
	return out

