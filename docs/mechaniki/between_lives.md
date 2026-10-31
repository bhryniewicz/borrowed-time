# Śmierć i Między życiami (`between_lives`)
Status: zaimplementowana (logika; ekran 09 po stronie Grafika – Q-033)
Zakłada: decyzje autora 2026-10-24 do briefu M5 (Q1 A, Q2 A, Q3 A, Q4 A, Q5 debug-klawisz, Q6 P-008 tak), GAMBLE I–II na statach Próby, GAMBLE III i KEYS `coming_soon`.
Źródło: KONCEPT §1 (misja, Lata), §3 (Blizny, wzór), §10 (perki) · STYL §8 „09” · PLAN §1 (`PerkDef`, `LifeSystem`, `Save`), M5 (AC: trzy życia, perki w kolejnym życiu, postęp po restarcie).

## Decyzja gracza
Gracz wybiera, w którą gałąź drzewka włożyć Blizny (szerzej: kilka tanich perków, czy głębiej: do drogiego tieru 3), bo każdy perk zmienia tempo albo źródło piasku w następnym życiu. Rozliczenie samo w sobie to mechanika tła.

## Jak działa (dla gracza)
Gdy piasek się skończy, demon podlicza życie: każda przeżyta minuta (czas, w którym piasek płynął) daje Blizny, a pierwsze nawrócenie i życie bez zepsutej pułapki dają premie. Każde życie daje też Lata, czyli postęp misji (0/100). Za Blizny kupujesz stałe perki w 7 gałęziach po 3 poziomy. Poziom wyżej wymaga poprzedniego. Perki działają od następnego życia. Postęp zapisuje się sam, więc po wyjściu z gry nic nie ginie, poza niedokończonym życiem.

## Reguły (dla kodu)
1. `Events.life_ended` → `LifeSystem.settle_life()`: naliczenie raz na życie (flaga `_paid`, zeruje ją tylko `start_new_life()`; kolejne wywołania zwracają to samo rozliczenie). Stan „między życiami” to osobna flaga `_settled`; `is_settled()` = `_settled` i `Hourglass.is_life_over()`.
11. Ożywienie F1 (debug): `sand_changed` z piaskiem > 0 przy `is_life_over() == false` zdejmuje `_settled` (koniec „między życiami”, zakupy zablokowane). Kolejna śmierć w tym samym życiu emituje `life_settled` **ponownie z tym samym `last_settlement`** – bez drugiego naliczenia Blizn, Lat, `Meta.lives`, `stats`, `kept_helpers` i bez zapisu. Czas przeżyty po ożywieniu się nie liczy (debug).
2. Czas życia = `Hourglass.life_time`: rośnie w `_process` tylko wtedy, gdy piasek płynie (bez pauz, po końcu życia stoi), zeruje go `start_life()`.
3. Rozliczenie zmienia Meta: `scars += scars_gained`, `years += years_gained`, `lives += 1`, `stats.best_life_s`, `stats.total_scars`, `kept_helpers` (pierwsze `helpers_kept` z `Run.helpers`). Potem `Events.life_settled(summary)` i `Save.save_game()`.
4. Liczniki życia (`life_counts`: `kills` ← `victim_died`, `saved` ← `victim_survived`, `converted` ← `helper_joined`, `broken` ← `trap_broken`) zeruje `start_new_life()`. Pomocnicy odtworzeni z `kept_helpers` nie liczą się jako nawrócenie.
5. Perki kupuje się tylko między życiami (`is_settled()`), gdy `perk_state == AVAILABLE`: perk nieposiadany, nie `coming_soon`, tier 1 albo posiadany dowolny perk tieru n-1 w tej samej gałęzi, `Meta.scars >= cost_scars`. Kupno: Blizny −, `Meta.add_perk`, `grants_schematics` → `Meta.unlock_schematic`, `perk_bought`, zapis.
6. `start_new_life()` najpierw `apply_perks()`: usuwa wszystkie źródła `perk:*` i dodaje `Run.add_modifier(&"perk:<id>", stat, add, mult, 0.0)` dla każdego kupionego perka. Dopiero potem idzie `Run.reset_life()`, które zachowuje źródła `perk:*` (karty i klątwy czyści). Dzięki temu `start_nests` i `start_sand` z perków działają od pierwszej sekundy. Perk bez definicji w danych jest pomijany (`push_warning`).
7. Start gry: `Save._ready` wczytuje Meta (przed `DB`), a `LifeSystem._ready` odracza `start_new_life()`. Pierwsze życie po restarcie ma już perki, a `life_started` pada raz.
8. `data/balance.tres` nigdy nie jest zapisywany. Perki działają wyłącznie przez warstwę modyfikatorów `Run`.
9. Zapis (`Save`): po rozliczeniu, po zakupie perka, przy `NOTIFICATION_WM_CLOSE_REQUEST`. Format w „Zapis”. Bieżące życie nie jest zapisywane.
10. Debug (tylko build debug): F10 → `Save.debug_reset()` (Meta.reset → zapis → `meta_loaded` → nowe życie).

