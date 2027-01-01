# Kontekst efektu umiejętności pułapki – jedyne API skryptów scripts/ui/trap_abilities/<trap_id>.gd.
# Jeden na sztukę pułapki; przed każdym play_cast() hub (_hub.gd) wpisuje w niego nowe cele.
# WSZYSTKIE punkty i prostokąty są w układzie świata Piwnicy (px; siatka grafik 2 px).
extends RefCounted

signal impacted

const TAPE := preload("res://scripts/ui/trap_abilities/_tape.gd")
const PAINT := preload("res://scripts/ui/trap_abilities/_paint.gd")
const FILTERS := {"nearest": CanvasItem.TEXTURE_FILTER_NEAREST, "linear": CanvasItem.TEXTURE_FILTER_LINEAR}
const GRID := 2.0  # klocek pikseli grafik pułapek

# --- kto ---
var machine := -1  # id sztuki na posadzce
var trap := ""  # id definicji
var family := &""
var color := Pal.STEEL  # barwa rodziny: jasna i ciemna
var color_dark := Pal.STEEL_DARK

# --- ostatnie odpalenie ---
var payload := {}  # trap_ability_cast
var duration_s := 0.0  # 0 = jednorazowa
var targets: Array[Dictionary] = []  # stwory z chwili odpalenia: {id, rect, chest, feet, head, boss}
var traps: Array[Dictionary] = []  # objęte pułapki: {id, def, rect, center, feet, muzzle, head, cell}

# --- warstwy (od dołu) ---
var under: Control  # na posadzce, pod pułapkami i stworami
var mid: Control  # nad pułapkami, za stworami
var over: Control  # nad wszystkim

# --- reszta ---
var still := false  # „Ogranicz ruch”
var cfg := {}  # data/trap_ability_fx/<trap_id>.json
var snap := {}  # bieżący Run.snapshot() (tylko odczyt)
var hub: Node
var dead := false  # pułapki nie ma albo po walce – nic już nie rysuje, await z wait() nie wraca
var hit_done := false  # impact() tego odpalenia już padł

var _owned: Array[Node] = []


# --- taśmy PNG -------------------------------------------------------------------------------------------------

func has_tape(name: String) -> bool:
	return ResourceLoader.exists(str(_tape_cfg(name).get("texture", "")))


## Taśma `name` stojąca kotwicą w `at`. opts (opcjonalne): layer (under|mid|over; domyślnie z json), delay,
## loop (bool), loop_s, hold (stoi na ostatniej klatce, aż ją zdejmiesz), backward, scale (całkowita), speed (× fps),
## tint (Color z Pal), flip (bool), z (int). Zwraca węzeł z sygnałami hit, finished; zdejmujesz przez queue_free().
func tape(name: String, at: Vector2, opts := {}) -> TAPE:
	var c := _tape_cfg(name)
	var t := TAPE.new()
	if has_tape(name):
		t.texture = load(str(c["texture"])) as Texture2D
	else:
		push_warning("trap_ability_fx/%s.json: brak taśmy '%s' albo jej pliku" % [trap, name])
	var size := t.texture.get_size() if t.texture != null else Vector2.ONE
	t.frames = maxi(1, int(c.get("frames", 1)))
	t.frame_size = Vector2(float(c.get("frame_w", size.x / t.frames)), size.y)
	t.fps = float(c.get("fps", 12.0)) * float(opts.get("speed", 1.0))
	var a: Array = c.get("anchor", [t.frame_size.x * 0.5, t.frame_size.y * 0.5])
	t.anchor = Vector2(float(a[0]), float(a[1]))
	t.hit_frame = int(c.get("hit_frame", 0))
	t.still_frame = int(c.get("still", t.hit_frame))
	t.stretch = Vector2.ONE * float(opts.get("scale", c.get("scale", 1)))
	t.delay = 0.0 if still else float(opts.get("delay", 0.0))
	t.loop_s = float(opts.get("loop_s", INF))
	t.loop = bool(opts.get("loop", c.get("loop", false))) or opts.has("loop_s")
	t.hold = bool(opts.get("hold", false))
	t.backward = bool(opts.get("backward", false))
	t.still = still
	t.z_index = int(opts.get("z", 0))
	t.self_modulate = opts.get("tint", Color.WHITE)
	t.texture_filter = FILTERS.get(str(c.get("filter", "nearest")), CanvasItem.TEXTURE_FILTER_NEAREST)
	if bool(opts.get("flip", false)):
		t.scale.x = -1.0
	t.position = snapped2(at)
	add(t, str(opts.get("layer", c.get("layer", "over"))))
	return t


