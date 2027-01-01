# Kontekst efektu zaklęcia – jedyne API skryptów scripts/ui/j4/spell_fx/<id>.gd (`func play(ctx) -> void`, wolno await).
# Tworzy go hub (_hub.gd). WSZYSTKIE punkty i prostokąty są w jednym układzie: px ekranu Piwnicy (0,0 = lewy górny
# róg, 1920×1080; na innych proporcjach panel stoi dalej w prawo – licz od `field`, `panel_rect`, `reels`).
extends RefCounted

## Uderzenie w planszę (ctx.impact()): zabici tym zaklęciem znikają, efekt ekranu bębnów może na to czekać.
signal impacted

const TAPE := preload("res://scripts/ui/j4/spell_fx/_tape.gd")
const BLENDS := {"mix": CanvasItemMaterial.BLEND_MODE_MIX, "add": CanvasItemMaterial.BLEND_MODE_ADD}

# --- co rzucono ---
var id := ""  # zaklęcie; "" w _pull
var count := 1  # ile razy mocniej
var overload := false
var applied := true  # false – nie miało na czym działać (wtedy tylko rzucenie, bez uderzenia w cele)
var duration_s := 0.0  # 0 = natychmiastowe
var payload := {}  # spell_cast albo battle_reels_spun (w _pull)

# --- warstwy (Control; rysuj przez tape/fly/span albo dodaj własny węzeł przez add()) ---
var low: Control  # posadzka: pod pułapkami, stworami i bossem (w json: "ground")
var board: Control  # plansza: nad światem i stworami, pod HUD-em faz i pod panelem
var panel: Control  # automat: nad bębnami i ołtarzem, ale symbole na polach hub rysuje ponad tą warstwą
var sky: Control  # przelot: nad planszą i automatem

# --- geometria ---
var field := Rect2()  # pole gry (bez panelu)
var ground := Rect2()  # pas, w którym stoją stwory (obszar uderzenia, gdy nie ma celów)
var panel_rect := Rect2()
var reels := Rect2()  # okno 3×3
var cells: Array[Rect2] = []  # 9 pól bębnów
var hit_cells: Array[int] = []  # pola z symbolem tego zaklęcia
var chamber := Vector2.ZERO  # środek wnęki zaklęcia na ołtarzu (w _pull: środek rzędu wnęk)
var lever := Vector2.ZERO
var center := Vector2.INF  # środek fali na całą salę (skill_screen_fx.gd); INF = między stworami
var endless := false  # pokaz czeka na zdarzenie gry (lont bomby) – hub nie ucina go po MAX_S
var targets: Array[Dictionary] = []  # stwory z chwili pociągnięcia: {id, rect, chest, feet, boss, dies}
var traps: Array[Dictionary] = []  # pułapki: {id, def, rect, center, feet, muzzle}

# --- reszta ---
var still := false  # „Ogranicz ruch”
var main: RefCounted  # w _screen: kontekst zaklęcia (await ctx.main.impacted)
var cfg := {}  # data/spell_fx/<id>.json
var live := 0  # trwające taśmy (hub czeka, aż spadnie do 0)
var hub: Node
var owned: Array[Node] = []
var dead := false  # pokaz skończony – nic już nie rysuje, a await z wait() nie wraca

var _impacted := false


## Taśma `phase` stojąca kotwicą w `at`. opts (wszystkie opcjonalne): layer (Control; domyślnie z json), delay, loop_s,
## scale (całkowita), speed (× fps), tint (Color z Pal), flip (bool), z (int). Zwraca węzeł z sygnałami hit, finished.
func tape(phase: String, at: Vector2, opts := {}) -> TAPE:
	var c: Dictionary = (cfg.get("tapes", {}) as Dictionary).get(phase, {})
	if c.is_empty():
		push_warning("spell_fx: brak taśmy '%s' w json (%s)" % [phase, id])
	var t := TAPE.new()
	var file := str(c.get("file", ""))
	if ResourceLoader.exists(file):
		t.texture = load(file) as Texture2D
	elif file != "":
		push_warning("spell_fx: brak pliku %s" % file)
	if str(c.get("filter", "")) == "linear":  # taśmy w macie
		t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	t.frame_size = Vector2(float(c.get("frame_w", 1)), float(c.get("frame_h", 1)))
	t.frames = maxi(1, int(c.get("frames", 1)))
	t.cols = int(c.get("cols", 0))
	t.fps = float(c.get("fps", 12.0)) * float(opts.get("speed", 1.0))
	var a: Array = c.get("anchor", [t.frame_size.x * 0.5, t.frame_size.y * 0.5])
	t.anchor = Vector2(float(a[0]), float(a[1]))
	t.hit_frame = int(c.get("hit_frame", 0))
	t.still_frame = int(c.get("still", t.hit_frame))
	t.stretch = Vector2.ONE * float(opts.get("scale", c.get("scale", 1)))
	t.delay = 0.0 if still else float(opts.get("delay", 0.0))
	t.loop_s = float(opts.get("loop_s", 0.0))
	t.still = still
	t.z_index = int(opts.get("z", 0))
	t.self_modulate = opts.get("tint", Color.WHITE)
	if bool(opts.get("flip", false)):
		t.scale.x = -1.0
	if str(c.get("blend", "mix")) != "mix":
		var m := CanvasItemMaterial.new()
		m.blend_mode = BLENDS.get(str(c["blend"]), CanvasItemMaterial.BLEND_MODE_MIX)
		t.material = m
	t.position = at.round()
	live += 1
	t.tree_exited.connect(func() -> void: live -= 1, CONNECT_ONE_SHOT)
	add(t, opts.get("layer", layer(str(c.get("layer", "board")))))
	return t


