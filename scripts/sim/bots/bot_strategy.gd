# Wspolna logika botow strategii Analityka (D50): krwawy, duszny, pol-na-pol, proba, ostrozny, automation (M6).
# Profil = plik sim/boty/<profil>.json (+ zmienna srodowiska BT_BOT_PARAMS z JSON-em nadpisan – sweepy tools/sim).
# Bot widzi gre tylko przez available_actions() (legal_of) i Run.snapshot() (state); decyduje przez GameAPI.decide.
# Zadnych liczb balansu – parametry zachowania w JSON-ie profilu, lup i szanse z preview akcji (gra liczy sama).
extends BotBase

## Rodzina zastepcza "flex" w trasie = Wyrok albo Pokuta wg biezacego udzialu Krwi (bot pol-na-pol).
const FLEX := "flex"
## Gorny limit decyzji w jednym kroku (ochrona przed petla, gdy decide nie zmienia stanu).
const MAX_DECISIONS_PER_STEP := 32

var profile: String = ""
var params: Dictionary = {}
## id ofiary -> sekunda zycia, kiedy bot ja pierwszy raz zobaczyl przy pierscieniu.
var _seen_at: Dictionary = {}
var _life_seed: int = -1
var _last_place_s: float = -1.0e9


func _init(bot_seed: int = 0) -> void:
	super(bot_seed)


func load_profile(profile_name: String) -> void:
	profile = profile_name
	params = {}
	var path := "res://sim/boty/%s.json" % profile_name
	if FileAccess.file_exists(path):
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if data is Dictionary:
			params = data
	var extra_json := OS.get_environment("BT_BOT_PARAMS")
	if extra_json != "":
		var extra: Variant = JSON.parse_string(extra_json)
		if extra is Dictionary:
			for k: String in extra:
				params[k] = extra[k]


func step() -> void:
	var st := state()
	if int(st.get("seed", -1)) != _life_seed:  # nowe zycie – zapominamy ofiary
		_life_seed = int(st.get("seed", -1))
		_seen_at.clear()
		_last_place_s = -1.0e9
		_start_keys()
	# build_first: najpierw budowa (start zycia – pierwsze ofiary ida juz do Maszyny swojej rodziny)
	if bool(params.get("build_first", false)):
		_build(st)
		st = state()
	var n := 0
	# M6: `attention_s` – gracz kładzie ofiary najwyżej co tyle sekund (zajęty Ladą/Zapleczem; pomocnik pracuje
	# w tym czasie sam). 0 = co krok (1 s).
	var now_s := float(st.get("seconds", 0.0))
	var attentive := now_s - _last_place_s >= float(params.get("attention_s", 0.0)) or now_s < _last_place_s
	if attentive:
		_last_place_s = now_s
	while attentive and n < MAX_DECISIONS_PER_STEP and _place_one(st):
		n += 1
		st = state()
	if n < MAX_DECISIONS_PER_STEP and not bool(params.get("build_first", false)):
		_build(st)


# ---------------------------------------------------------------- kladzenie ofiar

func _place_one(st: Dictionary) -> bool:
	var acts := legal_of(&"place_victim")
	if acts.is_empty():
		return false
	var now := float(st.get("seconds", 0.0))
	var chute: Dictionary = st.get("chute", {})
	var full := bool(chute.get("full", false))
	var weights := {}
	for v: Variant in chute.get("rings", []):
		if v is Dictionary:
			var vid := int(v["id"])
			weights[vid] = String(v.get("weight", ""))
			if not _seen_at.has(vid):
				_seen_at[vid] = now
	var on_floor := _families_on_floor(st)
	var held := _helper_holds(st)
	var best: Dictionary = {}
	var best_score := -1.0
	for a: Dictionary in acts:
		var vid := int(a["params"]["victim"])
		if _left_to_helper(held, vid, int(a["params"]["machine"]), String(weights.get(vid, ""))):
			continue
		var pv: Dictionary = a.get("preview", {})
		var route := _route_for(String(weights.get(vid, "")), st)
		var fam := String(pv.get("family", ""))
		var idx := route.find(fam)
		if idx < 0:
			continue
		if bool(pv.get("nothing", false)) and not bool(params.get("allow_nothing", false)):
			continue
		# Zastepcza rodzina tylko po odczekaniu fallback_after_s (preferowana Maszyna stoi na posadzce
		# i zaraz sie zwolni) – chyba ze posadzka pelna (fala czeka).
		if idx > 0 and not full and on_floor.has(route[0]):
			var waited := now - float(_seen_at.get(vid, now))
			if waited < float(params.get("fallback_after_s", 0.0)):
				continue
		var value := float(pv.get("blood", 0)) + float(pv.get("souls", 0))
		var score := float(route.size() - idx) * 1000.0 + value
		if score > best_score:
			best_score = score
			best = a
	if best.is_empty():
		return false
	return bool(decide(best).get("ok", false))


