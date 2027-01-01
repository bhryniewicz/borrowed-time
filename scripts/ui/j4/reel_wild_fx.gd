# ReelWildFx – wygląd wilda automatu: Pieczęć (`seal`, decyzja autora 22.12.2026). Zastępuje każdy symbol oprócz
# odcisku firmy (symbol bonusu, `skull`) – regułę liczy system (ReelWild, ReelSystem: wins[].wild_cells); UI tylko
# rysuje.
#
# Spoczynek: zwykła taśma `reel_idle_seal` (ReelGrid). Wygrana (ReelWinFx): pole Pieczęci dostaje to samo podświetlenie
# i ramkę linii co inne pola, a na laku na ok. 0,6 s odciska się mały symbol, który Pieczęć zastępuje.
# „Ogranicz ruch”: symbol stoi na laku przez cały pokaz linii.
# Pola Pieczęci w linii: `wild_cells` wpisu `wins` z payloadu `reels_spun`; bez tego pola – pola linii, na których
# siatka ma wilda (gdy linia jest innego symbolu).
class_name ReelWildFx
extends RefCounted

## skala symbolu linii na laku i przygaszenie Pieczęci pod nim
const ON_WAX := 0.52
const DIM := 0.45
## akcent na wygranej (s od trafienia pola): odcisk, pokaz symbolu, powrót
const OPEN_S := 0.10
const SHOW_S := 0.60
const BACK_S := 0.14
## stuknięcie pola przy trafieniu (jak lekki puls zwykłego symbolu)
const PUNCH := 0.06
const PUNCH_S := 0.18


static func is_wild(sym: String) -> bool:
	return ReelWild.is_wild(sym)


## Pola „zgodne” dla ramki oczekiwania: ten sam symbol albo Pieczęć przy symbolu, który może zastąpić.
static func fits(a: String, b: String) -> bool:
	return a == b or (is_wild(a) and ReelWild.substitutes(b)) or (is_wild(b) and ReelWild.substitutes(a))


## Pola wilda w pokazie linii: `wild_cells` z wpisu wygranej (pole ReelPlay.shows), inaczej z siatki.
static func cells_of(sh: Dictionary, grid: Array) -> Array[int]:
	var out: Array[int] = []
	var wc: Variant = sh.get("wild_cells", [])
	if wc is Array and not (wc as Array).is_empty():
		for c: Variant in wc:
			out.append(int(c))
		return out
	if is_wild(str(sh.get("sym", ""))):
		return out
	for c: Variant in sh.get("cells", []):
		var i := int(c)
		if i >= 0 and i < grid.size() and is_wild(str(grid[i])):
			out.append(i)
	return out


## Stan akcentu w chwili `a` (s od trafienia): {sc: skala pola, open: widoczność symbolu 0..1, sym: skala symbolu}.
static func win_state(a: float, has_target: bool) -> Dictionary:
	if Settings.reduce_motion:
		return {"sc": 1.0, "open": 1.0 if has_target else 0.0, "sym": ON_WAX}
	var sc := 1.0 + PUNCH * sin(PI * clampf(a / PUNCH_S, 0.0, 1.0))
	if not has_target:
		return {"sc": sc, "open": 0.0, "sym": ON_WAX}
	var up := clampf(a / OPEN_S, 0.0, 1.0)
	var down := clampf((a - SHOW_S) / BACK_S, 0.0, 1.0)
	return {"sc": sc, "open": up * (1.0 - down), "sym": ON_WAX * lerpf(1.5, 1.0, up)}


## Pieczęć w pokazie linii (warstwa symbolu pola), na niej mały symbol linii.
static func draw_win(ci: CanvasItem, center: Vector2, st: Dictionary, wild_tex: Texture2D,
		target_tex: Texture2D) -> void:
	var sc := float(st["sc"])
	var o := float(st["open"])
	ci.draw_set_transform(center, 0.0, Vector2.ONE * sc)
	ci.draw_texture(wild_tex, -wild_tex.get_size() * 0.5, Color.WHITE.darkened(DIM * o))
	if target_tex != null and o > 0.01:
		ci.draw_set_transform(center, 0.0, Vector2.ONE * sc * float(st["sym"]))
		ci.draw_texture(target_tex, -target_tex.get_size() * 0.5, Color(Color.WHITE, o))
	ci.draw_set_transform(Vector2.ZERO)


## Błysk sylwetki (warstwa `sil`) – ten sam błysk trafienia co u zwykłych symboli (`flash` ze stanu symbolu linii).
static func draw_flash(ci: CanvasItem, center: Vector2, st: Dictionary, wild_tex: Texture2D, flash: float) -> void:
	if flash <= 0.01:
		return
	ci.draw_set_transform(center, 0.0, Vector2.ONE * float(st["sc"]))
	ci.draw_texture(wild_tex, -wild_tex.get_size() * 0.5, Color(Pal.BONE, flash))
	ci.draw_set_transform(Vector2.ZERO)