## Lot taśmy `name` (w pętli) z `from` do `to` w `s` sekund; `arc` – o ile px tor wygina się w górę. Sygnał: arrived.
func fly(name: String, from: Vector2, to: Vector2, s: float, arc := 0.0, opts := {}) -> TAPE:
	var t := tape(name, from, opts)
	t.fly_from = from
	t.fly_to = to
	t.fly_mid = (from + to) * 0.5 - Vector2(0, arc)
	t.fly_s = maxf(s, 0.01)
	return t


## Taśma rozciągnięta od `from` do `to` (łuk, linia): kotwica = lewy środek klatki, x klatki = droga.
func span(name: String, from: Vector2, to: Vector2, opts := {}) -> TAPE:
	var t := tape(name, from, opts)
	var d := to - from
	t.rotation = d.angle()
	t.stretch.x = d.length() / maxf(1.0, t.frame_size.x - t.anchor.x)
	return t


# --- rysunek kodem i własne węzły ------------------------------------------------------------------------------

## Przez `s` sekund woła `fn(ci: Control, u: float)` (u = 0…1); rysuj ci.draw_* w układzie świata, kolory z Pal.
## „Ogranicz ruch” – pół sekundy na u = still_u.
func paint(s: float, fn: Callable, layer := "over", delay := 0.0, still_u := 0.5) -> Control:
	var p := PAINT.new()
	p.fn = fn
	p.life = s
	p.delay = 0.0 if still else delay
	p.still = still
	p.still_u = still_u
	add(p, layer)
	return p


## Własny węzeł na warstwie; znika najpóźniej razem z kontekstem.
func add(n: Node, layer := "over") -> void:
	if dead or not is_instance_valid(hub):
		n.queue_free()
		return
	_owned.append(n)
	if n is Control and (n as Control).size == Vector2.ZERO:
		(n as Control).size = TrapFx.AREA  # węzeł bez rozmiaru wypada z rysowania pod FieldClip
	n.tree_exited.connect(func() -> void: _owned.erase(n), CONNECT_ONE_SHOT)
	({"under": under, "mid": mid, "over": over}.get(layer, over) as Control).add_child(n)


## Przykleja węzeł do stwora. opts: at (chest|feet|head), offset (Vector2), seconds albo status (id stanu – węzeł
## znika razem z nim). Bez seconds i status – do śmierci stwora.
func follow_victim(n: Node, id: int, opts := {}) -> void:
	hub.follow(n, "victim", id, {"at": "chest"}.merged(opts, true))


## To samo dla pułapki: at (center|feet|muzzle|head), seconds albo buff (id wzmocnienia).
func follow_trap(n: Node, id: int, opts := {}) -> void:
	hub.follow(n, "machine", id, {"at": "center"}.merged(opts, true))


## Dymek z tekstem (już przetłumaczonym) nad tą pułapką. Nazwę umiejętności hub pokazuje sam przy każdym odpaleniu.
func say(text: String) -> void:
	hub.say(machine, text, color)


# --- miejsca ---------------------------------------------------------------------------------------------------

## Pułapka teraz: {id, def, rect, center, feet, muzzle, head, cell}; {} = nie ma. Bez argumentu – ta.
func trap_at(id := -1) -> Dictionary:
	return hub.trap_geom(machine if id < 0 else id)


## Stwór teraz: {id, rect, chest, feet, head, boss}; {} = nie widać go.
func victim_at(id: int) -> Dictionary:
	return hub.victim_geom(id)


## Wszystkie widoczne stwory.
func everyone() -> Array[Dictionary]:
	return hub.all_victims()