## Stany
`LIFE (piasek płynie / pauzy)` → `life_ended` → `SETTLED (ekran 09: zakupy)` → `start_new_life()` → `LIFE`.
Ożywienie F1 (debug) z `SETTLED` → `LIFE` bez cofania rozliczenia; kolejna śmierć → `SETTLED` z ponowną emisją tego samego podsumowania (reguła 11).

## Wzory
- minuty = `life_time / 60`
- Blizny z czasu = `floor(minuty × scars_per_minute × scar_mult)`
- premie: `scar_bonus_first_convert`, gdy `converted > 0`; `scar_bonus_flawless`, gdy `broken == 0` i `kills + saved > 0`
- Blizny = `max(scars_min_per_life, z czasu + premie)` (`min_applied`, gdy zadziałało minimum)
- Lata = `years_per_life + floor(minuty × years_per_minute)`; cel `years_goal`, Lata liczą się dalej ponad cel (`Meta.is_mission_complete()`)
- Przykład (baza): życie 3:00 → 6 Blizn, 1 Rok; życie 12:40 z jednym nawróceniem i bez zepsutej pułapki → 25 + 3 + 2 = 30 Blizn, 1 + 3 = 4 Lata.

## Parametry
| Parametr | Wartość | Gdzie | Modyfikowany przez perki? |
| --- | --- | --- | --- |
| scars_per_minute | 2.0 | Balance | tak |
| scar_mult | 1.0 | Balance | tak (tier 3) |
| scars_min_per_life | 1 | Balance | tak |
| scar_bonus_first_convert | 3 | Balance | tak |
| scar_bonus_flawless | 2 | Balance | tak |
| years_per_life | 1 | Balance | nie |
| years_per_minute | 0.25 | Balance | nie |
| years_goal | 100 | Balance | nie |
| sin_preview_count | 0 | Balance | tak (VICTIMS) |
| helpers_kept | 0 | Balance | tak (HELPERS) |
| curse_weight_mult | 1.0 | Balance | tak (ENVELOPES) |
| build_cost_mult | 1.0 | Balance | tak (TRAPS) |
| cost_scars, tier, branch, modifiers | – | PerkDef (`data/perks/`) | – |

Wszystko ROBOCZE.

## Zdarzenia i sygnały
| Nazwa | Ładunek | Kiedy | Kto słucha |
| --- | --- | --- | --- |
| Events.life_settled | summary: Dictionary | po rozliczeniu (raz na życie) | ekran 09 |
| Events.perk_bought | perk_id | po zakupie | ekran 09 |
| Events.years_changed | years | każde przypisanie `Meta.years` | ekran 09, HUD |
| Events.meta_loaded | – | wczytanie / wyzerowanie Meta | UI |
| Events.scars_changed | scars | rozliczenie, zakup | HUD, ekran 09 |

## Zapis
`user://save.json`: `{"version": 1, "meta": Meta.to_dict(), "rng_seed": int, "rng_state": "<int jako tekst>"}`.
- Zapis atomowy (`.tmp` → podmiana).
- Brak pliku → czysta Meta. Uszkodzony JSON / brak `meta` → kopia `<plik>.bad`, czysta Meta.
- Wersja 0 (plik bez `version`, sama Meta) → `Save.migrate` → 1. Wersja nowsza niż gra → nie wczytujemy i nie nadpisujemy (`read_only`).
- Pod GUT plik to `user://test_save.json` (bez wczytywania przy starcie), żeby testy nie ruszały zapisu gracza.
- `Meta.stats` po odczycie z JSON ma liczby jako float.

## Interakcje
- Klepsydra: `life_time` (bez pauz). Po końcu życia drenaż stoi.
- Perki zmieniają tylko pola `Balance` (lista gałąź → staty w `STATY.md`, „Perki a staty”). Niemodyfikowalne: `Balance.NON_PERKABLE`.
- `VictimSystem.upcoming_sins()`: przy `sin_preview_count > 0` ofiary są losowane z wyprzedzeniem (deterministycznie z seedem). Przy 0 kolejność losowania jest jak w M4.
- `EnvelopeSystem`: `curse_weight_mult` waży Przekleństwa wewnątrz rzadkości. `rarity_chances` się nie zmienia.
- `TrapSystem.build_cost` × `build_cost_mult`.
- Automatyzacja (M6), Ostatnia Szansa (M7), Klucze i Pokój Ofiary (M8): poza zakresem. W drzewku jako `coming_soon` / zablokowane.
- Krew ograniczona: dotyczy tylko UI ekranu 09.

