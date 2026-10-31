# Kolejka próśb między agentami

Właściciel: Kustosz. Każdy agent może dopisać prośbę na końcu sekcji „Otwarte”. Wykonawca przenosi ją do „Zamknięte” z linią „Zrobione: …”. Numeracja **zaczyna się od nowa** po pivocie (31.10.2026); stara kolejka: [`archiwum/stary_koncept_2026-10/KOLEJKA.md`](archiwum/stary_koncept_2026-10/KOLEJKA.md) (numery `Q-xxx` z nawiasem „z archiwum” odnoszą się do niej).

Format:

```
### Q-NNN · od: <agent> → do: <agent> · YYYY-MM-DD
Potrzeba: co ma powstać (stat w rejestrze, efekt, sygnał w EventBus, akcja GameAPI, grafika).
Po co: który perk/ekran/mechanika na to czeka.
Kontrakt: dokładna nazwa/id i parametry, jakich oczekuję.
Blokuje: tak/nie
```

Wartości robocze z `DECYZJE.md` §4 / `PYTANIA_DO_AUTORA.md` oznaczamy `# ROBOCZE` i zgłaszamy tutaj.

## Otwarte

### Q-002 · od: kustosz (pivot) → do: grafik · 2026-10-31
Potrzeba: system designu (artefakt `https://claude.ai/artifact/DESBMqaefapz9UQQwYWv1K`) – sprawdzić zgodność z paczką: **RING 60/120 → pierścień = poziom Tłumu, ceny 40/80/160/320 Krwi (D28)**; **SEAL 8 → Pieczęć 5 lat (D24)**; ewentualne inne rozjazdy z `DECYZJE.md` §2.16. Przemianować w artefakcie sekcję „Pułapki (02-Pulapki.md)” na „Maszyny” (potem Reżyser poprawi `animacja-pixel/SKILL.md:100`). Odtworzyć w M0 `docs/grafika/DESIGN_SYSTEM.md` i `docs/grafika/ds_snapshot.json` (poprzednie wersje: `archiwum/stary_koncept_2026-10/grafika/`; stare dotyczą 13 kolorów/640×360, więc nie kopiować 1:1) pod 17 tokenów; `tools/art/ds_sync.py` ma porównywać z `docs/grafika/tokens.json`.
Po co: system designu jest źródłem prawdy o wyglądzie; hook Stop i `ds_sync.py status` nie powinny dawać fałszywych alarmów.
Kontrakt: raport rozjazdów + zaktualizowany rejestr i snapshot; zmiany w artefakcie wg skilla `system-designu`.
Blokuje: nie (ale przed M2, które używa pierścieni).
Status (Kustosz 2026-10-31): **częściowo zrobione** – odtworzono `docs/grafika/DESIGN_SYSTEM.md` i `ds_snapshot.json`, `ds_sync.py status` działa na `data/assets.json` i 17 tokenach. **Otwarte (przed M2):** rozjazdy w samym artefakcie (RING 60/120 → 40/80/160/320 Krwi, D28; SEAL → 5 lat, D24; sekcja „Pułapki” → „Maszyny”) są w `DESIGN_SYSTEM.md` wpisane jako „do poprawki tylko na prośbę autora”; Grafik poprawia w artefakcie albo autor odracza.

### Q-004 · od: kustosz (z archiwum Q-004) → do: grafik · 2026-10-31
Potrzeba: czytelność polskich liter w Silkscreen (ma z polskich tylko „Ó”; reszta z fallbacku Pixelify Sans, w małych rozmiarach brak kropki nad „Ż”). Sprawdzić w stylach HD (`hd-label` 16, `hd-title` 24) i zaproponować rozwiązanie autorowi (np. własne glify albo Pixelify dla etykiet PL). Theme bez zmiany przed decyzją.
Po co: M0 (fonty), czytelność PL w całym UI.
Kontrakt: propozycja do `DECYZJE.md` §7 po teście czytelności w M2.
Blokuje: nie.

