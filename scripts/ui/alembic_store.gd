# AlembicStore – MAGAZYN Alembiku w prawym górnym rogu pola (autor 23.12.2026: zamiast druku szans): na każdej
# kamiennej tabliczce symbol tego, co można wydobyć, a pod nim ile gracz tego ma. Kryształy – sztuki `×N`, Dusze –
# stan konta (to waluta, nie sztuki). Brak – symbol przyciemniony, `×0`. Wskazanie tabliczki: nazwa i jedno zdanie.
# Trzy wyglądy (`look`, sonda `--store=a|b|c`): `a` osobne tabliczki jak pola automatu, `b` regał z wnękami
# i plakietkami, `c` tabliczki na łańcuchach jedna pod drugą. Dane dostaje gotowe, nic nie liczy.
# Wydobycie (AlembicWinFx): `hold` wstrzymuje licznik do przylotu ikony, `arrive` – błysk i przewinięcie liczby.
class_name AlembicStore
extends Control

const LOOK := &"a"  # wariant w grze
const SOULS := "souls"
const G := 3.0
const ICON := 96.0
# --- czasy (s) ---
const ROLL_S := 0.24  # liczba przewija się w okienku
const COUNT_S := 0.45  # Dusze doliczają
const FLASH_S: Array[float] = [0.24, 0.36, 0.60]  # błysk tabliczki wg siły wygranej
const NUDGE_S := 0.30  # tabliczka przysiada pod ciężarem
const NUDGE_PX := 9.0
const SPARKS: Array[int] = [8, 14, 24]
const SPARK_S := 0.5
const DIM := 0.72  # przyciemnienie symbolu, którego brak
const GLINT_S := Vector2(1.6, 3.4)  # co tyle mieni się jeden z posiadanych kryształów (nigdy dwa naraz)
const TIP_W := 372.0
const TIP_GAP := 12.0
const TIP_PAD := 15.0
## układ wariantów: `size` całości, `title` pole napisu, `cell` pole pierwszej tabliczki, `step` odstęp, `icon` środek
## symbolu i `num` pole liczby (względem tabliczki), `art` grafika tabliczki (pusto – wspólne tło `back`)
const LOOKS := {
	&"a": {"size": Vector2(648, 198), "back": &"alembic_store_lintel", "title": Rect2(0, 0, 648, 34),
		"cell": Rect2(0, 42, 120, 156), "step": Vector2(132, 0), "icon": Vector2(60, 60), "num": Rect2(15, 120, 90, 27),
		"art": &"alembic_store_tile"},
	&"b": {"size": Vector2(648, 228), "back": &"alembic_store_shelf", "title": Rect2(0, 2, 648, 30),
		"cell": Rect2(15, 42, 114, 180), "step": Vector2(126, 0), "icon": Vector2(57, 75), "num": Rect2(12, 139, 90, 38),
		"art": &""},
	&"c": {"size": Vector2(186, 624), "back": &"", "title": Rect2(0, 18, 186, 38),
		"cell": Rect2(0, 66, 186, 102), "step": Vector2(0, 114), "icon": Vector2(57, 51), "num": Rect2(117, 28, 60, 45),
		"art": &"alembic_store_hang"},
}
const LINKS_X: Array[float] = [126.0, 156.0]  # łańcuchy wariantu C (lewy brzeg ogniw)
const FLOOR_Y := 123.0  # wariant B: dno symbolu stoi na półce
## jedno zdanie o rzeczy (istniejące teksty; opis kryształu z CrystalDef, gdy brak tu wpisu)
const DESC := {"garnet": "UI_SHARES_D_GARNET", "onyx": "UI_SHARES_D_ONYX", SOULS: "UI_ALEMBIC_STORE_SOULS_DESC"}

static var look: StringName = LOOK

var _cells: Dictionary = {}  # wynik → Cell
var _order: Array[String] = []
var _held: Dictionary = {}  # wynik → ile jeszcze leci
var _tip: PanelContainer
var _hover := ""
var _glint_t := GLINT_S.x
var _glint_last := ""
var _glint_n := 0  # numer błysku – odstęp i wybór kamienia z AlembicWinFx.rnd (sam wygląd, bez Rng)


func _init() -> void:
	name = "AlembicStore"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


