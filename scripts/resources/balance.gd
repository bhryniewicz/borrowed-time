# Rejestr statow (D-005). Kazde pole = stat z zakresem @export_range.
# Wartosc efektywna liczy Run.stat(): (baza + suma add) * iloczyn mult, przycieta do zakresu.
# Opis pol: docs/mechaniki/STATY.md. Instancja: res://data/balance.tres (nigdy nie zapisuj do niej w grze).
class_name Balance
extends Resource

# --- Klepsydra (M1) ---
@export_range(1.0, 3600.0) var start_sand: float = 180.0          # s piasku na starcie zycia, ROBOCZE
@export_range(0.0, 10.0) var sand_rate: float = 1.0               # s piasku na s gry, ROBOCZE
@export_range(0.0, 600.0) var alarm_threshold: float = 30.0       # alarm ponizej tylu s, ROBOCZE
@export_range(0.0, 1.0) var time_mult_min: float = 0.0            # dolna granica iloczynu mnoznikow czasowych, ROBOCZE
@export_range(1.0, 10.0) var time_mult_max: float = 3.0           # gorna granica iloczynu mnoznikow czasowych, ROBOCZE
@export_range(1.0, 600.0) var debug_sand_step: float = 60.0       # F1/F2 w buildzie debug (nie perkowac)

# --- Gniazda, pulapki, ofiary, sklep demona (M2) ---
@export_range(1.0, 9.0, 1.0) var start_nests: float = 1.0         # odblokowane gniazda na starcie zycia, ROBOCZE
@export_range(1.0, 9.0, 1.0) var nest_slots: float = 4.0          # wszystkie gniazda w piwnicy (odblokowane + zablokowane), ROBOCZE
@export_range(1.0, 10.0, 1.0) var queue_size: float = 1.0         # miejsca w kolejce przy drzwiach, ROBOCZE
@export_range(1.0, 600.0) var victim_interval_s: float = 20.0     # s czasu gry miedzy ofiarami (stoi w pauzie i przy pelnej kolejce), ROBOCZE
@export_range(0.0, 600.0) var soul_sand_value: float = 40.0       # s piasku za sprzedana Dusze (SELL A SOUL), ROBOCZE
@export_range(0.0, 1.0) var refund_ratio: float = 0.5             # zwrot czesci przy rozbiorce: floori(ilosc * ratio), ROBOCZE
@export_range(0.0, 50.0, 1.0) var trap_durability_bonus: float = 0.0  # + uzyc kazdej pulapki, ROBOCZE

# --- Proba, nawrocenie, nastroj demona (M3) ---
@export_range(0.0, 0.5) var trial_help_bonus: float = 0.15        # + szansy przezycia za jedno HELP, ROBOCZE
@export_range(0.0, 600.0) var trial_help_cost_s: float = 20.0     # s piasku za jedno HELP, ROBOCZE
@export_range(0.0, 0.5) var trial_hinder_bonus: float = 0.15      # - szansy przezycia za jedno HINDER, ROBOCZE
@export_range(0.0, 100.0, 1.0) var trial_hinder_cost_blood: float = 5.0  # Krew za jedno HINDER, ROBOCZE
@export_range(0.0, 0.5) var trial_chance_min: float = 0.05        # dolna granica szansy przezycia, ROBOCZE
@export_range(0.5, 1.0) var trial_chance_max: float = 0.95        # gorna granica szansy przezycia, ROBOCZE
@export_range(1.0, 10.0, 1.0) var conversion_steps: float = 3.0   # kroki paska nawrocenia Ocalalego, ROBOCZE
@export_range(0.0, 600.0) var conversion_step_cost_s: float = 15.0  # s piasku za jedna rozmowe (krok nawrocenia), ROBOCZE
@export_range(0.0, 10.0, 1.0) var helper_slots: float = 2.0       # miejsca na pomocnikow (HELPERS x / n), ROBOCZE
@export_range(0.0, 1.0) var mood_step: float = 0.1                # przesuniecie nastroju demona za zabicie / ocalenie, ROBOCZE

