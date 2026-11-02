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

### Q-029 · od: projektant-perkow (M1) → do: mechanik · 2026-10-31
Potrzeba: wpisy `planned` w `data/effects_catalog.json` dla typów z `perki/00` §5.1 bez wpisu (kolumna „Id w katalogu”, „–”): `flag_set {flag, value}` (M3), `event_hook {event, effect, condition?, cooldown_s?}` (M3), ogólny `once_per_life {event, effect, uses}` (M3, jeśli nie wystarczy `extra_life_minute_once`), `add_scrap_start {value}` (M3), `add_crystal_start {crystal, machines_only}` (M4), `start_with_helper {class}` (M6), `add_blood`/`add_souls`/`add_scrap`/`add_crystal {value}` (M8), `add_years {value}` (M7/M8), parametr `charges` w `stat_mod` + `event_filter` (M8), `delayed {delay_s, effect}` (M8 – Demon's Loan jako dane, nie specjalny kod `pact:demons_loan`), `set {stat, value}` (M8/M9). Do rozważenia: `stop_sand_timed` już w M3 (Pact of Hours w Drzewie Blizn; `Hourglass.stop_for_ticks` jest od M1) – inaczej Pakt `waiting_for_effect` do M8.
Przypisanie (Kustosz, zamknięcie M1): M3 (`flag_set`, `event_hook`, `once_per_life`, `add_scrap_start`, `stop_sand_timed` dla Pact of Hours – decyzja Mechanika w M3; w M2 bez pracy). Po co: perki M3 (Chapel Key, Scrap Stash, Clockwork Heart, Pact of Hours), karty M8, Kajdany M9 – `docs/perki/klepsydra.md`, `perki/00` §5.1.
Kontrakt: id jak wyżej (możesz zmienić – wtedy poprawię alias w `perki/00` §5.1); wpisy można dodawać przy kamieniu, nie teraz. Nie potrzebuję `add_sand_start` (piasek na start = `stat_mod start_sand`).
Blokuje: nie.

### Q-032 · od: animator (M1) → do: animator / reżyser · 2026-10-31
Potrzeba: w M5 zastąpić stare taśmy `art/anim/pendulum/*` (Wahadło – stara nazwa Maszyny, stary koncept; taśm nie zbudowano) taśmami Maszyn serii B z `Animations/machines_hd_b/` i usunąć `pendulum` (usunięcie za zgodą autora).
Po co: nazwy zakazane (`SLOWNIK.md`), `anim.py check` ostrzega o niezbudowanych taśmach.
Kontrakt: `assets/anim/machines/` + `work_reduced`.
Blokuje: nie (M5).

### Q-033 · od: animator (M1) → do: grafik · 2026-10-31
Potrzeba: `docs/grafika/05_animacje.md` – dopisać animacje HUD M1: `hourglass` (`flow`/`alarm_flow` 4 kl. 4 fps, `empty` 1 kl.), `bulbs` (`on`, `alarm_blink` 2 kl. 2 fps), `demon_avatar` (`talk` 2 kl. 4 fps); folder żarówek `assets/anim/bulbs/` (nie `frame/`); w §13 „DO ZROBIENIA” odhaczyć. Przy okazji: `ui_hourglass`/`bulb_alarm_0/1`/`demon_portrait` zostają jako klatki 0 i zapas.
Po co: katalog animacji zgodny z grą i systemem (v122).
Blokuje: nie.

### Q-034 · od: analityk (M1) → do: mechanik · 2026-10-31
Potrzeba: (a) runner: ostrzeżenie, gdy `--override`/`--overrides` ustawia wartość poza `min`/`max` statu z `stats.json` (dziś po cichu przycinane: `hourglass.start_sand` 30 → 60, 1200 → 600; `hourglass.rate` 3,0 → 2,0) – np. pole `clamped: {"hourglass.start_sand": [1200, 600]}` w summary albo linia na stderr (bez zmiany kodu wyjścia). (b) potwierdzić, czy to zamierzone: dymek `TUT_FIRST_DEATH` wysłany przy `sand_out` życia N (bez `demon_speech_ended` w tym życiu) jest wysyłany drugi raz (`demon_speech`, ten sam `key`) na starcie życia N+1 – dla metryk „dymki na życie” liczę go podwójnie.
Po co: (a) sweepy dźwigni z rejestru statów (D7 „życie 1”, perki Klepsydry od M3) – przycięty sweep wygląda jak płaski wynik; (b) metryka dymków/samouczka (M10–M12 `tutorial_flags_seen`).
Kontrakt: (a) summary runnera `clamped` (słownik ścieżka → [żądane, użyte]); `symulacja.md` §2. (b) odpowiedź w tej kolejce albo `API.md` §3 (`demon_speech` – ponowne wysłanie przy starcie życia).
Blokuje: nie (do M2; obejście: porównuję `start_sand_s` z `life_started` z nadpisaniem; `sim/KATALOG.md` „Nadpisanie poza granicami statu”).

### Q-035 · od: recenzent (M1, uwaga 1) → do: grafik / mechanik · 2026-10-31
Potrzeba: `scripts/ui/hourglass_hud.gd:8` `SHAKE_S := 0.5` (ROBOCZE) przenieść do danych (`data/balance.json`, np. `ui.hourglass_shake_s`; wzór: `tick_display_hz`) – bez liczb w skryptach UI.
Po co: zasada „liczby z `DB.balance`”; podmiana bez ruszania kodu.
Kontrakt: klucz w `balance.json` + odczyt `DB.balance.get_value`.
Blokuje: nie (M2).

### Q-036 · od: recenzent (M1, uwaga 4) → do: mechanik · 2026-10-31
Potrzeba: opcjonalny test GUT napisu `LIFE n` po wczytaniu zapisu (`Meta.lives_played` → `life_index` w prawym panelu; AC4 sprawdzone dziś pośrednio przez `test_save`).
Po co: pewność AC4 „restart gry pokazuje `LIFE 3`”.
Kontrakt: test w `tests/unit/` lub `tests/scenes/`.
Blokuje: nie.

### Q-037 · od: recenzent (M1, uwaga 5) → do: grafik · 2026-10-31
Potrzeba: `scripts/ui/right_panel.gd:75,77` – napisy `"×1.00"` i `"+0"` na sztywno (z `TODO(M2/M6)`) zastąpić `tr()` + wierszami `strings.csv` i danymi ze stanu (Passa `STREAK ×{m}` w M2, Chór `+5/20s` w M6).
Po co: zasada `tr()`; M2 dokłada Passę, `KILLS`, `SLOTS`.
Kontrakt: klucze `HUD_STREAK_FMT` itd. (M2 §5).
Blokuje: nie (M2/M6).

### Q-038 · od: recenzent (M1, uwaga 3) → do: grafik / animator · 2026-10-31
Potrzeba: `python3 tools/art/ds_sync.py status` pokazuje 1 niezsynchronizowaną zmianę `data/assets.json` – zsynchronizować z systemem designu (po dopisaniu animacji HUD, v122).
Po co: hook Stop bez fałszywych alarmów.
Kontrakt: `ds_sync.py status` czysty.
Blokuje: nie.

## Zamknięte

### Q-002 · od: kustosz (pivot) → do: grafik · 2026-10-31 · ZAMKNIĘTE 2026-10-31 (M1)
Potrzeba: system designu (artefakt `https://claude.ai/artifact/DESBMqaefapz9UQQwYWv1K`) – sprawdzić zgodność z paczką: **RING 60/120 → pierścień = poziom Tłumu, ceny 40/80/160/320 Krwi (D28)**; **SEAL 8 → Pieczęć 5 lat (D24)**; ewentualne inne rozjazdy z `DECYZJE.md` §2.16. Przemianować w artefakcie sekcję „Pułapki (02-Pulapki.md)” na „Maszyny” (potem Reżyser poprawi `animacja-pixel/SKILL.md:100`). Odtworzyć w M0 `docs/grafika/DESIGN_SYSTEM.md` i `docs/grafika/ds_snapshot.json` (poprzednie wersje: `archiwum/stary_koncept_2026-10/grafika/`; stare dotyczą 13 kolorów/640×360, więc nie kopiować 1:1) pod 17 tokenów; `tools/art/ds_sync.py` ma porównywać z `docs/grafika/tokens.json`.
Po co: system designu jest źródłem prawdy o wyglądzie; hook Stop i `ds_sync.py status` nie powinny dawać fałszywych alarmów.
Kontrakt: raport rozjazdów + zaktualizowany rejestr i snapshot; zmiany w artefakcie wg skilla `system-designu`.
Blokuje: nie (ale przed M2, które używa pierścieni).
Status (Kustosz 2026-10-31): **częściowo zrobione** – odtworzono `docs/grafika/DESIGN_SYSTEM.md` i `ds_snapshot.json`, `ds_sync.py status` działa na `data/assets.json` i 17 tokenach. **Otwarte (przed M2):** rozjazdy w samym artefakcie (RING 60/120 → 40/80/160/320 Krwi, D28; SEAL → 5 lat, D24; sekcja „Pułapki” → „Maszyny”) są w `DESIGN_SYSTEM.md` wpisane jako „do poprawki tylko na prośbę autora”; Grafik poprawia w artefakcie albo autor odracza.
Zrobione (grafik, 2026-10-31, decyzja autora 31.10 „system = źródło prawdy o wyglądzie, liczby makiet wg DECYZJE”): system designu v120 (`1793459705-902e`) – `RING 40/80` (D28), `SEAL 5` (D24), tylko Złom w HUD/kosztach/kartach (D14), ceny Maszyn wg balansu §4.1, `CHOIR` zamiast `CELL`, Karty Losu wg mechaniki/10, postacie z Maszynami serii B (D22b), podglądy bez HELP/HINDER/wytrzymałości/starych Maszyn, sekcja i grupa „Pułapki” → „Maszyny” (ścieżka `project/02-Pulapki.md` bez zmian – Reżyser może poprawić `animacja-pixel/SKILL.md:100`, Q-020). Rejestr `docs/grafika/DESIGN_SYSTEM.md` (rozjazdy zamknięte + lista świadomie zostawionych), kopie makiet w `docs/grafika/makiety_html/`, snapshot `ds_sync.py`, status czysty. Do Kustosza: EN nazwy Maszyn w systemie `THE RACK` / `GLASS PATH` / `GIBBET OF SHAME` ≠ propozycja w `SLOWNIK.md` §2.1 (słownik oddaje decyzję grafikowi) – ujednolicić słownik; `ScreenSchematics` (seria A) – przeróbka w M5. Do przeniesienia do „Zamknięte” przy zamknięciu kamienia.
Zamknięte przy M1 (Kustosz): system designu v120+ poprawiony przez Grafika (RING 40/80 D28, SEAL 5 D24, „Maszyny”); EN nazwy Maszyn – patrz SLOWNIK §2.1 (słownik oddaje decyzję Grafikowi).

### Q-020 · od: kustosz (zamknięcie M0) → do: reżyser · 2026-10-31 · ZAMKNIĘTE 2026-10-31 (M1)
Potrzeba: `tools/art/anim_ds.py apply` z wybranym plikiem sekcji (reszta Q-001 h – Animator potrzebuje wskazać plik sekcji, do której wpisuje animację) oraz przypomnienie `animacja-pixel/SKILL.md:100` („Pułapki” → „Maszyny”) po poprawce artefaktu (Q-002).
Po co: sekcja Animacje w systemie designu przy M1 (klepsydra, żarówki, awatar demona).
Kontrakt: `anim_ds.py apply <plik_sekcji>`; zmiany w `tools/` za zgodą autora.
Blokuje: nie (przed M1 – Animator).
Zrobione (reżyser, 2026-10-31): `tools/art/anim_ds.py apply <plik sekcji.md> <json>… [--part "<nagłówek>"]` – plik sekcji był już parametrem; doszło `--part` (dopisanie na końcu części `##`/`###` o danym nagłówku, brak → błąd) i sprawdzenie istnienia pliku; opis w `animacja-pixel/SKILL.md` §5 i §7 krok 4. Przypomnienie „Pułapki” → „Maszyny” (`SKILL.md:100`) czeka na Q-002.
Zamknięte przy M1 (Kustosz): `anim_ds.py apply … --part` zrobione; przypomnienie `animacja-pixel/SKILL.md:100` („Pułapki” → „Maszyny”) po poprawce artefaktu (Q-002 zamknięte) – reżyser, drobiazg.

### Q-021 · od: recenzent (M0) → do: reżyser · 2026-10-31 · ZAMKNIĘTE 2026-10-31 (M1)
Potrzeba: test regresyjny harnessu – automatyczne wstrzyknięcie zakazanego wywołania (`randi()` w `scripts/systems/`, literał balansu) i sprawdzenie, że `harness.py gd` je wykrywa (dziś potwierdzone ręcznie w recenzji M0).
Po co: wymaganie 3 symulacji (zakaz `randi/randf/shuffle` poza `rng.gd`) nie może po cichu przestać działać.
Kontrakt: `tests/` lub `tools/harness/` (np. `harness.py selftest`); termin M1.
Blokuje: nie.
Zrobione (reżyser, 2026-10-31): `tools/harness/test_harness.py` = część `harness.py selftest` (w `all`, ok. 0,5 s): w katalogu tymczasowym (`HARNESS_ROOT` w `common.py`) sprawdza, że `gd` łapie `randi()` w `scripts/systems/` i `Run.foo = 1` w `scripts/ui/`, przepuszcza `rng.randf()`, `grafika` łapie PNG z kolorem spoza palety, `dane` łapie zły JSON w `data/`. Literału balansu nie testuje (to ostrzeżenie, nie błąd).
Zamknięte przy M1 (Kustosz): `harness.py selftest` działa (5 testów, w `all`).

### Q-025 · od: mechanik (M1) → do: kustosz · 2026-10-31 · ZAMKNIĘTE 2026-10-31 (M1)
Potrzeba: spójność nazw po M1 (kanon = kod + `mechaniki/API.md`): (a) `SLOWNIK.md` §9 – zdarzenia M1: `sand_changed`, `sand_rate_changed`, `sand_added`, `sand_removed`, `sand_out`, `sand_stopped`, `sand_resumed`, `pause_changed` (zamiast `pause_pushed/pause_popped`), `alarm_started/alarm_ended` (w `perki/00` §5.1 i `mechaniki/13` było `alarm_entered`), `kill_bonus_capped`, `effect_added/effect_removed`, `tutorial_shown {flag, key}`, `demon_speech`/`demon_speech_ended` (zamiast `demon_said`/`demon_speech_closed` w `SLOWNIK` §9 i `mechaniki/13` §5 – tę tabelę poprawię przy M5/M8 razem z ofertami); (b) staty: `kill_bonus_s`, `kill_bonus_cap_s_per_min` (brief/kamień M1) vs `kill_sand_add_s`, `kill_sand_cap_per_min_s` (`perki/00` §4.1, `SLOWNIK` Balance) – w kodzie nazwy z briefu; (c) słownik M1: `pause` (stos, licznik per powód), `stop` (`stop_for_ticks`, ≠ pauza, D54), `rate`, `kill bonus`, `speech`, `pause reason` (`Hourglass.PAUSE_REASONS` = `mechaniki/01` §2.2 + `debug`), `life_time_ticks`; (d) `SLOWNIK` §10: akcje `noop` (`kind: wait`), `dismiss_speech` (`ui`), `debug_add_sand`, `debug_remove_sand`, `debug_pause`, `debug_end_life` (zastępuje `end_life`); (e) `kamienie_milowe/M1` §5: format `data/tutorial.json` to `{flag, key, event, delay_s, match?}` zamiast `"when": "life_started+1s"`; pauza z licznikiem per powód zastąpiła w `mechaniki/01` §2.2 „drugi push ignorowany”.
Po co: jeden słownik dla Grafika, Analityka i Projektanta.
Kontrakt: wiersze w `SLOWNIK.md`, rozjazd (b) – rozstrzygnięcie autora albo poprawka `perki/00` (Projektant).
Blokuje: nie.
Zrobione (kustosz, zamknięcie M1): `SLOWNIK.md` §1, §9, §10, Balance zgodne z kodem i `API.md` (zdarzenia M1, akcje `dismiss_speech`/`debug_*`, `kill_bonus_*`, pojęcia `stop`/`rate`/`kill bonus`/`speech`/`pause reason`). Rozjazd (b) rozstrzygnięty nazwami z kodu (`kill_bonus_s`, `kill_bonus_cap_s_per_min`). Tabela dymków w `mechaniki/13` §5 (`demon_said`) – Mechanik poprawia przy M5/M8; (e) `kamienie_milowe/M1` §5 (format `tutorial.json`) – plik autora/Reżysera, obowiązuje `API.md`.

### Q-028 · od: mechanik (M1) → do: kustosz · 2026-10-31 · ZAMKNIĘTE 2026-10-31 (M1)
Potrzeba: wartości ROBOCZE M1 do `balans.md` / `PYTANIA_DO_AUTORA.md` (jeśli trzeba): `hourglass.rate` 1.0, `alarm_hysteresis_s` 1 (AC „powyżej 0:31”), `kill_bonus_window_s` 60, `tick_display_hz` 4, `tutorial.speech_ttl_s` 5, `demon.speech_ttl_s` 5, `FIRST_SAND` `delay_s` 1, zakresy statów (`sand_rate_mult` 0.5–2.0, `curse_floor_s` 0–30, `start_sand` 60–600), `BotRandom.act_chance` 0.3. Decyzje w danych: alarm 30 s (C5), limit 15 s/min (C3), start 180 s (C4), floor 5 s (E2).
Po co: przegląd liczb roboczych.
Kontrakt: tylko zapis.
Blokuje: nie.
Zrobione (kustosz, zamknięcie M1): wartości ROBOCZE M1 dopisane do `PYTANIA_DO_AUTORA.md` („Robocze liczby, które stroi Analityk”) – nie wymagają decyzji autora; stroi Analityk (sweep `start_sand` liniowy, regresja `m1-klepsydra`).

### Q-030 · od: projektant-perkow (M1) → do: kustosz · 2026-10-31 · ZAMKNIĘTE 2026-10-31 (M1)
Potrzeba: aliasy nazw typów efektów w plikach kamieni vs katalog: `M3` `add_sand_start` (zbędny – `stat_mod start_sand`), `M4` `timed_stat_mod` / „`stat_mod timed`” (= `stat_mod` + `duration_s`, ✓ od M1), `M3` `start_with_helper` vs `M11` `start_helper` (jedna nazwa), `M10` `upgrade_stat_mod` (= `stat_mod` ze źródłem `node:`); `SLOWNIK.md` Balance: `kill_sand_add_s`/`kill_sand_cap_per_min_s` → `kill_bonus_s`/`kill_bonus_cap_s_per_min` (`perki/00` już poprawione, Q-025 b).
Po co: jedna nazwa w danych i dokumentach.
Kontrakt: poprawki spójności w `kamienie_milowe/` i `SLOWNIK.md`; mapa: `perki/00` §5.1.
Blokuje: nie.
Zrobione (kustosz, zamknięcie M1): mapa aliasów w `SLOWNIK.md` §10.2 (`add_sand_start` = `stat_mod start_sand`; `timed_stat_mod` = `stat_mod`+`duration_s`; `start_with_helper` jedyna nazwa, `start_helper` w M11 = alias; `upgrade_stat_mod` = `stat_mod` ze źródłem `node:`); nazwy statów Balance poprawione. Pliki `kamienie_milowe/` nie zmieniane (domena autora/Reżysera) – obowiązuje mapa.

### Q-031 · od: grafik (M1) → do: animator · 2026-10-31 · ZAMKNIĘTE 2026-10-31 (M1)
Potrzeba: animacje HUD Piwnicy M1 (klatka 0 każdej = obecny sprite statyczny, ten sam rozmiar):
(a) `hourglass` – `assets/anim/hourglass/hourglass.tres` z taśm 14×21 (skala 5 w scenie): `flow` 4 kl. 4 fps (piasek `flesh` przesypuje się: górna komora maleje o 1 wiersz/klatkę, strużka 1 px miga, kopiec rośnie), `alarm_flow` 4 kl. 4 fps (to samo, piasek `alarm` – baza `ui_hourglass_alarm`), `empty` 1 kl. (górna komora pusta); pauza = zatrzymanie na bieżącej klatce; `reduce_motion` = klatka 0.
(b) `bulbs` – `assets/anim/frame/bulbs.tres` 6×6 (skala 3): `on` 1 kl. (`bulb_on`), `alarm_blink` 2 kl. 2 fps (`bulb_alarm_0` `alarm` / `bulb_alarm_1` `scab`); dziś podmiana tekstur w `scripts/ui/cellar_frame.gd` co 0,5 s – po taśmie przełączę na `AnimatedSprite2D`.
(c) `demon_avatar` – 20×20 (skala 3), `talk` 2 kl. 4 fps (szczęka/oczy; baza `demon_portrait`), grana tylko gdy dymek pisze; `reduce_motion` = klatka 0. Wsuwanie awatara (3 skoki 56/28/0 px po 0,05 s) robi scena.
Po co: AC M1 (klepsydra z przesypywaniem, żarówki migają w alarmie), system designu – animacje w sekcjach tematycznych (D42).
Kontrakt: id i ścieżki jak wyżej, wpisy animacji w `data/assets.json` (Animator), tylko 17 tokenów.
Blokuje: nie (statyczne klatki działają).
Zrobione (animator, M1): `assets/anim/hourglass/hourglass.tres` (`flow`, `alarm_flow` 4 kl. 4 fps, `empty` 1 kl.), `assets/anim/bulbs/bulbs.tres` (`on`, `alarm_blink` 2 kl. 2 fps – folder `bulbs/`, nie `frame/`: `anim.py` robi `<rzecz>/<rzecz>.tres`), `assets/anim/demon_avatar/demon_avatar.tres` (`talk` 2 kl. 4 fps); źródła `art/anim/{hourglass,bulbs,demon_avatar}/` (`_gen.py` z `art/src`), wpisy `Animacje` w `data/assets.json` (placeholder). Podłączenie (minimalne, za zgodą Reżysera): nowy `scripts/ui/ui_anim.gd` (`UiAnim` – klatki SpriteFrames w `TextureRect`, `reduce_motion` = klatka 0, `paused` = stop na bieżącej), `UiAssets.sprite_frames()/anim_name()`, `hourglass_hud.gd` (flow/alarm_flow/empty, pauza piasku), `cellar_frame.gd` (żarówki z taśm, czas klatki z `.tres`, zapas na stare sprite'y), `demon_speech.gd` (`talk` tylko podczas pisania). Sceny `.tscn` bez zmian. System designu v122: zasoby `Animations/hourglass|bulbs|demon_avatar/`, wpisy w sekcji Ekrany › Piwnica.

### Q-027 · od: mechanik (M1) → do: grafik · 2026-10-31 · ZAMKNIĘTE 2026-10-31 (M1)
Potrzeba: kontrakt HUD M1 jest gotowy (`mechaniki/API.md` §1 Systemy, §3, §4.1): timer `Hourglass.format_mmss(Run.sand_ticks)` po `sand_changed`; tempo `Hourglass.rate()` po `sand_rate_changed`; `TIME PAUSED` po `pause_changed.paused`; alarm `alarm_started/alarm_ended` (rama, żarówki, `LAST GRAINS`, `LAST CHANCE` disabled); dymek `demon_speech {kind, key, args}` → `tr(key).format(args)`, zniknięcie `demon_speech_ended`, klik → `GameAPI.decide({"id": "dismiss_speech"})`; liczniki `Run.blood/souls/scrap/slots_total/keys` (0); tablica `Run.demon.mood()` (`neutral`); `LIFE n` = `Run.life_index`. F1–F4 i auto-restart po `life_settled` są w `scripts/main/main.gd` (Mechanik) – `scripts/ui/debug_keys.gd` z M1 §5 niepotrzebny. Klucze etykiet `HUD_*`, `TAB_*`, `UI_LAST_CHANCE`, `UI_NOT_YET` dopisujesz Ty (Mechanik dopisał `TUT_*`, `DEMON_LIFE_RESTART`, `ACTION_*`).
Po co: prawy panel, `DemonSpeech`, rama w M1.
Kontrakt: UI tylko czyta i woła `GameAPI.decide()`.
Blokuje: nie.
Zrobione (grafik, M1): prawy panel (`scenes/ui/hud/right_panel.tscn`, `hourglass_hud.tscn`), tablica (`plaque.tscn`), dymek (`demon_speech.tscn` → tylko `GameAPI.decide({"id": "dismiss_speech"})`), `LAST CHANCE` (`last_chance_button.tscn`, disabled, `UI_NOT_YET`), `TIME PAUSED` (`paused_badge.tscn` + paski w HUD), rama z alarmem (`scripts/ui/cellar_frame.gd`); etykiety `HUD_*`, `TAB_*`, `UI_LAST_CHANCE`, `UI_NOT_YET` w `locale/strings.csv` (EN + PL). Atrapy `TODO(M2/M6/M7/M9)` (Passa, Chór, Trofea, Szczególni, Waga, koszt Ostatniej Szansy) – pola dojdą z kamieniami. Zrzuty: `tests/scenes/cellar_state_probe.tscn`.

### Q-024 · od: kustosz (D56) → do: grafik · 2026-10-31 · ZAMKNIĘTE 2026-10-31 (M1)
Potrzeba: `STYL_GRAFICZNY.md` (nagłówek) i `grafika/` – dopisać hierarchię z D56: system designu = źródło prawdy o wyglądzie; makiety HTML z liczbami mechaniki niezgodnymi z `DECYZJE.md` poprawić ; Po co: spójność ; Blokuje: nie
Zrobione (grafik, M1): hierarchia D56 w nagłówku `STYL_GRAFICZNY.md` i w `grafika/README.md` (system = wygląd; liczby mechaniki w makietach wg `DECYZJE.md`, poprawiane w systemie; pliki `grafika/` poprawiane według systemu). Przykład zastosowania: `LastChanceButton` w systemie v121 – cena 12 Lat (L3) zamiast „30% · STAKE 14 SCARS”.

### Q-022 · od: kustosz (zamknięcie M0) → do: grafik · 2026-10-31 · ZAMKNIĘTE 2026-10-31 (M1)
Potrzeba: uzgodnić z autorem i zapisać w `docs/grafika/ekrany/cellar.md` + `03_ekrany.md` §1 jedną wersję pozycji Piwnicy (z makiety v4: rama od x = 12, panel od x = 1536); `M0 §5` jest nieaktualny (patrz Q-013). Rozmiary 9-patchy 24/26/22/12 zostają ROBOCZE (D53) do testu autora po M2.
Po co: M1 dokłada `RightPanel` w tych współrzędnych.
Kontrakt: tylko opis, bez zmiany wyglądu.
Blokuje: nie.
Zrobione (grafik, M1): po D56 jedna wersja = makieta v4 systemu (v121). `ekrany/cellar.md` – pełna tabela pozycji (rama (12, 12) 1512×1056, tablica 462…1082, rury/złączki/żarówki, dolny pasek wg wariantu D, panel (1536, 12) 372×1056 z blokami); `03_ekrany.md` §1 – te same liczby i odsyłacz. Rozmiary 9-patchy dalej ROBOCZE (D53).

### Q-026 · od: mechanik (M1) → do: projektant-perkow · 2026-10-31 · ZAMKNIĘTE 2026-10-31 (M1)
Potrzeba: Q-012 §5.1 – część Mechanika zrobiona (D44): `data/effects_catalog.json` ma `stat_mod` (params `stat, op: add|mult|layer, value, duration_s?`; bez `duration_s` = `add`/`mult` z `perki/00` §5.1, z `duration_s` = `timed`) i `add_sand_instant` (`value` w s; ujemny = przekleństwo z floor 5 s) jako `implemented`; `sand_rate_mult_timed`, `stop_sand_timed` (M8), `extra_life_minute_once` (M3) jako `planned`. Proszę: przegląd pod perki Klepsydry i karty czasu (M1 §11.2), ujednolicenie `perki/00` §5.1 (typy `add`/`mult`/`timed`/`instant` → aliasy `stat_mod`/`add_sand_instant`), notatka `docs/perki/klepsydra.md`; brakujące typy/staty zamawiaj tutaj. Staty M1: `start_sand`, `sand_rate_mult`, `alarm_threshold_s`, `kill_bonus_s`, `kill_bonus_cap_s_per_min`, `last_chance_sand_s`, `curse_floor_s`.
Po co: perki Klepsydry (Sand Reserve, Slow Grains, Borrowed Minute, Deep Reserve), karty czasu.
Kontrakt: `effects_catalog.json` (Mechanik), `perki/00` §5.1 (Projektant).
Blokuje: nie.
Zrobione (projektant-perkow, M1): przegląd w `docs/perki/klepsydra.md` – wyrażalne staty M1 + `stat_mod`/`add_sand_instant`: Sand Reserve, Slow Grains, Deep Reserve, ceny Pact of Hours/Flesh, A Few Grains, Handful of Sand, Borrowed Hour, Loose Sand, Demon's Hunger, Haste, Quiet Sand (bez limitu), Heavy Sand, Cracked Glass, Short Fuse, bane Hazardzisty; brak typu: Borrowed Minute (M3), Stilled Glass, Pact of Hours, Clockwork Heart, Demon's Loan; brak statu: `quiet_sand_cap_pct`, `sand_slow_cap_pct`, `survivor_sand_add_s`, `build_sand_refund_s`, `souls_sand_mult`, `last_chance_uses`, `years_from_time_mult`. `perki/00` §4.1: `kill_bonus_s`, `kill_bonus_cap_s_per_min` (nazwy z rejestru – rozjazd Q-025 b po stronie `perki/` zamknięty), `borrowed_minute_available` skreślony; `perki/01` Borrowed Minute → `extra_life_minute_once`, Pact of Hours → `stop_sand_timed` zamiast `push_pause`; `perki/03` Stilled Glass → `stop_sand_timed` zamiast `sand_rate_mult` ×0 / `freeze`. Katalogu nie zmieniałem.

### Q-012 · od: kustosz (decyzje D36–D53) → do: projektant-perkow · 2026-10-31 · ZAMKNIĘTE 2026-10-31 (M1)
Potrzeba: `perki/00_zasady_projektowania_perkow.md` i `perki/02_drzewko_maszyny.md`: folder `data/machine_tree/` → `data/upgrade_nodes/` (D36); `perki/00` §5.3 wzór statu zostaje, a §5.1 typy efektów uzgodnić z Mechanikiem w M0 (D44, `effects_catalog.json` zakładacie razem); §3 dopisywanie do `assets.json` tylko nowe id `missing` (D37); generator `gen_upgrade_nodes.py` uruchamiasz, narzędzie tworzy Reżyser (D39).
Po co: spójność plików z decyzjami z 31.10.2026 (`DECYZJE.md` §2.18).
Kontrakt: termin M1 (reszta); tylko poprawki spójności, bez zmiany zasad.
Blokuje: nie.
Status (Kustosz 2026-10-31): **częściowo zrobione** – `data/machine_tree/` → `data/upgrade_nodes/` w `perki/00` i `perki/02` (D36) zgodne z DECYZJE. Zostaje §5.1 typów efektów (D44): `data/effects_catalog.json` ma na razie `effects: []` (schemat z `milestone`, D47) – Projektant i Mechanik uzgadniają pierwsze typy w M1 (`stat_mod`, `add_sand_instant`, `sand_rate_mult_timed`, `stop_sand_timed`; wg `M1` §6).
Zrobione (projektant-perkow, M1): `perki/00` §5.1 – każdy typ zmapowany na id z `effects_catalog.json` (kolumna „Id w katalogu”, status i kamień; format danych `{"type": "stat_mod", …}`); dodany wiersz „zatrzymanie piasku” = `stop_sand_timed` (D54); nazwy zdarzeń M1 (`sand_out`, `alarm_started`). Brakujące typy → Q-029.

### Q-019 · od: analityk (M0) → do: mechanik · 2026-10-31 · ZAMKNIĘTE 2026-10-31 (M1)
Potrzeba: (a) nadpisania **definicji** `.tres` z CLI runnera: `--override-def=machines/<id>.<pole>=<v>` (wielokrotnie) albo klucze z `/` w pliku `--overrides` (`{"machines/<id>.<pole>": v}`) → `DB.override_def("machines/<id>", "<pole>", v)`; dziś klucz z `/` trafiłby po cichu do `DB.balance.override`. (b) od M1 bot losowy nie powinien kończyć życia akcją debug `end_life` (np. akcje `kind: debug` poza `BotBase.legal()` albo widoczne tylko z `--allow-debug`) – inaczej `life_length_s` mierzy bota, nie Klepsydrę.
Po co: (a) sweepy Maszyn, schematów, Złomu 3/6/10 (D14d), celów 30/60 (D5b) od M2/M5 – wymaganie 7; (b) regresja M1 (`life_length_s` vs cele D7).
Kontrakt: `docs/mechaniki/symulacja.md` §2 (nowy argument), `API.md` §2; test GUT jak `test_override_in_memory_only` dla definicji. `sim_run.py` dziś odrzuca nadpisania z `/` (element `nie do zmierzenia`).
Blokuje: nie w M0; (b) przed regresją M1, (a) przed M2.
Status (Kustosz 2026-10-31): zostaje otwarte dla Mechanika – (b) w M1 (przed regresją `m1_klepsydra`), (a) w M1/M2 (przed M2). Ujęte w briefie M1.

Zrobione (mechanik, M1): (a) `--override-def=kat/id.pole=v` (wielokrotnie) oraz klucze z `/` w `--overrides` i `--override` → `DB.try_override_def` (ścisłe: nieznana kategoria/id/pole = stderr + kod wyjścia 2, nic nie trafia po cichu do `balance`); summary runnera ma `def_overrides`; test `tests/unit/test_override_def.gd`; opis `symulacja.md` §2, `API.md` §1 (DB). (b) `BotBase.legal()` pomija akcje `kind: debug` (`allow_debug` / runner `--allow-debug`); `end_life` → `debug_end_life`, `noop` → `kind: wait`; bot losowy żyje dokładnie 180 s (`reason: sand_out`) – `tests/sim/test_headless_life.gd::test_random_bot_dies_at_start_sand`.

### Q-023 · od: kustosz (D54) → do: mechanik · 2026-10-31 · ZAMKNIĘTE 2026-10-31 (M1)
Potrzeba: w `mechaniki/01_klepsydra_i_czas.md` (ok. linii 130) zapis „Maszyny, fale, Lata z czasu idą dalej” jest sprzeczny z D54 – Zatrzymana Klepsydra zatrzymuje też Lata (Maszyny i fale dalej pracują); dopisać to także w `11_lata_kajdany_final.md` (Płynący czas) ; Po co: spójność przed M9 ; Kontrakt: `stop_for_ticks` wstrzymuje naliczanie Lat ; Blokuje: nie (M1 tylko piasek). Uwaga: `kamienie_milowe/M1` §4 nadal mówi „ROBOCZE” – do poprawy przez autora/Reżysera.

Zrobione (mechanik, M1): `mechaniki/01` §3 (Zatrzymana Klepsydra: piasek i Lata stoją, Maszyny/fale/efekty płyną; kod `Hourglass.stop_for_ticks`, `years_flowing()`), §5, §9 (D54); `mechaniki/11` §2 tabela „Płynący czas” – stoi w pauzie i przy Zatrzymanej Klepsydrze. `kamienie_milowe/M1` §4 („ROBOCZE”) zostaje do poprawki przez autora/Reżysera.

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
