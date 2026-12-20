# ReelWildFx – wygląd symbolu WILD automatu („Pieczęć Wszystkiego”, 20.12.2026; placeholder art/v3/gen_reel_wild.py):
# bordowy lak z pasem ośmiu glifów (po jednym na każdy symbol bębna) i gwiazdą ośmiu dróg z okiem w odcisku.
# Wild zastępuje każdy symbol linii – regułę liczy system (ReelWild, ReelSystem: wins[].wild_cells); UI tylko rysuje.
#
# Spoczynek (ReelGrid): statyczna pieczęć, co kilka sekund glify żarzą się po kolei (każde pole w innej fazie).
# Wygrana (ReelWinFx): pieczęć rozgrzewa się (glify w żarze, stempel), gwiazda zapada się w odcisk, a w odcisku na
# chwilę PRZEMIENIA SIĘ w symbol, który wild zastępuje (rozbłysk laku), potem znak wraca.
# „Ogranicz ruch”: stan przemiany od razu (symbol linii w odcisku, glify w żarze), bez pulsu spoczynku.
# Pola wildu w linii: `wild_cells` wpisu `wins` z payloadu `reels_spun`; bez tego pola – pola linii, na których siatka
# ma `wild` (gdy linia jest innego symbolu).
class_name ReelWildFx
extends RefCounted

const ID := "wild"
const TEX_CORE := &"reel_sym_wild_core"
const TEX_SIGIL := &"reel_sym_wild_sigil"
const TEX_GLYPHS := &"reel_sym_wild_glyphs"
const ID_RING := &"reel_winfx_fx_ring"
## przesunięcie środka odcisku względem środka PNG (px; pieczęć narysowana 3 px nad środkiem – sople laku w dół)
const DISH_OFF := Vector2(0, -3)
## skala zastępowanego symbolu w odcisku (symbole ok. 80 px → ok. 48 px – lekko na pas glifów, czytelniej)
## rozgrzany odcisk pod symbolem (promień px, krycie bone-shade) – kontrast dla ciemnych symboli (krew, korona)
const DISH_R := 19.0
const DISH_GLOW := 0.42
const IN_DISH := 0.6
## oś przemiany (s od trafienia pola)
const HEAT_S := 0.10
const SINK := Vector2(0.06, 0.26)      # gwiazda zapada się
const RISE := Vector2(0.18, 0.40)      # symbol wynurza się z odcisku
const BACK_S := 0.22                   # powrót znaku
const HOLD_MIN_S := 0.85
## spoczynek: okres pulsu glifów i długość żaru
const IDLE_PERIOD_S := 3.4
const IDLE_GLOW_S := 0.9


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


## Puls glifów w spoczynku (0..1, 4 schodki): krótki żar raz na IDLE_PERIOD_S, faza z indeksu pola.
static func idle_heat(t: float, cell: int) -> float:
	if Settings.reduce_motion:
		return 0.0
	var ph := fposmod(t + float(cell) * 1.37, IDLE_PERIOD_S)
	if ph > IDLE_GLOW_S:
		return 0.0
	var u := sin(PI * ph / IDLE_GLOW_S)
	return roundf(u * 4.0) / 4.0


## Pieczęć w spoczynku na płytce (współrzędne `ci`): symbol + żarzące się glify.
static func draw_idle(ci: CanvasItem, center: Vector2, t: float, cell: int, mod := Color.WHITE) -> void:
	var full := UiAssets.texture(&"reel_sym_wild")
	ci.draw_texture(full, (center - full.get_size() * 0.5).round(), mod)
	var h := idle_heat(t, cell)
	var g := _tex(TEX_GLYPHS)
	if h > 0.0 and g != null:
		ci.draw_texture(g, (center - g.get_size() * 0.5).round(), Color(Pal.ALARM, 0.75 * h * mod.a))


