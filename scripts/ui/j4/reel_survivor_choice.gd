# ReelSurvivorChoice – wybór losu Ocalonego po linii symboli `survivor` na zwykłym automacie (życzenie autora
# 17.12.2026: „8. symbol – uratowana ofiara, animacja, potem wybór na 3 papirusach: Kat, Spowiednik, Alembik”).
# Scena scenes/ui/reel_survivor_choice.tscn; wpina ją SidePanelJ4 (własny CanvasLayer LAYER) i podaje bębny, wajchę
# i maszynę bonusową. Na środku pola gry (x 0 … szerokość okna − SidePanelJ4.frame_width()): przyciemnienie,
# nagłówek z symbolem Ocalonego, trzy papirusy (ReelScroll, taśmy animatora `reel_scroll_*`) z rolami z akcji
# `reels_survivor_pick` w GameAPI.available_actions() (params.target, enabled, why_disabled); niedostępna opcja
# przygaszona z powodem. Brak tych akcji (np. nakładka Lat) – papirusy czekają.
#
# Kiedy: `reels.survivor_pending` > 0 (zdarzenie `reels_spun.survivor_pending`, snapshot przy wczytaniu / nowym życiu /
# po wyborze) i automat w spoczynku – po całym pokazie wygranej z okrzykiem (ReelGrid.busy() == false) i po powrocie
# z maszyny bonusowej (ReelBonus.state == IDLE). Ocalony odesłany zwykłą trasą (`reels_spun.survivor_routed`, gdy żadna
# opcja nie jest dostępna) nie zwiększa `survivor_pending` – wtedy tylko pokaz linii i okrzyk. Dopóki wybór jest
# otwarty, wajcha zablokowana (logika i tak nie wystawia `pull_lever`, dopóki `survivor_pending` > 0).
# Piasek stoi, dopóki Ocalony czeka (logika: ReelSystem → `Hourglass.PAUSE_REELS_SURVIVOR`); UI trzyma własną pauzę
# animacji (`PAUSE_REELS_SURVIVOR_ANIM`), dopóki papirusy są na ekranie (wyjście po wyborze) – nie trafia do zapisu
# życia, po wczytaniu z `survivor_pending` > 0 wybór otwiera się znowu i wkłada ją z powrotem.
#
# Oś czasu (README papirusów): przyciemnienie i nagłówek wchodzą IN_S, trzy `scroll_in` co STAGGER_S (lądowanie bez
# drgnięcia – treść stoi), potem `scroll_loop`, najechanie `scroll_hover*`. Klik (albo klawisze 1–3) w dostępną opcję →
# wybrany `scroll_pick` + `scroll_pick_over`; w klatce hit (wbicie pieczęci) GameAPI.decide `reels_survivor_pick`
# {target}, pozostałe `scroll_reject` REJECT_AFTER_S po hicie; po PICK_S od kliknięcia ekran znika (OUT_S).
# Kilku Ocalonych naraz – po wyborze papirusy wracają dla kolejnego. UI tylko czyta stan i woła GameAPI.
# „Ogranicz ruch”: papirusy od razu w spoczynku (klatka 0), wybór = decyzja i natychmiastowe ukrycie papirusów,
# wejście i wyjście tylko przenikaniem RM_FADE_S.
class_name ReelSurvivorChoice
extends Control

enum St { HIDDEN, IN, OPEN, PICK, OUT }

const LAYER := 2
const ACTION := "reels_survivor_pick"
## README: środki x 600 / 960 / 1320 przy szerokości 1920 – tu rozstaw od środka pola gry, góra y 250
const SPACING := 360.0
const SCROLLS_Y := 250.0
const HEAD_Y := 40.0
const IN_S := 0.25
const STAGGER_S := 0.10
const SCROLL_IN_S := 0.67  # zapas, gdy taśmy nie ma
const REJECT_AFTER_S := 0.10
const PICK_S := 1.0
const OUT_S := 0.25
const RM_FADE_S := 0.20
const DIM_A := 0.78
const REOPEN_S := 0.25
const SYM_ID := &"reel_sym_survivor"
const PICK_SOUND := {"executioner": "helper_recruit", "confessor": "helper_recruit", "alembic": "alembic_ready"}

var grid: ReelGrid
var lever: ReelLever
var bonus: ReelBonus

