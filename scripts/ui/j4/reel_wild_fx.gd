# ReelWildFx – wygląd symbolu WILD automatu („Oko w okuciu”, 21.12.2026; placeholder art/v3/gen_reel_wild.py):
# żelazna moneta-oko z nitami, czerwona tęczówka, pionowa źrenica. Wild zastępuje każdy symbol linii – regułę liczy
# system (ReelWild, ReelSystem: wins[].wild_cells); UI tylko rysuje.
#
# Prosto (życzenie autora 21.12.2026, bez specjalnych animacji):
# Spoczynek (ReelGrid): oko stoi; bardzo rzadko mrugnie (każde pole w innej fazie).
# Wygrana (ReelWinFx): pole wildu dostaje to samo podświetlenie i ramkę linii co inne pola; do tego krótki akcent:
# źrenica rozszerza się na ok. 0,6 s i w jej dnie widać mały symbol, który wild zastępuje – potem wraca.
# „Ogranicz ruch”: bez mrugania; w pokazie linii od razu stan statyczny z małym symbolem w oku.
# Pola wildu w linii: `wild_cells` wpisu `wins` z payloadu `reels_spun`; bez tego pola – pola linii, na których siatka
# ma `wild` (gdy linia jest innego symbolu).
class_name ReelWildFx
extends RefCounted

const ID := "wild"
const TEX_OPEN := &"reel_sym_wild_open"
const TEX_BLINK := &"reel_sym_wild_blink"
## skala symbolu linii w rozszerzonej źrenicy (symbole ok. 80 px → ok. 24 px)
const IN_PUPIL := 0.30
## akcent na wygranej (s od trafienia pola): rozszerzenie, pokaz symbolu, powrót
const OPEN_S := 0.10
const SHOW_S := 0.60
const BACK_S := 0.14
## stuknięcie pola przy trafieniu (jak lekki puls zwykłego symbolu)
const PUNCH := 0.06
const PUNCH_S := 0.18
## spoczynek: mrugnięcie raz na BLINK_PERIOD_S (faza z indeksu pola), zamknięte przez BLINK_S
const BLINK_PERIOD_S := 9.0
const BLINK_S := 0.12


static func is_wild(sym: String) -> bool:
	return sym == ID


## Pola wildu w pokazie linii: `wild_cells` z wpisu wygranej (pole ReelPlay.shows), inaczej pola linii z `wild` na
## siatce (gdy linia jest innego symbolu).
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


static func _tex(id: StringName) -> Texture2D:
	return UiAssets.texture(id) if UiAssets.has_file(id) else null


## Czy oko pola `cell` jest w chwili `t` zamknięte (rzadkie mrugnięcie spoczynku).
static func blinking(t: float, cell: int) -> bool:
	if Settings.reduce_motion:
		return false
	return fposmod(t + float(cell) * 2.71, BLINK_PERIOD_S) < BLINK_S


## Oko w spoczynku na płytce (współrzędne `ci`).
static func draw_idle(ci: CanvasItem, center: Vector2, t: float, cell: int, mod := Color.WHITE) -> void:
	var tex := UiAssets.texture(&"reel_sym_wild")
	if blinking(t, cell):
		var b := _tex(TEX_BLINK)
		if b != null:
			tex = b
	ci.draw_texture(tex, (center - tex.get_size() * 0.5).round(), mod)


## Stan akcentu w chwili `a` (s od trafienia): {sc: skala pola, open: rozszerzenie źrenicy 0..1, sym: [skala, alfa]}.
static func win_state(a: float, has_target: bool) -> Dictionary:
	if Settings.reduce_motion:
		return {"sc": 1.0, "open": 1.0 if has_target else 0.0, "sym": [IN_PUPIL, 1.0] if has_target else [0.0, 0.0]}
	var sc := 1.0 + PUNCH * sin(PI * clampf(a / PUNCH_S, 0.0, 1.0))
	if not has_target:
		return {"sc": sc, "open": 0.0, "sym": [0.0, 0.0]}
	var up := clampf(a / OPEN_S, 0.0, 1.0)
	var down := clampf((a - SHOW_S) / BACK_S, 0.0, 1.0)
	var o := up * (1.0 - down)
	return {"sc": sc, "open": o, "sym": [IN_PUPIL * lerpf(0.6, 1.0, up), o]}


## Oko w pokazie linii (warstwa symbolu pola): oko w spoczynku, nad nim rozszerzona źrenica i mały symbol linii.
static func draw_win(ci: CanvasItem, center: Vector2, st: Dictionary, target_tex: Texture2D,
		mod := Color.WHITE) -> void:
	var full := UiAssets.texture(&"reel_sym_wild")
	var sc := float(st["sc"])
	ci.draw_set_transform(center, 0.0, Vector2.ONE * sc)
	ci.draw_texture(full, -full.get_size() * 0.5, mod)
	var o := float(st["open"])
	var op := _tex(TEX_OPEN)
	if o > 0.01 and op != null:
		ci.draw_texture(op, -op.get_size() * 0.5, Color(mod, o))
		var sy: Array = st["sym"]
		if target_tex != null and float(sy[1]) > 0.01:
			ci.draw_set_transform(center, 0.0, Vector2.ONE * sc * float(sy[0]))
			ci.draw_texture(target_tex, -target_tex.get_size() * 0.5, Color(mod, float(sy[1])))
	ci.draw_set_transform(Vector2.ZERO)


## Błysk sylwetki (warstwa `sil`) – ten sam błysk trafienia co u zwykłych symboli (`flash` ze stanu symbolu linii).
static func draw_flash(ci: CanvasItem, center: Vector2, st: Dictionary, flash: float) -> void:
	if flash <= 0.01:
		return
	var full := UiAssets.texture(&"reel_sym_wild")
	ci.draw_set_transform(center, 0.0, Vector2.ONE * float(st["sc"]))
	ci.draw_texture(full, -full.get_size() * 0.5, Color(Pal.BONE, flash))
	ci.draw_set_transform(Vector2.ZERO)
