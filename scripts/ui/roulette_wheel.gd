# Kolo Demona rysowane pikselowo (M7): obraz (2R+1)² liczony piksel po pikselu – kontur VOID, obrecz ASH, pola w
# kolorach wyniku (smierc SCAB – D-069, odbicie ALARM – D-070, wyplaty ASH-LIGHT/SAND/BONE wg mnoznika), granice
# pol VOID, piasta ASH-LIGHT. Bez antyaliasingu, skala calkowita (TextureRect, filtr Nearest z projektu).
# Liczba pol = wagi z tabeli (roulette_odds().outcomes[].chance × pola) – kolo pokazuje szanse, nie zmienia ich.
# Obrot skokowo o cale pola (spin_to); reduce_motion – od razu na wynik.
class_name RouletteWheel
extends TextureRect

signal stopped

const RADIUS := 15
const SCALE := 3
const HUB := 3

## Kolory pol po kolei (zgodnie z ruchem wskazowek zegara od gory) i id wyniku kazdego pola.
var field_colors: Array[Color] = []
var field_ids: Array[StringName] = []
## Pole pod wskaznikiem (u gory).
var top_field: int = 0
var _spins: int = 0


func _init() -> void:
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(RADIUS * 2 + 1, RADIUS * 2 + 1) * SCALE
	size = custom_minimum_size


## Pola z wynikow tabeli: liczba pol wyniku = round(chance × fields). Kolejnosc: na przemian (kolejno po jednym polu
## z kazdego wyniku, ktory jeszcze ma pola) – czytelniej niz bloki.
func setup(outcomes: Array, fields: int) -> void:
	var left: Array[int] = []
	for o: Dictionary in outcomes:
		left.append(maxi(roundi(float(o.chance) * fields), 0))
	field_colors.clear()
	field_ids.clear()
	var added := true
	while added:
		added = false
		for i in outcomes.size():
			if left[i] > 0:
				left[i] -= 1
				var o: Dictionary = outcomes[i]
				field_colors.append(GambleWindow.outcome_color(int(o.kind), float(o.mult)))
				field_ids.append(StringName(o.id))
				added = true
	top_field = 0
	_render()


func _render() -> void:
	var d := RADIUS * 2 + 1
	var img := Image.create(d, d, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var n := field_colors.size()
	for y in d:
		for x in d:
			var dx := float(x - RADIUS)
			var dy := float(y - RADIUS)
			var r := sqrt(dx * dx + dy * dy)
			if r > RADIUS + 0.5:
				continue
			var c := Pal.VOID
			if r > RADIUS - 0.5:
				c = Pal.VOID
			elif r > RADIUS - 2.0:
				c = Pal.ASH
			elif r < HUB - 0.5:
				c = Pal.ASH_LIGHT
			elif r < HUB + 0.5:
				c = Pal.VOID
			elif n > 0:
				# Kat od gory zgodnie z ruchem wskazowek; pole 0 wycentrowane pod wskaznikiem.
				var a := fposmod(atan2(dx, -dy) / TAU * n + 0.5, float(n))
				var idx := int(floor(a))
				var frac := a - idx
				if frac * (r * TAU / n) < 1.0 and r > HUB + 1.0:
					c = Pal.VOID
				else:
					c = field_colors[(idx + top_field) % n]
			img.set_pixel(x, y, c)
	texture = ImageTexture.create_from_image(img)


## Indeks pola o danym id, liczac od biezacej pozycji (kolejne obroty trafiaja w rozne pola tego samego wyniku).
func field_for(outcome_id: StringName) -> int:
	var n := field_ids.size()
	_spins += 1
	for k in n:
		var i := (top_field + _spins * 5 + k) % n
		if field_ids[i] == outcome_id:
			return i
	return top_field


## Obrot skokowo (2 pelne obroty + dojazd), coraz wolniej; na koncu stopped. reduce_motion – od razu.
func spin_to(field: int) -> void:
	var n := field_colors.size()
	if n == 0 or Settings.reduce_motion or not is_inside_tree():
		top_field = field
		_render()
		stopped.emit()
		return
	var steps := n * 2 + posmod(field - top_field, n)
	var tw := create_tween()
	for s in steps:
		var t := 0.02 + 0.10 * pow(float(s) / float(steps), 3.0)
		tw.tween_interval(t)
		tw.tween_callback(_step)
	tw.tween_callback(func() -> void: stopped.emit())


func _step() -> void:
	top_field = (top_field + 1) % maxi(field_colors.size(), 1)
	_render()
	# M9: dzwiek przy kazdym ticku animacji Kola (Audio, docs/mechaniki/audio.md).
	FlowUi.sfx(&"wheel_tick")