### Q-005 · od: kustosz (z archiwum Q-011, Q-069) → do: grafik · 2026-10-31
Potrzeba: logo gry w PNG (tokeny z palety), ikona aplikacji, ilustracje do menu i intro.
Po co: menu (M12), plansze końcowe materiałów promo, strona Steam (M14). Sprawdzić w `docs/grafika/04_assety.md`, co już jest.
Kontrakt: plik pod stałym `id` w `data/assets.json`.
Blokuje: nie.

### Q-006 · od: kustosz (z archiwum Q-008) → do: reżyser/autor · 2026-10-31
Potrzeba: ffmpeg z filtrem `drawtext` (freetype) albo oficjalny fallback Pillow w `tools/promo/promo.py`.
Po co: napisy w filmach devlog (Promotor).
Kontrakt: `ffmpeg -filters | grep drawtext` zwraca filtr, albo `promo.py` ma wbudowany tryb Pillow.
Blokuje: nie.

### Q-007 · od: kustosz (z archiwum Q-010) → do: mechanik · 2026-10-31
Potrzeba: nagrania promo – scena/seed do powtarzalnych klipów (krew ograniczona, bez nakładki debug) oraz znaczniki zdarzeń (śmierć, zakup, alarm) z dziennika `EventBus` → JSONL (ten sam mechanizm co dla Analityka, 8 wymagań).
Po co: powtarzalne nagrania devlogu bez klikania.
Kontrakt: scena w `tests/scenes/` + seed przez `Rng`; format zdarzeń uzgodnić z Promotorem.
Blokuje: nie (po M2).

### Q-008 · od: kustosz (z archiwum Q-039) → do: projektant-perkow · 2026-10-31
Potrzeba: w M8 zadbać o liczbę i różnorodność Kart Losu – autor po teście starej wersji: „same karty nie działają za dobrze, bo trzeba ich więcej”. Ocenić liczbę kart względem rozkładu rzadkości 1–7 z `mechaniki/10_koperty_i_karty.md`; nowych efektów, których brakuje w `data/effects_catalog.json`, nie wymyślać – zamówić u Mechanika.
Po co: pętla Krew → Koperta → Karta wyszła w starej wersji uboga.
Kontrakt: `data/fate_cards/*.tres` + wiersze `CARD_*` w `locale/strings.csv` (EN+PL), `_validate()`; wagi ROBOCZE.
Blokuje: nie.

### Q-009 · od: kustosz (z archiwum Q-070) → do: reżyser · 2026-10-31
Potrzeba: przed wydaniem przekodować OGG lepszym koderem Vorbis (`tools/audio/` używa prostego kodera).
Po co: jakość i rozmiar muzyki w buildzie (M14).
Kontrakt: `assets/music/*.ogg` bez zmiany nazw i pętli.
Blokuje: nie (przed wydaniem).

### Q-010 · od: kustosz (z archiwum Q-025) → do: reżyser · 2026-10-31
Potrzeba: uwaga procesowa – Grafik i inni agenci nie dopisują własnych wpisów do `docs/STAN.md` (domena Kustosza; wyjątek: Badacz i Analityk dopisują linie wg `ZESPOL.md`); wyniki zgłaszają w raporcie, własne specyfikacje trzymają w swoich folderach. Przypomnieć w briefach.
Po co: jeden spójny STAN.
Kontrakt: zapis w briefach / `.claude/` (domena Reżysera).
Blokuje: nie.

### Q-012 · od: kustosz (decyzje D36–D53) → do: projektant-perkow · 2026-10-31
Potrzeba: `perki/00_zasady_projektowania_perkow.md` i `perki/02_drzewko_maszyny.md`: folder `data/machine_tree/` → `data/upgrade_nodes/` (D36); `perki/00` §5.3 wzór statu zostaje, a §5.1 typy efektów uzgodnić z Mechanikiem w M0 (D44, `effects_catalog.json` zakładacie razem); §3 dopisywanie do `assets.json` tylko nowe id `missing` (D37); generator `gen_upgrade_nodes.py` uruchamiasz, narzędzie tworzy Reżyser (D39).
Po co: spójność plików z decyzjami z 31.10.2026 (`DECYZJE.md` §2.18).
Kontrakt: termin M1 (reszta); tylko poprawki spójności, bez zmiany zasad.
Blokuje: nie.
Status (Kustosz 2026-10-31): **częściowo zrobione** – `data/machine_tree/` → `data/upgrade_nodes/` w `perki/00` i `perki/02` (D36) zgodne z DECYZJE. Zostaje §5.1 typów efektów (D44): `data/effects_catalog.json` ma na razie `effects: []` (schemat z `milestone`, D47) – Projektant i Mechanik uzgadniają pierwsze typy w M1 (`stat_mod`, `add_sand_instant`, `sand_rate_mult_timed`, `stop_sand_timed`; wg `M1` §6).

