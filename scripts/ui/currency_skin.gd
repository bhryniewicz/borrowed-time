# CurrencySkin – jedno miejsce, które mówi, jak wygląda waluta `blood` (25.12.2026, decyzja autora: Krew → monety).
# Wewnętrzne id waluty (`blood`: logika, dane, snapshot, akcje) się nie zmienia; stare grafiki i wpisy manifestu
# zostają. Przełącznik: `ui.blood_skin` w data/balance.json – `coins` (domyślnie) albo `blood` (dawny wygląd).
# Ten sam klucz przełącza napisy (TextSkin, locale/skins/coins.csv). Tylko wygląd – nic nie liczy.
class_name CurrencySkin
extends RefCounted

const PATH := "ui.blood_skin"
const COINS := "coins"
const NAME_KEY := "HUD_BLOOD"
## grafika Krwi → grafika monet (id z data/assets.json); inne id przechodzą bez zmian
const ICONS := {
	&"icon_blood": &"icon_coin",
	&"icon_blood_none": &"icon_coin_none",
	&"side_cur_v6_blood": &"side_cur_v6_coin",
	&"reel_sym_blood": &"reel_sym_coin",
	&"reel_drum_big_blood": &"reel_drum_big_coin",
}
## ikona licznika → rysunek 12 px
const TINY := {
	&"side_cur_v6_coin": &"icon_coin_t",
	&"side_cur_v6_soul": &"icon_soul_t",
	&"icon_scrap": &"icon_scrap_t",
}


static func coins() -> bool:
	return str(DB.balance.get_value(PATH, COINS)) == COINS


## Id grafiki w bieżącej skórce (przyjmuje też ikony innych walut).
static func icon(id: StringName) -> StringName:
	return ICONS.get(id, id) if coins() else id


## Ikona do liczby na kamiennej płytce (12 px): osobny mały rysunek 1:1, bo ikona licznika by się zlała.
static func tiny(id: StringName) -> StringName:
	var i := icon(id)
	return TINY.get(i, i)


## Barwa waluty: poświaty, smugi żetonów, pasy tabliczek, liczby na ciemnym tle.
static func color() -> Color:
	return Pal.GOLD if coins() else Pal.BLOOD


## Barwa liczby waluty na papierze (złoto na kości jest nieczytelne: 1.8:1).
static func paper_color() -> Color:
	return Pal.INK if coins() else Pal.BLOOD


## Symbol automatu → nazwa rysunku, taśm i efektów (`blood` → `coin`). Moneta nie ma jeszcze własnych taśm
## animatora – bez nich stoi w spoczynku nieruchomo, a wygraną pokazuje ReelWinFxSym.
static func look(sym: String) -> String:
	return "coin" if sym == "blood" and coins() else sym