## Stan przemiany w chwili `a` (s od trafienia): {seal: skala pieczęci, heat: żar glifów 0..1, sigil: [skala, obrót,
## alfa], sym: [skala, alfa], flash: błysk sylwetki symbolu 0..1, ring: [promień 0..1, alfa]}.
## `hold_end` – kiedy znak wraca (koniec pokazu linii).
static func morph_state(a: float, big: bool, hold_end: float, has_target: bool) -> Dictionary:
	var rm := Settings.reduce_motion
	if rm:
		return {"seal": 1.0, "heat": 0.8, "sigil": [0.0, 0.0, 0.0] if has_target else [1.0, 0.0, 1.0],
			"sym": [IN_DISH, 1.0] if has_target else [0.0, 0.0], "flash": 0.0, "ring": [0.0, 0.0]}
	var punch := 0.16 if big else 0.10
	# stempel: szybkie wybrzuszenie i osiadanie
	var seal := 1.0
	if a < 0.08:
		seal = 1.0 + punch * a / 0.08
	elif a < 0.22:
		seal = 1.0 + punch * (1.0 - (a - 0.08) / 0.14) - 0.03 * sin(PI * (a - 0.08) / 0.14)
	var heat := clampf(a / HEAT_S, 0.0, 1.0)
	var back := clampf((a - hold_end) / BACK_S, 0.0, 1.0)
	heat *= lerpf(1.0, 0.55, clampf((a - 0.45) / 0.5, 0.0, 1.0))
	heat = maxf(heat * (1.0 - back), 0.0)
	var sigil := [1.0, 0.0, 1.0]
	var sym := [0.0, 0.0]
	var flash := 0.0
	if has_target:
		var s := clampf((a - SINK.x) / (SINK.y - SINK.x), 0.0, 1.0)
		var s2 := s * s
		# gwiazda zapada się z obrotem o 1/8 (wraca odwrotnie)
		sigil = [lerpf(1.0, 0.0, s2) * (1.0 - back) + back, TAU / 8.0 * s2 * (1.0 - back), 1.0 - s2 * (1.0 - back)]
		var r := clampf((a - RISE.x) / (RISE.y - RISE.x), 0.0, 1.0)
		var over := sin(PI * r) * 0.18  # przelot ponad docelową skalę
		var sc := IN_DISH * (r + over * (1.0 - r * 0.5))
		sym = [sc * (1.0 - back), (1.0 if r > 0.0 else 0.0) * (1.0 - back)]
		flash = clampf(1.0 - (a - RISE.x) / 0.22, 0.0, 1.0) if a >= RISE.x else 0.0
		flash = maxf(flash, clampf(1.0 - absf(a - hold_end - BACK_S * 0.5) / (BACK_S * 0.5), 0.0, 1.0) * 0.6) \
			if back > 0.0 else flash
	else:
		# cała linia z wildów – bez przemiany: znak tylko pulsuje w żarze
		sigil = [1.0 + 0.08 * sin(PI * clampf(a / 0.3, 0.0, 1.0)), 0.0, 1.0]
		flash = clampf(1.0 - a / 0.25, 0.0, 1.0) * 0.7
	var ring := [clampf((a - RISE.x + 0.04) / 0.32, 0.0, 1.0), 0.0]
	if a >= RISE.x - 0.04 and a < RISE.x + 0.28:
		ring[1] = 1.0 - float(ring[0])
	return {"seal": seal, "heat": heat, "sigil": sigil, "sym": sym, "flash": flash, "ring": ring}