## Mienienie: co chwilę błyska jeden kamień, inny niż poprzednio (przy jednym posiadanym – co drugi raz).
func _process(delta: float) -> void:
	_glint_t -= delta
	if _glint_t > 0.0:
		return
	_glint_n += 1
	_glint_t = lerpf(GLINT_S.x, GLINT_S.y, AlembicWinFx.rnd(_glint_n, 7.0))
	var can := _order.filter(func(k: String) -> bool: return k != _glint_last and (_cells[k] as Cell).can_glint())
	_glint_last = str(can[int(AlembicWinFx.rnd(_glint_n, 8.0) * can.size())]) if not can.is_empty() else ""
	if _glint_last != "":
		(_cells[_glint_last] as Cell).glint()


func _geo() -> Dictionary:
	return LOOKS[look]


## Klucz tabliczki z wyniku tabeli: `souls_x3` i puste → Dusze.
static func key_of(res: String) -> String:
	return SOULS if res == "" or res.begins_with(SOULS) else res


## Symbol: kryształy – ilustracja 128 px w kadrze 96 px (filtr z manifestu), Dusze – ostry rysunek z bębna automatu.
static func icon_id(key: String) -> StringName:
	return &"reel_sym_soul" if key == SOULS else StringName("icon_crystal_%s" % key)


static func icon_filter(key: String) -> CanvasItem.TextureFilter:
	return CanvasItem.TEXTURE_FILTER_NEAREST if key == SOULS else UiAssets.texture_filter(icon_id(key))


## `results` – co można wydobyć (kolejność tabeli), `counts` – ile gracz ma.
func fill(results: Array[String], counts: Dictionary) -> void:
	if results != _order:
		_order = results.duplicate()
		_build()
	for k in _order:
		(_cells[k] as Cell).show_count(maxi(0, int(counts.get(k, 0)) - int(_held.get(k, 0))))


func _build() -> void:
	UiBits.clear(self)
	_cells.clear()
	var g := _geo()
	size = g["size"]
	if g["back"] != &"":
		add_child(UiAssets.sprite(g["back"]))
	if look == &"c":
		_chains()
		var board := UiAssets.sprite(&"alembic_store_board")
		board.position = (g["title"] as Rect2).position
		add_child(board)
	var t := UiBits.label(tr("UI_ALEMBIC_STORE"), &"LabelTitle", Pal.BONE_SHADE)
	t.name = "Title"
	t.uppercase = true
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	t.position = (g["title"] as Rect2).position
	t.size = (g["title"] as Rect2).size
	add_child(t)
	var r: Rect2 = g["cell"]
	for i in _order.size():
		var c := Cell.new()
		c.setup(_order[i], g)
		c.position = r.position + (g["step"] as Vector2) * float(i)
		c.mouse_entered.connect(_point.bind(_order[i], true))
		c.mouse_exited.connect(_point.bind(_order[i], false))
		add_child(c)
		_cells[_order[i]] = c


func _chains() -> void:
	var g := _geo()
	var r: Rect2 = g["cell"]
	var tex := UiAssets.texture(&"alembic_store_link", Vector2i(15, 24))
	var bottom := r.position.y + (g["step"] as Vector2).y * float(maxi(0, _order.size() - 1))
	for x in LINKS_X:
		var y := -24.0  # od górnej krawędzi pola
		while y < bottom:
			var l := LevelPaper.art(tex, Rect2(x, y, 15, 24))
			l.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			add_child(l)
			y += 21.0


## `n` sztuk leci – licznik pokaże je dopiero po `arrive`.
func hold(key: String, n: int) -> void:
	_held[key] = int(_held.get(key, 0)) + n


func arrive(key: String, n: int, tier: int) -> void:
	_held[key] = maxi(0, int(_held.get(key, 0)) - n)
	if _cells.has(key):
		(_cells[key] as Cell).receive(n, tier)


## Środek symbolu na tabliczce (px ekranu).
func target(key: String) -> Vector2:
	var c := _cells.get(key, null) as Cell
	return c.get_global_rect().position + c.icon_center() if c != null else get_global_rect().get_center()


# --- podpowiedź -----------------------------------------------------------------------------------------------------

