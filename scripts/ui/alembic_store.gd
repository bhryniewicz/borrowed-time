# AlembicStore – magazyn Alembiku: jeden rząd kamiennych tabliczek w prawym górnym rogu pola (autor 24.12.2026: bez
# napisu, bez Dusz, bez szans). Tabliczka jest zbudowana jak kamień perka (PerkStrip): cały kamień, na nim kryształ,
# a pod nim – na tym samym kamieniu, bez wgłębienia – liczba sztuk `×N`. Wszystkie kryształy widać od razu w pełnych
# barwach, także te, których gracz nie ma (`×0`); tabliczki są równorzędne. Wskazanie: nazwa i jedno zdanie.
# Dane dostaje gotowe, nic nie liczy; które kryształy – z danych gry, ORDER ustala tylko ich kolejność.
# Błysk (autor 24.12.2026): każdy POSIADANY kryształ (`×0` nie błyska) ma własny zegar i raz na GLINT_EVERY_S puszcza
# taśmę `crystal_flash_<id>` (światło z three.js: art/v3/three/crystal_flash); dwie nigdy nie błyskają razem.
# „Ogranicz ruch” – bez błysków.
# Wydobycie (AlembicWinFx): `hold` wstrzymuje licznik do przylotu ikony, `arrive` – błysk i przewinięcie liczby.
class_name AlembicStore
extends Control

const SOULS := "souls"
const G := 3.0
const TILE := Vector2(96, 132)  # kamień z obrysem
const GAP := 8.0
const OUTLINE := PerkStrip.OUTLINE
const CHAMFER := PerkStrip.CHAMFER
const SHADOW := PerkStrip.SHADOW
const ICON := 60.0  # autor 24.12.2026: mniejszy kryształ na tabliczce (było 72)
const ICON_TOP := 18.0
const NUM := Rect2(6, 92, 84, 27)  # pole liczby pod obrazkiem (odstęp od kryształu – autor 24.12.2026)
# --- czasy (s) ---
const ROLL_S := 0.24  # liczba przewija się w okienku
const FLASH_S: Array[float] = [0.24, 0.36, 0.60]  # błysk tabliczki wg siły wygranej
const NUDGE_S := 0.30  # tabliczka przysiada pod ciężarem
const NUDGE_PX := 9.0
const SPARKS: Array[int] = [8, 14, 24]
const SPARK_S := 0.5
const GLINT_FIRST_S := Vector2(1.0, 11.0)  # pierwszy błysk tabliczki po wejściu na ekran
const GLINT_EVERY_S := Vector2(10.0, 15.0)  # przerwa między błyskami tej samej tabliczki
const GLINT_APART_S := 0.4  # najmniejsza cisza między błyskami dwóch tabliczek
const GLINT_PREFIX := "crystal_flash_"
const TIP_W := 372.0
const TIP_GAP := 12.0
const TIP_PAD := 15.0
## kolejność tabliczek; kryształu spoza listy nie ukrywa – staje na końcu
const ORDER: Array[String] = ["quartz", "garnet", "onyx", "opal", "amethyst"]
## jedno zdanie o rzeczy (istniejące teksty; opis kryształu z CrystalDef, gdy brak tu wpisu)
const DESC := {"quartz": "UI_ALEMBIC_STORE_QUARTZ_DESC", "garnet": "UI_SHARES_D_GARNET", "onyx": "UI_SHARES_D_ONYX",
	"opal": "UI_SHARES_D_OPAL", "amethyst": "UI_ALEMBIC_STORE_AMETHYST_DESC"}

var _cells: Dictionary = {}  # wynik → Cell
var _order: Array[String] = []
var _held: Dictionary = {}  # wynik → ile jeszcze leci
var _tip: PanelContainer
var _hover := ""
var _glint_in: Dictionary = {}  # wynik → za ile s błyśnie
var _glint_gap := 0.0  # ile jeszcze ciszy po ostatnim błysku
var _glint_n := 0  # numer losu – odstępy z AlembicWinFx.rnd (sam wygląd, bez Rng)

static var glint_speed := 1.0  # przyspieszenie zegarów (sonda: krótki film)
static var _visits := 1  # numer wejścia na ekran – za każdym razem inna kolejność błysków


