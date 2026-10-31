# M6: gałąź AUTOMATION i Klucz do Warsztatu (Q-040)

Data: 2026-10-24 · Projektant perków · Dane: `data/perks/rusted_mechanic.tres`, `bone_constructor.tres`, `chain_queue.tres`, `workshop_key.tres` (zmiana). Teksty: `PERK_BRANCH_AUTOMATION`, `PERK_RUSTED_MECHANIC*`, `PERK_BONE_CONSTRUCTOR*`, `PERK_CHAIN_QUEUE*`, `PERK_WORKSHOP_KEY_DESC` (nowy opis).
**Koszty ROBOCZE** (D-042: ceny pod życie 3–4 min ≈ 7–10 Blizn; D-055). Ikony: pole `icon` puste, 3 wpisy `missing` w `art/manifest.json` (`icon_perk_<id>`, zbiorczo w Q-041).

## Luka

Etapy automatyzacji 4–7 (KONCEPT §7, D-050) nie miały źródła odblokowania; drzewko potrzebowało ósmej gałęzi (8 × 3).

## Zestaw

| id | Gałąź | Tier | Koszt | Nazwa PL | Modyfikator | Faza | sym |
| --- | --- | --- | --- | --- | --- | --- | --- |
| rusted_mechanic | AUTOMATION (7) | 1 | 8 | RDZAWY MECHANIK | `automation_repair` +1 (etap 4) | po życiu 1–2 | życie +1,3% |
| bone_constructor | AUTOMATION (7) | 2 | 20 | KOŚCIANY MURARZ | `automation_build` +1 (etap 6) | środek gry | nie modelowany |
| chain_queue | AUTOMATION (7) | 3 | 40 | SZEREG SKUTYCH | `automation_queue` +1 (etap 7) | późno | nie modelowany |
| workshop_key | KEYS (6) | 1 | 25 (bez zmian, potwierdzone przez autora 2026-10-24) | KLUCZ DO WARSZTATU | `automation_workshop` +1 (etap 5), `coming_soon` → false | środek gry | nie modelowany |

Uzasadnienie:
- Kolejność tierów = kolejność etapów w KONCEPT §7 (4 → 6 → 7); Warsztat (5) w KEYS, bo w M8 przejmie go klucz bez zmiany perka/systemu.
- Tier 1 za 8 (górna granica widełek 3–8): auto-naprawa to wygoda, ale zużywa części i piasek – w modelu słaba (+1,3%), bo naprawy są 1–2 na życie.
- Murarz 20, Szereg 40: oba zdejmują kliknięcia, nie dają mocy; Szereg razem ze Spowiednikiem domyka AC M6 (gracz decyduje tylko o Próbach, hazardzie, kopertach), więc tier 3.
- Klucz 25 zostaje: Warsztat zamienia Krew na części (wąskie gardło modelu) – konkuruje z Kopertami o Krew, więc kompromis widoczny w opisie (koszt w Krwi).
- Opisy podają liczby z danych: naprawa 50% (`repair_parts_ratio`, `repair_sand_ratio` 0,5), Warsztat 30 s (`workshop_craft_s`), 3–5 Krwi (`PartDef.craft_blood`). Zmiana tych liczb przez Mechanika = aktualizacja opisów.

## Symulator (2026-10-24, `balance_sim.py --lives 20`, strategia „najtańszy”)

Przed (M5, 21 perków): życie 3–4 = 15:00, kupowalne drzewko skończone w życiu 10, zastój od życia 13 (8 żyć bez zakupu).
Po (M6, 25 perków): życie 3–4 = 19:10 (`rusted_mechanic` + `tempered_steel` w życiu 2: skok 13:10 → 19:10 = ×1,46, poniżej ×1,8), drzewko skończone w życiu 12, zastój od życia 15 (6 żyć). Scenariusz `--scenario helpers`: `rusted_mechanic` +1,5%.

Ostrzeżenia i decyzje:
- „zastój” od życia 15 – koniec kupowalnego drzewka (zostają `second_draw`, `archive_key`, `chapel_key`); znika z M7/M8. Bez zmian.
- „życie 1 = 760 s / życie 5, 10 poza celem” – Q-034 (`Balance`, nie moje).
- `hungry_demon` −12%, `long_chain` 0% – jak w `perki_m5.md`.
- `bone_constructor`, `chain_queue`, `workshop_key` „nie modelowany” – model już buduje i wprowadza ofiary sam (brak czasu decyzji gracza), a Warsztatu nie liczy (adapter: Mechanik/Reżyser, P-008). Ich wartość to oszczędność kliknięć i czasu decyzji – do sprawdzenia w teście autora #3.

## Propozycje dla HELPERS (1 wprowadzona, reszta do decyzji)

1. `shared_cell` (T2, +1 miejsce): **ZATWIERDZONE przez autora 2026-10-24, wprowadzone** – dodany `imbalance_threshold` +1 (2 → 3, ROBOCZE); opis `PERK_SHARED_CELL_DESC` zaktualizowany. Więcej pomocników bez natychmiastowej nierównowagi.
2. `soft_words` (T1): zostawić; alternatywa `helper_upkeep_mult` ×0,8 jako nowy perk w przyszłym rozszerzeniu (gałąź ma tylko 3 tiery).
3. `confessor_survival_bonus` (+0,05) – nie dokładać do HELPERS: dubluje kierunek `steady_hand` (szansa Próby); lepiej jako Karta Losu (Q-039).
4. `executioner_action_s` – nie teraz: Kat co 1,5 s nie jest wąskim gardłem (Wyrok czeka na ofiary); wrócić, gdy symulator zamodeluje pomocników.

## Odrzucone

| Pomysł | Powód |
| --- | --- |
| Warsztat jako AUTOMATION T2 | D-050/M8: klucz przejmie Warsztat – perk musi siedzieć w KEYS |
| Etap 4 + `repair_parts_ratio` ×0,8 w jednym perku | skok mocy na tier 1; naprawa i tak tańsza od przebudowy |
| Szereg jako T2, Murarz T3 | Szereg + Spowiednik = pełna automatyzacja (AC) – cel gry, nie środek |

## Nazwy pod kafelek ekranu 09 (Q-042, 2026-10-24)

Kafelek 54 px: każde słowo ≤ 52 px w Silkscreen tight 8 (zmierzone na glifach TTF, fallback Pixelify Sans dla polskich liter; kalibracja WARSZTATU = 52, KONSTRUKTOR = 65), maks. 2 linie.

| id | było PL / EN | jest PL / EN |
| --- | --- | --- |
| bone_constructor | KOŚCIANY KONSTRUKTOR / BONE CONSTRUCTOR | KOŚCIANY MURARZ / BONE MASON |
| chain_queue | KOLEJKA NA ŁAŃCUCHU / CHAINED QUEUE | SZEREG SKUTYCH / CHAINED QUEUE |
| tempered_steel | HARTOWANA STAL / TEMPERED STEEL | KUTA STAL / TEMPERED STEEL |
| remembered_scars | PAMIĘTNE BLIZNY / REMEMBERED SCARS | PAMIĘTNE BLIZNY / LASTING SCARS |
| torturers_ledger | KSIĘGA OPRAWCY / TORTURER'S LEDGER | KSIĘGA OPRAWCY / FLAYER'S LEDGER |
| whispers_at_door | SZEPT ZZA DRZWI / WHISPERS AT THE DOOR | SZEPT ZZA DRZWI / DOOR WHISPERS |
| demon_haggle | TARG Z DEMONEM / HAGGLE WITH THE DEMON | TARG Z DEMONEM / HARD BARGAIN |