# --- Koperty i Karty Losu (M4) ---
@export_range(1.0, 10.0, 1.0) var hand_size: float = 3.0          # sloty reki na Karty Losu, ROBOCZE
@export_range(0.1, 5.0) var envelope_cost_mult: float = 1.0       # mnoznik ceny Kopert (Krew w gore do calych), ROBOCZE
@export_range(1.0, 7.0, 1.0) var card_rare_threshold: float = 4.0 # od tej rzadkosci zapowiedz „rzadka karta”, ROBOCZE

# --- Miedzy zyciami: Blizny, Lata (M5, docs/mechaniki/between_lives.md) ---
@export_range(0.0, 100.0) var scars_per_minute: float = 2.0       # Blizny za minute przezytego czasu (piasek plynie), ROBOCZE
@export_range(0.0, 100.0, 1.0) var scars_min_per_life: float = 1.0  # minimum Blizn z kazdego zycia, ROBOCZE
@export_range(0.0, 100.0, 1.0) var scar_bonus_first_convert: float = 3.0  # premia: pierwszy nawrocony w tym zyciu, ROBOCZE
@export_range(0.0, 100.0, 1.0) var scar_bonus_flawless: float = 2.0  # premia: zadna pulapka sie nie zepsula (min. 1 ofiara), ROBOCZE
@export_range(0.0, 100.0, 1.0) var years_per_life: float = 1.0    # Lata za kazde zakonczone zycie, ROBOCZE
@export_range(0.0, 10.0) var years_per_minute: float = 0.25       # + floor(minuty * to) Lat, ROBOCZE
@export_range(0.0, 6.0, 1.0) var sin_preview_count: float = 0.0   # ile nadchodzacych ofiar pokazuje grzech (VictimSystem.upcoming_sins), ROBOCZE
@export_range(0.0, 5.0, 1.0) var helpers_kept: float = 0.0        # pomocnicy przechodzacy do nastepnego zycia, ROBOCZE
@export_range(0.0, 2.0) var curse_weight_mult: float = 1.0        # waga Przeklenstw wewnatrz rzadkosci przy losowaniu karty, ROBOCZE
@export_range(0.1, 2.0) var build_cost_mult: float = 1.0          # mnoznik kosztu budowy w piasku, ROBOCZE

# --- Pomocnicy (M6, docs/mechaniki/helpers.md) ---
@export_range(0.1, 60.0) var executioner_action_s: float = 1.5    # s czasu gry miedzy akcjami Kata (dzwignia Wyroku), ROBOCZE
@export_range(0.1, 60.0) var confessor_action_s: float = 4.0      # s czasu gry miedzy akcjami Spowiednika (wprowadzenie / rozmowa), ROBOCZE
@export_range(0.0, 0.5) var confessor_survival_bonus: float = 0.1  # + szansy przezycia Proby prowadzonej przez Spowiednika, ROBOCZE
@export_range(0.0, 3.0) var helper_upkeep_mult: float = 1.0       # mnoznik utrzymania pomocnikow (HelperDef.upkeep_per_min), ROBOCZE
@export_range(0.0, 10.0, 1.0) var imbalance_threshold: float = 2.0  # o ile pomocnikow jedna klasa moze przewyzszac druga bez kary, ROBOCZE
@export_range(0.1, 1.0) var imbalance_bored_soul_mult: float = 0.75  # znudzony demon (za duzo Katow): soul_sand_value x to, ROBOCZE
@export_range(1.0, 3.0) var imbalance_angry_curse_mult: float = 1.5  # rozzloszczony demon (za duzo Spowiednikow): curse_weight_mult x to, ROBOCZE