var state := St.HIDDEN
var _pending := 0
var _t := 0.0
var _wait := 0.0
var _picked := ""
var _decided := false
var _options: Array = []
var _scrolls: Array[ReelScroll] = []
var _started: Array[bool] = []
var _dim: Control
var _head: VBoxContainer
var _sub: Label
var _box: Control  # papirusy
var _paused := false
var _stuck := false  # zaległy Ocalony bez żadnej dostępnej opcji – okno się nie otwiera, wajcha czynna


func _ready() -> void:
	name = "ReelSurvivorChoice"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_dim = Control.new()
	_dim.name = "Dim"
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP  # pole gry pod wyborem nieklikalne
	_dim.draw.connect(_draw_dim)
	add_child(_dim)
	_head = UiBits.vbox(0)
	_head.name = "Head"
	_head.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(_head)
	var sym := TextureRect.new()
	sym.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sym.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	sym.texture = UiAssets.texture(SYM_ID, Vector2i(84, 84))
	UiAssets.apply_filter(sym, SYM_ID)
	sym.custom_minimum_size = Vector2(98, 98)
	_head.add_child(sym)
	var title := UiBits.label(tr("UI_REEL_SURVIVOR_TITLE"), &"LabelTimer", Pal.BONE)
	title.uppercase = true
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override(&"font_shadow_color", Pal.SCAB)
	_head.add_child(title)
	_sub = UiBits.label(tr("UI_REEL_SURVIVOR_SUB"), &"LabelTitle", Pal.BONE_SHADE)
	_sub.uppercase = true
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_head.add_child(_sub)
	_box = Control.new()
	_box.name = "Scrolls"
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_box)
	EventBus.reels_spun.connect(_on_spun)
	EventBus.life_started.connect(func(_p: Dictionary) -> void: _refresh(true))
	EventBus.life_ended.connect(func(_p: Dictionary) -> void: _close_now())
	EventBus.run_loaded.connect(func(_p: Dictionary) -> void: _refresh(true))
	if EventBus.has_signal(&"reels_survivor_picked"):
		EventBus.connect(&"reels_survivor_picked", _on_picked)
	_refresh.call_deferred(true)


func _exit_tree() -> void:
	_pop_pause()


func _push_pause() -> void:
	if not _paused and Run.is_alive:
		_paused = Hourglass.is_paused_by(Hourglass.PAUSE_REELS_SURVIVOR_ANIM)  # po wczytaniu – bez podwójnej
		if not _paused:
			Hourglass.push_pause(Hourglass.PAUSE_REELS_SURVIVOR_ANIM)
			_paused = true


func _pop_pause() -> void:
	if _paused:
		Hourglass.pop_pause(Hourglass.PAUSE_REELS_SURVIVOR_ANIM)
		_paused = false


# --- stan z logiki ---

func _snap() -> Dictionary:
	return (Run.snapshot().get("reels", {}) as Dictionary) if Run.is_alive else {}


func _refresh(reset_view := false) -> void:
	var rs := _snap()
	_pending = int(rs.get("survivor_pending", 0))
	_options = []
	if Run.is_alive:
		for a in GameAPI.available_actions():
			if str(a.get("id", "")) == ACTION:
				_options.append({"id": str((a.get("params", {}) as Dictionary).get("target", "")),
					"available": bool(a.get("enabled", false)), "why": str(a.get("why_disabled", ""))})
	if reset_view and state != St.HIDDEN and _pending <= 0:
		_close_now()


func _on_spun(p: Dictionary) -> void:
	_pending = int(p.get("survivor_pending", _pending))


func _on_picked(_p: Dictionary) -> void:
	_refresh()


## Opcje do pokazania: akcje `reels_survivor_pick` (kolejność celów z logiki: Kat, Spowiednik, Alembik).
func _option_list() -> Array:
	return _options


func _can_open() -> bool:
	if _pending <= 0 or not Run.is_alive:
		return false
	if grid != null and grid.busy():
		return false
	return bonus == null or bonus.state == ReelBonus.St.IDLE


## Choć jedna opcja wyboru dostępna (enabled z akcji `reels_survivor_pick`).
func _any_available() -> bool:
	for d in _options:
		if bool((d as Dictionary).get("available", false)):
			return true
	return false


## Zaległy Ocalony bez dostępnej opcji (okno zamknięte, wajcha czynna) – dla testów i sond.
func stuck() -> bool:
	return _stuck