## M6: co zostawić pomocnikom (`helpers.leave` profilu): "none" – gracz bierze wszystko (pierwszeństwo, droga
## pomocnika przepada); "fetch" (domyślnie) – nie zabiera ofiary, po którą pomocnik już idzie, i nie zajmuje jego
## Maszyny w trakcie drogi; "all" – dodatkowo nie kładzie do Maszyny z pracującym pomocnikiem ofiar z jego Wag.
func _helper_holds(st: Dictionary) -> Dictionary:
	var mode := String(helper_policy().get("leave", "fetch"))
	var out := {"mode": mode, "victims": {}, "machines": {}, "weights": {}}
	if mode == "none":
		return out
	var hl: Variant = st.get("helpers", {}).get("list", [])
	if not hl is Array:
		return out
	for h: Variant in hl:
		if not h is Dictionary or int(h.get("machine", -1)) < 0 or bool(h.get("unpaid", false)):
			continue
		var m := int(h["machine"])
		if String(h.get("state", "")) == "fetching":
			out["victims"][int(h.get("fetch_victim", -1))] = true
			out["machines"][m] = true
		if mode == "all":
			out["weights"][m] = h.get("weights", [])
	return out


func _left_to_helper(held: Dictionary, vid: int, machine: int, weight: String) -> bool:
	if String(held.get("mode", "none")) == "none":
		return false
	if (held["victims"] as Dictionary).has(vid) or (held["machines"] as Dictionary).has(machine):
		return true
	var w: Variant = (held["weights"] as Dictionary).get(machine, null)
	return w is Array and weight in (w as Array)


func _route_for(weight: String, st: Dictionary) -> Array:
	var routes: Dictionary = params.get("route", {})
	# M7: Szczególni (weight `special_<zawód>`) – trasa `special` profilu (rare_policy), potem `default`.
	var fallback: Array = routes.get("default", [])
	if weight.begins_with("special_"):
		fallback = routes.get("special", fallback)
	var raw: Array = routes.get(weight, fallback)
	var out: Array = []
	for fam: Variant in raw:
		if String(fam) == FLEX:
			var share := float(st.get("profile", {}).get("blood_share", 0.5))
			if share > float(params.get("balance_target", 0.5)):
				out.append_array(["penance", "verdict"])
			else:
				out.append_array(["verdict", "penance"])
		else:
			out.append(String(fam))
	# M11 (Q-203): darmowa Maszyna startowa postaci (Rzeźnik – Klatka, Pokutnik – Ścieżka) jako ostatnia rodzina trasy,
	# gdy jej rodziny nie ma w trasie – bot nie zostawia darmowej Maszyny pustej. Skazaniec: start = Próba, która jest
	# w każdej niepustej trasie profili → bez zmian. Pusta trasa (bot celowo nie kładzie) – bez zmian.
	# `use_start_machine: false` w profilu – stare zachowanie (macierz „bot sztywny”).
	if not out.is_empty() and bool(params.get("use_start_machine", true)):
		for m: Variant in st.get("machines", []):
			if m is Dictionary and bool(m.get("free", false)):
				var f := String(m.get("family", ""))
				if f != "" and not out.has(f):
					out.append(f)
	return out


func _families_on_floor(st: Dictionary) -> Dictionary:
	var out := {}
	for m: Variant in st.get("machines", []):
		if m is Dictionary:
			out[String(m.get("family", ""))] = true
	return out


# ---------------------------------------------------------------- budowa

