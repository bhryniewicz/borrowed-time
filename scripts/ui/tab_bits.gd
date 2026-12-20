# TabBits – wspólne kawałki ekranów zakładek prawego panelu (MASZYNY, SKLEP, ALEMBIK) i Warsztatu (18.12.2026,
# przegląd zakładek: duplikaty z machines_screen / shop_screen / alembic_tab_screen / soon_screen).
# - `watch(cb)` – zdarzenia EventBus, po których zakładka odświeża stan (zamiast odpytywania co 0,5 s);
# - `spacer()` – rozpychacz w wierszu;
# - `corners(ci, r, c, w)` – narożniki zaznaczenia (UI, płaskie prostokąty, bez AA);
# - `SignChains` – dwa łańcuszki szyldu spod paska (UI, prostokąty w tokenach);
# - `StonePlinth` – kamienna półka / postument (rysunek kodem w tokenach; pas koloru rodziny albo `scab`).
# Tylko wygląd i odczyt – nic nie liczy, nie zmienia stanu gry.
class_name TabBits
extends RefCounted

## Zdarzenia, po których zmieniają się akcje / ceny / stan pokazywany w zakładkach (waluty, budowa, schematy,
## kryształy, Lada, Alembik, Ocaleni, efekty – mnożniki cen, język). Brakujące w EventBus są pomijane.
const EVENTS: Array[StringName] = [
	&"currency_changed", &"machine_built", &"machine_dismantled", &"floor_slot_added", &"sand_added",
	&"sand_removed", &"schematic_bought", &"schematic_goal_met", &"crystal_gained", &"crystal_spent",
	&"crystal_inserted", &"crystal_destroyed", &"counter_bought", &"counter_restocked", &"years_changed",
	&"effect_added", &"effect_removed", &"upgrade_installed", &"alembic_started", &"alembic_inserted",
	&"alembic_ready", &"alembic_collected", &"cauldron_bought", &"survivor_appeared", &"survivor_decided",
	&"survivor_auto_routed", &"survivor_to_threshold", &"reels_survivor_picked", &"settings_changed",
	&"schematics_seen",
]


## Podłącza `cb(payload: Dictionary)` do zdarzeń EVENTS. `cb` musi być metodą obiektu (nie lambdą) – połączenia
## znikają same, gdy węzeł zostanie zwolniony.
static func watch(cb: Callable) -> void:
	for s: StringName in EVENTS:
		if EventBus.has_signal(s) and not EventBus.is_connected(s, cb):
			EventBus.connect(s, cb)


static func spacer() -> Control:
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return sp


## Narożniki zaznaczenia prostokąta `r` (długość ramienia 22 px, grubość `w`).
static func corners(ci: CanvasItem, r: Rect2, c: Color, w: float) -> void:
	var l := 22.0
	for p: Array in [[r.position, Vector2(1, 1)], [Vector2(r.end.x, r.position.y), Vector2(-1, 1)],
			[Vector2(r.position.x, r.end.y), Vector2(1, -1)], [r.end, Vector2(-1, -1)]]:
		var o: Vector2 = p[0]
		var s: Vector2 = p[1]
		ci.draw_rect(Rect2(o + Vector2(minf(0.0, s.x * w), minf(0.0, s.y * l)), Vector2(w, l)), c)
		ci.draw_rect(Rect2(o + Vector2(minf(0.0, s.x * l), minf(0.0, s.y * w)), Vector2(l, w)), c)