func _enabled(target: String) -> bool:
	for a in GameAPI.available_actions():
		if str(a.get("id", "")) == ACTION and str((a.get("params", {}) as Dictionary).get("target", "")) == target:
			return bool(a.get("enabled", false))
	return false


# --- przebieg ---

func _process(delta: float) -> void:
	match state:
		St.HIDDEN:
			if _pending > 0 and _can_open():
				_wait += delta
				if lever != null and not _stuck:
					lever.busy = true  # wajcha czeka na wybór (pull_lever i tak niedostępne)
				if _wait >= REOPEN_S:
					_open()
			else:
				_wait = 0.0
				if _pending <= 0:
					_stuck = false
					_pop_pause()
			if state == St.HIDDEN:
				return
		St.IN:
			_t += delta
			_start_scrolls()
			if _t >= _in_total():
				state = St.OPEN
				for s in _scrolls:
					s.interactive = true
		St.PICK:
			_t += delta
			if Settings.reduce_motion or _t >= PICK_S:
				_decide()  # gdyby klatka hit nie przyszła (brak taśmy)
				state = St.OUT
				_t = 0.0
		St.OUT:
			_t += delta
			if _t >= (RM_FADE_S if Settings.reduce_motion else OUT_S):
				_close_now()
				return
	if lever != null:
		lever.busy = true
	_animate()


func _in_total() -> float:
	if Settings.reduce_motion:
		return RM_FADE_S
	var n := float(maxi(1, _scrolls.size()) - 1)
	return IN_S + STAGGER_S * n + _scroll_in_s()


static func _scroll_in_s() -> float:
	var sf := ReelScroll.frames()
	if sf == null or not sf.has_animation(&"scroll_in"):
		return SCROLL_IN_S
	var acc := 0.0
	for i in sf.get_frame_count(&"scroll_in"):
		acc += sf.get_frame_duration(&"scroll_in", i) / maxf(1.0, sf.get_animation_speed(&"scroll_in"))
	return acc


func _open() -> void:
	_refresh()
	_stuck = _pending > 0 and not _options.is_empty() and not _any_available()
	if _pending <= 0 or _options.is_empty() or _stuck:
		# Same wygaszone opcje: bez okna i bez blokady wajchy – logika odeśle Ocalonego domyślną trasą przy
		# następnym spinie; sprawdzamy dalej co REOPEN_S (opcja może się zwolnić).
		if _stuck and lever != null:
			lever.busy = false
		_wait = 0.0
		return
	_wait = 0.0
	_clear_scrolls()
	_picked = ""
	_decided = false
	var opts := _option_list()
	for i in opts.size():
		var d := opts[i] as Dictionary
		var s := ReelScroll.new()
		s.setup(str(d.get("id", "")), bool(d.get("available", true)), str(d.get("why", "")), [0.0, 0.37, 0.71][i % 3])
		s.chosen.connect(_on_chosen)
		s.hit.connect(_on_scroll_hit.bind(s))
		s.visible = Settings.reduce_motion
		_box.add_child(s)
		_scrolls.append(s)
		_started.append(Settings.reduce_motion)
	_equalize()
	_sub.text = tr("UI_REEL_SURVIVOR_SUB") if _pending <= 1 else \
		tr("UI_REEL_SURVIVOR_SUB_MANY_FMT").format({"n": _pending})
	state = St.IN
	_t = 0.0
	visible = true
	_push_pause()
	_animate()


## Wszystkie papirusy równe: wydłużenie = największe potrzebne któremukolwiek opisowi.
func _equalize() -> void:
	var ext := 0
	for s in _scrolls:
		ext = maxi(ext, s.desc_extra_lp())
	for s in _scrolls:
		s.set_extra_lp(ext)


func _clear_scrolls() -> void:
	for s in _scrolls:
		s.queue_free()
	_scrolls.clear()
	_started.clear()


## Wejście papirusów po kolei (`scroll_in` co STAGGER_S po przyciemnieniu).
func _start_scrolls() -> void:
	for i in _scrolls.size():
		if _started[i] or _t < IN_S * 0.5 + STAGGER_S * float(i):
			continue
		_started[i] = true
		_scrolls[i].visible = true
		_scrolls[i].play(&"scroll_in")
		if i == 0:
			AudioHub.play("card_flip")


