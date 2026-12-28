# Sonda „Godziny na kredyt” (Grafik, 22.12.2026): prawdziwa gra (main.tscn) i prawdziwa oferta – sonda tylko
# przyspiesza jej warunki (mało piasku, kolejna fala). Bez zapisu Meta i ustawień.
# Użycie: xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --path . \
#   res://tests/scenes/credit_hour_probe.tscn --write-movie <out>.png --fixed-fps 5 --quit-after 30 -- \
#   [--show=offer|screen|film|expire|leave] [--poor=1] [--hover=1] [--pick=<id>] [--tip=<id>] [--sign=1]
#   [--locale=pl] [--motion=reduced]
#   offer – oferta w Piwnicy (--hover – dymek); screen – od razu gotowy ekran; film – oferta → klik → zjazd druku →
#   kara → pieczątka → powrót; expire – czas oferty mija; leave – wyjście strzałką
#   --sign=1 – klik w strzałkę „Płacę”; --play=1 – zamiast tego klik w WSZYSTKO ALBO NIC (rzut monetą)
#   --result=win|lose – wynik zakładu wymuszony ziarnem strumienia `credit` (_seed_credit), reszta to zwykła gra
#   --blood=<n> – zapas Krwi (np. 300 – stać na karę, nie na przegraną)
#   --warn=go – przy zapasie jak wyżej: w ostrzeżeniu klik w GRAM (bez tego ostrzeżenie czeka)
#   --seal=stamp_staff_seal|stamp_staff_sign|undevil_stamp – inny odcisk działu w polu stempla (CreditHourSeal.STAMPS)
#   --slow=1 – film zaznaczania: najazd, kryształ, zmiana na Krew, stempel
#   --light=1 – chowa Piwnicę pod drukiem (szybszy render filmu); --slow=1 – tempo filmu od gotowego druku
#   --poor=1 – bez Krwi i kryształów (warunki zablokowane)
extends Node

const Calm := preload("res://tests/fixtures/calm.gd")
const MAIN := preload("res://scenes/main/main.tscn")

var _opt: Dictionary = {}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		_opt[a.get_slice("=", 0).trim_prefix("--")] = a.get_slice("=", 1)
	Save.enabled = false
	Settings.persist = false
	if _opt.has("locale"):
		Settings.set_value(&"locale", str(_opt["locale"]))
	Settings.reduce_motion = str(_opt.get("motion", "")) == "reduced"
	if _opt.has("seal"):
		CreditHourSeal.stamp_id = StringName(str(_opt["seal"]))
	add_child(MAIN.instantiate())
	_run.call_deferred()


func _run() -> void:
	Calm.apply()  # w danych gry `credit` nie jest źródłem czasu, więc oferta sama nie przyjdzie
	DB.balance.override("ui.clock_start.enabled", false)
	GameAPI.start_life({"seed": 3})
	if not _opt.has("poor"):
		Run.earn(&"blood", int(_opt.get("blood", 900)), &"probe")
		Run.crystals[&"quartz"] = 1
	if _opt.has("result"):
		_seed_credit(str(_opt["result"]) == "win")
	var show := str(_opt.get("show", "screen"))
	if show in ["film", "expire", "leave"]:
		await _wait(0.8)
	Run.sand_ticks = DB.balance.s_to_ticks(105.0)
	Run.chute.waves = maxi(Run.chute.waves, int(DB.balance.get_value("credit.offer.min_wave", 0)))
	while Run.credit.state != CreditSystem.ST_OFFERED:
		await get_tree().process_frame
	match show:
		"offer":
			await _wait(1.0)
			if _opt.has("hover"):
				_mouse(_offer().get_global_rect().get_center())
		"expire":
			await _wait(1.6)
			Run.credit.timer_ticks = DB.balance.s_to_ticks(4.0)
		"screen":
			GameAPI.decide({"id": "credit_open"})
			await _wait(0.4)
			_screen().skip()
			if _opt.has("light"):
				_hide_behind()
			if _opt.has("slow"):
				await _wait(1.0)
				await _film_pick()
			else:
				await _acts(0.2)
		_:
			await _wait(1.0)
			_mouse(_offer().get_global_rect().get_center())
			await _wait(0.5)
			_click(_offer().get_global_rect().get_center())
			if _opt.has("light"):
				await _wait(0.1)
				_hide_behind()
			await _wait(1.4)
			if show == "leave":
				_click(_screen()._next.get_global_rect().get_center())
				return
			for i in 3:
				_mouse(_screen().form.terms[2 - i].get_global_rect().get_center())
				await _wait(0.45)
			_opt["pick"] = "blood"
			_opt["sign"] = "1"
			await _acts(0.7)


func _acts(gap: float) -> void:
	var f := _screen().form
	for t in f.terms:
		if t.id() == str(_opt.get("pick", "")):
			_click(t.get_global_rect().get_center())
			await _wait(gap)
	for t in f.terms:
		if t.id() == str(_opt.get("tip", "")):
			_mouse(t.get_global_rect().get_center())
	var play := str(_opt.get("play", "")) == "1"
	if not play and not _opt.has("sign"):
		return
	var at := ((f._gamble if play else f._pay) as Control).get_global_rect().get_center()
	_mouse(at)
	await _wait(gap)
	_click(at)
	if str(_opt.get("warn", "")) != "go":
		return
	await _wait(1.4)
	var warning := _screen().warning
	_mouse(warning.go.get_global_rect().get_center())
	await _wait(0.5)
	_click(warning.go.get_global_rect().get_center())


## Piwnica pod drukiem jest zasłonięta – na czas ekranu nie trzeba jej rysować.
func _hide_behind() -> void:
	var hidden: Array[Node] = []
	var n: Node = _screen()
	while n.get_parent() != null and n.get_parent() != self:
		for s in n.get_parent().get_children():
			if s != n and (s is CanvasItem or s is CanvasLayer) and bool(s.get("visible")):
				s.set("visible", false)
				hidden.append(s)
		n = n.get_parent()
	EventBus.screen_closed.connect(func(_p: Dictionary) -> void:
		for h in hidden:
			h.set("visible", true), CONNECT_ONE_SHOT)


## Film druku: wskazanie kar, zaznaczenie, zmiana zdania, stempel.
func _film_pick() -> void:
	var f := _screen().form
	for i in 2:
		_mouse(f.terms[2 - i].get_global_rect().get_center())
		await _wait(0.35)
	_click(f.terms[1].get_global_rect().get_center())
	await _wait(0.8)
	_mouse(f.terms[0].get_global_rect().get_center())
	await _wait(0.35)
	_opt["pick"] = "blood"
	_opt["sign"] = "1"
	await _acts(0.8)


## Ziarno strumienia kredytu, przy którym najbliższy rzut o umorzenie da żądany wynik.
func _seed_credit(win: bool) -> void:
	var rng := Rng.stream(CreditSystem.STREAM)
	for i in 1000:
		rng.seed = i
		if (rng.randf() < CreditSystem.waiver_chance()) == win:
			rng.seed = i
			return


func _offer() -> Control:
	return get_tree().root.find_child("CreditOffer", true, false) as Control


func _screen() -> CreditHourScreen:
	return get_tree().get_first_node_in_group(CreditHourScreen.GROUP) as CreditHourScreen


func _mouse(at: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = at
	e.global_position = at
	get_viewport().push_input(e)


func _click(at: Vector2) -> void:
	_mouse(at)
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = at
		e.global_position = at
		get_viewport().push_input(e)


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout
