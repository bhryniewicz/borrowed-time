# Deszcz monet na zwyklym automacie (decyzja autora 25.12.2026): przez kilka krecen czesc wylosowanych pol zamienia sie
# w symbol waluty glownej – przed liczeniem linii, wiec linie tego symbolu trafiaja sie czesciej.
# Wlacza go efekt reel_convert {symbol, spins, cells, keep?} (zaklecie blood_rain automatu bitewnego, zrodlo
# spell:blood_rain). Bebny bitewne nie maja linii walut, wiec deszcz czeka na zwykly automat i przezywa koniec walki.
# Zasady:
#  - liczy sie zwykly spin (takze darmowy z mocy klasy); spin bonusowy i respin go nie zuzywaja;
#  - zamieniane sa losowe pola (strumien reels), najwyzej `cells`; nie rusza pol, ktore juz maja ten symbol, wildow,
#    kontrolera ani symboli z `keep`;
#  - ponowne rzucenie w trakcie nie sumuje sie: zostaje dluzszy z czasow.
# Od 25.12.2026 nieuzywany: tryb reels.rain_mode = bounty (KillBounty); wraca po przelaczeniu na convert.
# Tryb reels.rain_mode: bounty | convert | legacy (efekt zaklecia: BattleReelSystem.spell_effect).
# Stan = pole ReelSystem.rain (zapis zycia: SaveCodec). Zdarzenia: reels_rain_started / _spun / _ended.
class_name ReelCoinRain
extends RefCounted

const EFFECT: StringName = &"reel_convert"
const MODE_CONVERT := "convert"
const MODE_LEGACY := "legacy"
const MODE_BOUNTY := "bounty"
const MODES: Array[String] = [MODE_BOUNTY, MODE_CONVERT, MODE_LEGACY]

## Pozostale krecenia (0 = nie pada).
var spins_left: int = 0
var symbol: String = ""
var cells_per_spin: int = 0
## Symbole, ktorych deszcz nie zamienia.
var keep: Array[String] = []
var source: String = ""
## Pola zamienione w ostatnim zwyklym spinie ([] = spin bez deszczu).
var cells: Array[int] = []
## Od startu: krecenia i zamienione pola (reels_rain_ended).
var done_spins: int = 0
var done_cells: int = 0


static func mode() -> String:
	return str(DB.balance.get_value("reels.rain_mode", MODE_CONVERT))


func active() -> bool:
	return spins_left > 0


## Efekt reel_convert. false = automat wylaczony albo efekt nic nie zmienia.
func start(effect: Dictionary, from: StringName) -> bool:
	var spins := int(effect.get("spins", 0))
	if not ReelSystem.enabled() or spins <= 0 or int(effect.get("cells", 0)) <= 0:
		return false
	var extended := active()
	if not extended:
		done_spins = 0
		done_cells = 0
	spins_left = maxi(spins_left, spins)
	symbol = str(effect.get("symbol", ""))
	cells_per_spin = int(effect["cells"])
	keep.assign(effect.get("keep", []))
	source = String(from)
	EventBus.emit(&"reels_rain_started", {"symbol": symbol, "spins_left": spins_left,
		"cells_per_spin": cells_per_spin, "extended": extended, "source": source})
	return true


## Zwykly spin: zamienia pola siatki `g` w miejscu i zuzywa jedno krecenie. Zwraca reels_spun.rain ({} = nie pada):
## {symbol, cells (rosnaco), from (poprzednie symbole tych pol), spins_left}.
func convert(g: Array[String]) -> Dictionary:
	cells = []
	if not active():
		return {}
	spins_left -= 1
	var pool := range(g.size()).filter(func(i: int) -> bool: return _convertible(g[i]))
	Rng.shuffle(ReelSystem.STREAM, pool)
	cells.assign(pool.slice(0, cells_per_spin))
	cells.sort()
	var from: Array[String] = []
	for i in cells:
		from.append(g[i])
		g[i] = symbol
	done_spins += 1
	done_cells += cells.size()
	return {"symbol": symbol, "cells": cells.duplicate(), "from": from, "spins_left": spins_left}


func _convertible(id: String) -> bool:
	return id != symbol and not keep.has(id) and not ReelWild.is_wild(id) and not ControllerVisit.is_visit_sym(id)


## Respin wylosowal kolumne `col` od nowa – jej pola nie sa juz zamienione.
func drop_col(col: int, cols: int) -> void:
	cells = cells.filter(func(i: int) -> bool: return i % cols != col)


## Zdarzenia spinu z deszczem (po reels_spun i wyplacie).
func announce(rained: Dictionary, spin_n: int) -> void:
	if rained.is_empty():
		return
	EventBus.emit(&"reels_rain_spun", rained.merged({"spin_n": spin_n}))
	if not active():
		EventBus.emit(&"reels_rain_ended", {"symbol": symbol, "spins": done_spins, "cells": done_cells,
			"source": source})


## Snapshot reels.rain (typy JSON).
func to_json() -> Dictionary:
	return {"active": active(), "spins_left": spins_left, "symbol": symbol, "cells_per_spin": cells_per_spin,
		"cells": cells.duplicate(), "source": source}


## Bledy danych (DB.validate): tryb i – dla efektu reel_convert – jego pola.
static func validate(effect: Dictionary) -> Array[String]:
	var out: Array[String] = []
	if ReelSystem.symbol_def(str(effect.get("symbol", ""))).is_empty():
		out.append("reel_convert: symbol '%s' nie istnieje w reels.symbols" % effect.get("symbol", ""))
	for id: Variant in effect.get("keep", []):
		if ReelSystem.symbol_def(str(id)).is_empty():
			out.append("reel_convert: keep '%s' nie istnieje w reels.symbols" % id)
	if int(effect.get("spins", 0)) < 1 or int(effect.get("cells", 0)) < 1:
		out.append("reel_convert: spins >= 1 i cells >= 1")
	return out