func _build(st: Dictionary) -> void:
	var wanted: Array = params.get("build_list", [])
	if wanted.is_empty():
		return
	if float(st.get("seconds", 0.0)) > float(params.get("build_before_s", 1.0e9)):
		return
	var have := {}
	for m: Variant in st.get("machines", []):
		if m is Dictionary and not bool(m.get("free", false)):
			var d := String(m.get("def", ""))
			have[d] = int(have.get(d, 0)) + 1
	var need := {}
	var next_def := ""
	for d: Variant in wanted:
		var ds := String(d)
		need[ds] = int(need.get(ds, 0)) + 1
		if next_def == "" and int(need[ds]) > int(have.get(ds, 0)):
			next_def = ds
	if next_def == "":
		return
	# M5: Maszyna rozebrana w tym zyciu pod tier II/III (BotBase._make_room) – nie odbudowujemy (petla rozbiorki).
	if _room_life == int(st.get("seed", -1)) and _room_made.has(next_def):
		return
	for a: Dictionary in legal_of(&"build_machine"):
		if String(a["params"].get("machine", "")) != next_def:
			continue
		var cost := float(a.get("cost", {}).get("sand_s", 0.0))
		if float(st.get("sand_s", 0.0)) >= cost + float(params.get("reserve_sand_s", 0.0)):
			decide(a)
		return


# ---------------------------------------------------------------- ekonomia M4 (ponad BotBase)

## Dodatki Analityka do polityki `economy` (BotBase.economy_step robi reszte): `debug_keys: n` – n Kluczy na start
## zycia (akcja debug_add_key, tylko z --allow-debug; zastepuje Karte KEY do M8), uzyte od razu wg `keys` (przed
## pierwsza budowa – Warsztat liczy sie od startu), `sacrifice: [part]` + `sacrifice_below_sand_s` – Rzeznia
## (D249, od startu) w kolejnosci listy, gdy piasek < prog (po jednej sztuce na krok; czesc z kilkoma sztukami
## wraca, poki zostaly). Glowa tylko z `sacrifice_head: true` (BotBase.allow_head) – domyslnie bot jej nie oddaje.
func _start_keys() -> void:
	var eco := economy()
	for i in int(eco.get("debug_keys", 0)):
		for a in legal_of(&"debug_add_key"):
			decide(a)
	for t: Variant in eco.get("keys", []):
		for a in legal_of(&"use_key"):
			if String(a["params"]["target"]) == String(t):
				decide(a)
				break


## M5 – dodatki Analityka do polityki `schematics` (BotBase.schematic_step robi reszte):
## `buy_reserve_sand_s` – schemat z `buy` tylko, gdy po zaplacie zostaje tyle piasku (BotBase kupuje, gdy enabled);
## `buy_from_s` – tier II+ dopiero od tej sekundy zycia;
## `max_tier` – schematy najwyzej tego tieru (kontrola „tylko tier I”).
## `params.schematics_patch` – klucze nakladane na polityke profilu (sweep jednego klucza dla kazdego bota).
func schematic_policy() -> Dictionary:
	var pol: Dictionary = super()
	if params.get("schematics_patch", null) is Dictionary:
		pol = pol.duplicate()
		pol.merge(params["schematics_patch"], true)
	if pol.is_empty() or not (pol.has("buy_reserve_sand_s") or pol.has("buy_from_s") or pol.has("max_tier")):
		return pol
	var st := state()
	var sand := float(st.get("sand_s", 0.0))
	var reserve := float(pol.get("buy_reserve_sand_s", 0.0))
	var early := float(st.get("seconds", 0.0)) < float(pol.get("buy_from_s", 0.0))
	var keep: Array = []
	for a in GameAPI.available_actions():
		if a["id"] != &"buy_schematic" or not String(a["params"]["schematic"]) in pol.get("buy", []):
			continue
		var tier := int(a.get("preview", {}).get("tier", 1))
		if (early and tier > 1) or tier > int(pol.get("max_tier", 99)):
			continue
		if sand >= float(a.get("cost", {}).get("sand_s", 0.0)) + reserve:
			keep.append(String(a["params"]["schematic"]))
	var out := pol.duplicate()
	out["buy"] = (pol.get("buy", []) as Array).filter(func(id: Variant) -> bool: return String(id) in keep)
	return out