### Q-019 · od: analityk (M0) → do: mechanik · 2026-10-31
Potrzeba: (a) nadpisania **definicji** `.tres` z CLI runnera: `--override-def=machines/<id>.<pole>=<v>` (wielokrotnie) albo klucze z `/` w pliku `--overrides` (`{"machines/<id>.<pole>": v}`) → `DB.override_def("machines/<id>", "<pole>", v)`; dziś klucz z `/` trafiłby po cichu do `DB.balance.override`. (b) od M1 bot losowy nie powinien kończyć życia akcją debug `end_life` (np. akcje `kind: debug` poza `BotBase.legal()` albo widoczne tylko z `--allow-debug`) – inaczej `life_length_s` mierzy bota, nie Klepsydrę.
Po co: (a) sweepy Maszyn, schematów, Złomu 3/6/10 (D14d), celów 30/60 (D5b) od M2/M5 – wymaganie 7; (b) regresja M1 (`life_length_s` vs cele D7).
Kontrakt: `docs/mechaniki/symulacja.md` §2 (nowy argument), `API.md` §2; test GUT jak `test_override_in_memory_only` dla definicji. `sim_run.py` dziś odrzuca nadpisania z `/` (element `nie do zmierzenia`).
Blokuje: nie w M0; (b) przed regresją M1, (a) przed M2.
Status (Kustosz 2026-10-31): zostaje otwarte dla Mechanika – (b) w M1 (przed regresją `m1_klepsydra`), (a) w M1/M2 (przed M2). Ujęte w briefie M1.

### Q-020 · od: kustosz (zamknięcie M0) → do: reżyser · 2026-10-31
Potrzeba: `tools/art/anim_ds.py apply` z wybranym plikiem sekcji (reszta Q-001 h – Animator potrzebuje wskazać plik sekcji, do której wpisuje animację) oraz przypomnienie `animacja-pixel/SKILL.md:100` („Pułapki” → „Maszyny”) po poprawce artefaktu (Q-002).
Po co: sekcja Animacje w systemie designu przy M1 (klepsydra, żarówki, awatar demona).
Kontrakt: `anim_ds.py apply <plik_sekcji>`; zmiany w `tools/` za zgodą autora.
Blokuje: nie (przed M1 – Animator).

### Q-021 · od: recenzent (M0) → do: reżyser · 2026-10-31
Potrzeba: test regresyjny harnessu – automatyczne wstrzyknięcie zakazanego wywołania (`randi()` w `scripts/systems/`, literał balansu) i sprawdzenie, że `harness.py gd` je wykrywa (dziś potwierdzone ręcznie w recenzji M0).
Po co: wymaganie 3 symulacji (zakaz `randi/randf/shuffle` poza `rng.gd`) nie może po cichu przestać działać.
Kontrakt: `tests/` lub `tools/harness/` (np. `harness.py selftest`); termin M1.
Blokuje: nie.

### Q-022 · od: kustosz (zamknięcie M0) → do: grafik · 2026-10-31
Potrzeba: uzgodnić z autorem i zapisać w `docs/grafika/ekrany/cellar.md` + `03_ekrany.md` §1 jedną wersję pozycji Piwnicy (z makiety v4: rama od x = 12, panel od x = 1536); `M0 §5` jest nieaktualny (patrz Q-013). Rozmiary 9-patchy 24/26/22/12 zostają ROBOCZE (D53) do testu autora po M2.
Po co: M1 dokłada `RightPanel` w tych współrzędnych.
Kontrakt: tylko opis, bez zmiany wyglądu.
Blokuje: nie.

## Zamknięte

