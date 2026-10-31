# Ofiary przy drzwiach (autoload VictimSystem): przychodzenie co victim_interval_s, kolejka,
# wprowadzanie do Gniazda. Specyfikacja: docs/mechaniki/trap_verdict.md.
# Ofiara = {"id": &"victim_<n>", "look": int, "def": StringName (VictimDef.id), "sin": StringName (SinDef.id)}.
# M3 (trap_trial.md): typ (VictimDef) i grzech (SinDef) losowane Rng wg spawn_weight z data/victims, data/sins.
extends Node

## Liczba wygladow ofiary w M2: 0 = twarz (victim), 1 = maska (victimMask), 2 = worek (victimBag).
const LOOKS := 3

## s czasu gry od ostatniej ofiary (liczone tylko, gdy piasek plynie i kolejka ma miejsce).
var spawn_timer: float = 0.0
## M5: ofiary wylosowane z wyprzedzeniem (bez id) – podglad grzechow (stat sin_preview_count). Pusta przy 0.
var _upcoming: Array[Dictionary] = []


func _ready() -> void:
	start_life()


func _process(delta: float) -> void:
	if Hourglass.is_paused() or Hourglass.is_life_over():
		return
	tick(delta)


## Nowe zycie: zeruje licznik i od razu wysyla pierwsza ofiare (Run.reset_life() wczesniej).
func start_life() -> void:
	spawn_timer = 0.0
	_upcoming.clear()
	spawn_victim()
	_fill_upcoming()


## Odlicza przychodzenie ofiar. Przy pelnej kolejce licznik stoi na 0.
func tick(delta: float) -> void:
	if is_queue_full():
		spawn_timer = 0.0
		return
	spawn_timer += delta
	var interval := Run.stat(&"victim_interval_s")
	if spawn_timer >= interval:
		spawn_timer -= interval
		spawn_victim()


func queue_capacity() -> int:
	return int(Run.stat(&"queue_size"))


func is_queue_full() -> bool:
	return Run.queue.size() >= queue_capacity()


## Sekundy do nastepnej ofiary (0 przy pelnej kolejce – czeka na miejsce).
func time_to_next() -> float:
	if is_queue_full():
		return 0.0
	return maxf(Run.stat(&"victim_interval_s") - spawn_timer, 0.0)


## Dodaje ofiare na koniec kolejki (false przy pelnej). Typ i grzech losowane przez Rng (wagi z danych).
func spawn_victim() -> bool:
	if is_queue_full():
		return false
	Run.victim_counter += 1
	var id := StringName("victim_%d" % Run.victim_counter)
	var v: Dictionary
	if _upcoming.is_empty():
		v = make_victim(id)
	else:
		v = _upcoming.pop_front()
		v.id = id
	Run.queue.append(v)
	_fill_upcoming()
	Events.queue_changed.emit()
	return true


## M5: grzechy nastepnych ofiar (jeszcze przed drzwiami), dlugosc = Run.stat(sin_preview_count).
## Kolejnosc = kolejnosc przyjscia. Pusta tablica bez perka podgladu.
func upcoming_sins() -> Array[StringName]:
	var out: Array[StringName] = []
	for i in mini(int(Run.stat(&"sin_preview_count")), _upcoming.size()):
		out.append(_upcoming[i].get("sin", &""))
	return out


# Dolosowuje kolejke podgladu do sin_preview_count (zawsze w tych samych miejscach -> deterministycznie z seedem).
func _fill_upcoming() -> void:
	var n := int(Run.stat(&"sin_preview_count"))
	while _upcoming.size() < n:
		_upcoming.append(make_victim(&""))


## Nowa ofiara o danym id: VictimDef i SinDef wg spawn_weight (Rng). Brak danych -> wyglad 0..LOOKS-1, sin &"".
func make_victim(victim_id: StringName) -> Dictionary:
	var v := {"id": victim_id, "look": 0, "def": &"", "sin": &""}
	var vdef := _pick(DB.all(&"victims")) as VictimDef
	if vdef != null:
		v.def = vdef.id
		v.look = vdef.look
	else:
		v.look = Rng.randi_range(0, LOOKS - 1)
	var sdef := _pick(DB.all(&"sins")) as SinDef
	if sdef != null:
		v.sin = sdef.id
	return v


## Losuje zasob wg pola spawn_weight (null przy pustej liscie / zerowych wagach).
func _pick(defs: Array) -> Resource:
	var weights: Array = []
	for d in defs:
		weights.append(float(d.get("spawn_weight")))
	var i := Rng.pick_weighted(weights)
	return defs[i] if i >= 0 else null


## VictimDef ofiary (slownik z Run.queue / NestState.victim) albo null.
func victim_def(victim: Dictionary) -> VictimDef:
	return DB.get_def(&"victims", victim.get("def", &"")) as VictimDef


## SinDef ofiary albo null.
func sin_def(victim: Dictionary) -> SinDef:
	return DB.get_def(&"sins", victim.get("sin", &"")) as SinDef


## Czy ofiare z kolejki (indeks) da sie wprowadzic do gniazda.
func can_admit(nest_id: int, queue_index: int = 0) -> bool:
	var n := Run.nest(nest_id)
	return n != null and n.can_admit() and queue_index >= 0 and queue_index < Run.queue.size()


## Wprowadza ofiare z kolejki do gniazda ze sprawna, pusta pulapka. false = bez zmian.
func admit(nest_id: int, queue_index: int = 0) -> bool:
	if not can_admit(nest_id, queue_index):
		return false
	var v: Dictionary = Run.queue[queue_index]
	Run.queue.remove_at(queue_index)
	Run.nest(nest_id).victim = v
	Events.queue_changed.emit()
	Events.nest_changed.emit(nest_id)
	return true


## Gniazda, do ktorych mozna teraz wprowadzic ofiare (rosnaco po id).
func admittable_nests() -> Array[int]:
	var out: Array[int] = []
	for n in Run.nests:
		if n.can_admit():
			out.append(n.id)
	return out


## Klik w ofiare (Q1 B): wprowadza do jedynego wolnego gniazda. Zwraca nest_id albo -1
## (brak wolnego gniazda lub kilka do wyboru – wtedy UI prosi o wskazanie gniazda i wola admit()).
func admit_auto(queue_index: int = 0) -> int:
	var free := admittable_nests()
	if free.size() != 1:
		return -1
	return free[0] if admit(free[0], queue_index) else -1
