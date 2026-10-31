# Globalne sygnaly. Systemy emituja, UI slucha. Kontrakt: docs/mechaniki/API.md.
extends Node

@warning_ignore_start("unused_signal")
# --- Klepsydra (M1) ---
signal sand_changed(sand: float)
signal pause_changed(paused: bool)
signal alarm_started
signal alarm_ended
signal life_ended
## Zmiana rejestru mnoznikow tempa (add/remove/wygasniecie/start_life); mult = Hourglass.time_mult() po zmianie (Q-031).
signal time_mult_changed(mult: float)
## Po pelnej sekwencji nowego zycia (LifeSystem.start_new_life, Q-006); takze raz po starcie gry.
signal life_started

# --- Zasoby (M2, Q-003) ---
signal souls_changed(souls: int)
signal blood_changed(blood: int)
signal scars_changed(scars: int)
## Krew wydana przez Run.spend_blood (Q-044); blood_changed leci osobno (setter). reason np. &"hinder", &"envelope".
signal blood_spent(amount: int, reason: StringName)
signal parts_changed

# --- Gniazda i pulapki (M2) ---
signal nest_changed(nest_id: int)
signal trap_built(nest_id: int, schematic_id: StringName)
signal trap_broken(nest_id: int)
signal trap_dismantled(nest_id: int, refund: Dictionary)
signal build_opened(nest_id: int)
signal build_closed

# --- Ofiary (M2+) ---
signal queue_changed
signal victim_died(victim_id: StringName, nest_id: int)
## Proba: ofiara przezyla (Ocalaly juz dodany przez ConversionSystem).
signal victim_survived(victim_id: StringName, nest_id: int)

# --- Proba (M3) ---
## Okno Proby otwarte (pauza &"trial" juz na stosie) / zamkniete.
signal trial_opened(nest_id: int)
signal trial_closed(nest_id: int)
## HELP / HINDER zmienil szanse (czytaj ResolveSystem.trial_chance).
signal trial_changed(nest_id: int)
## Wynik Proby (po victim_died / victim_survived). chance = szansa, z ktora rzucono.
signal trial_resolved(nest_id: int, victim_id: StringName, survived: bool, chance: float)

# --- Ocaleni i pomocnicy (M3) ---
signal survivor_added(survivor_id: StringName)
signal conversion_progressed(survivor_id: StringName, progress: int, required: int)
signal helper_joined(survivor_id: StringName, helper_id: StringName)
## Okno wyboru klasy Kat/Spowiednik (pauza &"convert" juz na stosie / juz zdjeta).
signal class_choice_opened(survivor_id: StringName)
signal class_choice_closed

# --- Demon (M2+) ---
signal soul_sold(sand_gained: float)
## Nastroj demona -1 (HUNGRY) .. +1 (INTRIGUED).
signal demon_mood_changed(mood: float)
## Kwestia demona do dymka: UI pokazuje tr(line_key).
signal demon_spoke(line_key: String)

# --- Koperty i Karty Losu (M4) ---
## Koperta otwarta (pauza &"envelope" juz na stosie); card_count kart czeka na odkrycie.
signal envelope_opened(envelope_id: StringName, card_count: int)
## Koperta zamknieta (pauza zdjeta): close(), koniec zycia, nowe zycie.
signal envelope_closed(envelope_id: StringName)
## Karta odkryta (index w kopercie), juz w Kronice; efekt / reka zaraz po tym sygnale.
signal card_drawn(card_id: StringName, index: int)
## Karta na reke przy pelnej rece – przepada (zostaje w Kronice).
signal card_lost(card_id: StringName)
signal card_used(card_id: StringName, slot: int)
signal card_discarded(card_id: StringName, slot: int)
## Zmiana Run.hand (dodanie, uzycie, odrzucenie, reset).
signal hand_changed
## Nowa karta w Kronice (Meta.chronicle).
signal chronicle_changed(card_id: StringName)
signal schematic_unlocked(schematic_id: StringName)
signal key_unlocked(key_id: StringName)
## Pakt NextTrialForceKill: ile Prob jeszcze skonczy sie smiercia (Run.forced_trial_kills).
signal pact_changed(forced_trial_kills: int)

# --- Miedzy zyciami (M5, docs/mechaniki/between_lives.md) ---
## Rozliczenie zycia gotowe (raz na zycie, po life_ended). summary = LifeSystem.last_settlement.
signal life_settled(summary: Dictionary)
## Kupiono perk (Blizny juz odjete, Meta.perks dopisane, zapis zrobiony). Dziala od nastepnego zycia.
signal perk_bought(perk_id: StringName)
## Kazde przypisanie Meta.years.
signal years_changed(years: int)
## Meta wczytana z pliku (Save.load_game) albo wyzerowana (Save.debug_reset).
signal meta_loaded