## Pieczęć w trakcie przemiany (warstwa symbolu pola): rdzeń, glify w żarze, gwiazda zapadająca się w odcisk,
## zastępowany symbol `target_tex` w odcisku, rozbłysk laku (pierścień).
static func draw_morph(ci: CanvasItem, center: Vector2, st: Dictionary, target_tex: Texture2D, env: float) -> void:
	var core := _tex(TEX_CORE)
	var sigil := _tex(TEX_SIGIL)
	var full := UiAssets.texture(&"reel_sym_wild")
	var sc := float(st["seal"])
	if core == null or sigil == null:  # brak części – sama pieczęć ze stemplem
		ci.draw_set_transform(center, 0.0, Vector2.ONE * sc)
		ci.draw_texture(full, -full.get_size() * 0.5)
		ci.draw_set_transform(Vector2.ZERO)
		return
	ci.draw_set_transform(center, 0.0, Vector2.ONE * sc)
	ci.draw_texture(core, -core.get_size() * 0.5)
	var g := _tex(TEX_GLYPHS)
	var heat := float(st["heat"])
	if g != null and heat > 0.0:
		ci.draw_texture(g, -g.get_size() * 0.5, Color(Pal.ALARM, heat * env))
		if heat > 0.85:
			ci.draw_texture(g, -g.get_size() * 0.5, Color(Pal.BONE, (heat - 0.85) / 0.15 * 0.8 * env))
	var dish := DISH_OFF
	var sg: Array = st["sigil"]
	if float(sg[2]) > 0.01 and float(sg[0]) > 0.01:
		ci.draw_set_transform(center + dish * sc, float(sg[1]), Vector2.ONE * sc * float(sg[0]))
		ci.draw_texture(sigil, -sigil.get_size() * 0.5 - dish, Color(Color.WHITE, float(sg[2])))
	var sy: Array = st["sym"]
	if target_tex != null and float(sy[1]) > 0.01 and float(sy[0]) > 0.01:
		ci.draw_set_transform(center + dish * sc, 0.0, Vector2.ONE * sc)
		var k := clampf(float(sy[0]) / IN_DISH, 0.0, 1.0) * float(sy[1])
		ci.draw_circle(Vector2.ZERO, DISH_R * k, Color(Pal.BONE_SHADE, DISH_GLOW * k * env))
		ci.draw_circle(Vector2.ZERO, DISH_R * 0.7 * k, Color(Pal.BONE, DISH_GLOW * 0.5 * k * env))
		ci.draw_set_transform(center + dish * sc, 0.0, Vector2.ONE * sc * float(sy[0]))
		ci.draw_texture(target_tex, -target_tex.get_size() * 0.5, Color(Color.WHITE, float(sy[1])))
	ci.draw_set_transform(Vector2.ZERO)


## Błysk sylwetki (warstwa `sil` – shader sylwetki): zastępowany symbol w odcisku rozbłyska `bone` przy wynurzeniu.
static func draw_flash(ci: CanvasItem, center: Vector2, st: Dictionary, target_tex: Texture2D, env: float) -> void:
	var f := float(st["flash"]) * env
	if f <= 0.01:
		return
	var sc := float(st["seal"])
	var sy: Array = st["sym"]
	var tex := target_tex if target_tex != null and float(sy[0]) > 0.05 else _tex(TEX_SIGIL)
	var k := float(sy[0]) if tex == target_tex else float((st["sigil"] as Array)[0])
	if tex == null or k <= 0.01:
		return
	var off := Vector2.ZERO if tex == target_tex else -DISH_OFF  # znak – środek gwiazdy w środku odcisku
	ci.draw_set_transform(center + DISH_OFF * sc, 0.0, Vector2.ONE * sc * k)
	ci.draw_texture(tex, -tex.get_size() * 0.5 + off, Color(Pal.BONE, f))
	ci.draw_set_transform(Vector2.ZERO)


## Rozbłysk laku (warstwa addytywna przed symbolem): pierścień żaru rozchodzący się z odcisku.
static func draw_ring(ci: CanvasItem, center: Vector2, st: Dictionary, env: float, big: bool) -> void:
	var rg: Array = st["ring"]
	var a := float(rg[1]) * env
	if a <= 0.01 or not UiAssets.has_file(ID_RING):
		return
	var tex := UiAssets.texture(ID_RING)
	var r := lerpf(0.25, 0.95 if big else 0.8, float(rg[0]))
	var ts := tex.get_size()
	var want := 84.0 * r
	var k := want / maxf(1.0, maxf(ts.x, ts.y))
	ci.draw_set_transform(center + DISH_OFF, 0.0, Vector2.ONE * k)
	ci.draw_texture(tex, -ts * 0.5, Color(Pal.ALARM, a))
	ci.draw_set_transform(Vector2.ZERO)