## M6: po BotBase.helper_step (odbiór Alembiku, przypisanie wolnych, Ocaleni, najem) – `helpers.assign: "best"`
## przenosi pomocnika do najlepszej wolnej Maszyny: rodzina wg `assign_families` (kolejność), potem wyższy tier
## (gra auto-przypisuje do jedynej pasującej – często startowej Próby, skąd pomocnik zabiera ofiary lepszym Maszynom).
func helper_step() -> void:
	super()
	var pol := helper_policy()
	if String(pol.get("assign", "")) != "best":
		return
	var fams: Array = pol.get("assign_families", [])
	var st := state()
	var by_id := {}
	for m: Variant in st.get("machines", []):
		if m is Dictionary:
			by_id[int(m["id"])] = m
	var hl: Variant = st.get("helpers", {}).get("list", [])
	if not hl is Array:
		return
	for h: Variant in hl:
		if not h is Dictionary:
			continue
		var cur: Variant = by_id.get(int(h.get("machine", -1)), null)
		var best_score := _machine_score(cur, fams) if cur is Dictionary else -1.0e9
		var best: Dictionary = {}
		for a in legal_of(&"helper_assign"):
			if int(a["params"]["helper"]) != int(h["id"]):
				continue
			var m2: Variant = by_id.get(int(a["params"]["machine"]), null)
			if m2 is Dictionary and _machine_score(m2, fams) > best_score:
				best_score = _machine_score(m2, fams)
				best = a
		if not best.is_empty():
			decide(best)


func _machine_score(m: Dictionary, fams: Array) -> float:
	var idx := fams.find(String(m.get("family", "")))
	return float((fams.size() - idx) if idx >= 0 else 0) * 10.0 + float(m.get("tier", 1))


## M6: `params.helpers_patch` – klucze nakładane na politykę `helpers` profilu (sweep jednego klucza dla każdego bota).
func helper_policy() -> Dictionary:
	var pol: Dictionary = super()
	if params.get("helpers_patch", null) is Dictionary:
		pol = pol.duplicate()
		pol.merge(params["helpers_patch"], true)
	return pol


## M7 (Analityk): rozszerzona polityka Trofeów – gdy `trophies` ma któryś z kluczy niżej, zamiast BotBase.trophy_step:
## hang_before_s – wieszaj tylko do tej sekundy życia (potem pal; Haki też kupuje tylko do niej); burn_below_sand_s –
## przy piasku poniżej pal wszystko z tacy (nie wieszaj); hold: true – zwykłe Trofea czekają na tacy (bank czasu,
## piąte i tak spala się samo) i płoną dopiero poniżej burn_below_sand_s; unhang_below_sand_s – poniżej zdejmij
## i spal jedno powieszone na krok (piasek = `trophies.burn_sand_s` × `trophies.unhang_burn_mult` z balance.json);
## specjalne (poza Klepsydrą) pal od razu, chyba że hang_specials: true.
## Różaniec, Haki (hook_mult), Tłum/Sito (crowd_mult, crowd_min_helpers, sieve_mult) – jak BotBase.
const TROPHY_EXT_KEYS := ["hang_before_s", "burn_below_sand_s", "unhang_below_sand_s", "hold", "hang_specials"]


func trophy_step() -> void:
	var pol := trophy_policy()
	var ext := false
	for k: String in TROPHY_EXT_KEYS:
		ext = ext or pol.has(k)
	if not ext:
		super()
		return
	var st := state()
	var now := float(st.get("seconds", 0.0))
	var sand := float(st.get("sand_s", 0.0))
	var picks := legal_of(&"rosary_pick")
	if not picks.is_empty():
		var want := str(pol.get("rosary_class", ""))
		var chosen := _first(picks.filter(func(a: Dictionary) -> bool: return String(a["params"]["class"]) == want))
		decide(chosen if not chosen.is_empty() else picks[0])
	var early := now < float(pol.get("hang_before_s", 1.0e9))
	var low := pol.has("burn_below_sand_s") and sand < float(pol["burn_below_sand_s"])
	var hook := _first(legal_of(&"buy_hook"))
	if pol.has("hook_mult") and early and not hook.is_empty() and float(state().get("blood", 0)) \
			>= float((hook["cost"] as Dictionary).get("blood", 0)) * float(pol["hook_mult"]):
		decide(hook)
	var tray: Array = (state().get("trophies", {}) as Dictionary).get("tray", [])
	for t: Variant in tray:
		var td := t as Dictionary
		var tid := int(td.get("id", -1))
		var special := bool(td.get("special", false))
		var burn := _first(legal_of(&"trophy_burn").filter(func(a: Dictionary) -> bool:
			return int(a["params"]["trophy"]) == tid))
		if special and not bool(pol.get("hang_specials", false)):
			_try(burn)
			continue
		if bool(pol.get("hang", false)) and early and not low:
			var hang := _first(legal_of(&"trophy_hang").filter(func(a: Dictionary) -> bool:
				return int(a["params"]["trophy"]) == tid))
			if not hang.is_empty():
				decide(hang)
				continue
		if bool(pol.get("hold", false)) and not low:
			continue
		_try(burn)
	if pol.has("unhang_below_sand_s") and float(state().get("sand_s", 0.0)) < float(pol["unhang_below_sand_s"]):
		_try(_first(legal_of(&"trophy_unhang_burn")))
	var helpers := int((state().get("helpers", {}) as Dictionary).get("count", 0))
	# Z08 (D220): Tlum i Sito tylko w Ladzie – buy_counter {item: crowd|sieve} (Mechanik, za zgoda Rezysera 14.11).
	for pair: Array in [["crowd_mult", "crowd", "blood"], ["sieve_mult", "sieve", "souls"]]:
		if not pol.has(pair[0]):
			continue
		if pair[1] == "crowd" and helpers < int(pol.get("crowd_min_helpers", 0)):
			continue
		var a := _counter_action(pair[1])
		if not a.is_empty() and float(state().get(pair[2], 0)) \
				>= float((a["cost"] as Dictionary).get(pair[2], 0)) * float(pol[pair[0]]):
			decide(a)