# --- Automatyzacja i czesci (M6, docs/mechaniki/automation.md) ---
@export_range(0.0, 1.0, 1.0) var automation_repair: float = 0.0   # etap 4 Mechanik (1 = odblokowany, perk add 1), ROBOCZE
@export_range(0.0, 1.0, 1.0) var automation_build: float = 0.0    # etap 6 Konstruktor, ROBOCZE
@export_range(0.0, 1.0, 1.0) var automation_queue: float = 0.0    # etap 7 Kolejka, ROBOCZE
@export_range(0.0, 1.0) var repair_parts_ratio: float = 0.5       # naprawa: floori(czesci schematu * to) na czesc, ROBOCZE
@export_range(0.0, 2.0) var repair_sand_ratio: float = 0.5        # naprawa: koszt budowy (build_cost) * to w s piasku, ROBOCZE
@export_range(1.0, 600.0) var workshop_craft_s: float = 30.0      # s czasu gry miedzy wyrobami Warsztatu, ROBOCZE
@export_range(1.0, 3600.0) var chute_interval_s: float = 450.0    # s czasu gry miedzy zrzutami zsypu demona, ROBOCZE
@export_range(0.0, 10.0, 1.0) var chute_parts: float = 1.0        # czesci w jednym zrzucie zsypu, ROBOCZE

@export_range(1.0, 10.0, 1.0) var upkeep_unit: float = 1.0      # Q-045: jednostka platnosci utrzymania (Krew / s piasku), ROBOCZE

# --- Hazard (M7, docs/mechaniki/gamble.md) ---
@export_range(0.01, 0.3) var roulette_edge: float = 0.05          # marza demona w Ruletce (mnoznik = uczciwy x (1 - to)), ROBOCZE
@export_range(0.01, 0.3) var trial_bet_edge: float = 0.05         # marza w Zakladzie o Probe, ROBOCZE
@export_range(0.01, 0.5) var demon_game_edge: float = 0.1         # marza w Grze z Demonem, ROBOCZE
@export_range(1.0, 600.0, 1.0) var gamble_stake_min: float = 10.0  # minimalna stawka w s (albo caly piasek, gdy mniej), ROBOCZE
@export_range(0.1, 1.0) var gamble_stake_max_ratio: float = 1.0   # maks. stawka = floor(piasek x to); 1.0 = stawka moze zabic (D-065), ROBOCZE
@export_range(1.0, 60.0, 1.0) var gamble_stake_step: float = 5.0  # krok stawki w UI (-/+), ROBOCZE
@export_range(0.0, 3.0, 1.0) var black_redraws: float = 0.0       # przelosowania Czarnej Koperty na zycie (perk second_draw +1), ROBOCZE
@export_range(0.5, 10.0) var black_redraw_cost_ratio: float = 1.5  # koszt przelosowania = to x cena Czarnej (min.; podloga uczciwosci w EnvelopeSystem.redraw_cost), ROBOCZE
@export_range(0.01, 0.3) var black_redraw_edge: float = 0.05      # marza Czarnej z przelosowaniem: EV (strategia optymalna) <= (1 - to) x cena, ROBOCZE
@export_range(1.0, 600.0) var demon_game_interval_s: float = 60.0  # s czasu gry miedzy rzutami na oferte Gry z Demonem, ROBOCZE
@export_range(0.0, 1.0) var demon_game_chance: float = 0.35       # szansa oferty w jednym rzucie, ROBOCZE
@export_range(1.0, 120.0) var demon_game_offer_s: float = 15.0    # s czasu gry, przez ile oferta czeka na gracza, ROBOCZE
@export_range(0.0, 600.0) var demon_game_min_life_s: float = 45.0  # oferty dopiero po tylu s zycia, ROBOCZE
@export_range(0.0, 10.0, 1.0) var demon_game_per_life: float = 2.0  # maks. ofert na zycie, ROBOCZE
@export_range(0.05, 0.33) var last_chance_win_chance: float = 0.3  # Ostatnia Szansa: szansa wygranej (uczciwie 1/3 przy x2 / x0.5), ROBOCZE
@export_range(1.0, 3.0) var last_chance_win_scar_mult: float = 2.0  # wygrana (Blizny): Blizny zycia x to, ROBOCZE
@export_range(0.0, 1.0) var last_chance_loss_scar_mult: float = 0.5  # przegrana: Blizny zycia x to, ROBOCZE
@export_range(0.0, 1800.0) var last_chance_win_sand: float = 300.0  # wygrana (czas): + s piasku, ROBOCZE