## Miejsce posadzki (pos.cell, zone.cells) – prostokąt komórki.
func cell_rect(cell: int) -> Rect2:
	return hub.cell_rect(cell)


## Stopy stwora z miejsca `ring` listy (na drodze: gdzie teraz idzie).
func ring_feet(ring: int) -> Vector2:
	return hub.ring_feet(ring)


## Całe widoczne pole gry i pas podłogi, w którym stoją stwory.
func field() -> Rect2:
	return hub.field_rect()


func ground() -> Rect2:
	return hub.ground_rect()


## Gładka grudka w miejscu dawnego klocka: koło albo pastylka w prostokącie `r`.
static func dot(ci: CanvasItem, r: Rect2, c: Color) -> void:
	var w := minf(r.size.x, r.size.y) * 0.5
	var half := (r.size * 0.5 - Vector2(w, w)).max(Vector2.ZERO)
	var mid := r.get_center()
	if half != Vector2.ZERO:
		ci.draw_line(mid - half, mid + half, c, w * 2.0, true)
		ci.draw_circle(mid - half, w, c, true, -1.0, true)
	ci.draw_circle(mid + half, w, c, true, -1.0, true)


## Gładki klin od `a` (szerokość `w`) do szpica `b`.
static func wedge(ci: CanvasItem, a: Vector2, b: Vector2, w: float, c: Color) -> void:
	var side := (b - a).orthogonal().normalized() * w * 0.5
	var p := PackedVector2Array([a + side, b, a - side])
	ci.draw_colored_polygon(p, c)
	p.append(p[0])
	ci.draw_polyline(p, c, 1.0, true)


static func snapped2(v: Vector2) -> Vector2:
	return v.snapped(Vector2.ONE * GRID)


# --- stan (snapshot) -------------------------------------------------------------------------------------------

func machine_json(id := -1) -> Dictionary:
	return hub.machine_json(machine if id < 0 else id)


func victim_json(id: int) -> Dictionary:
	return hub.victim_json(id)


## Liczba z `params` pliku efektu (czasy, odstępy) – nie balans.
func param(key: String, fallback := 0.0) -> float:
	return float((cfg.get("params", {}) as Dictionary).get(key, fallback))


# --- czas i akcent ---------------------------------------------------------------------------------------------

## await ctx.wait(s); „Ogranicz ruch” – jedna klatka.
func wait(s: float) -> void:
	if not is_instance_valid(hub) or not hub.is_inside_tree():
		return
	if dead:
		await hub.never
	elif still or s <= 0.0:
		await hub.get_tree().process_frame
	else:
		await hub.get_tree().create_timer(s).timeout
	if dead and is_instance_valid(hub):
		await hub.never


## Chwila uderzenia: zabici tą umiejętnością stoją do niej na pierścieniach (najdłużej KEEP_MAX_S huba).
func impact() -> void:
	hit_done = true
	impacted.emit()


## Wstrząs ekranu (całe piksele, limit z ustawień); „Ogranicz ruch” – nic.
func shake(px := 2, shake_frames := 6) -> void:
	if ScreenFX.instance != null:
		ScreenFX.instance.shake(px, shake_frames)


func hit_stop() -> void:
	ScreenFX.hit_stop_now()


## Rozbłysk całego pola kolorem Pal; „Ogranicz ruch” – nic.
func flash(tint: Color, alpha := 0.25, s := 0.2, layer := "over") -> void:
	if still or dead:
		return
	var r := field()
	paint(s, func(ci: Control, u: float) -> void:
		ci.draw_rect(r, Color(tint, alpha * (1.0 - floorf(u * 4.0) / 4.0))), layer)


## Dźwięk z data/audio.json (brak wpisu = cisza).
func sfx(sound: String) -> void:
	if (DB.audio.get("sounds", {}) as Dictionary).has(sound):
		AudioHub.play(sound)


## Woła hub: koniec życia kontekstu.
func kill() -> void:
	dead = true
	impact()
	for n in _owned.duplicate():
		if is_instance_valid(n):
			n.queue_free()
	_owned.clear()


func _tape_cfg(name: String) -> Dictionary:
	return (cfg.get("tapes", {}) as Dictionary).get(name, {})