func _init() -> void:
	name = "AlembicStore"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _process(delta: float) -> void:
	if Settings.reduce_motion:
		return
	_glint_gap -= delta
	for k in _order:
		_glint_in[k] = float(_glint_in[k]) - delta * glint_speed
	var due: Array[String] = []
	for k in _order:
		var c := _cells[k] as Cell
		if c.empty():
			_glint_in[k] = maxf(float(_glint_in[k]), GLINT_FIRST_S.x)  # zegar czeka, aż gracz zdobędzie kryształ
		elif float(_glint_in[k]) <= 0.0 and c.can_glint():
			due.append(k)
	if not due.is_empty() and _glint_gap <= 0.0:  # kilku minął czas – los, żeby kolejność się nie utrwalała
		_glint_n += 1
		var next := due[int(AlembicWinFx.rnd(_glint_n, float(_visits % 97) + 0.5) * due.size())]
		_glint_gap = (_cells[next] as Cell).glint() + GLINT_APART_S
		_glint_in[next] = _glint_wait(next, GLINT_EVERY_S)


func _glint_wait(key: String, span: Vector2) -> float:
	_glint_n += 1
	return lerpf(span.x, span.y, AlembicWinFx.rnd(_glint_n, float(_visits % 97 + hash(key) % 89)))


## Klucz wyniku: `souls_x3` i puste → Dusze (bez tabliczki; znają je jeszcze AlembicWinFx i makieta AlembicDistill*).
static func key_of(res: String) -> String:
	return SOULS if res == "" or res.begins_with(SOULS) else res


## Symbol: kryształy – ilustracja 128 px w kadrze 96 px (filtr z manifestu), Dusze – ostry rysunek z bębna automatu.
static func icon_id(key: String) -> StringName:
	return &"reel_sym_soul" if key == SOULS else StringName("icon_crystal_%s" % key)


static func icon_filter(key: String) -> CanvasItem.TextureFilter:
	return CanvasItem.TEXTURE_FILTER_NEAREST if key == SOULS else UiAssets.texture_filter(icon_id(key))


## `results` – kryształy (dowolna kolejność, tabliczki układa ORDER), `counts` – ile gracz ma.
func fill(results: Array[String], counts: Dictionary) -> void:
	var keys := sorted(results)
	if keys != _order:
		_order = keys
		_build()
	for k in _order:
		(_cells[k] as Cell).show_count(maxi(0, int(counts.get(k, 0)) - int(_held.get(k, 0))))


## Kryształy w kolejności tabliczek.
func keys() -> Array[String]:
	return _order.duplicate()


static func sorted(keys: Array[String]) -> Array[String]:
	var out: Array[String] = []
	out.assign(ORDER.filter(func(k: String) -> bool: return keys.has(k)))
	out.append_array(keys.filter(func(k: String) -> bool: return not ORDER.has(k)))
	return out


func _build() -> void:
	UiBits.clear(self)
	_cells.clear()
	_glint_in.clear()
	_visits += 1
	for k in _order:
		_glint_in[k] = _glint_wait(k, GLINT_FIRST_S)
	size = Vector2(_order.size() * (TILE.x + GAP) - GAP, TILE.y)
	for i in _order.size():
		var c := Cell.new()
		c.setup(_order[i], i)
		c.position = Vector2(i * (TILE.x + GAP), 0)
		c.mouse_entered.connect(_point.bind(_order[i], true))
		c.mouse_exited.connect(_point.bind(_order[i], false))
		add_child(c)
		_cells[_order[i]] = c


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
	_tip = UiTip.panel()
	_tip.name = "Tip"
	_tip.z_index = 5
	var box := UiBits.vbox(6)
	box.add_child(UiTip.head(name_of(_hover)))
	box.add_child(UiTip.text(desc_of(_hover), TIP_W - TIP_PAD * 2.0))
	_tip.add_child(box)
	add_child(_tip)
	_tip.reset_size()
	var c: Cell = _cells[_hover]
	var x := c.position.x + (c.size.x - _tip.size.x) * 0.5
	_tip.position = Vector2(clampf(x, 0.0, size.x - _tip.size.x), size.y + TIP_GAP).round()


static func name_of(key: String) -> String:
	if key == SOULS:
		return String(TranslationServer.translate("HUD_SOULS"))
	return SurvivorBits.result_text(key)


static func desc_of(key: String) -> String:
	if DESC.has(key):
		return String(TranslationServer.translate(DESC[key]))
	return MachinePanelTray.effect_of(StringName(key), MachinesScreen.FAMS[0])  # opis kryształu ten sam dla każdej rodziny


# --- tabliczka ------------------------------------------------------------------------------------------------------

class Cell:
	extends Control

	var lit := false:
		set(v):
			lit = v
			queue_redraw()
			_top.queue_redraw()

	var _key := ""
	var _slot := 0
	var _shown := -1
	var _icon: TextureRect
	var _icon_at := Vector2.ZERO
	var _glint: UiAnim
	var _win: Control  # okienko liczby (przycina przewijanie)
	var _new: Label
	var _old: Label
	var _top: Control
	var _home := Vector2.ZERO
	var _roll := 1.0  # 0…1 postęp przewinięcia
	var _t := 9.0  # od przylotu
	var _tier := -1

	func setup(key: String, i: int) -> void:
		_key = key
		_slot = i
		name = "Store_%s" % key
		size = AlembicStore.TILE
		mouse_filter = Control.MOUSE_FILTER_STOP
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS  # malowany kamień
		_icon = TextureRect.new()
		_icon.texture = UiAssets.texture(AlembicStore.icon_id(key))
		_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_icon.texture_filter = AlembicStore.icon_filter(key)
		_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_icon.size = Vector2.ONE * AlembicStore.ICON
		_icon_at = Vector2(roundf((size.x - _icon.size.x) * 0.5), AlembicStore.ICON_TOP)
		_icon.position = _icon_at
		add_child(_icon)
		_glint = UiAnim.new(_icon)
		_icon.add_child(_glint)
		_win = Control.new()
		_win.clip_contents = true
		_win.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_win.position = AlembicStore.NUM.position
		_win.size = AlembicStore.NUM.size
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

	## Kamień perka (PerkStrip): twardy cień, obrys `void`, malowany kamień ze ściętymi rogami; wskazany – jaśniejszy.
	func _draw() -> void:
		var outer := Rect2(Vector2.ZERO, size)
		var cut := AlembicStore.CHAMFER
		draw_colored_polygon(CharStoneRow._chamfer(Rect2(AlembicStore.SHADOW, size), cut + 2.0), Pal.INK)
		draw_colored_polygon(CharStoneRow._chamfer(outer, cut + 2.0), Pal.VOID)
		var inner := outer.grow(-AlembicStore.OUTLINE)
		var pts := CharStoneRow._chamfer(inner, cut)
		var tex := UiAssets.texture(PerkStrip.STONE_ID)
		var src := SidePanelSlots.rect("reel_%d" % (_slot % PerkStrip.STONE_SLOTS)).grow(-2.0)
		var uvs := PackedVector2Array()
		for p in pts:
			uvs.append((src.position + (p - inner.position) / inner.size * src.size) / tex.get_size())
		var k := CharStoneRow.LIT if lit else 1.0
		var tint := Color.WHITE.lerp(Pal.VOID_DEEP, CharStoneRow.DIM_IDLE) * k
		draw_polygon(pts, PackedColorArray([Color(tint, 1.0)]), uvs, tex)

	func icon_center() -> Vector2:
		return _icon_at + _icon.size * 0.5

	func empty() -> bool:
		return _shown <= 0

	## Nie w trakcie przylotu wydobytego kryształu.
	func can_glint() -> bool:
		return _t > 1.0

	## Jeden błysk; zwraca czas taśmy (s). Pierwsza i ostatnia klatka = ikona; brak taśmy – zostaje ikona.
	func glint() -> float:
		var id := StringName(AlembicStore.GLINT_PREFIX + _key)
		_glint.stop()
		if not _glint.play(id):
			return 0.0
		return float(_glint.frame_count()) / maxf(1.0, float(UiAssets.entry(id).get("fps", 1)))

	func _text(n: int) -> String:
		return "×%s" % UiBits.short_num(n)

	func show_count(n: int) -> void:
		if n == _shown or _roll < 1.0:
			return
		_shown = n
		_paint(n)

	func _paint(n: int) -> void:
		_new.text = _text(n)
		_new.position.y = 0.0
		_old.text = ""
		_new.add_theme_color_override(&"font_color", Pal.BONE if n > 0 else Pal.BONE_SHADE)

	## Rzecz doleciała: błysk, tabliczka przysiada, liczba przewija się („Ogranicz ruch” – od razu nowa liczba).
	func receive(n: int, tier: int) -> void:
		var from := maxi(0, _shown)
		_shown = from + n
		_paint(_shown)
		if Settings.reduce_motion:
			return
		if _t > 1.0:
			_home = position
		_tier = tier
		_t = 0.0
		_roll = 0.0
		_old.text = _text(from)
		_step()

	func _process(delta: float) -> void:
		if _t > 1.0 and _roll >= 1.0:
			return
		_t += delta
		_roll = minf(1.0, _roll + delta / AlembicStore.ROLL_S)
		_step()

	func _step() -> void:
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
			var rim := CharStoneRow._chamfer(Rect2(Vector2.ZERO, size).grow(-1.0), AlembicStore.CHAMFER + 1.0)
			rim.append(rim[0])
			_top.draw_polyline(rim, Pal.BONE_SHADE, AlembicStore.OUTLINE)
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
