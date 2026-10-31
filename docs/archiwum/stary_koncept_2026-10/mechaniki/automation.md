# Automatyzacja: etapy 1–7, naprawa, Warsztat, Konstruktor, Kolejka, zsyp (`automation`)
Status: zaimplementowana (logika M6; UI po stronie Grafika)
Zakłada: D-023/D-052 (zsyp w M6, małe tempo ROBOCZE), D-050 (etapy 4–7 perkami, Warsztat tymczasowo perkiem `workshop_key`), D-055 (liczby ROBOCZE).
Źródło: KONCEPT §7 (cykl pułapki krok 5 – naprawa; „Skąd części”; automatyzacja 1–7) · PLAN M6.

## Decyzja gracza
Gracz wybiera, które etapy kupić za Blizny, czy Warsztat ma teraz zamieniać Krew na części (przełącznik), i jaki schemat ma budować Konstruktor w każdym Gnieździe, bo automatyzacja zdejmuje rutynę, ale zużywa zasoby (Krew w Warsztacie, piasek i części na naprawy i budowy), których gracz potrzebuje też na Koperty i Próby.

## Jak działa (dla gracza)
Zepsutą pułapkę można teraz naprawić za część części i piasku (taniej niż nowa budowa). Etap 4 (Mechanik) robi to sam. Etap 5 (Warsztat) co pewien czas wyrabia część z Krwi. Etap 6 (Konstruktor) sam stawia w pustym Gnieździe wybrany schemat – wybór zapamiętuje się na stałe, a pierwsza ręczna budowa w Gnieździe ustawia go sama. Etap 7 (Kolejka) sam wprowadza ofiary do wolnych pułapek, najpierw tam, gdzie grzech pasuje. Niezależnie od etapów demon co kilka minut zrzuca zsypem część. Automaty nie otwierają okien, więc piasek leci dalej.

## Reguły (dla kodu)
1. `AutomationSystem.is_stage_unlocked(stage)` – jedyne źródło odblokowania: 1 zawsze; 2 = jest Kat; 3 = jest Spowiednik; 4, 6, 7 = `Run.stat(STAGE_STATS[stage]) >= 1` (perki dodają 1). M8 (zrobione): etap 5 = `Meta.has_key(&"workshop")` (Klucz do Warsztatu, `rooms.md`), stat `automation_workshop` usunięty.
2. `tick(delta)` w `_process`, gdy piasek płynie. Kolejność: zsyp → Warsztat (5) → naprawa (4) → Konstruktor (6) → Kolejka (7).
3. **Naprawa** (intencja gracza i etap 4): `TrapSystem.repair(nest_id)` – tylko zepsuta pułapka, koszt `repair_cost` (części `floori(ilość × repair_parts_ratio)` bez zer, piasek `build_cost × repair_sand_ratio`), wymaga `sand > koszt` (nie kończy życia), przywraca pełną trwałość (z perkami), bez pauzy. Zaokrąglenie w dół: rozbiórka + budowa kosztuje netto `ilość − ceili(ilość × refund_ratio)` części, więc naprawa z `ceili` byłaby droższa w częściach od przebudowy. Etap 4 naprawia każde zepsute gniazdo bez ofiary, na które stać.
4. **Warsztat** (etap 5): licznik do `workshop_craft_s`; po nim `craft_part(workshop_target())`. Cel: część brakująca do potrzeb (cele Konstruktora w pustych gniazdach przy etapie 6 + koszty napraw zepsutych przy etapie 4, inaczej pełny schemat celu), rosnąco po id; bez potrzeb – część do wyrobienia, której gracz ma najmniej, **wyłącznie spośród części używanych przez znane schematy** (startowe + `Meta.schematics`, `known_schematic_parts()`; decyzja autora 2026-10-27 – np. `clockwork`/`vial` dopiero po odkryciu Koła/Fiolek); żaden znany schemat nie używa części do wyrobienia → Warsztat nic nie robi (licznik czeka pełny). Brak Krwi = licznik czeka pełny, wyrób przy pierwszej możliwości. **Przełącznik** (decyzja autora 2026-10-24): `set_workshop_enabled(false)` – automat nie wyrabia, licznik stoi (po włączeniu liczy dalej od tego miejsca); ręczny `craft_part` działa; stan w `Meta.workshop_enabled` (domyślnie wł., przeżywa śmierć i zapis). Koszt `PartDef.craft_blood` (0 = nie do wyrobienia). Złom pominięty (nowy zasób – decyzja autora).
5. **Konstruktor** (etap 6): cel z `Meta.auto_build` (zapis, przeżywa śmierć). Puste odblokowane gniazdo → `TrapSystem.request_build`. Zepsute bez ofiary: jeśli etap 4 i stać na naprawę – zostawia etapowi 4; inaczej, gdy po zwrocie z rozbiórki starczy części i piasku → `dismantle` + `request_build`. Sprawnych pułapek (nawet innego schematu) nie rusza. Pierwsza budowa gracza w gnieździe bez celu (przy odblokowanym etapie 6) ustawia cel (`Events.trap_built`).
6. **Kolejka** (etap 7): ofiary z kolejki po kolei; każda do wolnego gniazda z SIN MATCH (`would_sin_match`), inaczej do pierwszego wolnego (`VictimSystem.admittable_nests`), przez `VictimSystem.admit`. Także do Prób – tam przejmuje je Spowiednik (`helpers.md`), a bez niego Próba czeka na gracza.
7. **Zsyp demona** (od pierwszego życia, nie etap): co `chute_interval_s` czasu gry jedna część wylosowana `Rng.pick_weighted(PartDef.chute_weight)` w ilości `chute_parts` → `Run.add_parts`, `chute_dropped`. Szansa w UI = `chute_chance(id)` (ta sama waga).
8. **Nowe życie** (`reset()` w `LifeSystem.start_new_life`): liczniki zsypu i Warsztatu od zera; `automation_unlocked(stage)` dla etapów 4–7 nowych względem poprzedniego życia (pierwszy start procesu tylko zapamiętuje stan).
9. Automaty wołają wyłącznie intencje gracza (`repair`, `request_build`, `dismantle`, `admit`, `craft_part`); żadnych bezpośrednich zmian `NestState` poza celem w `Meta.auto_build`.