# --- Pomocnicy i automatyzacja (M6, docs/mechaniki/helpers.md, automation.md) ---
## Moment uderzenia pulapki (smierc ofiary: Wyrok albo Proba), tuz przed victim_died – punkt pod animacje (Q-009).
signal trap_hit(nest_id: int)
## Pomocnik wykonal akcje: action = &"pull" (dzwignia Wyroku), &"admit" (ofiara do Proby), &"convert" (rozmowa).
signal helper_acted(helper_id: StringName, action: StringName, nest_id: int)
## Stan pomocnika: &"working" albo &"idle" (brak srodkow na utrzymanie, D-053).
signal helper_state_changed(helper_id: StringName, state: StringName)
## Zaplacono utrzymanie: kind = &"blood" (Kat) albo &"sand" (Spowiednik).
signal upkeep_paid(kind: StringName, amount: float)
## Nierownowaga pomocnikow: &"" (brak), &"bored" (za duzo Katow), &"angry" (za duzo Spowiednikow).
signal imbalance_changed(state: StringName)
## Etap automatyzacji (4..7) dostepny od tego zycia (emitowany przy starcie zycia dla nowych etapow).
signal automation_unlocked(stage: int)
signal trap_repaired(nest_id: int)
## Warsztat wyrobil czesc (Krew juz odjeta).
signal part_crafted(part_id: StringName)
## Zsyp demona zrzucil czesci (juz w Run.parts).
signal chute_dropped(part_id: StringName, count: int)
## Zmiana celu Konstruktora dla gniazda (&"" = brak celu).
signal auto_build_changed(nest_id: int, schematic_id: StringName)
## Gracz wlaczyl/wylaczyl Warsztat (AutomationSystem.set_workshop_enabled; tylko przy faktycznej zmianie).
signal workshop_toggled(enabled: bool)

# --- Hazard (M7, docs/mechaniki/gamble.md) ---
## Okno hazardu otwarte (pauza &"gamble" juz na stosie). kind: &"roulette", &"demon_game", &"last_chance"
## (Zaklad o Probe zyje w oknie Proby). context np. {"nest_id": int}.
signal gamble_opened(kind: StringName, context: Dictionary)
## Okno hazardu zamkniete (piasek rozliczony, pauza zdjeta).
signal gamble_closed(kind: StringName)
## Stawka przyjeta: kind jw. albo &"trial_bet"; option = naboje / strona / nagroda; chance i mult = liczby z UI.
signal bet_placed(kind: StringName, stake: float, option: Variant, chance: float, mult: float)
## Wynik rzutu (przed rozliczeniem piasku). outcome: docs/mechaniki/API.md (M7).
signal bet_resolved(kind: StringName, won: bool, outcome: Dictionary)
## Odbicie: przegrana zabrala tyle s piasku (rozliczenie przy zamknieciu okna).
signal backfire(amount: float)
## Ruletka: ofiara odeszla wolna (przezyla Ruletke – nie zostaje Ocalalym).
signal victim_released(victim_id: StringName, nest_id: int)
## Trzy Fiolki: ofiara wypila fiolke nr step (1..), alive = przezyla.
signal vial_drunk(nest_id: int, step: int, alive: bool)
## Zaklad o Probe postawiony / wycofany (HELP i HINDER zablokowane / odblokowane).
signal trial_bet_changed(nest_id: int)
## Gra z Demonem: oferta czeka expires_s s czasu gry; expired = przepadla bez gry.
signal demon_game_offered(expires_s: float)
signal demon_game_expired
## Ostatnia Szansa: dostepna (alarm, nieuzyta) albo juz nie.
signal last_chance_available(available: bool)
## Ostatnia Szansa rozstrzygnieta: reward = &"scars" albo &"sand".
signal last_chance_used(won: bool, reward: StringName)
## Koperta-hazard: odkryta karta czeka na PRZYJMIJ / PRZELOSUJ (efekt jeszcze nie dzialal).
signal envelope_card_pending(card_id: StringName, redraws_left: int)
## Przelosowanie Czarnej Koperty zuzyte; left = ile zostalo w tym zyciu.
signal black_redraw_used(left: int)

# --- Klucze, pomieszczenia, Pokoj Ofiary (M8, docs/mechaniki/rooms.md) ---
## Oddano czesc ciala (piasek juz dodany, kara juz w Run). sand = s piasku z tej ofiary.
signal part_sacrificed(part_id: StringName, sand: float)
## Zmiana listy oddanych czesci (oddanie albo nowe zycie) – plakietki kar w HUD.
signal sacrifice_changed
## Okno Pokoju Ofiary otwarte (pauza &"sacrifice" na stosie) / zamkniete.
signal sacrifice_room_toggled(open: bool)
# --- Szlif: przeplyw gry, samouczki (M9, docs/mechaniki/game_flow.md, tutorial.md) ---
## Zmiana stanu przeplywu (GameFlow): &"menu" / &"intro" / &"life" / &"between_lives". UI zmienia scene na ten sygnal.
signal flow_state_changed(state: StringName)
## Zycie porzucone (wyjscie do menu w trakcie zycia, P-057): bez life_ended, bez Blizn.
signal life_abandoned
## Menu pauzy w zyciu otwarte (pauza &"menu" na stosie) / zamkniete – takze samo przez GameFlow
## (quit_to_menu, life_ended, life_abandoned). UI chowa menu na open == false.
signal pause_menu_toggled(open: bool)
## Dymek samouczka do pokazania (TutorialSystem; pauza &"tutorial", gdy trwa zycie). Zamyka TutorialSystem.dismiss().
signal tutorial_shown(tutorial_id: StringName, text_key: String)
## Dymek zamkniety (dismiss / skip_all / porzucenie zycia).
signal tutorial_closed(tutorial_id: StringName)
@warning_ignore_restore("unused_signal")