# --- Pokoj Ofiary (M8, docs/mechaniki/rooms.md) ---
## piasek = SacrificeDef.sand_ratio * start_sand * (sacrifice_sand_mult + sacrifice_sand_per_part * czesci juz oddane)
@export_range(0.1, 3.0) var sacrifice_sand_mult: float = 1.0      # mnoznik piasku z Pokoju Ofiary, ROBOCZE
@export_range(0.0, 1.0) var sacrifice_sand_per_part: float = 0.0  # + do mnoznika za kazda czesc oddana wczesniej w tym zyciu (perk), ROBOCZE

# --- Poza statami (bez @export_range, nie da sie ich perkowac przez Run.stat) ---
@export var start_parts: Dictionary[StringName, int] = {&"chain": 4, &"rusty_spring": 1, &"wire": 2}  # czesci na starcie zycia, ROBOCZE

# --- Zaplecze na kolejne kamienie (jeszcze nieuzywane) ---
@export_range(1.0, 5.0) var scar_mult: float = 1.0                # M5: mnoznik Blizn z czasu (perki), baza 1.0, ROBOCZE
@export_range(0.0, 2.0) var sin_match_blood: float = 0.5          # M3: Krew x (1 + to) przy SIN MATCH (TrapDef BLOOD), ROBOCZE
@export_range(0.0, 0.5) var sin_match_survival: float = 0.2       # M3: + szansy przezycia przy SIN MATCH (TrapDef SURVIVAL), ROBOCZE
@export_range(1.0, 1000.0, 1.0) var years_goal: float = 100.0     # M5: cel misji (Lata), ROBOCZE


## Staty, ktorych perki nie moga zmieniac (PerkDef._validate odrzuca). Opis: docs/mechaniki/STATY.md.
const NON_PERKABLE: Array[StringName] = [
	&"debug_sand_step", &"time_mult_min", &"time_mult_max", &"trial_chance_min", &"trial_chance_max",
	&"mood_step", &"card_rare_threshold", &"years_goal", &"years_per_life", &"years_per_minute", &"nest_slots",
	&"imbalance_bored_soul_mult", &"imbalance_angry_curse_mult",
	&"upkeep_unit", &"gamble_stake_max_ratio", &"gamble_stake_step", &"last_chance_win_scar_mult",
	&"last_chance_loss_scar_mult",
]


## Zakresy statow z @export_range: {nazwa: Vector2(min, max)}.
func stat_ranges() -> Dictionary:
	var out := {}
	for p in get_property_list():
		if not (p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE):
			continue
		if p.hint != PROPERTY_HINT_RANGE:
			continue
		var parts := String(p.hint_string).split(",")
		if parts.size() < 2:
			continue
		out[StringName(p.name)] = Vector2(float(parts[0]), float(parts[1]))
	return out


func _validate() -> PackedStringArray:
	var out := PackedStringArray()
	var ranges := stat_ranges()
	for name: StringName in ranges:
		var r: Vector2 = ranges[name]
		var v := float(get(name))
		if v < r.x or v > r.y:
			out.append("%s = %s poza zakresem [%s, %s]" % [name, v, r.x, r.y])
	if alarm_threshold >= start_sand:
		out.append("UWAGA: alarm_threshold >= start_sand – alarm od pierwszej sekundy")
	if time_mult_min > 1.0 or time_mult_max < 1.0:
		out.append("zakres mnoznikow czasowych musi zawierac 1.0")
	if trial_chance_min >= trial_chance_max:
		out.append("trial_chance_min (%s) >= trial_chance_max (%s)" % [trial_chance_min, trial_chance_max])
	if start_nests > nest_slots:
		out.append("start_nests (%s) > nest_slots (%s)" % [start_nests, nest_slots])
	if last_chance_win_chance * last_chance_win_scar_mult + (1.0 - last_chance_win_chance) * last_chance_loss_scar_mult > 1.0 + 0.000001:
		out.append("Ostatnia Szansa: EV Blizn > 1 (D-065: demon nie daje przewagi graczowi)")
	for part_id: StringName in start_parts:
		if int(start_parts[part_id]) < 0:
			out.append("start_parts['%s'] < 0" % part_id)
		if not ResourceLoader.exists("res://data/parts/%s.tres" % part_id):
			out.append("start_parts: czesc '%s' nie istnieje w data/parts/" % part_id)
	return out