func _point(key: String, on: bool) -> void:
	if on:
		_hover = key
		AudioHub.play("ui_hover")
	elif _hover == key:
		_hover = ""
	for k: String in _cells:
		(_cells[k] as Cell).lit = k == _hover
	_show_tip()


func _show_tip() -> void:
	if _tip != null:
		_tip.queue_free()
		_tip = null
	if _hover == "":
		return
	_tip = PanelContainer.new()
	var flat := StyleBoxFlat.new()  # ta sama ramka co dymek szans i okienka zegara
	flat.bg_color = Pal.VOID_DEEP
	flat.border_color = Pal.PANEL
	flat.set_border_width_all(int(G))
	flat.set_content_margin_all(TIP_PAD)
	_tip.add_theme_stylebox_override(&"panel", flat)
	_tip.name = "Tip"
	_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip.z_index = 5
	var box := UiBits.vbox(6)
	var head := UiBits.label(name_of(_hover), &"LabelTitle", Pal.BONE)
	head.uppercase = true
	box.add_child(head)
	var body := UiBits.label(desc_of(_hover), &"LabelBody", Pal.BONE_SHADE)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size.x = TIP_W - TIP_PAD * 2.0
	box.add_child(body)
	_tip.add_child(box)
	add_child(_tip)
	_tip.reset_size()
	var c: Cell = _cells[_hover]
	if look == &"c":
		_tip.position = Vector2(-_tip.size.x - TIP_GAP, c.position.y).round()
	else:
		var x := c.position.x + (c.size.x - _tip.size.x) * 0.5
		_tip.position = Vector2(clampf(x, 0.0, size.x - _tip.size.x), size.y + TIP_GAP).round()


static func name_of(key: String) -> String:
	if key == SOULS:
		return String(TranslationServer.translate("HUD_SOULS"))
	return SurvivorBits.result_text(key)


static func desc_of(key: String) -> String:
	if DESC.has(key):
		return String(TranslationServer.translate(DESC[key]))
	return MachinePanelTray.effect_of(StringName(key), &"verdict")


# --- tabliczka ------------------------------------------------------------------------------------------------------