## Lot taśmy `phase` (w pętli) z `from` do `to` w `s` sekund; `arc` – o ile px tor wygina się w górę, a opts.path
## (Curve2D, zob. _lane.gd) – cały tor zamiast łuku. Sygnał: arrived.
func fly(phase: String, from: Vector2, to: Vector2, s: float, arc := 0.0, opts := {}) -> TAPE:
	var t := tape(phase, from, {"layer": sky}.merged(opts, true))
	t.fly_from = from
	t.fly_to = to
	t.fly_mid = (from + to) * 0.5 - Vector2(0, arc)
	t.fly_path = opts.get("path", null)
	t.fly_s = maxf(s, 0.01)
	return t


## Taśma rozciągnięta od `from` do `to` (łuk, wiązka): kotwica = lewy środek klatki, x klatki = droga.
func span(phase: String, from: Vector2, to: Vector2, opts := {}) -> TAPE:
	var t := tape(phase, from, opts)
	var d := to - from
	t.rotation = d.angle()
	t.stretch.x = d.length() / maxf(1.0, t.frame_size.x - t.anchor.x)
	return t


## Własny węzeł na warstwie; znika razem z efektem.
func add(n: Node, to: Control = null) -> void:
	if dead or not is_instance_valid(hub):
		n.queue_free()
		return
	owned.append(n)
	if to == low and n is Control and (n as Control).size == Vector2.ZERO:
		(n as Control).size = TrapFx.AREA  # węzeł bez rozmiaru wypada z rysowania pod FieldClip
	(to if to != null else board).add_child(n)


func layer(name: String) -> Control:
	return {"ground": low, "board": board, "panel": panel, "sky": sky}.get(name, board)


## Liczba z `params` json (czasy, odstępy, ile sztuk) – bez liczb w skrypcie.
func param(key: String, fallback: float = 0.0) -> float:
	return float((cfg.get("params", {}) as Dictionary).get(key, fallback))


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


## MUSI paść raz, w chwili uderzenia w planszę (await t.hit → ctx.impact()). Zapomniane – hub woła je na końcu.
func impact() -> void:
	if _impacted:
		return
	_impacted = true
	impacted.emit()


## Wstrząs ekranu: całe piksele, najwyżej ui.shake_max_px; „Ogranicz ruch” i wyłączone wstrząsy – nic.
func shake(px := 2, shake_frames := 8) -> void:
	if ScreenFX.instance != null:
		ScreenFX.instance.shake(px, shake_frames)


## Krótkie zatrzymanie animacji (hit-stop); „Ogranicz ruch” – nic.
func hit_stop() -> void:
	ScreenFX.hit_stop_now()


## Rozbłysk warstwy (domyślnie plansza) kolorem Pal; krycie spada do zera w `s`. „Ogranicz ruch” – nic.
func flash(color: Color, alpha := 0.35, s := 0.18, on: Control = null) -> void:
	if still or dead:
		return
	var to := on if on != null else board
	var r := ColorRect.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := field if to == board else (panel_rect if to == panel else field.merge(panel_rect))
	r.position = box.position
	r.size = box.size
	r.color = Color(color, alpha)
	add(r, to)
	var tw := r.create_tween()
	tw.tween_property(r, "color:a", 0.0, s)
	tw.tween_callback(r.queue_free)


## Dźwięk z data/audio.json (brak wpisu = cisza).
func sfx(sound: String) -> void:
	if (DB.audio.get("sounds", {}) as Dictionary).has(sound):
		AudioHub.play(sound)