### Q-001 · od: kustosz (pivot) → do: reżyser · 2026-10-31 · ZAMKNIĘTE 2026-10-31 (M0)
Zrobione (reżyser, M0): (a) `tools/harness/` na nowy kanon – `harness.py all` = dane (`.tres` + `.json`), grafika (17 tokenów, `data/assets.json`), gd (gd-lint + zakazane wywołania), testy GUT, sym; wykrywa wstrzyknięty `randi()` (recenzja M0); `tools/sync_palette.py` generuje `Pal`; (b) hook `on_edit.py`; (c) `.claude/settings.json`; (d) `project.godot` (1920×1080, `canvas_items`, `expand`, Nearest, autoloady); (e) agenci i skille pod nowy kanon; (f) stary kod usunięty z drzewa (odzysk: gałąź `archiwum/stary-koncept`); (g) `tools/promo/promo.py` BASE 1920×1080; (h) `tools/art/anim.py` – paleta 17, JSON taśmy, `hit_frame` od 0; (i) `ds_sync.py` na `data/assets.json` i 17 tokenów (`ds_sync.py status` działa).
Reszta: (h) `anim_ds.py apply` do wybranego pliku sekcji – patrz Q-020; test regresyjny harnessu – Q-021.

### Q-003 · od: kustosz (pivot) → do: analityk · 2026-10-31 · ZAMKNIĘTE 2026-10-31 (M0)
Zrobione (analityk): `tools/sim/sim_run.py`, `metrics.py`, `bots.md`, `sim/KATALOG.md`, `sim/stan_silnika.json`, `sim/README.md`, `regresja/m0_pusty.yaml`, `profile_meta/nowe.json`; regresja `m0-pusty` przechodzi (0 alarmów, determinizm 3/3), wpis w `docs/balans/LOG.md`. Potwierdzenie Analityka: jest.

### Q-011 · od: kustosz → do: mechanik · 2026-10-31 (zawarte w Q-014) · ZAMKNIĘTE 2026-10-31
Potrzeba: w `mechaniki/00_przeglad_petla_gry.md` i `mechaniki/01_klepsydra_i_czas.md` zamienić stare nazwy `GameState`, `MetaState`, `Stats`, `Data` na `Run`, `Meta`, `EffectSystem`/`StatLayer`, `DB` (SLOWNIK §11). Zob. `DECYZJE.md` §7 P-010.
Po co: spójność ze słownikiem przed M0.
Kontrakt: tylko nazwy, bez zmian zasad.
Blokuje: nie.
Zrobione: zob. Q-014.

### Q-014 · od: kustosz (decyzje D36–D53) → do: mechanik · 2026-10-31 · ZAMKNIĘTE 2026-10-31 (M0)
Potrzeba: `mechaniki/00_przeglad_petla_gry.md`, `01_klepsydra_i_czas.md`: `GameState`/`MetaState`/`Stats`/`Data` → `Run`/`Meta`/`EffectSystem`+`StatLayer`/`DB` (D46, to dawne Q-011); `mechaniki/11_lata_kajdany_final.md`: „Krzywy Bęben” → „Krzywa Kość” (D48), akcje w przykładach `decide({type:…})` → `decide({id:…, params})` (D45); `mechaniki/15_hazard_i_ryzyko.md` §7: „Ruletka i Zakłady” oznaczyć jako wycofane / POZA_MVP (D49); pole `milestone` w schemacie `effects_catalog.json` (D47) i nazwy typów efektów (D44); `scripts/sim/` – runner i `bot_base.gd` Twoje, `bot_*.gd` Analityka (D50).
Po co: spójność plików z decyzjami z 31.10.2026 (`DECYZJE.md` §2.18).
Kontrakt: termin M0; tylko poprawki spójności, bez zmiany zasad.
Blokuje: nie.
Zrobione: **mechanik 2026-10-31**, spójność z `DECYZJE.md` (D44–D50) potwierdzona przez Kustosza 2026-10-31 (diff `mechaniki/00, 01, 11, 14, 15`) (00, 01, 11, 15 poprawione; schemat `milestone` – Projektant zakłada `effects_catalog.json`; podział `scripts/sim/` opisany w `mechaniki/symulacja.md`).

