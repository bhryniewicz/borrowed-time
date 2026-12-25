# Liczby w opisach z danych (Q-095, D83 – M5). Tekst w strings.csv ma miejsca {nazwa}; definicja (MachineDef,
# towar Sklepu, zeton) ma desc_args = {nazwa: [zrodlo, format]}. Czysta funkcja (bez stanu, bez wezlow).
# Zrodlo: liczba | sciezka balance.json ("counter.discount_pct" – --override dziala) | "@pole[.klucz…]" w definicji
# (Resource albo slownik, np. "@work_time_s", "@effect.count"; indeks tablicy "@effects.0.value" – Q-125)
# | iloczyn "a*b" (np. "helpers.executioner_upkeep_blood*@bane.0.value")
# | biezacy stat "stat:<id>" (Run.effects.stat; poza zyciem – default ze stats.json; np. "stat:alarm_threshold_s").
# Format: int | num | pct (×100) | inv_pct ((1 − v) × 100) | over_pct ((v − 1) × 100) |
# mult ("×1.5") | mmss ("0:15") | list (lista "25 / 50 / 100"). Separator dziesietny wg jezyka (pl: przecinek).
# UI: TextFmt.text(def, "desc_key") zamiast tr(def.desc_key). Specyfikacja: API.md §1 (TextFmt).
class_name TextFmt
extends RefCounted

const FORMATS: Array[String] = ["int", "num", "pct", "inv_pct", "over_pct", "mult", "mmss", "list"]
const PCT := 100.0
const SECONDS_PER_MINUTE := 60
const LIST_SEP := " / "
const MULT_SIGN := "×"
## [zrodlo, format] – dlugosc wpisu spec; miejsca po przecinku.
const SPEC_LEN := 2
const DECIMALS := 2
const STAT_PREFIX := "stat:"
## Odmiana rzeczownika przy liczbie (plural_key): progi regul PL i prog skrotu "1.1k" (UiBits.short_num).
const PLURAL_TENS := 10
const PLURAL_HUNDRED := 100
const PLURAL_FEW_MIN := 2
const PLURAL_FEW_MAX := 4
const PLURAL_TEEN := 1
const PLURAL_SHORT_FROM := 1000


## Tekst klucza `field` definicji (np. desc_key) z podstawionymi liczbami z jej desc_args.
static func text(holder: Variant, field: String = "desc_key", args_field: String = "desc_args") -> String:
	var key := str(field_of(holder, field, ""))
	return desc(key, field_of(holder, args_field, {}), holder)


## tr(key) z podstawionymi {nazwa} wg spec (spec pusty = samo tr).
static func desc(key: String, spec: Variant, holder: Variant = null) -> String:
	var t := TranslationServer.translate(key)
	if not spec is Dictionary or (spec as Dictionary).is_empty():
		return t
	return t.format(args(spec, holder))


## {nazwa: tekst liczby} dla spec.
static func args(spec: Dictionary, holder: Variant = null) -> Dictionary:
	var out := {}
	for k: Variant in spec:
		var e: Variant = spec[k]
		if e is Array and (e as Array).size() >= SPEC_LEN:
			out[str(k)] = fmt(value(e[0], holder), str(e[1]))
		else:
			out[str(k)] = fmt(value(e, holder), "num")
	return out


## Wartosc zrodla (liczba, lista albo null, gdy zrodla nie ma).
static func value(src: Variant, holder: Variant = null) -> Variant:
	if src is int or src is float or src is Array:
		return src
	var s := str(src)
	if s.contains("*"):
		var prod := 1.0
		for part in s.split("*"):
			var v: Variant = value(part.strip_edges(), holder)
			if not (v is int or v is float):
				return null
			prod *= float(v)
		return prod
	if s.begins_with(STAT_PREFIX):
		return stat_value(s.substr(STAT_PREFIX.length()))
	if s.begins_with("@"):
		var node: Variant = holder
		for k in s.substr(1).split("."):
			node = field_of(node, k, null)
			if node == null:
				return null
		return DB.balance.resolve(node, null) if node is String else node
	if s.is_valid_float():
		return float(s)
	return DB.balance.get_value(s, null)