## Stany
Etap: `zablokowany → odblokowany` (na życie; perki działają od następnego życia). Gniazdo z celem: `puste → zbudowane → zepsute → (naprawa | rozbiórka + budowa) → zbudowane`.

## Parametry
| Parametr | Wartość | Gdzie | Perki? |
| --- | --- | --- | --- |
| automation_repair / _workshop / _build / _queue | 0 (flaga) | Balance | tak (add 1) |
| repair_parts_ratio | 0.5 | Balance | tak |
| repair_sand_ratio | 0.5 | Balance | tak |
| workshop_craft_s | 30 s | Balance | tak |
| chute_interval_s | 450 s | Balance | tak |
| chute_parts | 1 | Balance | tak |
| craft_blood | łańcuch 3, sprężyna 3, drut 5 | PartDef (`data/parts/`) | nie |
| chute_weight | łańcuch 3, sprężyna 3, drut 1 | PartDef (`data/parts/`) | nie |
Wszystkie ROBOCZE (D-055). `chute_interval_s` 450 s zamiast 150 s z planu: przy 150 s symulator pokazuje „piasek się nie kończy” (części są jedynym ograniczeniem modelu), patrz `docs/balans/LOG.md`.

## Zdarzenia i sygnały
| Nazwa | Ładunek | Kiedy | Kto słucha |
| --- | --- | --- | --- |
| automation_unlocked | stage | start życia z nowym etapem | UI (toast, panel etapów) |
| trap_repaired | nest_id | naprawa | UI |
| part_crafted | part_id | wyrób Warsztatu | UI |
| chute_dropped | part_id, count | zrzut zsypu | UI (toast, zsyp) |
| auto_build_changed | nest_id, schematic_id | zmiana celu | UI (znacznik przy gnieździe) |
| workshop_toggled | enabled | zmiana przełącznika Warsztatu | UI (przełącznik w panelu AUTOMATYZACJA) |

## Interakcje
TrapSystem (naprawa, budowa, rozbiórka), VictimSystem (admit), ResolveSystem (`would_sin_match`), HelperSystem (Spowiednik przejmuje Próby z Kolejki), Meta/Save (`auto_build`), perki (gałąź AUTOMATION, `workshop_key`), Koperty (Krew wspólna z Warsztatem), symulator (`balance_sim.py`: zsyp, naprawa, scenariusz `helpers`).