### Q-015 · od: kustosz (decyzje D36–D53) → do: analityk · 2026-10-31 · ZAMKNIĘTE 2026-10-31 (M0)
Potrzeba: `docs/agenci/Analityk – plan.md`: wzmianki o Ruletce i zakładach oznaczyć jako wycofane / POZA_MVP (D49; plik jest identyczny z `docs/zrodla/Analityk_plan.md`, zrodla zostaje bez zmian); boty strategii `scripts/sim/bots/bot_*.gd` piszesz Ty od M2, runner i `bot_base.gd` Mechanik (D50).
Po co: spójność plików z decyzjami z 31.10.2026 (`DECYZJE.md` §2.18).
Kontrakt: termin M0; tylko poprawki spójności, bez zmiany zasad.
Blokuje: nie.
Zrobione (analityk, 2026-10-31): `docs/agenci/Analityk – plan.md` – Ruletka i zakłady zastąpione Próbami/Słojem Krwi albo oznaczone jako wycofane (D49); w §12 własność: boty strategii `scripts/sim/bots/bot_*.gd` Analityk od M2, runner i `bot_base.gd` Mechanik (D50). `docs/zrodla/` bez zmian.
Potwierdzenie Kustosza: treść zgodna z D49/D50. Własność pliku `docs/agenci/Analityk – plan.md` – pytanie do autora w `PYTANIA_DO_AUTORA.md` (Q14).

### Q-016 · od: mechanik (M0) → do: kustosz · 2026-10-31 · ZAMKNIĘTE 2026-10-31 (M0)
Zrobione (kustosz): odstępstwa (a)–(h) przyjęte do dokumentacji – kanonem jest kod i `API.md` / `ARCHITEKTURA.md` / `symulacja.md`: `Run.run_seed` (w `snapshot()` klucz `seed`); `Settings.load_settings()/save_settings()`; sygnały `EventBus` z jednym argumentem `payload: Dictionary`; `ScreenRouter` i `GameLoop` w `scripts/main/`; runner = `headless_runner.gd` + `sim_session.gd`; bot decyduje co 1 s gry; akcja `{id, kind, params, cost, enabled, why_disabled, label_key}`; klucze samouczka `TUT_*`. `SLOWNIK.md` §8–§10 poprawiony zgodnie z tym. Pliki `kamienie_milowe/M0_*.md` i `00_przeglad.md` (domena autora/Reżysera) zostają bez zmian – to dziennik planu; w razie sprzeczności obowiązuje `API.md` (stan kodu).

### Q-013 · od: kustosz (decyzje D36–D53) → do: grafik · 2026-10-31 · ZAMKNIĘTE 2026-10-31 (M0)
Potrzeba: `docs/grafika/01_przeniesienie_do_godota.md`: `Settings.gore_full` → `Settings.blood_mode` (D51); ścieżki scen §6 (`scenes/counter/` itd.) → `scenes/screens/<ekran>/` (D52); NinePatch – rozmiar ustalasz w M0 przy Theme i zgłaszasz kamieniowi (D53). `docs/STYL_GRAFICZNY.md` §5.7: akcja pomocników 10 klatek / hit 5 (D41) – plik STYL jest w Twojej domenie wg ZESPOL; `grafika/05_animacje.md` rozszerz o format JSON taśmy i `hit_frame` liczony od 0 (D40, tabele „od 1” opisać).
Po co: spójność plików z decyzjami z 31.10.2026 (`DECYZJE.md` §2.18).
Kontrakt: termin M0; tylko poprawki spójności, bez zmiany zasad.
Blokuje: nie.
Zrobione (grafik, M0): `01_przeniesienie_do_godota.md` (`blood_mode`, ścieżki `scenes/screens/`, tabela NinePatch), `STYL_GRAFICZNY.md` §5.7 (10 klatek / hit 5), `05_animacje.md` (format JSON taśmy, `hit_frame` od 0). Odstępstwa Grafika przyjęte: 9-patche 24/26/22/12 px ROBOCZE (D53, pierwotne 12×12 z M0 §5 nie mieściło ramki i cienia), pozycje `cellar.tscn` z makiety Piwnicy v4 (M0 §5 miało nakładające się współrzędne: 24+1512=1536) – opis w `docs/grafika/ekrany/cellar.md`; M0 §5 zostaje bez zmian (dziennik planu).