## Przypadki brzegowe
- Śmierć w pauzie (wydatek całego piasku): rozliczenie od razu, `life_time` bez czasu pauzy.
- Natychmiastowa śmierć (`life_time` 0) → `scars_min_per_life` Blizn, `years_per_life` Lat.
- Dwa `life_ended` w jednym życiu (F1 ożywia) → jedno naliczenie, dwa `life_settled` (to samo podsumowanie), ekran 09 pokazuje się po każdej śmierci.
- Po ożywieniu F1 `is_settled()` i `can_buy_perk` → false.
- Kupno w trakcie życia → odmowa (`can_buy_perk` false). Drzewko można oglądać, ale nie kupować.
- Perk usunięty z danych, a zapisany w Meta → pomijany przy nakładaniu (ostrzeżenie), zostaje w Meta.
- Wyjście z gry w trakcie życia → życie przepada bez rozliczenia, Meta (w tym schematy, klucze i Kronika z tego życia) zapisana (ROBOCZE do M9).
- Wyjście na ekranie 09 → Meta już zapisana po rozliczeniu i każdym zakupie. Po restarcie startuje nowe życie.
- `helpers_kept` większe niż `helper_slots` w nowym życiu → odtwarzamy do limitu.
- Lata ponad cel → liczą się dalej. Finał w M10.

## Potrzeby UI (dla Grafika) – Q-033
- Nakładka 09 na `life_settled`: „THE SAND RAN OUT”, czas, linia „minuty × stawka × mnożnik = Blizny”, premie (`tr(key)`, +n), minimum (`LIFE_SCARS_MIN`), suma `+scars_gained`, Blizny po.
- Pasek YEARS RECLAIMED `years_after` / `years_goal`.
- Ostatnia Szansa i Pokój Ofiary jako zablokowane.
- Drzewko 7 × 3 ze stanami `PerkState`; klik → `buy_perk`. BEGIN LIFE `Meta.current_life()` → `start_new_life()`.
- Piwnica: `upcoming_sins()` przy kolejce; koszt budowy z `TrapSystem.build_cost`.

## Testy
- [x] trzy życia z rzędu: Blizny/Lata wg wzoru, `Meta.lives` 1→3 (`test_three_lives.gd`, AC1)
- [x] pauza nie nabija `life_time`; jedno rozliczenie na życie; minimum; premie; zepsuta pułapka kasuje premię; Lata ponad cel
- [x] perk działa od następnego życia, bez kumulacji przez 3 życia, `balance.tres` (md5) i baza bez zmian (`test_perks_next_life.gd`, AC2)
- [x] śmierć → F1 → druga śmierć: drugi `life_settled`, Blizny/Lata/`Meta.lives` bez dublowania, `can_buy_perk` false po ożywieniu (`test_three_lives.gd`)
- [x] tier wymaga poprzedniego; za mało Blizn; drugi zakup; zakup w trakcie życia; `coming_soon`; `grants_schematics`; +1 Gniazdo; brakujący perk
- [x] zapis → `Meta.reset()` → odczyt: wszystkie pola Meta + stan `Rng`; perki działają po „restarcie”; brak / uszkodzony / v0 / przyszła wersja; zapis po śmierci i po zakupie (`test_save_roundtrip.gd`, AC3)
- [x] `PerkDef._validate`, `DB.perks_in_branch`, kompletność 7×3 w `data/perks` (pending do Q-032) (`test_perk_def.gd`)
- [x] `sin_preview_count`, `helpers_kept`, `curse_weight_mult` (10 000 losowań ±1,5%), `build_cost_mult` (`test_m5_stats.gd`)

## Otwarte pytania
- Zapis bieżącego życia (wznowienie w trakcie) – M9 (menu, sloty). Do tego czasu życie przepada (ROBOCZE).
- Premia „pułapka bez porażki” = życie bez `trap_broken` (ROBOCZE). Inna interpretacja (np. Próba bez śmierci) do testu #2.
- Balans: życie 1 w modelu = 760 s (cel 180–240 s) – Q-034, `docs/balans/LOG.md`.

## M7
Ostatnia Szansa: `Run.last_chance.scar_mult` mnoży Blizny życia w `settle_life` po minimum (`floor`), `last_settlement.last_chance` / `last_chance_used` / `scars_before_last_chance`; `LifeSystem.preview_scars()` = ta sama reguła (stawka) – `gamble.md` reguły 21–23. Perk `second_draw` = `black_redraws` add 1 (dane: Projektant).
