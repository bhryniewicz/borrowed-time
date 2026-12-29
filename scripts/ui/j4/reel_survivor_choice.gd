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
var _stuck := false  # zaległy Ocalony bez żadnej dostępnej opcji – okno się nie otwiera, wajcha czynna


func _ready() -> void:
	super()
	name = "ReelSurvivorChoice"
	EventBus.reels_spun.connect(_on_spun)
	EventBus.reels_bonus_spun.connect(_on_spun)  # jeden Ocalony na wielkim bębnie = to samo co linia 3×
	EventBus.life_started.connect(func(_p: Dictionary) -> void: _refresh(true))
	EventBus.life_ended.connect(func(_p: Dictionary) -> void: _close_now())
	EventBus.run_loaded.connect(func(_p: Dictionary) -> void: _refresh(true))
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
	if _pending <= 0 or not Run.is_alive:
		return false
	if grid != null and grid.busy():
		return false
	if GameAPI.overlay() in [Hourglass.PAUSE_PHASE_OFFER, Hourglass.PAUSE_PHASE_REWARD]:
		return false  # najpierw decyzja pętli piętra (PhaseOfferFlow)
	return bonus == null or bonus.state == ReelBonus.St.IDLE


## Zaległy Ocalony bez dostępnej opcji (okno zamknięte, wajcha czynna) – dla testów i sond.
func stuck() -> bool:
	return _stuck


# --- przebieg ---

func _process(delta: float) -> void:
	if state != St.HIDDEN:
		_step(delta)
		if state != St.HIDDEN and lever != null:
			lever.busy = true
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
