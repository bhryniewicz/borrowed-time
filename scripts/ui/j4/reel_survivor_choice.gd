# ReelSurvivorChoice – wybór losu Ocalonego po linii symboli `survivor` na zwykłym automacie (życzenie autora
# 17.12.2026; od 21.12.2026 na drukach UNDEVIL INC. – papirus C, SurvivorForms / SurvivorForm). Scena
# scenes/ui/reel_survivor_choice.tscn; wpina ją SidePanelJ4 (własny CanvasLayer LAYER) i podaje bębny, wajchę
# i maszynę bonusową. Druki = akcje `reels_survivor_pick` z GameAPI.available_actions() (SurvivorOptions.for_reels).
#
# Kiedy: `reels.survivor_pending` > 0 (zdarzenia `reels_spun` / `reels_bonus_spun`, snapshot przy wczytaniu /
# nowym życiu / po wyborze) i automat w spoczynku – po całym pokazie wygranej z okrzykiem (ReelGrid.busy() == false)
# i po powrocie z maszyny bonusowej (ReelBonus.state == IDLE). Ocalony odesłany
# zwykłą trasą (`survivor_routed`, gdy żadna opcja nie jest dostępna) nie zwiększa
# `survivor_pending` – wtedy tylko pokaz linii i okrzyk. Dopóki wybór jest
# otwarty, wajcha zablokowana (logika i tak nie wystawia `pull_lever`, dopóki `survivor_pending` > 0).
# Przed drukami po linii na zwykłym automacie gra ten sam duży pokaz co na wielkim bębnie (ReelBonusPrize.from_line,
# autor 30.12.2026) – raz na pociągnięcie, po pokazach linii; wajcha czeka, klik przeskakuje do wyjścia.
# Piasek stoi tylko na czas decyzji (`Hourglass.PAUSE_REELS_SURVIVOR_ANIM`, decyzja autora 23.12.2026): od otwarcia
# druków do uderzenia stempla; wyjście druków już kosztuje czas. Pauza nie trafia do zapisu życia, po wczytaniu
# z `survivor_pending` > 0 wybór otwiera się znowu i wkłada ją z powrotem.
# Monety i Dusze za Ocalonego lecą ze środka druku do licznika (PhasePaySlip) po wyjściu druków.
# Kilku Ocalonych naraz – po wyborze (i po locie wypłaty) druki wracają dla kolejnego.
# UI tylko czyta stan i woła GameAPI.
class_name ReelSurvivorChoice
extends SurvivorForms

const ACTION := SurvivorOptions.REEL_ACTION
const REOPEN_S := 0.25

var grid: ReelGrid
var lever: ReelLever
var bonus: ReelBonus
var pay: PhasePaySlip  # lot wypłaty do liczników (null – licznik od razu)

var _pending := 0
var _wait := 0.0
var _paused := false
var _gift := {}  # {cur, n, from} – wypłata, która poleci po wyjściu druków
var _line := {}  # pokaz po linii czekający na koniec pociągnięcia (ReelBonusPrize.from_line)
var _pz := -1.0  # s tego pokazu (< 0 – nie gra)
var _stuck := false  # zaległy Ocalony bez żadnej dostępnej opcji – okno się nie otwiera, wajcha czynna


func _ready() -> void:
	super()
	name = "ReelSurvivorChoice"
	EventBus.reels_spun.connect(_on_line)
	EventBus.reels_spun.connect(_on_spun)
	EventBus.reels_bonus_spun.connect(_on_spun)  # jeden Ocalony na wielkim bębnie = to samo co linia 3×
	EventBus.life_started.connect(func(_p: Dictionary) -> void: _drop_and_refresh())
	EventBus.life_ended.connect(func(_p: Dictionary) -> void:
		_drop_show()
		_close_now())
	EventBus.run_loaded.connect(func(_p: Dictionary) -> void: _drop_and_refresh())
	EventBus.reels_survivor_picked.connect(_on_survivor_picked)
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

func _refresh(reset_view := false) -> void:
	var rs: Dictionary = Run.snapshot().get("reels", {}) if Run.is_alive else {}
	_pending = int(rs.get("survivor_pending", 0))
	if not _decided:
		_options = _read_options()
	if reset_view and state != St.HIDDEN and _pending <= 0:
		_close_now()


func _read_options() -> Array[Dictionary]:
	return SurvivorOptions.for_reels(SurvivorBits.actions())


func _sub_text() -> String:
	return super() if _pending <= 1 else tr("UI_REEL_SURVIVOR_SUB_MANY_FMT").format({"n": _pending})