## Przypadki brzegowe
- Budowa/naprawa nie może skończyć życia (`sand > koszt`) – automat po prostu czeka.
- Gracz otworzył okno Budowy (pauza) – automaty stoją.
- Gniazdo z ofiarą w zepsutej pułapce (Próba po rzucie zostaje pusta; Wyrok zawsze pusty) – nie ruszane.
- Cel Konstruktora dla gniazda zablokowanego – czeka do odblokowania.
- Schemat celu przestał być dostępny – `request_build` odmawia, automat czeka.
- Warsztat bez Krwi – czeka. Gracz, który zbiera Krew na Kopertę, wyłącza Warsztat przełącznikiem.
- Przełącznik zmieniony przy zablokowanym etapie 5 – zapamiętany, zadziała po odblokowaniu.

## Potrzeby UI (dla Grafika)
Przycisk REPAIR na zepsutej pułapce z ceną `repair_cost` (części + s), szary przy `not can_repair`; panel etapów 1–7 (`is_stage_unlocked`, nazwy etapów); wybór celu Konstruktora przy gnieździe (`set_auto_build`, lista `TrapSystem.available_schematics()`); licznik zsypu `time_to_chute()` i szanse `chute_chance`; licznik Warsztatu `time_to_craft()`, przełącznik wł./wył. Warsztatu (`is_workshop_enabled` / `set_workshop_enabled`, `workshop_toggled`; licznik zamrożony przy wył.) i (opcjonalnie) ręczny wyrób `craft_part`; toasty `chute_dropped` / `part_crafted` / `automation_unlocked`. Krew ograniczona: Warsztat to Krew jako waluta – bez nowych plam.

## Testy
- [x] odblokowanie etapów 1–7, `unlocked_stages`, `automation_unlocked` tylko dla nowych – `test_automation_stages.gd`
- [x] naprawa: koszt z ułamków, tylko zepsuta, płaci, pełna trwałość, bez pauzy, wymaga części, nie kończy życia – `test_trap_repair.gd`
- [x] etap 4 naprawia tylko po odblokowaniu
- [x] Warsztat: intencja, interwał, najniższy zapas, pierwszeństwo potrzeb Konstruktora
- [x] Konstruktor: walidacja celu, budowa w pustym, przebudowa zepsutego bez etapu 4, cel z pierwszej budowy, zapis w Meta
- [x] Kolejka: SIN MATCH pierwszy, tylko po odblokowaniu
- [x] zsyp: interwał, determinizm z seedem, 10 000 zrzutów = `chute_chance` ±1% – `test_chute.gd`
- [x] przełącznik Warsztatu: domyślnie wł., sygnał tylko przy zmianie, wył. = brak wyrobu i licznik stoi, ręczny wyrób działa, zapis/odczyt i stary zapis bez klucza – `test_workshop_toggle.gd`
- [x] AC: 600 s bez intencji gracza, zero pauz, Próba czeka na gracza – `test_full_automation.gd`

## Otwarte pytania
- Przełącznik dla innych etapów (decyzja 2026-10-24: tylko Warsztat). Ocena: **Konstruktor** ma już „wyłącznik” per gniazdo (`set_auto_build(id, &"")`) – osobny globalny nie jest potrzebny; ewentualnie przycisk „wyczyść wszystkie cele” w UI. **Kolejka** – przełącznik miałby sens (gracz chce sam wybrać gniazdo dla ofiary z grzechem pod Próbę/SIN MATCH ręcznie albo trzymać ofiarę na Pakt), ale Kolejka nie zużywa zasobów, a tylko Kolejka bez etapu 6 czeka w Próbach na gracza; rekomendacja: wrócić w M9, jeśli test autora pokaże, że automat „kradnie” ofiary. **Naprawa** (etap 4) zużywa piasek i części – najbardziej prawdopodobny kandydat po Warsztacie, gdy gracz chce przebudować na inny schemat. Mechanizm byłby ten sam (flaga w Meta + intencja + sygnał).
- Złom w Warsztacie – bez złomu (decyzja 2026-10-24; może M9).