## Dwa łańcuszki szyldu-zakładki spod paska (UI, płaskie prostokąty w tokenach). `big` – większe ogniwa
## (tabliczka SOON), `inset` – odległość łańcuszków od krawędzi (część szerokości).
class SignChains:
	extends Control

	var big := false
	var inset := 0.2

	func _init(p_big := false, p_inset := 0.2) -> void:
		big = p_big
		inset = p_inset
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var step := 13.0 if not big else 18.0
		for x: float in [size.x * inset, size.x * (1.0 - inset)]:
			var y := 0.0
			var n := 0
			while y < size.y:
				if n % 2 == 0:  # ogniwo płaskie: ramka ink, żelazo flesh-dark, blik bone-shade, otwór void
					if big:
						draw_rect(Rect2(x - 8, y, 16, 22), Pal.INK)
						draw_rect(Rect2(x - 6, y + 2, 12, 18), Pal.FLESH_DARK)
						draw_rect(Rect2(x - 6, y + 2, 3, 18), Pal.BONE_SHADE)
						draw_rect(Rect2(x - 2, y + 6, 4, 10), Pal.VOID)
					else:
						draw_rect(Rect2(x - 6, y, 12, 16), Pal.INK)
						draw_rect(Rect2(x - 4, y + 2, 8, 12), Pal.FLESH_DARK)
						draw_rect(Rect2(x - 4, y + 2, 2, 12), Pal.BONE_SHADE)
						draw_rect(Rect2(x - 1, y + 5, 2, 6), Pal.VOID)
				else:  # ogniwo bokiem
					if big:
						draw_rect(Rect2(x - 3, y - 4, 6, 30), Pal.INK)
						draw_rect(Rect2(x - 1, y - 2, 2, 26), Pal.FLESH_DARK)
					else:
						draw_rect(Rect2(x - 2, y - 3, 4, 22), Pal.INK)
						draw_rect(Rect2(x - 1, y - 1, 2, 18), Pal.FLESH_DARK)
				y += step
				n += 1


## Kamienna półka / postument (kod, tokeny): lico `void-2`, wierzch `panel` z blikiem `ash-light`, spód
## `void-deep`, pas `strip` (kolor rodziny / `scab`; tylko przy wysokości > 28), spoiny, żelazne okucia z nitami,
## zacieki `scab` z wierzchu. Światło z lewej-góry. Bez antyaliasingu.
class StonePlinth:
	extends Control

	var strip: Color = Pal.SCAB

	func _init(sz: Vector2, p_strip: Color = Pal.SCAB) -> void:
		custom_minimum_size = sz
		size = sz
		strip = p_strip
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var top := minf(9.0, roundf(h * 0.3))
		draw_rect(Rect2(0, 0, w, h), Pal.VOID_2)
		draw_rect(Rect2(0, 0, w, top), Pal.PANEL)
		draw_rect(Rect2(0, 0, w, 2), Pal.ASH_LIGHT)
		draw_rect(Rect2(0, top, w, 2), Pal.VOID_DEEP)
		draw_rect(Rect2(0, h - 6, w, 6), Pal.VOID_DEEP)
		if h > 28.0:
			draw_rect(Rect2(0, h - 11, w, 4), strip)
		# spoiny kamienia
		var n := maxi(1, int(w / 150.0))
		var seam_h := h - 22.0 if h > 28.0 else maxf(2.0, h - top - 8.0)
		for i in range(1, n):
			var x := roundf(w * float(i) / float(n))
			draw_rect(Rect2(x, top + 2, 2, seam_h), Pal.VOID_DEEP)
			draw_rect(Rect2(x + 2, top + 2, 1, seam_h), Pal.PANEL)
		# okucia na końcach z nitem
		for x: float in [6.0, w - 26.0]:
			draw_rect(Rect2(x, 4, 20, h - 8), Pal.IRON_SHADOW)
			draw_rect(Rect2(x, 4, 3, h - 8), Pal.ASH_LIGHT)
			draw_circle(Vector2(x + 10, roundf(h * 0.5)), 4.0, Pal.FLESH_DARK, true, -1.0, false)
		# zacieki z wierzchu
		for k in 4:
			var zx := roundf(w * (0.18 + 0.21 * float(k)))
			draw_rect(Rect2(zx, top, 4, 6.0 + 5.0 * float((k * 5) % 3)), Pal.SCAB)