func _on_scroll_hit(anim: StringName, s: ReelScroll) -> void:
	match anim:
		&"scroll_pick":  # wbicie pieczęci – decyzja, odrzucenie pozostałych
			_decide()
			for x in _scrolls:
				if x != s:
					var tw := create_tween()
					tw.tween_interval(REJECT_AFTER_S)
					tw.tween_callback(x.play.bind(&"scroll_reject"))


func _on_chosen(id: String) -> void:
	if state != St.OPEN:
		return
	if not _enabled(id):
		AudioHub.play("ui_lock")
		_refresh()
		return
	_picked = id
	_decided = false
	state = St.PICK
	_t = 0.0
	for s in _scrolls:
		s.interactive = false
		if s.role == id and not Settings.reduce_motion:
			s.play(&"scroll_pick", &"scroll_pick_over")
	AudioHub.play(str(PICK_SOUND.get(id, "ui_click")))
	if Settings.reduce_motion:
		_decide()
		for s in _scrolls:
			s.visible = false


func _decide() -> void:
	if _decided or _picked == "":
		return
	_decided = true
	var r := GameAPI.decide({"id": ACTION, "params": {"target": _picked}})
	if not bool(r.get("ok", false)):
		push_warning("ReelSurvivorChoice: %s odrzucone (%s)" % [_picked, r.get("result", {})])
	_refresh()


func _close_now() -> void:
	if _pending <= 0 or not Run.is_alive:
		_pop_pause()  # kolejny Ocalony – piasek dalej stoi do następnego otwarcia
	state = St.HIDDEN
	visible = false
	_t = 0.0
	_wait = 0.0
	_clear_scrolls()
	if lever != null and grid != null:
		lever.busy = grid.busy() or (bonus != null and bonus.state != ReelBonus.St.IDLE)


func _unhandled_key_input(e: InputEvent) -> void:
	if state != St.OPEN:
		return
	var k := e as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	var i := [KEY_1, KEY_2, KEY_3].find(k.keycode)
	if i >= 0 and i < _scrolls.size():
		get_viewport().set_input_as_handled()
		_scrolls[i].press()


# --- układ i przenikanie ---

func field_rect() -> Rect2:
	var vp := get_viewport_rect().size
	return Rect2(0, 0, maxf(0.0, vp.x - float(SidePanelJ4.frame_width())), vp.y)


func _animate() -> void:
	var f := field_rect()
	size = get_viewport_rect().size
	_dim.position = f.position
	_dim.size = f.size
	var top := roundf((f.size.y - 1080.0) * 0.5)  # kadr 1080 na środku wyższego okna
	var cx := roundf(f.position.x + f.size.x * 0.5)
	var n := _scrolls.size()
	for i in n:
		var s := _scrolls[i]
		var x := cx + (float(i) - float(n - 1) * 0.5) * SPACING  # trójka na środku pola gry, równe odstępy
		s.position = Vector2(roundf(x - s.size.x * 0.5), top + SCROLLS_Y)
	var rm := Settings.reduce_motion
	var a := 1.0
	match state:
		St.IN:
			a = clampf(_t / (RM_FADE_S if rm else IN_S), 0.0, 1.0)
		St.OUT:
			a = 1.0 - clampf(_t / (RM_FADE_S if rm else OUT_S), 0.0, 1.0)
	modulate.a = a
	_head.size = Vector2(f.size.x, 0)
	_head.reset_size()
	_head.size.x = f.size.x
	_head.position = Vector2(f.position.x, top + HEAD_Y)
	if not rm and state == St.IN:  # nagłówek opada całymi pikselami
		_head.position.y -= roundf(12.0 * (1.0 - a))
	_dim.queue_redraw()


func _draw_dim() -> void:
	var r := Rect2(Vector2.ZERO, _dim.size)
	_dim.draw_rect(r, Color(Pal.VOID_DEEP, DIM_A))
	for k in 3:  # ciemniejsze pasy przy górnej i dolnej krawędzi (schodki, bez gradientu)
		var h := 18.0
		var c := Color(Pal.VOID_DEEP, 0.12 * float(3 - k))
		_dim.draw_rect(Rect2(0, float(k) * h, r.size.x, h), c)
		_dim.draw_rect(Rect2(0, r.size.y - float(k + 1) * h, r.size.x, h), c)