class Cell:
	extends Control

	var lit := false:
		set(v):
			lit = v
			_top.queue_redraw()

	var _key := ""
	var _geo: Dictionary
	var _shown := -1
	var _from := 0
	var _icon: TextureRect
	var _icon_at := Vector2.ZERO
	var _glint: CrystalGlint
	var _win: Control  # okienko liczby (przycina przewijanie)
	var _new: Label
	var _old: Label
	var _top: Control
	var _home := Vector2.ZERO
	var _roll := 1.0  # 0…1 postęp przewinięcia / doliczania
	var _t := 9.0  # od przylotu
	var _tier := -1

	func setup(key: String, geo: Dictionary) -> void:
		_key = key
		_geo = geo
		name = "Store_%s" % key
		size = (geo["cell"] as Rect2).size
		mouse_filter = Control.MOUSE_FILTER_STOP
		if geo["art"] != &"":
			add_child(UiAssets.sprite(geo["art"]))
		_icon = TextureRect.new()
		_icon.texture = UiAssets.texture(AlembicStore.icon_id(key))
		_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_icon.texture_filter = AlembicStore.icon_filter(key)
		_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var px := 84.0 if key == AlembicStore.SOULS else AlembicStore.ICON
		_icon.size = Vector2(px, px)
		_icon_at = ((geo["icon"] as Vector2) - _icon.size * 0.5).round()
		if AlembicStore.look == &"b":  # rzecz stoi na półce
			var img := _icon.texture.get_image()
			var foot := float(img.get_used_rect().end.y) / float(img.get_height())
			_icon_at.y = roundf(AlembicStore.FLOOR_Y - px * foot)
		_icon.position = _icon_at
		add_child(_icon)
		if key != AlembicStore.SOULS:
			_glint = CrystalGlint.new(_icon, false)
			_icon.add_child(_glint)
			_glint.start(StringName(key), px)
		_win = Control.new()
		_win.clip_contents = true
		_win.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_win.position = (geo["num"] as Rect2).position
		_win.size = (geo["num"] as Rect2).size
		add_child(_win)
		_old = _digits()
		_new = _digits()
		_top = Control.new()
		_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_top.size = size
		_top.draw.connect(_draw_top)
		add_child(_top)

	func _digits() -> Label:
		var l := UiBits.label("", &"LabelTitle", Pal.BONE)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.size = _win.size
		_win.add_child(l)
		return l

	func icon_center() -> Vector2:
		return _icon_at + _icon.size * 0.5

	## Tylko kryształ, który gracz ma (wyszarzony nie błyska), i nie w trakcie przylotu.
	func can_glint() -> bool:
		return _glint != null and _shown > 0 and _t > 1.0

	func glint() -> void:
		_glint.flash()

	func _text(n: int) -> String:
		return UiBits.short_num(n) if _key == AlembicStore.SOULS else "×%s" % UiBits.short_num(n)

	func show_count(n: int) -> void:
		if n == _shown or _roll < 1.0:
			return
		_shown = n
		_paint(n)

	func _paint(n: int) -> void:
		_new.text = _text(n)
		_new.position.y = 0.0
		_old.text = ""
		_new.add_theme_color_override(&"font_color", Pal.BONE if n > 0 else Pal.FLESH_DARK)
		_icon.self_modulate = Color.WHITE if n > 0 else Color.WHITE.lerp(Pal.VOID, AlembicStore.DIM)

	## Rzecz doleciała: błysk, tabliczka przysiada, liczba przewija się („Ogranicz ruch” – od razu nowa liczba).
	func receive(n: int, tier: int) -> void:
		_from = maxi(0, _shown)
		_shown = _from + n
		_paint(_shown)
		if Settings.reduce_motion:
			return
		if _t > 1.0:
			_home = position
		_tier = tier
		_t = 0.0
		_roll = 0.0
		_old.text = _text(_from)
		_step()

	func _process(delta: float) -> void:
		if _t > 1.0 and _roll >= 1.0:
			return
		_t += delta
		_roll = minf(1.0, _roll + delta / (AlembicStore.COUNT_S if _key == AlembicStore.SOULS else AlembicStore.ROLL_S))
		_step()

	func _step() -> void:
		if _key == AlembicStore.SOULS:  # Dusze doliczają
			_old.text = ""
			_new.text = _text(_from + int(float(_shown - _from) * _roll))
		else:
			var h := _win.size.y
			var k := 1.0 - pow(1.0 - _roll, 2.0)
			_old.position.y = snappedf(-h * k, AlembicStore.G)
			_new.position.y = snappedf(h * (1.0 - k), AlembicStore.G) if _roll < 1.0 else 0.0
		var d := maxf(0.0, 1.0 - _t / AlembicStore.NUDGE_S)
		position = _home + Vector2(0, snappedf(AlembicStore.NUDGE_PX * d * cos(_t * 34.0), AlembicStore.G))
		_top.queue_redraw()

	func _draw_top() -> void:
		var r := Rect2(Vector2.ZERO, size).grow(-1.5)
		if lit:
			_top.draw_rect(r, Pal.BONE_SHADE, false, AlembicStore.G)
		if _tier < 0 or _t > 1.0:
			return
		var cols := AlembicWinFx.colors(_key)
		var len_s: float = AlembicStore.FLASH_S[_tier]
		if _t < len_s:
			if _t < 0.05:  # pierwsze klatki: cała tabliczka biała
				_top.draw_rect(Rect2(Vector2.ZERO, size).grow(-6), Pal.BONE)
			elif int(_t * 20.0) % 3 != 2:
				_top.draw_rect(r, cols[0], false, AlembicStore.G)
				_top.draw_rect(r.grow(-AlembicStore.G), cols[1], false, AlembicStore.G)
		if _t < AlembicStore.SPARK_S:
			var c := icon_center()
			for i in AlembicStore.SPARKS[_tier]:
				var a := TAU * AlembicWinFx.rnd(i, 3.0)
				var sp := 120.0 + 240.0 * AlembicWinFx.rnd(i, 4.0)
				var p := c + Vector2(cos(a), sin(a)) * sp * _t * (1.0 - _t * 0.6) + Vector2(0, 420.0 * _t * _t)
				if _t < AlembicStore.SPARK_S * (0.5 + 0.5 * AlembicWinFx.rnd(i, 5.0)):
					AlembicWinFx.dot(_top, p, 2 if i % 3 == 0 else 1, cols[i % cols.size()])
