# Wild na automacie 3×3 (zyczenie autora 20.12.2026): symbol z polem "wild": true w reels.symbols zastepuje kazdy
# symbol. Linia z wildem liczy sie jak linia symbolu pozostalych pol (ta sama wyplata, efekt, Ocalony, wyzwalacz
# bonusu, tier, okrzyki, moc klasy) – reszta ReelSystem widzi tylko wins[].sym. Reguly (reels.wild, ROBOCZE):
# - except: symbole, ktorych wild NIE zastepuje (domyslnie [] = kazdy, lacznie z pieczecia i Ocalonym);
# - all_wild_sym: linia z samych wildow liczy sie jak ten symbol ("" = nie placi; domyslnie najcenniejszy zwykly);
# Bonus (reels.bonus) ma osobny worek – wilda tam nie ma. Statyczne helpery bez stanu (stan = siatka ReelSystem).
# Dostepnosc (decyzja autora 21.12.2026: wild do zdobycia, nie od startu): flaga reel_wild_enabled (stats.json, baza
# reels.wild.enabled = 0); wylaczona = waga wilda 0 w ReelSystem.symbol_weights (reguly linii bez zmian).
class_name ReelWild
extends RefCounted


## Czy wild wypada na bebnach: flaga reel_wild_enabled (flag_set, --override=reels.wild.enabled=1).
static func enabled() -> bool:
	if Run.effects != null:
		return Run.effects.has_flag(&"reel_wild_enabled")
	return float(DB.balance.get_value("reels.wild.enabled", 0)) > 0.0


## Czy symbol jest wildem (reels.symbols[].wild).
static func is_wild(id: String) -> bool:
	return id != "" and bool(ReelSystem.symbol_def(id).get("wild", false))


## Czy wild moze zastapic symbol `id` (nie ma go na liscie reels.wild.except).
static func substitutes(id: String) -> bool:
	var ex: Variant = DB.balance.get_value("reels.wild.except", [])
	return not (ex is Array and (ex as Array).has(id))


## Symbol, jako ktory liczy sie linia z samych wildow (reels.wild.all_wild_sym; "" albo wild = linia nie placi).
static func all_wild_sym() -> String:
	var s := str(DB.balance.get_value("reels.wild.all_wild_sym", ""))
	return "" if is_wild(s) else s


## Symbol trafionej linii albo "" (nietrafiona): pola nie-wild takie same, wild pasuje do kazdego symbolu spoza
## except; same wildy -> all_wild_sym(). Pole puste albo spoza siatki = nietrafiona.
static func line_sym(g: Array, cells: Array) -> String:
	if cells.is_empty():
		return ""
	var sym := ""
	var wilds := 0
	for c: Variant in cells:
		var idx := int(c)
		if idx < 0 or idx >= g.size() or str(g[idx]) == "":
			return ""
		var s := str(g[idx])
		if is_wild(s):
			wilds += 1
		elif sym == "":
			sym = s
		elif s != sym:
			return ""
	if sym == "":
		return all_wild_sym()
	if wilds > 0 and not substitutes(sym):
		return ""
	return sym


## Pola z wildem sposrod `cells` (kolejnosc jak w cells).
static func cells_in(g: Array, cells: Array) -> Array[int]:
	var out: Array[int] = []
	for c: Variant in cells:
		var idx := int(c)
		if idx >= 0 and idx < g.size() and is_wild(str(g[idx])):
			out.append(idx)
	return out


## Wszystkie pola z wildem uzyte w wygranych (bez powtorzen, rosnaco) – reels_spun.wild_cells.
static func cells_of(wins: Array) -> Array[int]:
	var out: Array[int] = []
	for w: Variant in wins:
		for c: Variant in (w as Dictionary).get("wild_cells", []):
			if not out.has(int(c)):
				out.append(int(c))
	out.sort()
	return out