## Klucz tekstu odmienionego przy liczbie n: base + _ONE (1 DUSZA) / _FEW (2–4, 22–24: DUSZE) / _MANY (0, 5+, 12–14:
## DUSZ). Reguly PL; w EN te same trzy klucze maja swoje brzmienie. shortened = liczba na ekranie przez
## UiBits.short_num ("1.1k") – od 1000 zawsze _MANY.
static func plural_key(base: String, n: int, shortened: bool = false) -> String:
	var a := absi(n)
	if a == 1:
		return base + "_ONE"
	if shortened and a >= PLURAL_SHORT_FROM:
		return base + "_MANY"
	var last := a % PLURAL_TENS
	@warning_ignore("integer_division")
	var tens := a % PLURAL_HUNDRED / PLURAL_TENS
	if last >= PLURAL_FEW_MIN and last <= PLURAL_FEW_MAX and tens != PLURAL_TEEN:
		return base + "_FEW"
	return base + "_MANY"


## Biezaca wartosc statu (po efektach zycia) albo default ze stats.json; null = stat nieznany.
static func stat_value(id: String) -> Variant:
	var known := false
	var dflt: Variant = null
	for e: Variant in DB.stats:
		if e is Dictionary and str((e as Dictionary).get("id", "")) == id:
			known = true
			dflt = (e as Dictionary).get("default", null)
			break
	if not known:
		return null
	if Run.effects != null:
		return Run.effects.stat(StringName(id))
	return dflt


static func fmt(v: Variant, format: String) -> String:
	if v == null:
		return "?"
	if v is Array:
		var parts: Array = []
		for x: Variant in v:
			parts.append(fmt(x, "num" if format == "list" else format))
		return LIST_SEP.join(parts)
	var f := float(v)
	match format:
		"int":
			return str(roundi(f))
		"pct":
			return _num(f * PCT)
		"inv_pct":
			return _num((1.0 - f) * PCT)
		"over_pct":
			return _num((f - 1.0) * PCT)
		"mult":
			return MULT_SIGN + _num(f)
		"mmss":
			var secs := ceili(f - 0.000001)
			@warning_ignore("integer_division")
			return "%d:%02d" % [secs / SECONDS_PER_MINUTE, secs % SECONDS_PER_MINUTE]
	return _num(f)


## Liczba bez zbednych zer (do 2 miejsc), przecinek dla jezyka pl.
static func _num(f: float) -> String:
	var r := snappedf(f, 0.01)
	var s := str(roundi(r)) if is_equal_approx(r, roundf(r)) else String.num(r, DECIMALS)
	if TranslationServer.get_locale().begins_with("pl"):
		s = s.replace(".", ",")
	return s


## Miejsca {nazwa} w tekscie (walidacja – DB.validate).
static func placeholders(t: String) -> Array[String]:
	var out: Array[String] = []
	var re := RegEx.create_from_string("\\{([a-z_0-9]+)\\}")
	for m in re.search_all(t):
		if not out.has(m.get_string(1)):
			out.append(m.get_string(1))
	return out


## Cyfry poza {…} (ostrzezenie DB.desc_warnings – liczba wpisana na sztywno).
static func has_literal_digits(t: String) -> bool:
	var re := RegEx.create_from_string("\\{[^}]*\\}")
	return RegEx.create_from_string("[0-9]").search(re.sub(t, "", true)) != null


## Bledy spec (format, istnienie zrodla) – DB.validate.
static func spec_errors(spec: Variant, holder: Variant) -> Array[String]:
	var out: Array[String] = []
	if not spec is Dictionary:
		return ["desc_args nie jest slownikiem"]
	for k: Variant in spec:
		var e: Variant = (spec as Dictionary)[k]
		if not e is Array or (e as Array).size() < SPEC_LEN:
			out.append("desc_args.%s: oczekiwane [zrodlo, format]" % k)
			continue
		if not FORMATS.has(str(e[1])):
			out.append("desc_args.%s: format '%s' spoza %s" % [k, e[1], FORMATS])
		if value(e[0], holder) == null:
			out.append("desc_args.%s: zrodlo '%s' nie istnieje" % [k, e[0]])
	return out


## Pole slownika/Resource albo element tablicy (k = indeks >= 0, np. "0" w "@effects.0.value"; Q-125).
static func field_of(holder: Variant, k: String, default: Variant) -> Variant:
	if holder is Array:
		if not k.is_valid_int():
			return default
		var i := k.to_int()
		var arr := holder as Array
		return arr[i] if i >= 0 and i < arr.size() else default
	if holder is Dictionary:
		return (holder as Dictionary).get(k, default)
	if holder is Object and k in holder:
		return (holder as Object).get(k)
	return default