func _on_spun(p: Dictionary) -> void:
	_pending = int(p.get("survivor_pending", _pending))


## `_decided` – wybór z druku; decyzje z boku (boty, sondy) nic nie wysyłają.
func _on_survivor_picked(p: Dictionary) -> void:
	_refresh()
	var i := _options.find_custom(func(o: Dictionary) -> bool: return str(o["key"]) == _picked)
	if not _decided or pay == null or i < 0 or i >= forms().size():
		return
	var cur := str(p.get("currency", ""))
	var n := int(p.get("amount", 0))
	if pay.hold_gift(cur, n):
		var f := forms()[i]
		_gift = {"cur": cur, "n": n, "from": f.get_global_transform_with_canvas() * ChoiceSheet.PIC.get_center()}


func _can_open() -> bool:
	return _pending > 0 and _idle()


## Automat w spoczynku, nic nie zasłania pola gry.
func _idle() -> bool:
	if not Run.is_alive:
		return false
	if grid != null and grid.busy():
		return false
	if GameAPI.overlay() in [Hourglass.PAUSE_PHASE_OFFER, Hourglass.PAUSE_PHASE_REWARD, Hourglass.PAUSE_JACKPOT]:
		return false  # najpierw decyzja pętli piętra albo jackpot (PhaseOfferFlow)
	return bonus == null or bonus.state == ReelBonus.St.IDLE


## Zaległy Ocalony bez dostępnej opcji (okno zamknięte, wajcha czynna) – dla testów i sond.
func stuck() -> bool:
	return _stuck


# --- duży pokaz po linii ---

func _prize() -> ReelBonusPrize:
	return bonus.drum.prize if bonus != null and bonus.drum != null else null


## Wynik pociągnięcia: linia złapanego demona – taśmy pokazu ładują się w tle, póki kręcą się bębny.
func _on_line(p: Dictionary) -> void:
	_drop_show()
	if _prize() == null:
		return
	_line = ReelBonusPrize.from_line(p)
	if not _line.is_empty():
		_prize().prepare(_line)


func _drop_show() -> void:
	if _pz >= 0.0:
		_prize().stop()
	_pz = -1.0
	_line = {}


func _drop_and_refresh() -> void:
	_drop_show()
	_refresh(true)


## Trwa (albo czeka na koniec pociągnięcia) duży pokaz – druki jeszcze nie wchodzą.
func _step_show(delta: float) -> bool:
	if _line.is_empty():
		return false
	if _pz < 0.0:
		if not _idle():
			return true
		_pz = 0.0
		_prize().drum_at = _prize().panel.get_global_transform().affine_inverse() \
			* (grid.get_global_transform() * grid.cell_center(int(_line["cell"])))
		_prize().prepare(_line)  # bonus po drodze mógł podmienić pokaz
	if lever != null:
		lever.busy = true
	_pz = _prize().step(_pz, delta)
	if _pz < _prize().length_s():
		return true
	_drop_show()
	if lever != null and _pending <= 0:
		lever.busy = false
	return false


# --- przebieg ---

func _process(delta: float) -> void:
	if state != St.HIDDEN:
		_step(delta)
		if state != St.HIDDEN and lever != null:
			lever.busy = true
		return
	if _step_show(delta):
		return
	if _pending > 0 and _can_open():
		if pay == null or not pay.gift_flying():
			_wait += delta
		if lever != null and not _stuck:
			lever.busy = true  # wajcha czeka na wybór (pull_lever i tak niedostępne)
		if _wait >= REOPEN_S:
			_open()
		return
	_wait = 0.0
	if _pending <= 0:
		_stuck = false
		_pop_pause()


func _open() -> void:
	_decided = false
	_refresh()
	_wait = 0.0
	_stuck = _pending > 0 and not _options.is_empty() and not SurvivorOptions.any_enabled(_options)
	if _pending <= 0 or _options.is_empty() or _stuck:
		# Same wygaszone opcje: bez okna i bez blokady wajchy – logika odeśle Ocalonego domyślną trasą przy
		# następnym spinie; sprawdzamy dalej co REOPEN_S (opcja może się zwolnić).
		if _stuck and lever != null:
			lever.busy = false
		return
	_push_pause()
	_show_forms()


func _after_decide(_ok: bool) -> void:
	_pop_pause()
	_refresh()


func _after_close() -> void:
	_pop_pause()
	if not _gift.is_empty():
		pay.send_gift(_gift["cur"], _gift["n"], _gift["from"])
		_gift = {}
	_wait = 0.0
	if lever != null and grid != null:
		lever.busy = grid.busy() or (bonus != null and bonus.state != ReelBonus.St.IDLE)