## M7: `params.trophies_patch` – klucze nakładane na politykę `trophies` (profil albo DEFAULT_TROPHIES BotBase).
func trophy_policy() -> Dictionary:
	var pol: Dictionary = super()
	if params.get("trophies_patch", null) is Dictionary:
		pol = pol.duplicate()
		pol.merge(params["trophies_patch"], true)
	return pol


## M5: `params.economy_patch` – klucze nakladane na polityke `economy` profilu (sweep jednego klucza dla kazdego bota).
func economy() -> Dictionary:
	var eco: Dictionary = super()
	if params.get("economy_patch", null) is Dictionary:
		eco = eco.duplicate()
		eco.merge(params["economy_patch"], true)
	return eco


## M5: `scrapyard_at_victims: n` (zamiast `scrapyard: true`) – Zlomowisko dopiero, gdy licznik celu ktorejs rodziny
## (snapshot schematics.progress) >= n (Zlom potrzebny tylko pod tier II/III).
func economy_step() -> void:
	super()
	var eco := economy()
	if eco.has("scrapyard_at_victims"):
		var best := 0
		var prog: Variant = state().get("schematics", {}).get("progress", {})
		if prog is Dictionary:
			for fam: Variant in prog:
				best = maxi(best, int((prog[fam] as Dictionary).get("victims", 0)))
		if best >= int(eco["scrapyard_at_victims"]):
			for a in legal_of(&"build_room"):
				decide(a)
	allow_head = bool(eco.get("sacrifice_head", false))
	if eco.has("sacrifice") and float(state().get("sand_s", 0.0)) < float(eco.get("sacrifice_below_sand_s", 0.0)):
		var acts := legal_of(&"sacrifice")
		for part: Variant in eco["sacrifice"]:
			for a in acts:
				if String(a["params"].get("part", "")) == String(part):
					decide(a)
					return


## M8 (D110): `envelopes.reroll` profilu – kiedy bot używa REROLL (Free Reroll, 1 na życie):
## "after_bad" (BotBase: odsłoń wszystko, przelosuj, gdy jest zła karta – reroll_context after_reveal),
## "before" (przelosuj od razu po rozerwaniu, zanim cokolwiek odsłonięte – before_reveal; wariant reguły
## „reroll tylko przed odsłonięciem”, A/B D110), "" = nigdy. Reszta stołu – BotBase._session_step.
func _session_step(pol: Dictionary) -> bool:
	var sess: Dictionary = (state().get("envelopes", {}) as Dictionary).get("session", {})
	if sess.is_empty():
		return false
	if str(pol.get("reroll", "")) == "before" and str(sess.get("state", "")) == "reveal" \
			and not bool(sess.get("rerolled", false)) and bool(sess.get("can_reroll", false)):
		var acts := legal_of(&"reroll_envelope")
		if not acts.is_empty():
			decide(acts[0])
			return true
	return super(pol)


## M8: `params.envelopes_patch` – klucze nakładane na politykę `envelopes` (profil albo DEFAULT_ENVELOPES BotBase).
func envelope_policy() -> Dictionary:
	var pol: Dictionary = super()
	if params.get("envelopes_patch", null) is Dictionary:
		pol = pol.duplicate()
		pol.merge(params["envelopes_patch"], true)
	return pol
