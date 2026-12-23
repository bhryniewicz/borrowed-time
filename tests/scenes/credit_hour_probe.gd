# Sonda „Godziny na kredyt” (Grafik, 22.12.2026): prawdziwa gra (main.tscn) i prawdziwa oferta – sonda tylko
# przyspiesza jej warunki (mało piasku, kolejna fala). Bez zapisu Meta i ustawień.
# Użycie: xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --path . \
#   res://tests/scenes/credit_hour_probe.tscn --write-movie <out>.png --fixed-fps 5 --quit-after 30 -- \
#   [--show=offer|screen|film|expire|leave] [--poor=1] [--hover=1] [--pick=<id>] [--tip=<id>] [--sign=1]
#   [--locale=pl] [--motion=reduced]
#   offer – oferta w Piwnicy (--hover – dymek); screen – od razu gotowy ekran; film – oferta → klik → malowanie →
#   warunek → podpis → pieczątka → powrót; expire – czas oferty mija; leave – wyjście strzałką
#   --gamble=double|refuse --result=win|lose – PROPOZYCJA klauzuli losowej (bez --gamble druk jak w grze);
#   --play=1 – zaznacz GRAM O UMORZENIE; w `film` sam gra klauzulą. Rozliczenie udaje sonda (_settle).
#   --light=1 – chowa Piwnicę pod drukiem (szybszy render filmu); --slow=1 – tempo filmu od gotowego druku
#   --poor=1 – bez Krwi i kryształów (warunki zablokowane)
extends Node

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
	CreditHourScreen.mock_gamble = StringName(str(_opt.get("gamble", "")))
	CreditHourScreen.mock_win = str(_opt.get("result", "win")) == "win"
	CreditHourScreen.mock_settle = _settle
	add_child(MAIN.instantiate())
	_run.call_deferred()


func _run() -> void:
	GameAPI.start_life({"seed": 3})
	if not _opt.has("poor"):
		Run.earn(&"blood", 900, &"probe")
		Run.crystals[&"quartz"] = 1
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
				await _film_gamble()
			else:
				await _acts(0.2)
		_:
			await _wait(1.8)
			_mouse(_offer().get_global_rect().get_center())
			await _wait(0.9)
			_click(_offer().get_global_rect().get_center())
			await _wait(3.4)
			if show == "leave":
				_click(Vector2(1700, 990))
				return
			if _opt.has("gamble"):
				await _film_gamble()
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
	if _opt.has("play") and f.clause != null:
		_click(f.clause.gamble.get_global_rect().get_center())
		await _wait(gap)
	if _opt.has("sign"):
		_mouse(f.get_global_transform() * Vector2(290, 780))
		await _wait(gap)
		_click(f.get_global_transform() * Vector2(290, 780))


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


## Film klauzuli: (warunek) → GRAM → podpis → losowanie → Piwnica.
func _film_gamble() -> void:
	if str(_opt["gamble"]) == "double":
		_opt["pick"] = "blood"
	_mouse(_screen().form.terms[0].get_global_rect().get_center())
	await _wait(0.5)
	_opt["play"] = "1"
	_opt["sign"] = "1"
	await _acts(0.9)


## Atrapa rozliczenia: prawdziwy kredyt, a sonda oddaje albo dobiera Krew. Odmowa = rezygnacja z oferty.
func _settle(outcome: String, term: String) -> void:
	if outcome == "refuse":
		GameAPI.decide({"id": "credit_close"})
		return
	var before := Run.blood
	GameAPI.decide({"id": "credit_take", "params": {"term": term if term != "" else "blood"}})
	var paid := before - Run.blood
	if outcome == "win":
		Run.earn(&"blood", paid, &"probe")
	else:
		Run.spend(&"blood", paid, &"probe")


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
