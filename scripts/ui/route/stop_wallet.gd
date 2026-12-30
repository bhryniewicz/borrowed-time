# Wąski rząd zasobów na pełnoekranowym przystanku trasy (RouteStop): prawego panelu nie widać, więc w prawym
# górnym rogu, obok przycisku menu, stoją same ikony z liczbami – monety, Ektoplazma i Zawory, a pod nimi kryształy,
# które gracz ma (każdy rodzaj osobno). Bez ramki i bez dymków.
# Waluty bierze z licznika panelu (`ResourceRowJ4.shown`), więc wynik rzutu monetą też czeka na lądowanie. Tylko czyta.
extends Control

const Bits := preload("res://scripts/ui/encounter/encounter_bits.gd")
const CURRENCIES: Array[String] = ["blood", "souls", "scrap"]
const ICON := 40.0
const NUM_PX := 24
const NUM_GAP := 8.0
const STEP := 24.0  # między zasobami
const ROW := 48.0

var _sig := ""


func _init() -> void:
	name = "Wallet"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Pokazane ilości (testy): waluta albo id kryształu → liczba.
func shown() -> Dictionary:
	var row := get_tree().get_first_node_in_group(ResourceRowJ4.GROUP) as ResourceRowJ4
	var out := {}
	for c in CURRENCIES:
		out[c] = row.shown(StringName(c)) if row != null else Run.currency_value(StringName(c))
	for d: CrystalDef in DB.all(&"crystals"):
		var n := Run.crystal_count(d.id)
		if n > 0:
			out[String(d.id)] = n
	return out


## `right` – prawy brzeg rzędu, `top` – jego góra (px rodzica).
func sync(right: float, top: float) -> void:
	var now := shown()
	var sig := str(now)
	if sig != _sig:
		_sig = sig
		_fill(now)
	position = Vector2(right - size.x, top)


func _fill(now: Dictionary) -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	var gems := now.keys().filter(func(k: String) -> bool: return not k in CURRENCIES)
	var rows: Array[Control] = [_line(CURRENCIES, now), _line(gems, now)]
	size = Vector2(maxf(rows[0].size.x, rows[1].size.x), ROW * (1 if gems.is_empty() else 2))
	for i in rows.size():
		rows[i].position = Vector2(size.x - rows[i].size.x, ROW * i)


func _line(keys: Array, now: Dictionary) -> Control:
	var line := Control.new()
	add_child(line)  # napisy mają rozmiar ze stylu dopiero w drzewie
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var x := 0.0
	for k: String in keys:
		x += STEP if x > 0.0 else 0.0
		var ic := Bits.icon(k, "", ICON, Vector2.ZERO) if k in CURRENCIES else Bits.icon(Bits.CRYSTAL, k, ICON, Vector2.ZERO)
		ic.position = Vector2(x, roundf((ROW - ic.size.y) * 0.5))
		line.add_child(ic)
		x += ic.size.x + NUM_GAP
		var l := UiBits.label(UiBits.short_num(int(now[k])), &"LabelTitle", Pal.BONE)
		l.name = k
		l.add_theme_font_size_override(&"font_size", NUM_PX)
		l.add_theme_color_override(&"font_shadow_color", Pal.INK)
		l.add_theme_constant_override(&"shadow_offset_x", 2)
		l.add_theme_constant_override(&"shadow_offset_y", 2)
		line.add_child(l)
		l.reset_size()
		l.position = Vector2(x, roundf((ROW - l.size.y) * 0.5))
		x += l.size.x
	line.size = Vector2(x, ROW)
	return line
