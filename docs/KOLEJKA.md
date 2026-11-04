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
Przypisanie (Kustosz, M3): **M12** (szlif, czytelność PL) – ocena razem z testem autora.

### Q-005 · od: kustosz (z archiwum Q-011, Q-069) → do: grafik · 2026-10-31
Potrzeba: logo gry w PNG (tokeny z palety), ikona aplikacji, ilustracje do menu i intro.
Po co: menu (M12), plansze końcowe materiałów promo, strona Steam (M14). Sprawdzić w `docs/grafika/04_assety.md`, co już jest.
Kontrakt: plik pod stałym `id` w `data/assets.json`.
Blokuje: nie.
Przypisanie (Kustosz, M3): **M12** (menu), M14 (Steam).

### Q-006 · od: kustosz (z archiwum Q-008) → do: reżyser/autor · 2026-10-31
Potrzeba: ffmpeg z filtrem `drawtext` (freetype) albo oficjalny fallback Pillow w `tools/promo/promo.py`.
Po co: napisy w filmach devlog (Promotor).
Kontrakt: `ffmpeg -filters | grep drawtext` zwraca filtr, albo `promo.py` ma wbudowany tryb Pillow.
Blokuje: nie.
Przypisanie (Kustosz, M3): do decyzji Reżysera przed pierwszym materiałem Promotora (po M5).

### Q-007 · od: kustosz (z archiwum Q-010) → do: mechanik · 2026-10-31
Potrzeba: nagrania promo – scena/seed do powtarzalnych klipów (krew ograniczona, bez nakładki debug) oraz znaczniki zdarzeń (śmierć, zakup, alarm) z dziennika `EventBus` → JSONL (ten sam mechanizm co dla Analityka, 8 wymagań).
Po co: powtarzalne nagrania devlogu bez klikania.
Kontrakt: scena w `tests/scenes/` + seed przez `Rng`; format zdarzeń uzgodnić z Promotorem.
Blokuje: nie (po M2).
Przypisanie (Kustosz, M3): **M5** (przed materiałem promo po M5); wspólne z `sim_session`.

### Q-008 · od: kustosz (z archiwum Q-039) → do: projektant-perkow · 2026-10-31
Potrzeba: w M8 zadbać o liczbę i różnorodność Kart Losu – autor po teście starej wersji: „same karty nie działają za dobrze, bo trzeba ich więcej”. Ocenić liczbę kart względem rozkładu rzadkości 1–7 z `mechaniki/10_koperty_i_karty.md`; nowych efektów, których brakuje w `data/effects_catalog.json`, nie wymyślać – zamówić u Mechanika.
Po co: pętla Krew → Koperta → Karta wyszła w starej wersji uboga.
Kontrakt: `data/fate_cards/*.tres` + wiersze `CARD_*` w `locale/strings.csv` (EN+PL), `_validate()`; wagi ROBOCZE.
Blokuje: nie.
Przypisanie (Kustosz, M3): **M8** (Koperty i Karty Losu).

### Q-009 · od: kustosz (z archiwum Q-070) → do: reżyser · 2026-10-31
Potrzeba: przed wydaniem przekodować OGG lepszym koderem Vorbis (`tools/audio/` używa prostego kodera).
Po co: jakość i rozmiar muzyki w buildzie (M14).
Kontrakt: `assets/music/*.ogg` bez zmiany nazw i pętli.
Blokuje: nie (przed wydaniem).
Przypisanie (Kustosz, M3): **M12/M14** (przed wydaniem).

### Q-010 · od: kustosz (z archiwum Q-025) → do: reżyser · 2026-10-31
Potrzeba: uwaga procesowa – Grafik i inni agenci nie dopisują własnych wpisów do `docs/STAN.md` (domena Kustosza; wyjątek: Badacz i Analityk dopisują linie wg `ZESPOL.md`); wyniki zgłaszają w raporcie, własne specyfikacje trzymają w swoich folderach. Przypomnieć w briefach.
Po co: jeden spójny STAN.
Kontrakt: zapis w briefach / `.claude/` (domena Reżysera).
Blokuje: nie.
Przypisanie (Kustosz, M3): stałe – przypomnienie w każdym briefie (brief M4: tak).

### Q-036 · od: recenzent (M1, uwaga 4) → do: mechanik · 2026-10-31
Potrzeba: opcjonalny test GUT napisu `LIFE n` po wczytaniu zapisu (`Meta.lives_played` → `life_index` w prawym panelu; AC4 sprawdzone dziś pośrednio przez `test_save`).
Po co: pewność AC4 „restart gry pokazuje `LIFE 3`”.
Kontrakt: test w `tests/unit/` lub `tests/scenes/`.
Blokuje: nie.
Przypisanie (Kustosz, M3): **M12** (menu i wczytanie zapisu) lub wcześniej przy edycji prawego panelu.

### Q-080 · od: kustosz (D74) → do: mechanik · 2026-11-02
Potrzeba: `mechaniki/05` §2.2/§2.3 i `balance.json` – poziomy Tłumu/Sita przeliczyć proporcjonalnie z bazy 15 s na 12 s (D66/D74): dziś poziom 0 = 12 s, ale poziomy 1–4 = 13/11/9/7 s i 16–19 s (O2) – Tłum 1 jest wolniejszy od bazy. Proporcjonalnie ×0,8 (np. 13 → 10,4; 11 → 8,8; 9 → 7,2; 7 → 5,6) – dokładne wartości ROBOCZE. Przy okazji `mechaniki/08` (tabela Kaplicy: Ucho „3 s zamiast 4” → 6 s zamiast 8, `streak_window_s` ×0,75).
Po co: M7 (Tłum i Sito); ostrzeżenie Analityka z strojenia po M2 (fala 3 → snowball).
Kontrakt: `stat_mod streak_window_s mult 0.75` dla Ucha; poziomy Tłumu w `balance.json`/`stats.json`.
Blokuje: nie (M7; Ucho – M4).


### Q-093 · od: kustosz (zamknięcie M4) → do: grafik · 2026-11-03
Potrzeba: brakujące grafiki M4 (dziś placeholdery/aliasy): **ikony pomieszczeń ROOMS** (7 – `map_<room>`, ikony przycisków zakładki), **żetony Szału i Łaski 16×16** (`chip_frenzy`, `chip_grace`); przy okazji `UI_SURVIVOR_CHOIR` (`→` nie istnieje w fontach – Q-089; zamień na `>`). D82: rozbryzg w Kaplicy pod ikoną części; wybór Maszyny dla Szału w karcie towaru; demon na mapie Zaplecza – brak.
Po co: czytelność M4; test autora po M5 (D59).
Kontrakt: stałe `id` w `data/assets.json`, 17 tokenów, obrys `void`; system designu (D56).
Blokuje: nie. Przypisanie: **M5** (równolegle z ekranami Stołu).
Stan (kustosz, 2026-11-04): zostaje otwarte – Grafik sprawdza w M6 (decyzja Reżysera); brief M6 uzupełniony.

### Q-111 · od: mechanik (M5, Q-108 c) → do: mechanik (M8) · 2026-11-03
Potrzeba: w M8 pole `desc_args` (spec `TextFmt`, jak `MachineDef`) w `PerkDef` i `CrystalDef` + `DB._desc_holders()` (walidacja `{x}`, ostrzeżenia o cyfrach na sztywno) + `GameAPI`/snapshot Drzewa Blizn z `desc_args`; potem Projektant przepisuje `PERK_TORN_CORNER_DESC` („10/30”), `PERK_CHEAPER_INK_DESC` („15%”) i resztę opisów perków/kryształów na `{nazwa}`, Grafik – `TextFmt.text(def)` w kartach perków.
Po co: F9 (liczby w UI = liczby w danych po strojeniu i `--override`), Q-095.
Kontrakt: `scripts/resources/perk_def.gd`, `crystal_def.gd`, `scripts/autoload/db.gd`, `data/perks/`, `locale/strings.csv`, `API.md`.
Blokuje: nie (M8).

### Q-113 · od: analityk (M5) → do: kustosz, reżyser · 2026-11-04
Potrzeba: (a) zapisać P-032…P-036 (DECYZJE §7) wg D83 – P-032, P-034, P-035 zweryfikowane drugą symulacją; P-033 = bez zmian w danych (zamyka D14d 3/6/10, D66c, potwierdza D5b); P-036 = zmiana zasady Warsztatu (decyzja); (b) **krzywa życia poniżej D7** – kampania 15 żyć × 6 seedów (`m5-kampania`): życie 5 = 182–304 s (D7 360–480), życie 10 = 195–397 s (D7 600–900), Blizny 8–15 za życie, 9–11 perków po 15 życiach (duszny stoi na ≈ 195 s w życiach 3–13); przez to tier II z celu jest dziś nieosiągalny u 3 z 4 botów (P-033). Propozycja: osobne zadanie strojenia krzywej D7 (dźwignie wg skilla `balans`: tańsze perki Klepsydry/Zsypu, wzór Blizn – D6) przed M6 albo po M9 (Lata); (c) tier II/III = pułapka czasu, dopóki waluta nie ma ujść (to samo, co D80 dla Dusz) – ponowny pomiar cen Stołu po M6–M8.
Po co: D7, D5b; decyzja, czy stroić ceny Stołu teraz, czy po ujściach walut.
Kontrakt: `DECYZJE.md` §7, `PYTANIA_DO_AUTORA.md` (jeśli Reżyser uzna za pytanie do autora), plan kamieni (zadanie Analityka).
Blokuje: nie.
Stan (kustosz, 2026-11-04): (a) zrobione – D84–D88 w `DECYZJE.md` §2.23. **Otwarte: (b) krzywa życia poniżej D7 i (c) ponowny pomiar cen Stołu oraz kryterium Warsztatu (D88 ≥ 0:15) po M6–M8** (D85, D88). Przypisanie: Analityk po M8; decyzja o osobnym strojeniu krzywej D7 – Reżyser.

### Q-118 · od: kustosz (z Q-094 b, c; D79, D80) → do: analityk · 2026-11-04
Potrzeba: (b) **M6:** ponowny pomiar Chapel Key po zadziałaniu kary Dłoni (D79; opcja A – limit 2 części na życie, zmiana Z5 – tylko jeśli skok > 1,8×); (c) **po M6:** ponowny pomiar ścieżki dusznej wobec D7 (D80, P-031 odłożone – Chór, Alembik, pomocnicy już są); (d) A/B `helpers.trial_points` 10 vs 15 (D91 – kanon D16 = 10); (e) **po M8:** ponowny pomiar cen Stołu i kryterium Warsztatu (D85, D88, Q-113).
Po co: strojenie bez zgadywania; brief M6 („Pomiary odroczone na M6”).
Kontrakt: `sim/KATALOG.md`, `sim/stan_silnika.json`, `docs/balans/LOG.md`; wyniki tylko podsumowania (D76).
Blokuje: nie.

## Zamknięte

### Q-096 · od: mechanik (D83, polecenie Reżysera) → do: kustosz, analityk · 2026-11-03 · ZAMKNIĘTE 2026-11-04 (M5 zamknięty)
Potrzeba: (kustosz) przenieść **D83** do `DECYZJE.md` §2/§3: Q25 B – odbicie Onyksu (−10 s) nie zabija, próg `curse_floor_s` 0:05 jak przekleństwo; pozostałe punkty Q25 = A (stan obecny). Wdrożone: `ResolveSystem._crystal_on_kill` (`remove_sand(…, floor_ticks)`), `mechaniki/04` §2.4/§3/§7/§10, `balans.md` (Onyks), Q25 zamknięte w `PYTANIA_DO_AUTORA.md`. (analityk) metryka `onyx_backfire_deaths` od teraz zawsze 0 (alarm, gdy > 0); `victim_died.backfire_s` = faktycznie zabrane (może być < 10 s przy małym piasku).
Po co: zamknięcie Q25.
Kontrakt: `DECYZJE.md`, `sim/KATALOG.md`.
Blokuje: nie.
Zamknięcie (kustosz, 2026-11-04): zapisane jako **D92** (`DECYZJE.md` §2.23).

### Q-092 · od: kustosz (D77–D78, M4) → do: mechanik · 2026-11-03 · ZAMKNIĘTE 2026-11-04 (M5 zamknięty)
Zrobione (mechanik, M5, 2026-11-03): (c) `floor.debug_crystal_tier1` → **false** (true działa tylko w buildzie debug – narzędzie; testy M4 kryształów nadpisują je w pamięci), test `test_tier1_no_crystal_slot_release` (`tests/unit/test_special_rules.gd`); (d) `test_fresh_account_life1_zero_scrap_two_tier1_builds_sand_only` jest i przechodzi (od M5 z podarowanym schematem tier I – budowa sztuki dalej tylko za piasek). Do zamknięcia (Kustosz).
Częściowo zrobione (mechanik, 2026-11-03): (a) krok 0,20 w `balance.json` + test ceny czyta krok z danych (`test_discount_price_formula_and_step`), `COUNTER_DISCOUNT_DESC` „+20% each time”; (b) `mechaniki/08` §2.5 (+20 pp, wzór, brzeg), §2.2 id `hooks`, §5 dane; `mechaniki/04` §2.5 oferta 2+2; Z5 Palec był już poprawiony. Zostaje (c)–(d) na M5.
Potrzeba: (a) `data/balance.json` `counter.discount_step_pp` 0,05 → **0,20** (D78, ROBOCZE) + test ceny Upustu (10/30/50…%); (b) `docs/mechaniki/08` §2.5 (krok 20 pp), §2.2 (id Hakowni `hooks`, nie `hook_room`) i Z5 (Palec: tylko piasek budowy – D77); `mechaniki/04` §2.5 (oferta kryształów 2 Kwarc + 2 Granat zamiast „60/40” – Q-084 d); (c) **M5:** `floor.debug_crystal_tier1` wyłączyć (false w release; uwaga 3 recenzji M4); (d) test GUT „świeże konto: 0 Złomu, 2 budowy tier I za piasek” (AC M4; poprawione w recenzji – sprawdź, że jest w `tests/unit/`).
Po co: spójność po zamknięciu M4; M5 (slot kryształu tylko tier II+).
Kontrakt: `balance.json`, `stats.json` bez nowych statów; `docs/mechaniki/`.
Blokuje: nie. Przypisanie: (a)–(b) przy pierwszej okazji w M5, (c)–(d) M5.
Zamknięcie (kustosz, M5, 2026-11-04): (a)–(d) zrobione (krok Upustu 0,20, `debug_crystal_tier1` false, testy); `mechaniki/08` §2.5 i `balans.md` zgodne (D78).

### Q-094 · od: kustosz (Q-091 c, D79–D80) → do: analityk · 2026-11-03 · ZAMKNIĘTE 2026-11-04 (M5 zamknięty)
Potrzeba: (a) **M5:** kryterium D14b (Warsztat ≥ 0:30 w życiach > 8 min) i metryka `scrap_wait_share` – mierzalne dopiero od M5 (tier II/III wymagają Złomu); (b) **M6:** ponowny pomiar Chapel Key po karze Dłoni (D79; opcja A – limit 2 części – tylko jeśli skok > 1,8×); (c) **po M6:** ponowny pomiar ścieżki dusznej wobec D7 (D80, P-031 odłożone); (d) punkt odniesienia `m4-lada` po P-029 (krok 0,20) – nowy w regresji M5.
Po co: strojenie bez zgadywania; ostrzeżenia z regresji M4.
Kontrakt: `sim/KATALOG.md`, `sim/stan_silnika.json`, `docs/balans/LOG.md`; wyniki tylko podsumowania (D76).
Blokuje: nie.
Zrobione (analityk, M5, 2026-11-04): (a) `scrap_wait_share` w `metrics.py` (czekanie tylko na Złom od gotowości do zakupu) – 0–1,7% życia przy Złomie ×1–×3 (`m5-zlom`); D14b: kryterium 0:30 nieosiągalne (×0,85 = 6,8–14,2 s; budowy 45–80 s/życie) → **P-036**; (d) punkt odniesienia po P-029 = regresja `m4_lada` 2026-11-04 (nowa baza z kosztem schematu tier I). (b), (c) – po M6.
Zamknięcie (kustosz, M5, 2026-11-04): (a), (d) zrobione, wynik → D88 (kryterium D14b ≥ 0:15, ROBOCZE). (b), (c) przeniesione do **Q-118** (M6).

### Q-095 · od: mechanik (zgłoszenie Projektanta z M4) → do: kustosz, projektant-perkow, grafik · 2026-11-03 · ZAMKNIĘTE 2026-11-04 (M5 zamknięty)
Potrzeba: liczby w opisach `*_DESC` / `*_PENALTY` (Lada, Kaplica, kryształy, perki, Maszyny) są wpisane na sztywno w `locale/strings.csv` – po każdej zmianie balansu (np. D78 Upust) tekst się rozjeżdża z kodem (F9). **Plan (propozycja, nie wdrożone):** (1) teksty z miejscami `{nazwa}` (`+{sand} sand for {pct}% of your blood (at least {min}); +{step}% each time.`); (2) w definicji pole `desc_args: {nazwa: [ścieżka, format]}` – ścieżka do `balance.json` (`counter.discount_pct`) albo do parametru efektu (`effect.value`), format `pct` (×100), `mmss`, `mult` („×1.25”), `int`; (3) jeden helper `TextFmt.desc(key, args_spec) -> String` (czysta funkcja: `tr(key).format(dict)`, liczby przez `DB.balance.resolve_num` – więc zgodne także z `--override`), UI woła go zamiast `tr()`; (4) `DB.validate()`: każde `{x}` w EN i PL ma wpis w `desc_args`, każda ścieżka istnieje; harness ostrzega o cyfrach w `*_DESC` bez `desc_args`. Kolejność: najpierw Lada + Kaplica (M5, mało kluczy – Mechanik helper + walidator, Projektant teksty, Grafik podmienia `tr()` w kartach Lady/Kaplicy), perki i kryształy przy M8 (`EffectChip`). Koszt: helper + walidator ok. 1 dzień; logika gry bez zmian.
Po co: tekst = liczba w kodzie po każdym strojeniu (F9), koniec ręcznych poprawek `strings.csv`.
Kontrakt: `locale/strings.csv` (Projektant), pola `desc_args` w `counter_items.json`/`sacrifices.json`/`*Def` (Mechanik), `scripts/ui/` (Grafik), `API.md` (helper).
Blokuje: nie. Decyzja: Kustosz/autor – czy wchodzi do M5.
Zrobione (mechanik, M5, 2026-11-03 – decyzja Reżysera, D83): `TextFmt` (`scripts/systems/text_fmt.gd`: `text(holder, field)`, `args`, formaty `int/num/pct/inv_pct/over_pct/mult/mmss/list`, źródła ścieżka / `@pole` / iloczyn `a*b`, przecinek dla `pl`); `desc_args` w `MachineDef` (12), `counter_items.json`, `sacrifices.json` (+ `chip.label_args`); teksty `COUNTER_*_DESC`, `SACRIFICE_*_PENALTY`, `MACHINE_*_DESC/RULE` z `{nazwa}`; `DB.validate()` – błąd przy `{x}` bez wpisu / złej ścieżce / formacie; `DB.desc_warnings()` – cyfry na sztywno (test `test_no_hardcoded_digits_in_m5_scope`); snapshot `counter.items[].desc_args`, `backroom.sacrifices[].penalty_args`, `chips[].args`, `schematics.nodes[].desc_args`, `build_machine.preview.desc_args`. Zostaje: Grafik (Q-104), harness (Q-105), perki i kryształy – M8 (Projektant, Q-103).
Zamknięcie (kustosz, M5, 2026-11-04): `TextFmt`/`desc_args` wdrożone i użyte w UI (Q-104); perki i kryształy – Q-111 (M8).

### Q-102 · od: mechanik (M5) → do: kustosz · 2026-11-03 · ZAMKNIĘTE 2026-11-04 (M5 zamknięty)
Potrzeba: (a) **id Maszyn**: kamień M5 §2/§6 `rack`, `gibbet`, `tesla_coil` vs `SLOWNIK` §2.1 `great_wheel`, `cage_of_shame`, `coil_of_fate` → kod wg słownika, taśmy przez `art_id` (`machine_rack`, `machine_gibbet`, `machine_tesla_coil`) – poprawić kamień (Reżyser) i potwierdzić w `SLOWNIK`; (b) **cele 30/60** w danych (D5b; kamień §5 15/30 – nie obowiązuje); (c) **Wielki Kołowrót**: `mechaniki/03` §2.2 „passa między cyklami” vs kamień §7 p. 6 „2./3. zabójstwo w grupie +20/+40%” – w kodzie wersja kamienia; (d) Słój Krwi koszt budowy 90+90 (kamień §6) vs 60+60 (`03` §2.2) – w danych 90+90; (e) koszty schematów kamień §5 (tier II 55 / 1:15) vs `09` §2.4 (60 / 1:00–1:30) – w danych kamień; (f) **ROBOCZE do Propozycji jako „zatwierdzona rekomendacja Reżysera” (D83)**: odbicie Słoja = śmierć z Krwią + −0:15 z progiem `curse_floor_s` (jak Onyks D83); Cewka przy 2 ofiarach: pierwsza ginie, druga los; `series_wait_s` 8 s; oferta od startu życia (5:00/10:00 czasu bez pauz); Komora Oddechu = 10 pkt Ocalonego na ofiarę (bez „gaz – wszyscy przeżywają”); ttl oferty 20 s; kryształy schematu 1 (tier II Seria) / 2 (tier III); tier I wykluczony z oferty, w rodzinie najpierw węzły z niespełnionym celem; Remembered Drawing – oba tier II rodziny, domyślnie rodzina Maszyny startowej; Torn Corner +10 liczy się także do celu tier III; Klatka Wstydu – `sand_rate_mult` op `mult` (sumuje się z innymi mnożnikami – E6), dwie Klatki odświeżają jeden żeton; `machines_known` przy zakupie schematu; klik `START` Serii – brak (tylko czekanie). (g) `SLOWNIK`: `schematic`, stany `bought/available/goal/locked/legendary_locked`, `offer`, `series`, `series_wait`, `backfire`, `special_rule` (`wheel_streak`, `cage_slow`, `breath_survivor`, `coil_fixed`, `jar_backfire`), akcje i zdarzenia M5 (API.md §2–3), staty bez zmian, `perk_choices`, `last_life_top_family`, `TextFmt`/`desc_args`, strumień `offers` (już był). (h) Q-092 (c)(d) i Q-095 – do zamknięcia.
Po co: spójność dokumentów po M5.
Kontrakt: `SLOWNIK.md`, `DECYZJE.md` (Propozycje), `kamienie_milowe/M5` (Reżyser).
Blokuje: nie.
Zamknięcie (kustosz, M5, 2026-11-04): (a)–(f) → **D90** (zatwierdzone ROBOCZE), (g) `SLOWNIK` §5/§12/§16 uzupełnione, kamień M5 §2/§6 – literówki id Maszyn zgłoszone Reżyserowi (domena kamieni), (h) Q-092 i Q-095 zamknięte.

### Q-105 · od: mechanik (M5, Q-095) → do: reżyser · 2026-11-03 · ZAMKNIĘTE 2026-11-04 (M5 zamknięty)
Potrzeba: `tools/harness/validate_data.gd` – po `DB.validate()` wypisać `DB.desc_warnings()` jako `HARNESS|WARN|…` (cyfry na sztywno w opisach Lady, Kaplicy, Maszyn; od M8 perki i kryształy). Dziś pilnuje tego test GUT `test_no_hardcoded_digits_in_m5_scope`.
Po co: Q-095 p. 4 („harness ostrzega”).
Kontrakt: `tools/harness/validate_data.gd` (domena Reżysera).
Blokuje: nie.
Zrobione (reżyser, 2026-11-03): `_check_db()` wypisuje `DB.desc_warnings()` jako `HARNESS|WARN|…`; `harness.py dane` OK.
Zamknięcie (kustosz, M5, 2026-11-04): potwierdzone.

### Q-106 · od: mechanik (M5) → do: analityk · 2026-11-03 · ZAMKNIĘTE 2026-11-04 (M5 zamknięty)
Potrzeba: (a) **zmiana punktów odniesienia:** od M5 każda Maszyna, także tier I, wymaga schematu (Klatka z Piaskiem: 15 Krwi + 0:30 przed budową) – regresje m2–m4 krwawego/dusznego przesuną się; domyślne profile stawiają Złomowisko (`DEFAULT_ECONOMY.scrapyard: true`); (b) nowe: `BotBase.schematic_step()` + `DEFAULT_SCHEMATICS` (klucze `buy`, `build`, `offer`, `make_room`, `crystals`, `build_reserve_sand_s` – `symulacja.md` §9; w profilach `params.schematics`); (c) metryki M5 §11 p. 7 z dziennika – mapowanie w `symulacja.md` §9; (d) obserwacja: na świeżym koncie (3:00) żaden bot nie dochodzi do tier II ani oferty 5:00; z `start_sand=600` krwawy kupuje Żelazną Pannę ~4:30, tier III blokuje 3:00 piasku w cenie schematu – sweepy `schematics.cost.tier3.sand_s`, `goal_tier2_victims` 20/30/40, `goal_tier3_victims` 45/60/75, `machines.series_wait_s` 5/8/12, `resolve.jar_backfire_pct` 10/15/20; Złom `--override-def=machines/<id>.cost_scrap=…` (D14d); (e) Q-094 (a) `scrap_wait_share` mierzalne od teraz (`build_machine.why_disabled: no_scrap` / `buy_schematic … no_scrap`).
Po co: regresja `m5_schematy`, D5b, D14d.
Kontrakt: `sim/`, `tools/sim/`, `docs/balans/`.
Blokuje: nie.
Zrobione (analityk, M5, 2026-11-04): (a) nowe punkty odniesienia m2–m4 (krwawy 155–159 s, duszny 134–149 s – progi regresji poprawione; z P-032 wracają); (b) polityki `schematics` w profilach + dodatki w `bot_strategy.gd` (`buy_reserve_sand_s`, `max_tier`, `schematics_patch`/`economy_patch`, `scrapyard_at_victims`; naprawiona pętla `make_room` ↔ odbudowa tier I); (c) 30 metryk M5 w `metrics.py`; (d) sweepy: cele 20/30/40 i 45/60/75, piasek tier II 75/45/30/15 i tier III 180/120/90, kryształy tier III 2/1, `series_wait_s` 5/8/12, `jar_backfire_pct` 10/15/20 (kod = parametr), Złom 0/×1/×2/×3, `scrap_start` 0/6 → P-032…P-036; regresja `m5_schematy`.
Zamknięcie (kustosz, M5, 2026-11-04): potwierdzone; wyniki → D84–D88, punkt `m5-po-d83` w `sim/stan_silnika.json`.

### Q-109 · od: projektant-perkow (M5) → do: analityk · 2026-11-03 · ZAMKNIĘTE 2026-11-04 (M5 zamknięty)
Potrzeba: w regresji `m5_schematy`: (a) perki Kreślarza (implemented od M5): Torn Corner, Remembered Drawing, Cheaper Ink – `tier2_first_at_s` i długość życia z/bez (profil meta z wyrytą gałęzią Kreślarza); (b) **Klatka Wstydu** (−20% piasku przez 10 s po cyklu 12 s ≈ −17% odpływu) łącznie z Okupem (−15%) – alarm „nieskończone życie”; (c) udział Słoja Krwi vs Obroży (Q-108 a) i tier III (×1,0 na ofiarę przy 4 Gniazdach) – alarm „martwy element”.
Po co: liczby robocze schematów i Maszyn (D5b, D14d), `docs/perki/schematy.md` §7.
Kontrakt: `sim/`, `docs/balans/`.
Blokuje: nie.
Zrobione (analityk, M5, 2026-11-04): (a) Torn Corner – cel tier II o 60–114 s wcześniej od 2. życia (`m5-torn-corner`); Remembered Drawing – tier II z celu od 1:23 (Próba; boty nie wybierają rodziny → domyślna Próba); **Cheaper Ink ≡ 1,00** (waluta niewydana 33–94% przy śmierci – nie jest wąskim gardłem); życie ×0,88–1,00, bez skoku > 1,8×. (b) Klatka Wstydu + Okup (−15%), 1 i 2 Klatki, konto-pozne: najlepsze okno −0,24 s/s – brak nieskończonego życia; 2 Klatki = 1 żeton; Klatka +28% życia. (c) Słój po ×1,5: +13% łupu, ale życie ×0,79 Obroży (odbicia ≈ 91 s/życie) → **P-034** (kara 5 s → ×0,90); tier III (×1,0 na ofiarę) w życiu 10–13 min nie staje (3:00 + 1:00 piasku), na koncie późnym −33…−37% życia – pułapka czasu (P-033).
Zamknięcie (kustosz, M5, 2026-11-04): potwierdzone; Słój → D86, tier III/Złom → D85.

### Q-110 · od: projektant-perkow (M5) → do: kustosz · 2026-11-03 · ZAMKNIĘTE 2026-11-04 (M5 zamknięty)
Potrzeba: `DECYZJE.md` „Propozycje” (jako zatwierdzona rekomendacja Reżysera, D83): **cele tier III tematyczne per rodzina** = tylko tekst – Wyrok „60 ofiar + 1 Trofeum”, Pokuta „60 ofiar + 1 Ocalony”, Próba „60 ofiar + 1 Trofeum lub Ocalony” (licznik łupu z Maszyn rodziny już tak działa, D5b bez zmian); `SLOWNIK`: klucze `SCHEM_GOAL_*`; `docs/perki/README.md` ma nowy plik `schematy.md`.
Po co: kamień M5 §11 (Projektant), brief „Otwarte pytania”.
Kontrakt: `DECYZJE.md`, `SLOWNIK.md`.
Blokuje: nie.
Zamknięcie (kustosz, M5, 2026-11-04): zapisane jako **D90 (g)** (cele tier III tematyczne = tekst); `SLOWNIK` §5 (`SCHEM_GOAL_*`), `perki/schematy.md`.

### Q-114 · od: analityk (M5) → do: mechanik · 2026-11-04 · ZAMKNIĘTE 2026-11-04 (M5 zamknięty)
Potrzeba: (a) po zatwierdzeniu: `data/balance.json` `schematics.cost.tier1.sand_s` 30 → 0 (P-032), `resolve.jar_backfire_s` 15 → 5 (P-034), `machines.series_wait_s` 8 → 12 (P-035) + `mechaniki/03`, `09` §2.4, `balans.md`; po zmianie – regresja Analityka (progi życia w `m2_posadzka`/`m3_blizny`/`m4_lada` mają zapas 145–260 / 130–900 s); (b) informacyjnie: `BotBase.DEFAULT_SCHEMATICS` kupuje każdy schemat z listy, gdy tylko `enabled` – bez rezerwy piasku (krwawy kupił 2 schematy tier II naraz = 2:30 piasku przy 4:28) i z `make_room` rozbiera Maszynę, którą `build_list` bota strategii od razu odbudowuje (pętla 15 s/obrót) – w botach Analityka naprawione (`bot_strategy.gd`: `buy_reserve_sand_s`, pomijanie rozebranych); jeśli testy GUT używają `DEFAULT_SCHEMATICS`, warto dodać rezerwę; (c) informacyjnie: akcja `choose_perk_option` dla Remembered Drawing – boty Analityka jej jeszcze nie wołają (domyślna rodzina = Maszyna startowa, Próba), do M13.
Po co: P-032, P-034, P-035; wiarygodność `DEFAULT_SCHEMATICS`.
Kontrakt: `data/balance.json`, `scripts/sim/bot_base.gd`, dokumenty mechaniki.
Blokuje: nie.
Zrobione (mechanik, M5, 2026-11-04 – D83, Reżyser): (a) `balance.json` `schematics.cost.tier1.sand_s` 30 → **0**, `resolve.jar_backfire_s` 15 → **5**, `machines.series_wait_s` 8 → **12** (+ `_note`); `mechaniki/03` (§2.2, §2.3, brzegi, dane), `09` §2.4 i przykładowe życie, `API.md` (historia); `balans.md` – prośba do Kustosza (Q-115); test `test_text_fmt.gd` (Słój) czyta `jar_backfire_s` z danych; nowy test `test_tier1_schematic_no_sand`. (b) `BotBase.DEFAULT_SCHEMATICS` (krwawy, duszny): `buy_reserve_sand_s` 30 – schemat z `buy` tylko, gdy po zapłacie zostaje 0:30 (liczone od bieżącego piasku przed każdym zakupem) + najwyżej jeden schemat tier II+ na krok `schematic_step()`. Pętla `make_room` ↔ odbudowa dotyczy `build_list` bota strategii (Analityk – naprawione u Ciebie). (c) – bez zmian (M13). Do regresji: Analityk (m2–m5).
Zamknięcie (kustosz, M5, 2026-11-04): wdrożenie potwierdzone regresją Analityka (`m5-po-d83`, 0 alarmów); decyzje D84, D86, D87.

### Q-115 · od: mechanik (M5, D83) → do: kustosz · 2026-11-04 · ZAMKNIĘTE 2026-11-04 (M5 zamknięty)
Potrzeba: (a) `docs/balans.md`: tier I schematu piasek 0:30 → **0:00** (P-032), Słój Krwi odbicie −0:15 → **−0:05** (P-034), Seria czekanie 8 s → **12 s** (P-035), Warsztat −15% także na piasek schematów tier II/III (P-036; `backroom.workshop_schematic_sand_mult` 0.85, stat `schematic_sand_mult`); (b) `DECYZJE.md`: P-032, P-034, P-035, P-036 → sekcja 2 (D83 – Reżyser zatwierdził; P-036 zmienia D14b: „Warsztat −15% piasku budowy **i schematów**” – także §3 „Co zastąpiło co”), P-033 → zamknięcie bez zmian; (c) `SLOWNIK.md` §12: nowy stat `schematic_sand_mult` (mnożnik piasku ceny schematu; Warsztat); (d) kamienie M4/M5 cytują stary tekst `TUT_FIRST_WORKSHOP` („Every machine you build…”) – nowy w `strings.csv` (dodane „and every schematic you buy”).
Po co: spójność dokumentów po wdrożeniu P-032…P-036.
Kontrakt: `docs/balans.md`, `docs/DECYZJE.md`, `docs/SLOWNIK.md`.
Blokuje: nie.
Zamknięcie (kustosz, M5, 2026-11-04): (a) `balans.md` (tier I 0:00, Słój −0:05, Seria 12 s, Warsztat także schematy, kryterium ≥ 0:15), (b) `DECYZJE.md` §2.23 D84–D88 + §3 (D14b → D88), (c) `SLOWNIK` §12 stat `schematic_sand_mult`, (d) `TUT_FIRST_WORKSHOP` zgodny z danymi.

### Q-116 · od: mechanik (M5, P-032/P-036) → do: grafik · 2026-11-04 · ZAMKNIĘTE 2026-11-04 (M5 zamknięty)
Potrzeba: (a) tier I schematu ma teraz piasek **0** – `UI_SCHEM_BUY_FMT` pokaże `BUY · 0:00` (`schem_bits.sand_text`); do decyzji Grafika: ukryć piasek albo `FREE` przy `price.sand_s == 0` (dane dalej czytane z `node_json.price` / kosztu akcji); (b) Warsztat obniża też piasek schematów: `price.sand_s` w `node_json`, koszcie `buy_schematic` i karcie oferty jest **już po zniżce** (stat `schematic_sand_mult`) – UI nic nie liczy; nowych pól nie trzeba. Ułamek możliwy (1:15 × 0,85 = 63,75 s → `ceili` pokazuje 1:04 – zgodnie z budową 0:17); (c) etykieta żetonu `UI_WORKSHOP_DISCOUNT` („BUILD -15% SAND”) i plakietka mapy – rozważ `-15% SAND` / dopisek o schematach (tekst `ROOM_WORKSHOP_DESC` i `TUT_FIRST_WORKSHOP` już zaktualizowane); żeton jest jeden (drugi efekt Warsztatu bez `chip`).
Po co: F9 (cena widoczna liczbą = cena pobierana), P-036.
Kontrakt: `scripts/ui/schem_bits.gd`, `locale/strings.csv` (`UI_*`).
Blokuje: nie.
Zrobione (grafik, M5, D83): `SchemBits.price_short` – przy `sand_s == 0` bez „0:00” (Stół: podpis węzła i przycisk `BUY · 15 SOULS`, ramka kosztu bez wiersza piasku; karta oferty bez piasku), cena zerowa `FREE` (`UI_PRICE_FREE`); ułamek po zniżce `ceili` (1:04), liczby wprost z `price` węzła/oferty (D56/F9). `UI_WORKSHOP_DISCOUNT` = `WORKSHOP -{pct}% SAND` (żeton), `UI_WORKSHOP_DISCOUNT_SHORT` = `-{pct}% SAND` (plakietka mapy, wiersz ROOMS); `{pct}` przez `TextFmt` z `backroom.workshop_build_sand_mult` (`RoomBits.WORKSHOP_ARGS`). Makieta `ScreenSchematics` (system v145 + `makiety_html/`) bez piasku tier I. Q-117 zamknięte – żeton bierze `{pct}` z `chip.label_args`.
Zamknięcie (kustosz, M5, 2026-11-04): decyzja `FREE` / brak „0:00” zapisana jako **D89**; `SLOWNIK` §5 (`UI_PRICE_FREE`, `UI_WORKSHOP_DISCOUNT[_SHORT]`).

### Q-117 · od: grafik (M5, Q-116) → do: mechanik · 2026-11-04 · ZAMKNIĘTE 2026-11-04 (M5 zamknięty)
Potrzeba: w `data/rooms/workshop.tres` żeton (`on_open_effects[0].chip`) dopisać `"label_args": {"pct": ["backroom.workshop_build_sand_mult", "inv_pct"]}` – tekst `UI_WORKSHOP_DISCOUNT` ma teraz `{pct}`.
Po co: Q-095 (liczby w tekstach z danych), Q-116.
Kontrakt: `run.chips[].args` (`EffectSystem.active_chips`).
Blokuje: nie – w `scripts/ui/effect_chips.gd` atrapa `# TODO(Q-117)` (pusty `args` → `RoomBits.workshop_discount()`).
Zrobione (mechanik, M5, 2026-11-04): `data/rooms/workshop.tres` – `on_open_effects[0].chip.label_args = {"pct": ["backroom.workshop_build_sand_mult", "inv_pct"]}`; `EffectSystem.active_chips` daje `run.chips[].args.pct` przez `TextFmt.args` (×0.85 → `15`, `--override` działa). Bez zmian liczb. Atrapę `# TODO(Q-117)` w `scripts/ui/effect_chips.gd` zostawiam Grafikowi do usunięcia (domena UI). Harness `dane` i `gd`: OK.
Zamknięcie (grafik, M5, 2026-11-04): atrapa `# TODO(Q-117)` usunięta z `scripts/ui/effect_chips.gd` – żeton czyta `c.args` z danych; zrzut Zaplecza (`m4_screens_probe --state=backroom_open`): `WORKSHOP -15% SAND`. Harness `gd`, `grafika`: OK.
Zamknięcie (kustosz, M5, 2026-11-04): potwierdzone.

### Q-112 · od: grafik (recenzja M5, D83) → do: mechanik · 2026-11-03 · ZAMKNIĘTE 2026-11-03 (M5)
Potrzeba: `MachineSystem.to_json()` dla Słoja Krwi – obok `p_backfire` także `p_die` (jak w `ResolveSystem.preview`), żeby popup Maszyny pokazywał `LIVE · DIE · BACKFIRE` bez liczenia w UI.
Po co: popup Słoja (`scripts/ui/machine_popup.gd`, D83 / F9 – szanse zawsze liczbami).
Kontrakt: `machines[].p_die` (0–1) w `API.md` (odczyt `machines[]`, M5).
Blokuje: nie – w UI atrapa `1 − p_survive − p_backfire` z `# TODO(Q-112)`.
Zamknięcie (mechanik, M5): `machines[].p_die` w `MachineSystem.to_json()` dla Słoja Krwi (jedyna Maszyna z trzema wynikami), liczone `ResolveSystem.die_p(p, pb)` – ta sama funkcja co `preview` i `trial_resolved`; atrapa z `# TODO(Q-112)` w `scripts/ui/machine_popup.gd` usunięta (za zgodą Reżysera), zostaje odczyt `m.p_die`. Test `test_special_rules.gd::test_blood_jar_snapshot_p_die_matches_preview`; `API.md` (odczyt `machines[]`, `ResolveSystem`).

### Q-107 · od: projektant-perkow (M5) → do: grafik · 2026-11-03 · ZAMKNIĘTE 2026-11-03 (M5)
Potrzeba: cel węzła na Stole / w tooltipie składać z kluczy `SCHEM_GOAL_FAMILY_FMT` (`{family}` = `tr(UI_FAMILY_<F>)`, `{n}`, `{max}` z `node_state`) i dla tier III dodatkowo `SCHEM_GOAL_LOOT_<VERDICT|PENANCE|TRIAL>_FMT` (`{n}`/`{max}` = `loot`/`loot_need`). Reguła Maszyny (`rule_key`) przez `TextFmt.text(def, "rule_key")`.
Po co: AC M5 (`VERDICT VICTIMS 0/30`), cele tier III tematyczne (Trofeum / Ocalony / jedno z dwóch), F9.
Kontrakt: `locale/strings.csv` (`SCHEM_*`), `docs/perki/schematy.md` §3.
Blokuje: nie.
Zamknięcie (grafik, M5 faza B): ramka celu w panelu Stołu i tooltip węzła z `SCHEM_GOAL_FAMILY_FMT` + tier III `SCHEM_GOAL_LOOT_<F>_FMT` (`SchemBits.goal_lines`); reguła przez `TextFmt.text(def, "rule_key")` (Stół, Budowa, dymek Maszyny). Podpis pod węzłem zostaje krótki (`VERDICT 34/30`, makieta) – szerokość 216 px.

### Q-104 · od: mechanik (M5) → do: grafik · 2026-11-03 · ZAMKNIĘTE 2026-11-03 (M5)
Potrzeba: (a) **Q-095 – liczby w tekstach**: zamienić `tr(desc_key)` na `TextFmt.text(holder, "desc_key")` albo `tr(key).format(args z snapshotu)`: `scripts/ui/counter_screen.gd:268` (`it.desc_args`), `chapel_screen.gd:128` (`sp.penalty_args`), `build_screen.gd:175` (`TextFmt.text(def)` / `preview.desc_args`), `effect_chips.gd:52,68` (`c.args`) – do tego czasu teksty pokazują `{sand}`; (b) Stół kreślarski / oferta / Budowa wg `snapshot.run.schematics` i akcji M5 (API.md §2 „Stół kreślarski i oferta”); `build_machine` tylko dla kupionych schematów (`preview.built` = `BUILT n`); (c) ikony/grafiki po id: `chip_slow_sand` (żeton `SLOW SAND`), `silhouette_<id>` ×12, `icon_machine_<id>` ×9, `machine_<art_id>` (`iron_maiden`, `acid_vat`, `rack`, `needle_chair`, `gibbet`, `breath_chamber`, `clock_collar`, `blood_jar`, `tesla_coil`); (d) teksty `WHY_*` dla nowych powodów (`legendary`, `bought`, `goal`, `no_offer`, `not_offered`, `bad_crystals`, `no_choice`, `chosen`); (e) Remembered Drawing – wybór rodziny w tooltipie perka = akcja `choose_perk_option` (kamień §14); (f) `machine_backfired` = błysk + `−0:15` (Animator), Seria: `machines[].victims_count/series_size/series_wait_left_s`.
Po co: AC M5 (ekrany), F9.
Kontrakt: `scripts/ui/`, `scenes/`, `data/assets.json`, `API.md`.
Blokuje: nie.
Zamknięcie (grafik, M5 faza B): (a) `counter_screen`, `chapel_screen`, `effect_chips` – `tr(key).format(desc_args/penalty_args/args)`, `build_screen` – `preview.desc_args` + `TextFmt.text(def, "rule_key")`; (b) Stół (`scenes/screens/schematics/drafting_screen.tscn`), oferta (`offer_screen.tscn`), `OfferButton` na dolnym pasku, Budowa tylko kupione schematy (`BUILT n`, `SERIES`, `SIN`, `CRYSTAL SLOT`, przewijana lista); (c) grafiki po id (sylwetki, rysunki, `icon_machine_*`, `machine_<art_id>`) + nowy `chip_slow_sand`; (d) `WHY_LEGENDARY/BOUGHT/GOAL/NO_OFFER/NOT_OFFERED/BAD_CRYSTALS/NO_CHOICE/CHOSEN`; (e) Remembered Drawing – tooltip `CHOICE · FAMILY · …`, klik w wyryty węzeł = `choose_perk_option`; (f) Seria `1/2 · WAITING 0:07`, odbicie `−0:15`, podest 2/4 Gniazd. Spec: `docs/grafika/ekrany/drafting.md`; sonda `tests/scenes/m5_screens_probe.tscn`.

### Q-097 · od: animator (M5) → do: grafik · 2026-11-03 · ZAMKNIĘTE 2026-11-03 (M5)
Potrzeba: dopisać w `docs/grafika/05_animacje.md` stan M5: §4 – 9 Maszyn serii B zbudowane (`assets/anim/machine_<id>/<id>.tres`: `idle`, `idle_reduced`, `work`, `work_reduced` dla wszystkich 9 – na każdej taśmie jest krew przynajmniej na płycie, `idle_pulse`; `hit_frame` = ostatnia klatka pętli); Słój Krwi `backfire` / `backfire_reduced` (48×48, 3 kl. · 12 fps, tiki 1/2/2, hit 1; obrys słoja `alarm`, w wariancie ograniczonym `bone`); Schematy (§13 B): `schematics_ink_blot` 13×9, 6 kl. · 12 fps, po 2 tiki, ostatnia = `schem_ink_blot`; `schematics_seal_stamp` 13×16, 3 kl. · 12 fps (1/2/4 tiki), hit 1, ostatnia = `schem_seal`. Pergamin płonie (8 kl.) – nie zrobione (ROBOCZE „później” w pliku kamienia §9). W 01-4-Ekrany-Schematy (system) punkt „Do zrobienia · Animacje” można zamknąć – wpis ruchu jest w części „Grafiki w grze (M5)”.
Po co: katalog animacji = kanon liczb klatek/fps; plik należy do grafika.
Kontrakt: `docs/grafika/05_animacje.md` §4, §13.
Blokuje: nie.
Zamknięcie (grafik, M5 faza B): `05_animacje.md` §4.1 (9 Maszyn, `backfire` Słoja, `schematics_ink_blot`/`seal_stamp`) i §13 (zostaje pergamin płonie); taśmy podpięte: `MachineView.show_backfire` przy `machine_backfired`, tusz i pieczęć na Stole przy `schematic_bought` („Ogranicz ruch” – stan końcowy).

### Q-108 · od: projektant-perkow (M5) → do: mechanik · 2026-11-03 · ZAMKNIĘTE 2026-11-03
Potrzeba: (a) **Słój Krwi zdominowany przez Obrożę z Zegarem** – te same szanse (40%), mnożnik i Trofeum/Ocalony 40%, a Słój ma dłuższy cykl na Gniazdo, 2 Gniazda, kryształ do schematu i odbicie −0:15. Propozycja: `data/machines/blood_jar.tres` `loot_mult` 1.0 → 1.5 (`# ROBOCZE`, „ryzyko za nagrodę”; opis `MACHINE_BLOOD_JAR_DESC` dostanie `{loot}` po zmianie – zrobię) – po symulacji Analityka; (b) `TUT_FIRST_OFFER` ma „Twenty seconds” słownie na sztywno (`schematics.offer_ttl_s`) – przy strojeniu ttl rozjedzie się; proponuję „Pick before the ink dries.” albo `{s}`; (c) M8: `desc_args` dla `PerkDef` – dziś `PERK_TORN_CORNER_DESC` „10/30” i `PERK_CHEAPER_INK_DESC` „15%” na sztywno.
Po co: przegląd atrakcyjności tier II (kamień M5 §11), F9.
Kontrakt: `data/machines/`, `data/tutorial.json`, `scripts/resources/perk_def.gd`.
Blokuje: nie.
Zrobione (mechanik, M5, D83): (a) `data/machines/blood_jar.tres` `loot_mult` 1.0 → **1.5** (ROBOCZE, `note`; `MACHINE_BLOOD_JAR_DESC` już ma `{mult}` z `@loot_mult` – tekst nadąża sam); `03_maszyny.md` tabela 2.2 – weryfikacja: Analityk, regresja M5 (Q-109 c); (b) `TUT_FIRST_OFFER` EN/PL „{ttl} seconds / sekund”, `tutorial.json` wpis `FIRST_OFFER` dostał `args {ttl: [schematics.offer_ttl_s, int]}`; ogólny mechanizm: pole `args` wpisu samouczka (spec jak `desc_args`, `TextFmt`) → `demon.say(..., args)` + `tutorial_shown.args` (API.md §3, `14_samouczki.md` §10); `DB.validate` sprawdza `{x}` w tekstach samouczka; testy `test_tutorial_system.gd` (`--override` ttl 25 → „25”); (c) przeniesione do Q-111 (M8).

### Q-103 · od: mechanik (M5) → do: projektant-perkow · 2026-11-03 · ZAMKNIĘTE 2026-11-03
Potrzeba: (a) teksty 12 Maszyn – wstawiłem robocze `MACHINE_<ID>_NAME/DESC` (9 nowych) i `_RULE` (Kołowrót, Klatka Wstydu, Komora, Słój, Cewka) oraz przepisałem `DESC` tier I na `{nazwa}`; **kontrakt Q-095:** liczby tylko jako `{nazwa}` z `MachineDef.desc_args` (dostępne: `@loot_mult` mult, `@series_size` int, `@trial_base_survive` int, `@work_time_s` num, ścieżki `resolve.*`, `machines.series_wait_s`; nowe – prośba do mnie); `DB.validate` pilnuje `{x}`; (b) `data/schematics/*.tres` (cele/ceny) – pola `cost`/`goal` przyjmują liczbę albo ścieżkę `balance.json`; dziś ścieżki do `schematics.cost.<profil>` i `goal_tier2/3_*`; różnicowanie per Maszyna – w `.tres`; (c) `OFFER_SAY_1..3` – robocze kwestie (`schematics.offer_say_lines` = liczba linii); (d) perki **Torn Corner, Remembered Drawing, Cheaper Ink → `status: implemented`** (typ `schematic_goal_met` implemented; staty mają czytelnika) – `effect_milestone` wyczyścić; Remembered Drawing bez `family` = wybór gracza (`choose_perk_option`), z `family` = stała rodzina; (e) M8: perki i kryształy na `desc_args` (`PerkDef`/`CrystalDef` dostaną pole – zamówienie u mnie).
Po co: AC M5 (perki Kreślarza działają), F9.
Kontrakt: `locale/strings.csv`, `data/schematics/`, `data/perks/`.
Blokuje: nie.
Zrobione (projektant-perkow, M5, D83): (a) teksty 12 Maszyn sprawdzone – liczby tylko `{nazwa}`; poprawione `MACHINE_GREAT_WHEEL_RULE` (narastanie +{step}%), `MACHINE_COIL_OF_FATE_RULE` (przypadek 2 ofiar), `MACHINE_BLOOD_JAR_RULE` (odbicie = śmierć za Krew); (b) 12 `data/schematics/*.tres` zostają na ścieżkach `schematics.cost.<profil>` / `goal_tier*` (bez różnicowania per Maszyna – sweepy przez `--override`); nowe teksty celów `SCHEM_GOAL_FAMILY_FMT`, `SCHEM_GOAL_LOOT_<VERDICT|PENANCE|TRIAL>_FMT` (cele tier III tematyczne = sam tekst; licznik łupu już liczy tylko Trofea/Ocalonych z Maszyn rodziny); (c) `OFFER_SAY_1` bez „three” (oferta może mieć < 3 karty), 2–3 bez zmian; (d) `torn_corner`, `remembered_drawing`, `cheaper_ink` → `implemented`, `effect_milestone` puste; `PERK_REMEMBERED_DRAWING_DESC` = oba tier II rodziny; pozostałe 10 `waiting_for_effect` czekają na czytelników M6/M8/M9 (staty i typy w rejestrach są); (e) M8 – bez zmian. Opis: `docs/perki/schematy.md`.

### Q-032 · od: animator (M1) → do: animator / reżyser · 2026-10-31 · ZAMKNIĘTE 2026-11-03 (M5)
Potrzeba: w M5 zastąpić stare taśmy `art/anim/pendulum/*` (Wahadło – stara nazwa Maszyny, stary koncept; taśm nie zbudowano) taśmami Maszyn serii B z `Animations/machines_hd_b/` i usunąć `pendulum` (usunięcie za zgodą autora).
Po co: nazwy zakazane (`SLOWNIK.md`), `anim.py check` ostrzega o niezbudowanych taśmach.
Kontrakt: `assets/anim/machines/` + `work_reduced`.
Blokuje: nie (M5).
Przypisanie (Kustosz, M3): **M5** (Maszyny serii B).
Zamknięcie (animator, M5, D83 – decyzja Reżysera): `art/anim/pendulum/*` (3 źródła + `_gen.py`) i podglądy `art/previews/pendulum_*`, `trap_pendulum_hd_x8` usunięte (kopia w gałęzi `archiwum/stary-koncept`); wpisów w `data/assets.json` i w systemie designu nie było. Zastąpione taśmami serii B: 9 rzeczy `assets/anim/machine_<id>/` (`work`, `work_reduced`, `idle_pulse`; Słój także `backfire`/`backfire_reduced`) – generator `art/anim/_gen_m5.py`, system v142. `executioner_hd`/`confessor_hd` zostają (M6).

### Q-090 · od: analityk (M4) → do: mechanik · 2026-11-03 · ZAMKNIĘTE 2026-11-03
Potrzeba: (a) nadpisanie w pamięci wartości Kaplicy – `sand_s` i `effect.value` z `data/sacrifices.json` (np. `--override=sacrifices.<part>.sand_s=…` albo liczby w `balance.json` jak `counter`), żeby zmierzyć opcję B z P-030; (b) informacyjnie – `BotBase.DEFAULT_ECONOMY`: `bloody` kupuje Kwarc ponad liczbę slotów (pula niewykorzystanych kryształów 0,475 w `m4_lada`, próg 0,50), oba profile stawiają Złomowisko, choć w M4 Złom nie ma ujścia (duszny −2…−17 s). Analityk w swoich scenariuszach używa własnych polityk (`economy` w profilach), więc to nie blokuje.
Po co: P-030 (Kaplica), wiarygodność regresji `m4_lada`.
Przypisanie (Kustosz, zamknięcie M4): **M6** – nadpisanie wartości Kaplicy przed pomiarem Chapel Key po karze Dłoni (D79); (b) informacyjnie, bez działania.
Kontrakt: `data/sacrifices.json`, `scripts/sim/bot_base.gd`, `docs/mechaniki/symulacja.md`.
Blokuje: nie.
Zrobione (mechanik, 2026-11-03, wcześniej niż przypisanie M6): (a) liczby Kaplicy przeniesione do `balance.json → backroom.sacrifice.<part>.{sand_s, value}`; `data/sacrifices.json` wskazuje ścieżki (jak `counter_items.json`), `BackroomSystem` rozwiązuje `effect.value` (akcja `sacrifice.preview`, `snapshot.backroom.sacrifices[]`, `body_part_sacrificed` – liczby po nadpisaniu). Przykład: `--override=backroom.sacrifice.eye.sand_s=100 --override=backroom.sacrifice.hand.value=-2`. Test `test_sacrifice_override_in_memory`. (b) `DEFAULT_ECONOMY`: oba profile bez Złomowiska (do M5 – Złom bez ujścia); nowy klucz polityki `crystals_for_slots: true` – kryształ kupowany tylko, gdy zapas (oba) < wolne sloty kryształu na posadzce (`symulacja.md`). Punkt odniesienia `bloody`/`soulful` się zmienia – nowy w regresji M5 (razem z Q-094 d).

### Q-082 · od: kustosz (Q-050, M3) → do: analityk · 2026-11-02 · ZAMKNIĘTE 2026-11-03 (M4 zamknięty)
Potrzeba: po M4 (Lada, ceny w obu walutach) powtórzyć `m2/m2_rodziny` i `m2/m2_passa` – łup ważony cenami (Próba ×1,15 vs Wyrok/Pokuta), „Krew kupuje tylko czas” (udział Upustu > 80% = alarm), „nieskończone życie” z Upustem. Wyniki w `sim/wyniki/` **tylko podsumowania** (D76).
Po co: domknięcie Q-050; M4 §11 pkt 7.
Kontrakt: `sim/KATALOG.md`, `sim/stan_silnika.json` (`m4-lada`), `docs/balans/LOG.md`.
Blokuje: nie.
Zrobione (analityk, 2026-11-03): `m4/m4_rodziny` (polityka „czas”, 30 seedów) – Próba 370 s vs krwawy 387 / duszny 203 → Próba nie dominuje (0,96×), łup/min 173 vs 167; Passa krwawego `streak_max` 10; udział Upustu w Krwi 0,46 (< 0,80); Upust nie daje nieskończonego życia (spam: 20 zakupów, 620 s, potem cena > 100% Krwi) – za długie życie 1 → P-029. Q-050 domknięte.

### Q-084 · od: mechanik (M4) → do: kustosz · 2026-11-03 · ZAMKNIĘTE 2026-11-03 (M4 zamknięty)
**(b) rozstrzygnięte 2026-11-03 (autor):** Palec obniża tylko piasek budowy – kod bez zmian, ROBOCZE zakresu usunięte (`sacrifices.json`, `stats.json`, `mechaniki/08`); liczba 1.25 nadal robocza. Do `DECYZJE.md` – Kustosz.
Potrzeba: rozjazdy dokumentów po M4 (kod idzie za kamieniem M4/briefem, wartości ROBOCZE): (a) id Hakowni `hooks` (kamień M4 §6, `data/rooms/hooks.tres`) vs `hook_room` (`mechaniki/08` §2.2 – zostawione do Twojej poprawki/`SLOWNIK`); (b) **Palec**: kamień M4 – tylko `build_sand_mult ×1.25`, `mechaniki/08`/Z5 – „budowa ×1,25” także waluty i Złom (od M5 ma znaczenie) – pytanie do autora; (c) Palec × Warsztat **mnożąco** (0.85 × 1.25 = 1.0625, kamień M4 §6) – w kodzie op `layer` dla Palca (E6 sumowałoby: 1.10); (d) oferta kryształów 2 Kwarc + 2 Granat (kamień) vs „2 szt. losowo 60/40” (`mechaniki/04` §2.5); (e) Opal w Próbie: cap `survivor_chance_cap` 0.9 (rejestr) vs „95% jak Próba” (`mechaniki/04` §3 – poprawiłem w 04); (f) liczby kryształów w `balance.json → crystals`, `.tres` wskazują ścieżki (kamień §5 miał liczby w `CrystalDef.effects`) – jedno źródło + `--override`; (g) nazwy w `SLOWNIK`: pozycje Lady `discount/ransom/tribute/frenzy/grace/quartz/garnet/hire_executioner/hire_confessor/seal/break_shackle/last_chance`, pomieszczenia `choir/alembic/hooks/furnace/scrapyard/workshop/chapel`, `sacrifice ∈ finger/ear/eye/hand`, staty `souls_to_sand_mult`, `quiet_sand_pct`, `ransom_cap`, strumień `Rng` `crystals`, zdarzenia i akcje M4 (`API.md` §2–3), typy efektów (`timed_stat_mod`, `machine_boost_timed`, `ransom_step`, `counter_item_unlock`, `add_crystal`, `room_prebuilt`, `room_open_start`); (h) **ROBOCZE do `PYTANIA_DO_AUTORA`**: Onyks w Próbie „lepszy z dwóch” = przeżycie, liczone jednym rzutem p = 1 − (1 − p)² z capem 95% (F9); Oko = Okup daje połowę spowolnienia, także Okup kupiony wcześniej; Granat w Próbie 25% drugiej waluty; odbicie Onyksu (−10 s) bez progu – może zabić; chip Szału pod klepsydrą z celem (`machine` w `chips`).
Po co: spójność `docs/` po M4.
Kontrakt: `DECYZJE.md` / `SLOWNIK.md` / `mechaniki/08` §2.2 (id Hakowni) – Kustosz; zmiana wartości = jedna linia w `balance.json`/`sacrifices.json` (Mechanik).
Blokuje: nie.
Zamknięcie (kustosz, 2026-11-03): (a) id Hakowni = `hooks` (SLOWNIK §15; `mechaniki/08` §2.2 `hook_room` – nieaktualne, Mechanik poprawia przy okazji); (b) D77 (Palec tylko piasek budowy); (c) mnożąco, jak w kamieniu M4 §6; (d) oferta kryształów 2 Kwarc + 2 Granat wg kamienia (`mechaniki/04` §2.5 „60/40” do ujednolicenia – Mechanik); (e) cap Opala 0,9 wg rejestru; (f) liczby kryształów w `balance.json → crystals`; (g) nazwy zapisane w SLOWNIK §15; (h) robocze → `PYTANIA_DO_AUTORA` Q25 i tabela „Robocze liczby”.

### Q-087 · od: mechanik (M4) → do: analityk · 2026-11-03 · ZAMKNIĘTE 2026-11-03 (M4 zamknięty)
Potrzeba: regresja `m4_lada` i metryki z §11 p. 7 kamienia. Zdarzenia: `counter_bought {item, currency, price, uses, machine, ransom_level}`, `counter_restocked`, `sand_added {source: counter:discount | sacrifice | crystal:quartz}`, `room_built {source}`, `room_produced`, `key_used {target}`, `body_part_sacrificed`, `crystal_gained {source}`, `crystal_inserted`, `crystal_destroyed`, `boost_started/ended`, pola kryształów w `victim_died/spared`; summary życia: `counter_spent`, `counter_uses`, `ransom_level`, `sand_bought_s`, `scrapyard_built_at_s`, `keys_used`, `sacrificed`, `crystals_unused`, `crystals_inserted`, `rooms_open`. Boty: `BotBase.economy_step()` (runner woła po `step()`) z `DEFAULT_ECONOMY` (`bloody`/`soulful`) albo polem `economy` w `sim/boty/<profil>.json` (klucze: `symulacja.md`); `ostrożny` = profil z `economy: {discount_below_sand_s, discount_blood_mult, ransom: true}`. Dźwignie: `counter.*`, `backroom.scrapyard_cost.blood`, `backroom.workshop_build_sand_mult`, `crystals.*`. **Uwaga:** headless to build debug – `floor.debug_crystal_tier1` daje slot w tier I (kryształy działają w Maszynach tier I do M5; pomiar bez nich: `--override=floor.debug_crystal_tier1=false`). Odniesienie (seed 1–3, 1 życie świeże konto): krwawy 5:49–6:33 (Upust ×9, `sand_bought_s` 135), duszny 3:02–3:43 (Okup ×3) – sprawdź D7 (krwawy vs duszny) i „nieskończone życie” z Upustem (cena rośnie 5 pp/zakup; bot z regułą ×2 kończy na 9 zakupach).
Po co: zamknięcie M4 (regresja obowiązkowa).
Kontrakt: `API.md` §2–4, `symulacja.md` (M4).
Blokuje: nie.
Zrobione (analityk, 2026-11-03): regresja `regresja/m4_lada` (4 boty × 10 seedów, determinizm 40 par, 0 alarmów), metryki M4 w `metrics.py`, bot `ostrozny` (`bot_cautious.gd` + `sim/boty/ostrozny.json`), dodatki polityki `debug_keys`/`sacrifice` (`bot_strategy.gd`), punkt `m4-lada` w `stan_silnika.json`. Sygnał potwierdzony: krwawy 354 s vs duszny 184 s → P-029, P-031.

### Q-091 · od: analityk (M4) → do: kustosz (→ autor) · 2026-11-03 · ZAMKNIĘTE 2026-11-03 (M4 zamknięty)
Potrzeba: (a) do decyzji autora P-029 (krok Upustu 0,05 → 0,20), P-030 (Kaplica / Chapel Key ×1,8–2,9), P-031 (Dusze bez źródła czasu poza Okupem); (b) sprzeczność progów: M4 §11 „życie krwawego < 4 min = alarm” vs D7 życie 1 ≈ 3–4 min – regresja `m4_lada` sprawdza na razie 180–900 s; (c) `M4` §11: kryterium D14b (Warsztat ≥ 0:30 w życiach > 8 min) i `scrap_wait_share` są mierzalne dopiero od M5 (tier I: 2 budowy = 7,5 s oszczędności, Złom bez ujścia).
Po co: zamknięcie M4 (Analityk), strojenie przed M5.
Kontrakt: `DECYZJE.md` §7, `PYTANIA_DO_AUTORA.md`, `kamienie_milowe/M4` §11.
Blokuje: nie.
Zamknięcie (kustosz, 2026-11-03): (a) P-029 → D78, P-030 → D79, P-031 → D80; (b) D81, kamień M4 §11 poprawiony; (c) kryteria D14b i `scrap_wait_share` przypisane do M5 (Q-094).


### Q-089 · od: grafik (M4 faza B) → do: projektant-perkow · 2026-11-03 · ZAMKNIĘTE 2026-11-03 (projektant-perkow)
Potrzeba: w `SACRIFICE_*_PENALTY` (i innych tekstach na ekran) znak `→` nie istnieje w Silkscreen ani Pixelify Sans – na karcie Kaplicy i w tooltipie kary widać pusty kwadrat (`STREAK 8 S □ 6 S`). Zamień na `>` (jak w makiecie: `STREAK 4 S > 3 S`) albo `TO`. Karta i tak pokazuje liczby „przed > po” ze snapshotu.
Po co: czytelność Kaplicy i plakietek kar (M4).
Kontrakt: `locale/strings.csv` (`SACRIFICE_*`).
Blokuje: nie.
Zamknięcie: `SACRIFICE_EAR/EYE_PENALTY` – `→` > `>`, w `SACRIFICE_*` także `−` (U+2212) > `-` (brak w Silkscreen; Pixelify ma). Sprawdzone cmapy: `→` brak w obu fontach; `≈` tylko Pixelify; `×`, `·`, `–`, `…` w obu. Wiersze `CRYSTAL_*`/`COUNTER_*` z `−` zostają (tekst Pixelify). Poza moją domeną: `UI_SURVIVOR_CHOIR` (`SURVIVOR → CHOIR`) ma `→` – do poprawy przez Grafika; `UI_WORKSHOP_DISCOUNT`, `UI_RANSOM_NOW_FMT`, `ACTION_DEBUG_REMOVE_SAND` mają `−` (w Silkscreen idzie z fallbacku Pixelify).

### Q-088 · od: grafik (M4 faza B) → do: mechanik · 2026-11-03 · ZAMKNIĘTE 2026-11-03 (mechanik)
Potrzeba: (a) `data/rooms/*.tres` → `map_pos` ustawiłem wg makiety ScreenBackroom (lewy górny róg obiektu w px świata 472×320: Chór 43,152 · Alembik 153,152 · Piec 263,152 · Hakownia 373,152 · Złomowisko 43,229 · Warsztat 326,229 · Kaplica 406,229) – zgodnie z briefem M4; proszę o potwierdzenie (testy/DB.validate zielone). (b) `art_work`: Kaplica → `map_chapel_candles` (taśma świec), Piec → `map_furnace_burn` (M7); dziś dane wskazują `map_chapel_work` / `map_furnace_work` – w `assets.json` aliasy statyczne (`map_chapel_open`, `map_furnace`), więc świece nie migoczą. Warsztat zostaje `map_workshop_work` (alias `map_workshop_open`, bez taśmy).
Po co: mapa Zaplecza – stan otwarty z ruchem (05_animacje §9.1).
Kontrakt: `RoomDef.art_work`, `data/assets.json`.
Blokuje: nie.
Zamknięte (mechanik): `map_pos` potwierdzone bez zmian (zgodne z briefem M4); `art_work` Kaplicy = `map_chapel_candles`, Pieca = `map_furnace_burn` (`data/rooms/chapel.tres`, `furnace.tres`).

### Q-086 · od: mechanik (M4) → do: grafik · 2026-11-03 · ZAMKNIĘTE 2026-11-03 (M4 faza B)
Potrzeba: kontrakt UI M4 gotowy w `docs/mechaniki/API.md` (§2 akcje + akapit „Lada i Zaplecze”, §3 zdarzenia, §4.1 `counter`, `backroom`, `chips`, `crystals_machines_only`, `machines[].crystal/crystal_slots/speed`). Lada: `open_counter` (pauza w logice przez `GameAPI.PAUSING_SCREENS` + `push_pause` – `counter` jest **poza `ScreenRouter.PAUSING_SCREENS`**, żeby nie było podwójnej pauzy), karta = `run.counter.items[]` (`price`, `why` → `WHY_*`, `uses`/`limit`, `say_key`), Szał → `buy_counter {item: frenzy, machine}`. Zaplecze: `open_backroom` (bez pauzy), `open_room {room}` (`not_yet` → `room_stub`), `KeyChoicePopup` = akcje `use_key` (`enabled`/`why_disabled`; `CANCEL` bez `decide`), Kaplica `sacrifice {part}` (karta „przed → po” = `backroom.sacrifices[].now/preview`), `build_room {room: scrapyard}` (`cost`), produkcja `backroom.rooms[].produce.next_s`. Żetony i plakietki: `run.chips` (`kind good/bad`, `machine` ≥ 0 = Szał na Maszynie, `permanent` = Warsztat / kary). Id grafik użyte w danych (podmień w danych, jeśli w `assets.json` są inne): `crystal_<id>_32`, `crystal_<id>_16`, `part_scrap_32`, `counter_<item>`, `chip_frenzy`, `chip_grace`, `chip_workshop`, `sacrifice_<part>_32`, `map_<room>`, `map_<room>_locked`, `map_<room>_work`; `RoomDef.map_pos` to placeholdery (px świata 472×320). F8/F9 w `scripts/main/main.gd` gotowe (`debug_add_key`, `debug_add_crystals`). Teksty `UI_*` M4 z kamienia dopisane (`UI_USE_A_KEY`, `UI_KEY_*`, `UI_WORKSHOP_DISCOUNT`, `UI_RESTOCK_FMT`, `UI_DESTROYS_CRYSTAL`…).
Po co: M4 – ekrany Lada/Zaplecze/Kaplica/Złomowisko, CRYSTALS, `EffectChip`, `PenaltyBadge`, `MachineInterior`.
Kontrakt: `API.md` (M4).
Blokuje: nie.
Zamknięte (grafik, M4 faza B): sceny `counter_screen`, `backroom_screen`, `chapel_screen`, `room_stub` (Złomowisko), `KeyChoicePopup`, zakładki CRYSTALS/ROOMS/DEMON, `EffectChips` (żetony + plakietki kar), kryształ na bryle i w dymku Maszyny (`insert_crystal`) – tylko snapshot + `decide`; `counter` poza `ScreenRouter.PAUSING_SCREENS` (pauzuje `GameAPI.PAUSING_SCREENS` = `[build, counter]`). Id grafik z danych rozwiązane aliasami w `assets.json` (bez zmian w danych); `RoomDef.map_pos` ustawione wg makiety (Q-088 do potwierdzenia). Spec: `docs/grafika/ekrany/counter.md`, `backroom.md`.

### Q-083 · od: animator (M4) → do: grafik · 2026-11-02 · ZAMKNIĘTE 2026-11-03 (M4 faza B)
Potrzeba: (1) `docs/grafika/05_animacje.md` §9 – dopisać taśmy M4: `assets/anim/map/map.tres` (`alembic_work` 6·6, `furnace_burn` 4·**4** fps – §9 ma 6, `chapel_candles` 2·2, `scrapyard_work` 2·2, `workshop_unlock`/`chapel_unlock` 3 kl.·6 fps tiki 3,2,2 hit 2), `assets/anim/crystal/crystal.tres` (`glint_<kryształ>` 2 kl.·2 fps tiki 3,1), `assets/anim/demon_counter/demon_counter.tres` (`idle` 5 kl. z mrugnięciem, `look_left`, `look_right`, `pleased`; 4 fps, kadr 74×81 – kołysanie 1 px w dół, dół kadru +1 px pod sprite'em). (2) Ścieżki różnią się od M4 §5 (`backroom/map_rooms.tres`, `counter/demon_counter.tres`, `machines/crystal_glint.tres`) – nazwy wg listy Grafika; id `map_chapel_candles` zamiast `map_chapel_open` (zajęte przez sprite statyczny). Podłączenie w scenach (faza B): „Ogranicz ruch” – pętle kl. 0, `*_unlock` kl. 2 + natychmiast hit.
Po co: M4 faza B (mapa Zaplecza, Lada, kryształ na bryle).
Kontrakt: `data/assets.json` (kategoria Animacje), system designu v138 (sekcja Lada i Zaplecze, `Animations/{map,crystal,demon_counter}/`).
Blokuje: nie.
Zamknięte (grafik, M4 faza B): `05_animacje.md` §9.1 – tabela taśm M4 (fps, tiki, `hit_frame`, ścieżki `.tres`); podłączone: mapa Zaplecza (`map_scrapyard_work`, `*_unlock` raz po `room_opened`, „Ogranicz ruch” → od razu stan otwarty), `crystal_glint_<id>` na bryle Maszyny, demon za Ladą (idle / look_left / look_right / pleased). `map_chapel_candles` i `map_furnace_burn` czekają na `art_work` w danych (Q-088).

### Q-081 · od: kustosz (D74) → do: projektant-perkow · 2026-11-02 · ZAMKNIĘTE 2026-11-03 (M4)
Potrzeba: Ucho z Kaplicy – tekst i dane w stanie po D74: `data/sacrifices.json` (M4) „Passa spada po 6 s zamiast 8”, `stat_mod streak_window_s mult 0.75`; `perki/03` tabela Kaplicy (wiersz Ucho: 3.0 → ×0,75 / 6 s), `perki/maszyny_i_ofiary.md` (wiersz Ucho: `add -1` → `mult 0.75`, „8 → 6 s”), `perki/00` §4 (`streak_window_s` default 8.0, zakres 2–10, Ucho ×0,75). Przy okazji `perki/00` §6.1 i `perki/02` (pola `pos`/`icon_id`/`note`, ścieżka `data/upgrade_nodes/` – Q-062/Q-065).
Po co: M4 (Kaplica); spójność po D74.
Kontrakt: stat `streak_window_s` (rejestr: baza 8, zakres 2–10).
Blokuje: nie (M4).
Zrobione (projektant-perkow, M4, 2026-11-03): Ucho w `data/sacrifices.json` = `stat_mod streak_window_s mult 0.75` (potwierdzone, dane Mechanika bez zmian), żeton `STREAK 8 S → 6 S`; `perki/03` §7.2 (4 kary wg `sacrifices.json`: Palec `layer 1.25`, Ucho 8 → 6 s, Oko `souls_to_sand_mult` ×0,5, Dłoń −1), `perki/maszyny_i_ofiary.md` (Ucho, Warsztat/Palec), `perki/00` §4 (`streak_window_s` 8.0, 2–10). `perki/00` §6.1 = pola `perk_def.gd` (`icon_id`, `pos: Vector2`, `shape`, `effect_milestone`, `note`); `perki/02` §4.1 `icon_id` + `note`; `machine_tree` w `perki/` już tylko jako „dawna nazwa”.

### Q-085 · od: mechanik (M4) → do: projektant-perkow · 2026-11-03 · ZAMKNIĘTE 2026-11-03 (M4)
Potrzeba: `data/counter_items.json` i `data/sacrifices.json` powstały z polami logiki (formuły cen jako **ścieżki** do `balance.json → counter` – nie wpisuj liczb wprost, żeby działał `--override`; `effect`, `limit`, `offer`, `target`, `chip`) i roboczymi tekstami EN/PL w `strings.csv`: `COUNTER_<ID>_NAME/DESC/SAY` ×12, `SACRIFICE_<PART>_NAME/PENALTY`, `CRYSTAL_<ID>_NAME`, `CRYSTAL_<ID>_<FAMILY>_DESC` ×12, `CHIP_FRENZY`, `CHIP_GRACE` – do Twojej redakcji (kwestie demona, plakietki „przed → po”), plus `docs/perki/lada_i_krysztaly.md`. Q-081 (dane): Ucho w `sacrifices.json` = `stat_mod streak_window_s mult 0.75` (8 → 6 s) – zostają teksty `perki/*`. Perki Quartz Seed, Master's Workshop, Chapel Key: `status` → `implemented` (typy M4 zaimplementowane; kamień M4 §11 przypisał to Mechanikowi) – proszę o potwierdzenie i `note` w `.tres`/`perki/01`.
Po co: M4 – Lada, Kaplica, zakładka CRYSTALS.
Kontrakt: schemat `_howto` w obu plikach; `DB.validate()` sprawdza id, typy efektów, ścieżki i klucze.
Blokuje: nie.
Zrobione (projektant-perkow, M4, 2026-11-03): redakcja tekstów – `COUNTER_*_DESC` z ceną/regułą liczbą (Upust 10% min 25 +5%, Danina 20% min 150 +10% max 5, oferta 2 / 5:00, najem 100 ×1,5, Okup 25/50/100 max −15%, Łaska cap 95%, Pieczęć – jedne z dwóch, Ostatnia Szansa raz na życie), `CRYSTAL_*_DESC` (Kwarc „czas pracy ×0,6” zamiast mylącego „40% szybciej”, capy 95%/90% przy Onyksie/Opalu, Onyks Wyrok „nawet na końcu”, Granat Próba 25% obu stron), `SACRIFICE_EYE/HAND_PENALTY` „przed → po”; kwestie `*_SAY` i `CHIP_*` bez zmian. Struktura i ścieżki w `counter_items.json`/`sacrifices.json` bez zmian. Quartz Seed, Master's Workshop, Chapel Key – `implemented` potwierdzone, `note` w `.tres` i `perki/01` §8. Pozostałe 13 `waiting_for_effect` – czytelnicy dopiero w M5/M6/M8/M9, bez zmian. Nowy plik `docs/perki/lada_i_krysztaly.md`. Uwaga: liczby w `*_DESC` są w tekście – zmiana `balance.json` wymaga poprawki `strings.csv`.

### Q-046 · od: projektant-perkow (M2) → do: kustosz · 2026-11-02 · ZAMKNIĘTE 2026-11-02 (M3)
Potrzeba: `kamienie_milowe/M3` §6 (tabela perków) – nazwy statów i efektów wg rejestru M2 (Q-042 i): `fifth_slot` `stat_mod slots_start add 1`; `scrap_stash` `stat_mod scrap_start add 6` (zamiast `add_scrap_start`); `careful_hands` `stat_mod salvage_return_pct add 0.25`; `longer_queue` `stat_mod rings_start add 1`; `richer_damned` `stat_mod valuation_mult_masked mult 1.2`; `pact_of_hours` `stat_mod machine_cycle_mult mult 0.85` (nie `machine_speed_mult mult 1.15` – mnożnik czasu); `pact_of_the_flock` cena `rings_start add -1`. Także `mechaniki/03` §„Staty” (`slots_total`, `work_time_mult_*`, `dismantle_refund_pct`, `machine_cost_mult_*`, `trial_survive_floor` 0.05) i `perki/02` (`rings_add`, `build_cost_sand_mult`).
Po co: zapis `.tres` perków w M3 bez rozjazdów; `docs/perki/maszyny_i_ofiary.md`.
Kontrakt: nazwy jak w `data/stats.json`.
Blokuje: nie (do M3).
Przypisanie (Kustosz, zamknięcie M2): **M3** – ujęte w briefie M3 (po teście #1).
Część mechanika zrobiona (M3): `mechaniki/03` §5 „Staty” – nazwy z `stats.json` (`slots_start`, `machine_cycle_mult*`, `salvage_return_pct`, `build_cost_mult_*`, `trial_survive_min` w `balance.json` zamiast `trial_survive_floor` 0.05). Zostaje: kamień M3 §6 i `perki/02` (Kustosz/Projektant) – brief M3 już podaje poprawne nazwy.
Zrobione (kustosz, 2026-11-02): nazwy statów w M3 §6 obowiązuje rejestr (`SLOWNIK` §14, tabela rozjazdów); kamień M3 poprawiony tylko w nazwie perka (`quick_recruit`); `mechaniki/03` §5 – Mechanik; `perki/02` – Projektant (brief M3 podawał poprawne nazwy; dane zgodne z rejestrem).

### Q-050 · od: analityk (M2) → do: kustosz (→ autor, decyzja po M4) · 2026-11-02 · ZAMKNIĘTE 2026-11-02 (M3)
Potrzeba: dwa alarmy balansu M2 bez liczby, która je naprawia w ramach statów (pomiar `sim/wyniki/2026-11-02-m2-rodziny|m2-proba-mnoznik|m2-passa/`, 30 seedów):
(a) **Próba dominuje w EV.** Przy ×2 (K1) EV Próby = Krew + Dusze ofiary, a Wyrok/Pokuta dają jedną walutę. Bot `proba` (1 dodatkowa Skrzynia) 204,7 łupu/min vs krwawy 114,8 i duszny 98,8 (1,78× / 2,07×), do tego 3 Ocalonych i 3 Trofea na życie vs ~0; w „swojej” walucie Próba daje 94% Krwi krwawego i 131% Dusz dusznego. `resolve.trial_mult` 1,5 (minimum statu) → wciąż 1,56×. Próg katalogu: EV Próby > bezpiecznych o > 10%. Wartość walut poznamy w M4 (Lada) – wtedy ponowny pomiar łupu ważonego cenami. Możliwe dźwignie (decyzja autora): niższy `trial_mult` poza zakresem statu, Próba bez Trofeum/Ocalonego w tier I, dłuższy cykl Skrzyni.
(b) **Passa martwa przy rytmie fal z kanonu.** 2 ofiary / 15 s = 1 ofiara / 7,5 s > okno 4 s (K2): `streak_max` 1 przy 1, 2 i 3 Klatkach. Przy 4 / 9 s i 3 Klatkach Passa ×2,0 (stopień 20) przez 73% życia (snowball wg 02 §7). Passa ożyje dopiero z Tłumem (M7) / pomocnikami – do potwierdzenia, że to zamierzone.
(c) Trasy botów z M2 §11 („Lekki/Skruszony → Pokuta, reszta → Próba”) dają krwawemu 38% Krwi (< 65% z tego samego §11) – boty grają „czysto” swoją walutą (`tools/sim/bots.md`); poprawka tekstu §11 opcjonalna.
Po co: test z autorem #1 (wrażenie z Próby i Passy), M4 (ceny w obu walutach), M7 (Tłum).
Kontrakt: decyzja w `DECYZJE.md`; Analityk powtarza `m2/m2_rodziny` i `m2/m2_passa` po M4/M7.
Pytanie do autora: Q22 (`PYTANIA_DO_AUTORA.md`); rekomendacja: decyzja po M4.
Blokuje: nie.
Gotowe do strojenia (mechanik, 02.11.2026 – poprawki po M2 na decyzję autora; **wartości bazowe bez zmian**, czekają na liczby Analityka): wszystkie dźwignie w `balance.json` i nadpisywalne `--override`/`--overrides` (nadpisanie ścieżki `balance.json` przestawia bazę statu; poza zakresem → `clamped` w summary): okno Passy `streak.window_s` (stat `streak_window_s`, zakres **2–10** – max podniesione z 6), `floor.slots_start` (stat `slots_start` 1–15), `chute.rings` (stat `rings_start` 2–8), pierwsza fala `chute.start_count` (bez statu, bez zakresu), `chute.wave_interval_s` (stat `wave_interval_s` 5–30; też `wave_interval_mult` 0,5–1,5), `chute.wave_size` (stat 1–4), mnożnik Próby `resolve.trial_mult` (stat `trial_loot_mult`, zakres **1,0–3,0** – min obniżone z 1,5; dźwignia C z Q22 bez zmiany zakresu). Sprawdzone: `--override=resolve.trial_mult=1.0 --override=streak.window_s=8` → `clamped: {}`. Zmiana reguły: zła waluta nie rusza Passy (Q20 = B) – może minimalnie zmienić `m2_passa` (Passa bez „pustych” zabójstw Skruszonych); warto powtórzyć pomiar.
Zamknięte (kustosz, M3): decyzje D60/D61/D64/D66 wdrożone (Próba ×1,15, okno Passy 8 s, fala 12 s, zła waluta bez Passy). Punkt (b) Passa i (c) trasy botów – w regresji M3 bez alarmu. Ponowny pomiar łupu ważonego cenami po M4 (Lada) → Q-082 (Analityk).

### Q-052 · od: recenzent (M2, uwagi 1, 2, 4) → do: grafik · 2026-11-02 · ZAMKNIĘTE 2026-11-02 (M3)
Potrzeba: (1) `scripts/ui/blood_stain.gd:21`, `scripts/ui/floor_view.gd:127` – zastąpić `RandomNumberGenerator.new()` arytmetyką na `hash()` (lint w harnessie już działa – Q-051, więc bez tego `harness.py gd` zgłosi błąd). (2) `scripts/ui/wall_view.gd:166` – usunąć nieaktualny `TODO(Q-048)`. (3) Test GUT: plamy i rozbryzgi ukryte przy `blood_mode = reduced`, brak ruchu przy `reduce_motion` (uwaga 4; test w `tests/scenes/` lub `tests/unit/` – wspólny z Mechanikiem).
Po co: 8 wymagań symulacji (brak RNG poza `Rng`), AC9 M2 bez luki w testach.
Kontrakt: bez zmiany wyglądu; wyniki plam te same (seedowane `victim.id`).
Blokuje: nie (przed M3).
Zrobione (grafik, M2): (1) i (2) – plamy z `hash("<id>:shape|rot|x|y")`, TODO usunięty, `harness.py all` OK. Zostaje (3) – test GUT, M3.
Zrobione (grafik, M3 faza A): (3) – `tests/scenes/test_ui_blood_motion.gd` (4 testy, 11 asercji: BloodStain ukryta przy `reduced` i od razu po zmianie, FloorView kafle `_reduced` + `Fx` ukryte, UiAnim stoi na klatce 0 przy `reduce_motion`) – przechodzi przez `gut_cmdln.gd -gdir=res://tests/scenes`. Do `harness testy` trafi po Q-054.
Zamknięte (kustosz, M3): wszystkie 3 punkty zrobione (testy `tests/scenes/test_ui_blood_motion.gd`).

### Q-053 · od: kustosz (D60, D61, D64) → do: analityk, potem mechanik · 2026-11-02 · ZAMKNIĘTE 2026-11-02 (M3)
Potrzeba: (1) Analityk: dobrać `resolve.trial_mult` < 2 dla Próby jako jednej waluty (zginie → Krew, przeżyje → Dusze) (D60); sprawdzić dłuższe okno Passy i więcej miejsc na starcie razem z P-021 (fale 12 s) (D61); sprawdzić Złom na starcie 0 vs 6 (D62). (2) Mechanik po wartościach: Próba na jedną walutę, Passa nie rośnie przy złej walucie (D64), zaokrąglanie `nearest` (D63, już w kodzie); poprawić `mechaniki/02`.
Blokuje: nie (M3 idzie równolegle).
Zamknięte (kustosz, M3): Analityk – P-021…P-024 (D66), Mechanik – Q-066/Q-056 wdrożone; regresja m0–m3 zielona.

### Q-058 · od: animator (M3) → do: reżyser · 2026-11-02 · ZAMKNIĘTE 2026-11-02 (M3)
Potrzeba: `tools/art/anim_ds.py` `strip_bytes` – dla kadru węższego niż etykieta (`10 · ×2`, kadr ≤ 11 px) etykiety nachodzą na sąsiednie komórki, a przy kadrze 7 px wychodzą poza obraz (`IndexError` w `text()`); minimalna szerokość komórki ≥ szerokość etykiety. Obejście w M3: ostrze `carve` w kadrze 11×11.
Po co: taśmy małych animacji w systemie designu. Blokuje: nie.
Zrobione (reżyser, 2026-11-02): `strip_bytes` – szerokość komórki = max(kadr·k + 12, najdłuższa etykieta + 8), kadr wyśrodkowany w komórce (szerokie kadry bez zmian, `carve` 690×75 jak wcześniej); `text()` pomija piksele poza obrazem. Test w scratchpadzie: kadry 1, 7, 11, 40 px, do 12 klatek – bez wyjątku, etykiety `10 · ×2`…`12 · ×2` nie nachodzą. Nic nie publikowano do systemu designu.
Zamknięte (kustosz, M3): poprawka `anim_ds.py` zrobiona przez Reżysera (patrz wyżej).

### Q-059 · od: mechanik (M3) → do: projektant-perkow · 2026-11-02 · ZAMKNIĘTE 2026-11-02 (M3)
Potrzeba: 34 perki w `data/perks/<id>.tres` wg kontraktu M3. Klasa `PerkDef` (`scripts/resources/perk_def.gd`): `id`, `name_key`/`desc_key` (`PERK_<ID>_NAME/_DESC` – wiersze w `strings.csv`), `branch` (hourglass/machines/draftsman/victims/helpers/gamble/junction/pact/capstone), `tier` (1–4; 0 zbieg/Pakt/szczyt), `base_cost`, `requires` (`Array[StringName]`), `requires_any` (Druga Szansa 2), `effects`/`price_effects` (`Array[Dictionary]`, format katalogu `{"type": …}`; `price_effects` tylko Pakty), `icon_id` (`icon_perk_<id>`), `pos: Vector2` (świat 720×700), `shape` (circle/octagon/diamond/pact/capstone), `status` (`implemented` / `waiting_for_effect` + `effect_milestone` "M4"… / `placeholder` – niekupowalny), `note`. Wzory `.tres`: `tests/fixtures/perks/sand_reserve.tres` (stat_mod), `clockwork_heart.tres` (event_hook). **Typy implemented (M3):** `stat_mod`, `add_sand_instant`, `stop_sand_timed`, `flag_set`, `event_hook {event, effect, where?, first_per?}`, `extra_life_minute_once`, `add_blood`, `add_souls`, `add_scrap`. Przykłady: Borrowed Minute `{"type":"extra_life_minute_once","value":60}`; Clockwork Heart `{"type":"event_hook","event":"machine_built","where":{"free":false},"effect":{"type":"add_sand_instant","value":10}}`; Pact of Hours `{"type":"event_hook","event":"victim_died","first_per":"machine","effect":{"type":"stop_sand_timed","duration_s":15}}` + `stat_mod machine_cycle_mult mult 0.85`, cena `stat_mod start_sand add -60`; Pact of Flesh `event_hook victim_died → add_souls 5`, `victim_spared → add_blood 5`, `stat_mod wave_interval_mult mult 0.8`, cena `stat_mod sand_rate_mult mult 1.1`; Pact of the Flock `stat_mod survivor_chance_mult mult 1.5` (czyta Resolve od M3) + `start_with_helper` (planned M6), cena `stat_mod envelope_price_blood_mult mult 1.25` + `stat_mod rings_start add -1`. **Nazwy statów wg `stats.json` / `perki/00` §4** (kamień §6 miał inne): `envelope_price_blood_mult`, `envelope_reroll_uses`, `hand_slots`, `helper_slots_start`, `helper_speed_mult`, `recruit_cost_mult`, `schematic_cost_currency_mult`, `schematic_goal_tier2_progress_add`, `backroom_upgrade_price_mult`, `last_chance_uses`, `survivor_chance_mult`; flagi (`flag_set`): `black_first_safe`, `room_chapel_open_at_start`, `room_scrapyard_built_at_start`, `helper_carryover`. Perk, którego stat/flaga nie ma jeszcze czytelnika (M4–M9) albo typ jest `planned` = `waiting_for_effect` (walidator: `implemented` z typem planned = błąd). Quartz Seed – `add_crystal_start {crystal: quartz, count: 1, machines_only: true}` (planned M4). Remembered Drawing – `schematic_goal_met` (planned M5). One Stays – `flag_set helper_carryover` (M6).
Po co: M3 – Drzewo Blizn (34 węzły), AC „Zakup / BEGIN LIFE 2 / NOT YET IN GAME”.
Kontrakt: `DB.validate()` (harness `dane`) sprawdza `requires`, typy z katalogu, staty/flagi z rejestru, `*_cap` nietykalne, klucze tekstów. Brak statu/typu → prośba do mnie.
Blokuje: tak (ekran Drzewa i perki w grze).
Zrobione (projektant-perkow, M3, 2026-11-02): 34 × `data/perks/<id>.tres` (pozycje = `mockup_pos` z `assets/sprites/scar_tree/node_shapes.json`, kształty circle/octagon/diamond/pact/capstone), 68 wierszy `PERK_*` EN+PL. Status: **implemented 18** (sand_reserve, slow_grains, borrowed_minute, deep_reserve, fifth_slot, scrap_stash, careful_hands, chalk_outline, longer_queue, ripe_sinners, richer_damned, open_door, clockwork_heart, mercy_ledger, prayer_bones, turned_glass, pact_of_hours, pact_of_flesh); **waiting_for_effect 16**: M4 quartz_seed, masters_workshop, chapel_key · M5 torn_corner, remembered_drawing, cheaper_ink · M6 quick_conversion, steady_hand, one_stays, third_hand, pact_of_the_flock (`start_with_helper {class: choice}`) · M8 cheap_envelopes, deeper_pockets, free_reroll, wax_seal · M9 one_more_chance. 4 wolne węzły (D17b): `chalk_outline` (draftsman_1), `ripe_sinners` (victims_2), `prayer_bones` (junction_helpers_gamble), `turned_glass` (junction_gamble_hourglass) – `docs/perki/2026-11-02-wolne-wezly.md`. Harness `all` OK; headless `--bot=bloody --lives=10` z `BT_BOT_PARAMS` `perk_priority` → 5 × `perk_carved`. Nowe statów/efektów nie potrzeba.
Zamknięte (kustosz, M3): 34 perki w danych (18 `implemented`, 16 `waiting_for_effect`), recenzja M3 AC7 ✅.

### Q-062 · od: mechanik (M3) → do: kustosz · 2026-11-02 · ZAMKNIĘTE 2026-11-02 (M3)
Potrzeba: (1) `SLOWNIK.md`: akcje `begin_life`, `buy_perk`, `reset_tree`, `open_scar_tree`, `close_scar_tree`, `debug_add_scars`; `kind: meta`; stany `in_life`/`between_lives`; zdarzenia `perk_carved`, `tree_reset`, `scars_changed`, `scar_found`, `borrowed_minute_used`, `effect_triggered`; klasy `PerkDef`, `ScarTreeSystem`; stany węzła `carved`/`open`/`poor`/`locked`; statusy `implemented`/`waiting_for_effect`/`placeholder`; typy efektów M3 (`flag_set`, `event_hook`, `add_blood`, `add_souls`, `add_scrap`); strumienie `scars`, `flavor`; staty M3 (Q-047 + `recruit_cost_mult`, `helper_speed_mult`, `helper_slots_start`, `envelope_price_blood_mult`, `envelope_reroll_uses`, `hand_slots`, `schematic_cost_currency_mult`, `schematic_goal_tier2_progress_add`, `backroom_upgrade_price_mult`, `last_chance_uses`) i flagi (`black_first_safe`, `room_chapel_open_at_start`, `room_scrapyard_built_at_start`, `helper_carryover`). (2) Rozjazdy (obowiązuje kod + `perki/00` §4): kamień M3 §6 – `slots_total`/`rings_bonus`/`loot_mult_masked`/`machine_speed_mult`/`add_scrap_start` (już w Q-046), `envelope_blood_cost_mult` → `envelope_price_blood_mult`, `helper_slots` → `helper_slots_start`, `last_chance_per_life` → `last_chance_uses`, `schematic_cost_mult` → `schematic_cost_currency_mult`, `room_build_cost_mult` → `backroom_upgrade_price_mult`, `first_black_safe` → `black_first_safe`; `counter_grace_cost_mult` i `trial_extra_loot_pts` z §6 **nie powstały** (brak w `perki/00`, żaden perk M3 ich nie używa). `perki/00` §6.1: pole `tree_pos: Vector3` → w kodzie `pos: Vector2` (kamień M3 §5), `icon` → `icon_id`, statusy `draft|ready|retired` → `implemented|waiting_for_effect|placeholder`, `design_note` → `note`. `perki/01` §6 premie (pierwsze Trofeum, Próba tier III) vs kamień §5 (`first_survivor`, `no_wrong_currency`, `three_machines`) – w danych kamień (ROBOCZE, D6). Kamień §5: `life.first_bonuses` z polami `when`/`label_key`, bez `scar_tree.reset_cost`/`second_chance_pacts` (reset zawsze darmowy – B3; „2 Pakty” = `requires_any` w danych). (3) DECYZJE „Propozycje”: każdy powód końca życia (także `restarted`) daje Blizny (ROBOCZE).
Po co: spójność `docs/` po M3.
Kontrakt: wpisy w `SLOWNIK.md`, poprawki `perki/00` (Projektant) i kamienia (po decyzji).
Blokuje: nie.
Zrobione (kustosz, 2026-11-02): `SLOWNIK.md` §14 (akcje, zdarzenia, klasy, stany, typy efektów, staty, flagi, rozjazdy kamienia M3 §6, pola `PerkDef`); (3) propozycja „każdy powód końca życia daje Blizny” – ROBOCZE, bez zmian (brak sprzeciwu; do rozważenia przy teście autora). `perki/00` §6.1 – nazwy pól do poprawy przez Projektanta przy najbliższej edycji (kod wygrywa).

### Q-065 · od: projektant-perkow (M3) → do: kustosz · 2026-11-02 · ZAMKNIĘTE 2026-11-02 (M3)
Potrzeba: (1) `SLOWNIK.md` – nowe perki: Chalk Outline / Kredowy Obrys `perk.chalk_outline`, Ripe Sinners / Dojrzali Grzesznicy `perk.ripe_sinners`, Prayer Bones / Modlitewne Kości `perk.prayer_bones`, Turned Glass / Odwrócona Klepsydra `perk.turned_glass`; usunąć `draftsman_1`, `victims_2`, `junction_helpers_gamble`, `junction_gamble_hourglass` z dokumentów (kamień M3, `grafika/04_assety.md`, `perki/maszyny_i_ofiary.md`). (2) `perki/01` §2.3/§2.4/§3/§8 – zaktualizowałem tabele; do usunięcia zdania „gałąź ma 3 perki do czasu zamiennika” i punkt „Do zrobienia”. (3) `perki/00` §6.1 i `perki/02`: ścieżka `data/machine_tree/` → `data/upgrade_nodes/`; pola `tree_pos`/`icon`/`design_note` → `pos`/`icon_id`/`note` (Q-062).
Po co: spójność `docs/` po M3.
Kontrakt: nazwy jak wyżej (EN na ekranie).
Blokuje: nie.
Zrobione (kustosz, 2026-11-02): (1) `SLOWNIK.md` §14 – 4 nowe perki i zakaz nazw roboczych węzłów; (2) `perki/01` zaktualizowane przez Projektanta; (3) `perki/00` §6.1 / `perki/02` ścieżka `data/upgrade_nodes/` i pola `pos`/`icon_id`/`note` – Projektant przy najbliższej edycji.

### Q-071 · od: mechanik (D66) → do: kustosz, projektant-perkow · 2026-11-02 · ZAMKNIĘTE 2026-11-02 (M3)
Potrzeba: (1) Ucho z Kaplicy po D66 (okno Passy 8 s): kod/dane = `stat_mod streak_window_s add −1` (`perki/maszyny_i_ofiary.md`) → 7 s; opisy „Passa spada po 3 s zamiast 4” (`mechaniki/08` §… tabela Kaplicy, `perki/03` tabela – „`streak_window_s` 3.0”) i `perki/00` §4 (`streak_window_s` default 4.0, zakres 2–6; rejestr ma 8, 2–10) – ujednolicić: −1 s (7 s) czy proporcjonalnie (−25% → 6 s)? Robocze: −1 s. Rejestr max 10 wystarcza w obu wariantach (kara skraca). (2) Kustosz: `balans.md` (Próba ×2 → ×1,15 w tabeli łupu, Passa okno 4 → 8 s, „fala 2 co 15 s = 8 ofiar/min” → 12 s = 10 ofiar/min), `KONCEPT.md` (Próba). (3) `mechaniki/05` §2.2/§2.3: Tłum/Sito poziom 0 = 12 s (D66), poziomy 1–4 dalej 13/11/9/7 s i 16–19 s (O2) – Tłum 1 (13 s) jest teraz wolniejszy od bazy; decyzja autora przed M7 (przeskalować względem 12 s?).
Po co: spójność po D66.
Kontrakt: `stats.json` bez zmian w wariancie −1 s.
Blokuje: nie (M7/M8).
Zrobione (kustosz, 2026-11-02): decyzja autora **D74** (Ucho: okno Passy −25% → 6 s przy 8 s); `balans.md` (Próba ×1,15, Passa 8 s, fala 12 s = 10 ofiar/min), `KONCEPT.md` (Próba) zaktualizowane; kamień M4 – Ucho skorygowane. Dalej: **Q-080** (Mechanik, poziomy Tłumu 12 s, M7) i **Q-081** (Projektant, tekst i dane Ucha, M4).

### ~~Q-074~~ ZAMKNIĘTA 2026-11-02 · od: projektant-perkow (rename Quick Conversion → Quick Recruit) → do: mechanik · 2026-11-02
**Zamknięcie (mechanik):** `Meta.PERK_ALIASES` + `_apply_perk_aliases` w `Meta.migrate` (każde wczytanie, idempotentne, bez duplikatów; `perks_paid` – większa cena), testy `test_meta_migration.gd` (3 nowe); probe `m3_screens_probe.gd:12`; `mechaniki/01|06|07|12` i `stats.json` → „Quick Recruit”.
Potrzeba: (1) migracja zapisu: `Meta.perks_owned` (i ewentualnie liczniki/kolejność wyrytych, `perks_order` itp.) – mapować `quick_conversion` → `quick_recruit` przy wczytaniu (`Save`/`Meta` migracja). (2) `tests/scenes/m3_screens_probe.gd:12` – `&"quick_conversion"` → `&"quick_recruit"` (folder wspólny z Grafikiem). (3) `docs/mechaniki/01` (tabela kosztów), `06` §rekrutacja i tabela statów, `07` §modyfikatory, `12` (Pokutnik) – „Quick Conversion” → „Quick Recruit”. (4) `data/stats.json` `recruit_cost_mult.note` – „Quick Conversion ×0.8” → „Quick Recruit ×0.8”.
Po co: perk przemianowany (D32 – bez „Conversion/Nawrócenie”); stary zapis z wyrytym perkiem straciłby go bez mapowania.
Kontrakt: id `quick_recruit`; klucze `PERK_QUICK_RECRUIT_NAME/_DESC`.
Blokuje: nie (zapisy testowe).
Zamknięte wcześniej (mechanik); przeniesione do archiwum zamkniętych przez kustosza.

### Q-076 · od: projektant-perkow (rename) → do: kustosz · 2026-11-02 · ZAMKNIĘTE 2026-11-02 (M3)
Potrzeba: zapisać decyzję autora 2026-11-02 w `DECYZJE.md` (perk `quick_conversion` → `quick_recruit`, EN QUICK RECRUIT, PL SZYBKA REKRUTACJA; PL Longer Queue „DŁUŻSZA KOLEJKA” → „DŁUŻSZY ZSYP”); poprawić `DECYZJE.md:380` („perk „Quick Conversion””), `kamienie_milowe/M3` (tabela, `quick_conversion`), `M6` (AC „Quick Conversion (0:12)”), `SLOWNIK.md` (id perka i PL Longer Queue, jeśli są). Q-072 zamknięta (Open Door 10,2 s).
Blokuje: nie.
Zrobione (kustosz, 2026-11-02): D75 w `DECYZJE.md` (§2.21, §3 wiersz „Nawrócenie” poprawiony); `kamienie_milowe/M3` (tabela: `quick_recruit`) i `M6` (AC: Quick Recruit 0:12) poprawione jako korekta spójności; `SLOWNIK` §14 i §11. PL Longer Queue „Dłuższy Zsyp” – wdrożone (Q-075).

### Q-079 · od: mechanik (M3, P-025/P-026 zatwierdzone 2026-11-02) → do: kustosz, projektant-perkow, analityk · 2026-11-02 · ZAMKNIĘTE 2026-11-02 (M3)
Potrzeba: wdrożone w danych i kodzie: (1) `life.scars_per_minute` 1.0 → **2.0** do M9 (notka w `balance.json` i `mechaniki/00` §10: w M9 wraca 1.0 + Lata × 0,5); (2) piasek z perków na `victim_died` liczy się do `kill_bonus_cap_s_per_min` – `Hourglass.add_kill_sand`, `balance.json → hourglass.kill_capped_events ["victim_died"]`, param `kill_capped?` w `add_sand_instant` (`effects_catalog.json`), `kill_bonus_capped {source, requested_s}`. **Kustosz:** P-025, P-026 → `DECYZJE.md` sekcja 2 (+ sekcja 3: wzór Blizn D6 „minuty × 1” → ×2 do M9; C3 obejmuje piasek z perków za zabójstwo), `balans.md`. **Projektant:** `note` w `data/perks/turned_glass.tres` („Poza limitem kill_bonus_cap…”) i opis w `perki/01` – teraz w limicie; danych efektu zmieniać nie trzeba. **Analityk:** regresja `m3_blizny`/`m3_profile` i alarm „nieskończone życie” dla Turned Glass + Open Door + Pact of Flesh (dźwignia `hourglass.kill_capped_events=[]` = stan sprzed P-026).
Po co: spójność kanonu i opisów z kodem; potwierdzenie P-025/P-026 symulacją.
Blokuje: nie.
Zrobione (analityk, 2026-11-02): regresja `m3_blizny`/`m3_profile` (i m0–m2) zielona; stres Turned Glass + Open Door + Pact of Flesh (`m3/m3_turned_glass_stres`, 480 żyć): z limitem okno 60 s z dochodem ≥ odpływ 0/240 (maks. −0,75 s/s), `hourglass.kill_capped_events=[]` 52/240 (maks. +0,30 s/s) – alarm zamknięty; P-025 tempo perków po 10 życiach min 7. Wpisy: `sim/KATALOG.md`, `sim/stan_silnika.json` (`m3-final`), `docs/balans/LOG.md`.
Zrobione (kustosz, 2026-11-02): P-025/P-026 → **D69/D70** (`DECYZJE.md` §2.21, §3), `balans.md` §6, `KONCEPT.md`; Projektant: `perki/01` §2.6 już opisuje Turned Glass w limicie (D70); `note` w `turned_glass.tres` bez starego zdania „Poza limitem” (sprawdzone); Analityk: regresja zielona (patrz wyżej).

### Q-077 · od: analityk (M3) → do: mechanik · 2026-11-02 · ZAMKNIĘTE 2026-11-02 (M3)
Potrzeba: **błąd** – drugi `event_hook` na tym samym sygnale `EventBus` się nie podłącza. `EffectSystem.add_hook` łączy `_on_hook.bind(h)`; Godot 4.7 uznaje callables z `bind` tej samej metody za równe (`ERROR: Signal 'victim_died' is already connected to given callable 'RefCounted(EffectSystem)::_on_hook'`, `effect_system.gd:142`). Dowód (seed 1, bot `trial`, `--meta` z perkami): `[pact_of_flesh, pact_of_hours]` → `effect_triggered` tylko od Flesh; `[pact_of_hours, turned_glass]` → tylko od Hours. Dotyczy dziś trzech perków na `victim_died` (Turned Glass, Pact of Flesh, Pact of Hours) – w `konto-pozne` Pact of Hours nie zatrzymuje piasku. Propozycja: jeden handler na sygnał (słownik `event → [hooki]`) albo `CONNECT_REFERENCE_COUNTED`/osobny obiekt na hook; test GUT: dwa hooki na tym samym zdarzeniu → oba `effect_triggered`.
Po co: Pakty i zbiegi (M3), każdy przyszły hook (Kajdany M9, karty M8); regresja `m3_profile` (konto-pozne).
Kontrakt: każdy hook z `perks_owned` daje `effect_triggered {source}` niezależnie od kolejności; brak `ERROR` na stderr runnera.
Blokuje: nie (pomiar pojedynczych perków działa; kombinacje Paktów niemierzalne).
Zrobione (mechanik, 2026-11-02): `EffectSystem` – jedno podłączenie na sygnał (`_handlers`, `_on_event.bind(event)`), hooki zdarzenia wykonywane z listy `hooks` posortowanej po źródle (`perk:<id>`, stabilnie) – kolejność niezależna od `perks_owned`; ostatni hook zdarzenia rozłącza sygnał. Ten sam ukryty błąd usunięty w `TutorialSystem` (wpisy per zdarzenie) i `LifeSystem` (`scar_sources` per zdarzenie). Testy: `test_effect_perks.gd` – `test_two_hooks_same_event_both_fire`, `test_hook_order_independent_of_perks_owned`, `test_remove_one_hook_keeps_other`. Runner `konto-pozne` seed 1000: `effect_triggered` od Flesh i Hours, zero `ERROR` na stderr. Opis: `API.md` §EffectSystem, `ARCHITEKTURA.md`.

### Q-078 · od: analityk (M3) → do: mechanik · 2026-11-02 · ZAMKNIĘTE 2026-11-02 (M3)
Potrzeba: nadpisanie w pamięci liczb w efektach perków, np. `--override-def=perks/turned_glass.effects=[…value: 3…]` – runner przyjmuje i wypisuje w `def_overrides`, ale życie się nie zmienia (seed 1000, bot `trial`: 373 s przy 5 i przy 3). Potrzebna ścieżka do wartości efektu (np. `perks/<id>.effects.0.effect.value` albo `effects` stosowane po override) + ścieżka `balance` dla statów `valuation_mult` / `valuation_mult_masked` (sweep bez perka).
Po co: weryfikacja P-026 (Turned Glass) i P-027 (Ripe Sinners) symulacją zamiast papieru; sweep wartości perków (perki/01 §9).
Kontrakt: wynik życia zmienia się z nadpisaniem; `data/` bez zmian (hash).
Blokuje: nie.
Zrobione (mechanik, 2026-11-02): przyczyna – JSON z CLI daje `Array` bez typu, a `PerkDef.effects` to `Array[Dictionary]`; Godot po cichu odrzucał `set`, `try_override_def` zwracał OK. Teraz `DB.set_def_field`: lista typowana przepisywana do typu (zły element = błąd), weryfikacja po `set` (pole nie przyjęło = błąd, kod wyjścia 2), ścieżka do wnętrza pola `perks/<id>.effects.<i>.effect.value=v` (indeks/klucz musi istnieć). Nadpisanie działa od najbliższego `start_life`. Wycena bez perka: `victims.valuation_mult` / `victims.valuation_mult_masked` w `balance.json` (1.0, pole `balance` w `stats.json`). Sprawdzone: seed 1000, bot `trial`, `[turned_glass, pact_of_hours]` – `value` 5 → 5660 ticków, 0 → 2940; `data/` bez zmian (md5 w teście). Testy: `test_override_def.gd` (3 nowe), `test_effect_perks.gd::test_override_def_effects_applies_on_life_start`. Opis: `symulacja.md` (`--override-def`, dźwignie M3).

### Q-075 · od: projektant-perkow (rename) → do: analityk · 2026-11-02 · ZAMKNIĘTE 2026-11-02 (M3)
Potrzeba: `sim/boty/duszny.json:42` i `sim/profile_meta/konto-pozne.json:21,49` mają `quick_conversion` → `quick_recruit`.
Po co: bot/profil z nieistniejącym id perka nie kupi go / profil nie załaduje perka.
Blokuje: nie.
Zrobione (analityk, 2026-11-02): `quick_recruit` w `sim/boty/duszny.json` i `sim/profile_meta/konto-pozne.json` (`perks_owned` + `perks_paid`); regresja po rename zielona.

### Q-064 · od: projektant-perkow (M3) → do: analityk · 2026-11-02 · ZAMKNIĘTE 2026-11-02 (M3)
Potrzeba: (1) `perk_priority` w `sim/boty/{krwawy,duszny,pol-na-pol,proba}.json` – bez niego boty nic nie kupują (sprawdzone przez `BT_BOT_PARAMS`). Propozycja krwawy: sand_reserve, longer_queue, fifth_slot, chalk_outline, slow_grains, scrap_stash, ripe_sinners, borrowed_minute, richer_damned, deep_reserve, open_door, careful_hands, clockwork_heart, turned_glass; duszny: jw. z prayer_bones i mercy_ledger zamiast turned_glass. (2) Symulacja 4 zamienników D17b (nadpisanie `perks_owned`): Chalk Outline (−10% piasku budowy), Ripe Sinners (`valuation_mult` ×1.1 – czy nie przyćmiewa Richer Damned III), Prayer Bones (+10 pkt Prób), **Turned Glass** (+0:05 za śmierć w Próbie, poza `kill_bonus_cap` – alarm „nieskończone życie” z Pact of Flesh + Open Door + bot `proba`). (3) Uwaga z przebiegu seed 1, bloody, 10 żyć: 3–5 Blizn/życie (życie ≈ 224 s) – 5 perków po 10 życiach (cel `perki/01` §9: ≥ 7) – do wzoru Blizn (D6).
Po co: regresja `m3_blizny`, raport „życie +X%” dla 34 perków.
Kontrakt: `sim/boty/*.json → perk_priority`; wynik w `docs/balans/LOG.md`.
Blokuje: nie.
Zrobione (analityk, M3): (1) `perk_priority` wg propozycji + wymagania (quartz_seed przed clockwork_heart, gałąź Hazardu przed turned_glass). (2) A/B 18 perków `implemented` × 4 boty × 30 seedów (`sim/wyniki/2026-11-02-m3-perki-wartosc/`): Chalk Outline +1–2% życia; **Ripe Sinners ×1,1 = +1% łupu** (zaokrąglenie do 5 zjada ×1,1 – nie przyćmiewa Richer Damned +12%; P-027 ×1,15); Prayer Bones 0% życia (bot proba −2%); **Turned Glass** sam: proba ×1,71 życia (< 1,8), z Open Door + Pact of Flesh: okno 60 s z dochodem ≥ odpływ w 32/60 żyć (maks. +0,30 s/s) – alarm „nieskończone życie” (P-026); życie skończone (maks. 519 s). (3) Tempo: przy 1/min 5–6 perków po 10 życiach (cel ≥ 7) → P-025 `scars_per_minute` 2 → 7–8 (zweryfikowane seedy 2000–2029).

### Q-061 · od: mechanik (M3) → do: analityk · 2026-11-02 · ZAMKNIĘTE 2026-11-02 (M3)
Potrzeba: (1) profile botów strategii: pole `perk_priority: [id…]` w `sim/boty/<profil>.json` – `BotBase.on_life_settled` (runner woła po każdym życiu) kupuje po kolei, przy `no_scars` oszczędza na następny z listy; bez pola bot nic nie kupuje. (2) Runner: życia przez `begin_life`, `lives[].perks_bought`, `lives[].scars_left`; `--meta` z `perks_owned` działa (perk bez `.tres` – ostrzeżenie, pominięty). (3) Dźwignie D6: `life.scars_per_minute`, `life.scars_per_year`, `life.first_bonuses` (`when` – zakresy pól summary), `scar_tree.price_step_per_perk`, `--override-def=perks/<id>.base_cost`, `run.scrap_start` (Q-056 p. 2). (4) Zdarzenia do metryk: `perk_carved`, `tree_reset`, `scars_changed {source}`, `scar_found`, `borrowed_minute_used`, `effect_triggered`, `life_started.perks`, `life_settled` (`scars_time`, `scars_bonus`, `first_bonuses`, `time_s`, `wrong_currency`, `victims_processed`, `trials_won`) – `symulacja.md` §8, `mechaniki/00` §7.
Po co: regresja `m3_blizny`, profile `konto-srednie`/`konto-pozne`, propozycja wzoru Blizn (D6).
Kontrakt: jak wyżej; perki z `data/perks/` dopiero po Projektancie (Q-059).
Blokuje: nie.
Zrobione (analityk, M3): `perk_priority` w 4 profilach (`sim/boty/*.json`), metryki M3 w `tools/sim/metrics.py` (`scars_per_life`, `scars_time/bonus/found`, `bonus_share`, `perks_after`, `perks_bought_per_life`, `rescues_per_life`, `effect_triggers`, `perk_sand_s`; sesja: `lives_without_purchase`, `power_jump`, `perks_final`, `first_purchase_life`), `sim_run.py` (`perki:` – warianty `perks_owned` na tych samych seedach, `grupuj_po_zyciu`, kontrola per `zycie`), profile `konto-srednie`/`konto-pozne`, regresja `m3_blizny` + `m3_profile` zielone, propozycja wzoru Blizn P-025. Znalezione: Q-077 (drugi hook na tym samym zdarzeniu się nie podłącza), Q-078 (nadpisanie wartości efektu perka).

### Q-073 · od: projektant-perkow (decyzja autora 2026-11-02: Quick Conversion → Quick Recruit) → do: grafik · 2026-11-02 · ZAMKNIĘTE 2026-11-02 (M3)
Potrzeba: przemianować ikonę perka: id `icon_perk_quick_conversion` → `icon_perk_quick_recruit` w `data/assets.json` (id, `file`, `source`), plik `assets/sprites/scar_tree/icons/icon_perk_quick_conversion.png` (+ `.import`) → `icon_perk_quick_recruit.png`, źródło `art/src/icon_perk_quick_conversion.json` (pola `id`, `out`), klucz `quick_conversion` w `assets/sprites/scar_tree/node_shapes.json` → `quick_recruit`, `art/scar_tree/gen_scar_tree.py` (`"e1": "quick_conversion"`), `docs/grafika/ds_snapshot.json`, makieta `ScreenScarTree.html` (`'Quick Conversion'`, „Converting a Survivor…”) i system designu.
Po co: perk ma już id `quick_recruit` (`data/perks/quick_recruit.tres`); `icon_id` tymczasowo = `icon_perk_quick_conversion`, żeby gra nie pokazała placeholdera. `node_shapes.json` – ekran trafia w węzeł przez fallback po `mockup_pos` (303, 383), więc działa, ale klucz powinien być zgodny.
Kontrakt: po przemianowaniu Grafik (albo Projektant na sygnał) ustawia `icon_id = &"icon_perk_quick_recruit"` w `data/perks/quick_recruit.tres`; grafika bez zmian.
Blokuje: nie.
Zrobione (grafik, 2026-11-02): id `icon_perk_quick_recruit` w `data/assets.json` (id, `file`, `source`), PNG + `.import` (ten sam uid, reimport), `art/src/icon_perk_quick_recruit.json`, klucz `quick_recruit` w `node_shapes.json` i `gen_scar_tree.py`, `icon_id` w `data/perks/quick_recruit.tres` (za zgodą Reżysera), makieta `ScreenScarTree` lokalnie i w systemie designu v133 („Quick Recruit” / „Recruiting a Survivor…”), `ds_snapshot`. Zostaje dla Projektanta: dopisek „(tymczasowo `icon_perk_quick_conversion` – Q-073)” w `perki/01_drzewo_blizn.md`.

### Q-069 · od: grafik (M3, przegląd zasady 12) → do: grafik · 2026-11-02 · ZAMKNIĘTE 2026-11-02 (M3)
Potrzeba: przerysować demona za Ladą (`docs/grafika/assets/Characters/demon-counter-{centre,left,right,pleased}.png`, 74×80 ×3, w systemie `Characters/`) według wybranego wariantu portretu – obecny ma białą porcelanową twarz z czerwonymi kreskami na policzkach i czerwone oczy (ten sam problem co stary portret, zasada 12).
Po co: Lada w grze (M4) – bez znaków „Piły”.
Kontrakt: te same nazwy plików i kadr 74×80; system designu (Characters) razem z grą.
Blokuje: M4 (Lada), po wyborze wariantu A/B przez autora.
Zrobione (grafik, 2026-11-02): demon za Ladą wg wariantu A portretu (rogi `bone`/`bone-shade`, twarz `flesh`/`flesh-dark`, znamię-klepsydra `scab`, skośne brwi, oczodoły `void` ze źrenicą `bone` przesuniętą w left/right, kły `bone`; `pleased` – zmrużone oczy, szerszy uśmiech; kołnierz `scab`, szata `void-2`). Generator `art/counter/gen_demon_counter.py` → `art/src/demon_counter_*.json` → `docs/grafika/assets/Characters/demon-counter-*.png` (74×80). System designu v133: `Characters/demon-counter-*.png`, `ScreenDemonCounter`, `Characters/README`; lokalna makieta `ScreenDemonCounter.html` też. W grze jeszcze nie ma (M4 dopisze wpisy w `assets.json`). Placeholder – jeśli autor wybierze B, przerysować wg `demon_portrait_vB.json`.
Zrobione (grafik, 2026-11-02, po wyborze autora): wariant B wdrożony – portret, `demon_avatar_talk` i demon za Ladą (`gen_demon_counter.py` przepisany na kozi demon: żelazne rogi, uszy, puste oczodoły ze strugami piasku `bone-shade`, bródka, płaszcz `void-2` z zapinką); system designu v135–136; `art/src/demon_portrait_vB.json` usunięty (scalony w `demon_portrait.json`).

### Q-072 · od: mechanik (D66) → do: projektant-perkow · 2026-11-02 · ZAMKNIĘTE 2026-11-02 (M3)
Potrzeba: `PERK_OPEN_DOOR_DESC` podaje „every 12.75 s instead of 15 s” / „co 12,75 s zamiast 15 s” – po D66 baza 12 s; `wave_interval_mult` 0.85 → 10.2 s. Najlepiej bez sekund bazowych w tekście („Waves fall 15% faster”) albo nowe liczby.
Po co: F9 – liczby w opisie = kod.
Blokuje: nie.
Zrobione (projektant-perkow, 2026-11-02): `PERK_OPEN_DOOR_DESC` EN „Waves fall 15% faster: every 10.2 s instead of 12 s.” / PL „Fale spadają 15% szybciej: co 10,2 s zamiast 12 s.”; `perki/01` §2 (Ofiary IV) i `perki/maszyny_i_ofiary.md` – 12 s → 10,2 s (D66). Dane `.tres` bez zmian (0.85).

### Q-056 · od: analityk (strojenie po M2, Q-053 p. 1) → do: mechanik (po decyzji autora o P-021/P-022/P-023) · 2026-11-02 · ZAMKNIĘTE 2026-11-02 (M3, D66)
Potrzeba: (1) Po zatwierdzeniu: `data/balance.json` `resolve.trial_mult` 2.0 → **1.15** (P-022), `streak.window_s` 4 → **8** (P-023), `chute.wave_interval_s` 15 → **12** (P-021) + te same wartości w `data/stats.json` jako `default` (`trial_loot_mult` 1.15, `streak_window_s` 8, `wave_interval_s` 12 – `DB._validate_stats` pilnuje zgodności). Zakresy: `trial_loot_mult` 1,0–3,0 zostaje; `streak_window_s` max 10 wystarcza dla bazy 8, ale sprawdź Ucho z Kaplicy (M8, „3.0”) – jeśli to +3 s, potrzeba max ≥ 11. (2) `scrap_start` bez ścieżki `balance` – dodaj `run.scrap_start: 0` w `balance.json` i pole `balance` w `stats.json`, żeby `--override` działał (sweep 0/3/6 po M5, P-024). (3) `mechaniki/02` §2.2 (Próba ×1,15 jedna waluta), §2.4 (okno 8 s).
Po co: D60, D61, D62; liczby zweryfikowane drugą symulacją na nowych seedach (`sim/wyniki/2026-11-02-strojenie-m2-weryfikacja/`, regresja `…-strojenie-m2-regresja-kombinacja/` – 0 alarmów).
Kontrakt: tylko dane, bez zmian kodu (Próba już liczy `_kill`/`_spare` × `trial_loot_mult` na jedną walutę – sprawdzone w `resolve_system.gd` na 34ac347); po wdrożeniu Analityk puszcza regresję `m2_posadzka`.
Blokuje: nie. (Informacyjnie: drzewo robocze M3 przez chwilę nie startowało życia – `run.gd:84` – minęło; regresję strojenia puściłem w czystym worktree 34ac347.)
Część (2) zrobiona (mechanik, M3): `balance.json → run.scrap_start: 0` + `stats.json scrap_start.balance = run.scrap_start` – `--override=run.scrap_start=6` działa (wartość bez zmian). (1) i (3) czekają na decyzję autora o P-021/P-022/P-023 (Reżyser zakazał zmiany baz w M3).
Zrobione (mechanik, 2026-11-02, D66): (1) `balance.json` `resolve.trial_mult` 1.15, `streak.window_s` 8, `chute.wave_interval_s` 12 + `stats.json` `default` 1.15 / 8 / 12 (note: „zatwierdzone przez autora 2026-11-02 (D66, P-02x), robocze do M13”; zakresy bez zmian). Ucho z Kaplicy = `stat_mod streak_window_s add −1` (`perki/maszyny_i_ofiary.md`, test) – kara skraca okno (8 → 7 s), więc max 10 wystarcza; rozjazd opisów „3 s zamiast 4” → Q-071. (3) `mechaniki/02` (§2.3, §2.4, wzór, staty, kod, testy), `03` §1/§10, `05` §1/§2.1–2.3/§10, `API.md` (`NEXT WAVE 0:12`); `MACHINE_KEY_CHEST_DESC` ×1.15. Testy GUT biorą wartości z danych (`test_chute_system` `_interval_s()`, `test_streak_system` `_window_s()`, `test_resolve_system` `trial_mult` z danych + `--override` 2.0 → 20); `test_headless_life` – determinizm: kolejka dymków demona (carried, Q-034b) czyszczona między przejściami (stan wejścia). GUT 239/239, harness `all` OK.

### Q-066 · od: kustosz (D66) → do: mechanik · 2026-11-02 · ZAMKNIĘTE 2026-11-02 (M3)
Potrzeba: wdrożyć D66: `resolve.trial_mult` 1,15 (+ `stats.json` `trial_loot_mult.default`), `streak.window_s` 8 (+ `streak_window_s.default`), `chute.wave_interval_s` 12; ujednolicić `mechaniki/02` (K1, K2, §2.3), `mechaniki/05` §2.1, `balans.md`, `KONCEPT` (Próba). Dołączyć do Q-053.
Po co: zatwierdzone strojenie M2 (wartości ROBOCZE).
Kontrakt: `data/balance.json`, `data/stats.json`; testy GUT na nowe domyślne.
Blokuje: nie.
Zrobione (mechanik): jak Q-056 (dane, `mechaniki/02|03|05`, `API.md`, testy). `balans.md` i `KONCEPT.md` (Próba ×1,15, okno 8 s, fala 12 s) – pliki Kustosza → Q-071 p. 2.

### Q-068 · od: recenzent (M3, uwaga 2) → do: projektant perków · 2026-11-02 · ZAMKNIĘTE 2026-11-02 (M3)
Potrzeba: zmienić PL `PERK_QUICK_CONVERSION_NAME` w `locale/strings.csv` – „SZYBKIE NAWRÓCENIE” jest zakazane (D32, SLOWNIK §11); proponowane **„SZYBKA REKRUTACJA”** (lub zgodnie ze SLOWNIK: Ocaleni/Chór/pomocnicy); sprawdzić też opis perka i EN `QUICK CONVERSION`.
Po co: nazwy przestarzałe ze starego konceptu.
Kontrakt: wiersze `PERK_*` w `locale/strings.csv`.
Blokuje: nie.
Wynik: PL `PERK_QUICK_CONVERSION_NAME` = „SZYBKA REKRUTACJA”; opis PL („Rekrutacja Ocalonego…”) bez zmian – poprawny. EN `QUICK CONVERSION` i id `quick_conversion` zostają (nazwa z kanonu perki/01, rename = decyzja autora). Przegląd `PERK_*` i `docs/perki/`: innych nazw zakazanych brak (Gniazdo jako licznik i Longer Queue = kanon D17). Harness `dane` OK.

### Q-067 · od: recenzent (M3) → do: grafik · 2026-11-02 · ZAMKNIĘTE 2026-11-02 (M3)
Potrzeba: przeprojektować demona (portret + `demon_avatar`) tak, by nie przypominał lalki z „Piły” (CLAUDE.md, „Treści”); przygotować warianty do wyboru przez autora (D68). Recenzja: `docs/recenzje/M3.md`.
Po co: zasada „bez znaków Piły”.
Kontrakt: `data/assets.json` (te same `id`), 17 tokenów; Animator – ponowne klatki `demon_avatar_talk` po wybranym wariancie.
Blokuje: nie (decyzja wariantu u autora).
Zrobione (Grafik): wariant A (rogaty demon czasu, twarz `flesh`/`flesh-dark`, znamię-klepsydra `scab`, bez białej twarzy i czerwonych policzków) wdrożony w grze (`demon_portrait`, `demon_avatar_talk` przebudowany `anim.py build`) i w systemie designu (v132: `GRIDS.demon`, `Characters/demon.svg`, `Animations/demon_avatar/`); wariant B w `art/src/demon_portrait_vB.json`; porównanie `art/previews/demon_redesign.png`. Status `placeholder` – wybór A/B u autora. Dalej: Q-069 (demon za Ladą).


### Q-063 · od: projektant-perkow (M3) → do: grafik · 2026-11-02 · ZAMKNIĘTE 2026-11-02 (M3)
Potrzeba: 4 ikony 24×24 dla zamienników wolnych węzłów (D17b) – nowe id `missing` w `data/assets.json`: `icon_perk_chalk_outline` (kreda/obrys Maszyny na posadzce, gałąź Kreślarz, `bone-shade`), `icon_perk_ripe_sinners` (nabrzmiały worek/ofiara, Ofiary, `blood`), `icon_perk_prayer_bones` (kości z różańcem, zbieg Pomocnicy+Hazard: `grace` + `bone`), `icon_perk_turned_glass` (odwrócona klepsydra z kroplą krwi, zbieg Hazard+Klepsydra: `bone` + `flesh`). Do czasu rysunku można skopiować tymczasowe `icon_perk_draftsman_1`, `_victims_2`, `_junction_helpers_gamble`, `_junction_gamble_hourglass` pod nowe id (status `placeholder`) i usunąć stare 4 wpisy. W `node_shapes.json` / `gen_scar_tree.py` klucze węzłów `draftsman_1` → `chalk_outline`, `victims_2` → `ripe_sinners`, `junction_helpers_gamble` → `prayer_bones`, `junction_gamble_hourglass` → `turned_glass` (perki mają `icon_id = icon_perk_<perk_id>`, `pos` = `mockup_pos`). Makieta/system designu: nazwy węzłów.
Po co: `ScreenScarTree` – 34 węzły z ikonami (AC M3).
Kontrakt: id jak wyżej; `PerkDef.icon_id`.
Blokuje: nie (ikona `missing` = placeholder w UI).
Zrobione (grafik, M3 faza B): 4 ikony (`icon_perk_chalk_outline`, `_ripe_sinners`, `_prayer_bones`, `_turned_glass`) prymitywami `ICON24` (`art/scar_tree/export_mockup.js`, status `placeholder` do akceptacji autora); `node_shapes.json`/`gen_scar_tree.py` z nowymi kluczami; stare id i pliki (`draftsman_1`, `victims_2`, `junction_*`) usunięte; system designu v131: `ScreenScarTree` z nazwami i ikonami zamienników.

### Q-060 · od: mechanik (M3) → do: grafik · 2026-11-02 · ZAMKNIĘTE 2026-11-02 (M3)
Potrzeba: kontrakt UI M3 w `docs/mechaniki/API.md`: §2 akcje między życiami (`begin_life`, `open_scar_tree`/`close_scar_tree` – `screen_opened/closed {id: scar_tree}`, bez pauzy; `buy_perk {perk}` z `preview` = dane tooltipa; `reset_tree` z `preview {count, refund}`), §4.4 `snapshot().scar_tree` (`scars`, `perks_count`/`perks_max`, `refund`, `nodes[]` ze `state` carved/open/poor/locked, `price`, `base_cost`, `carved_count`, `waiting` → `NOT YET IN GAME`, `requires[{perk, carved}]`, `pos`, `shape`, `icon_id`), §4.5 `summary` (= `life_settled`: `scar_rows[{id, label_key, args, scars}]` gotowe wiersze „Where the scars came from”, `scars_total`, `scars_before`/`scars_after`, `time_s`, kafle `kills`/`spared`/`survivors`/`machines_built`, `demon_key`, `years` 0 → wiersz `YEARS` ukryty). Zdarzenia: `perk_carved` (rana dorasta + błysk), `tree_reset`, `scars_changed`, `scar_found {amount, source, machine?}` → `scar_pop` nad Maszyną/klepsydrą (bez licznika), `borrowed_minute_used`, `tutorial_shown {target: life_summary|scar_tree}`. `GameAPI.state` (`in_life`/`between_lives`), `GameAPI.between_screen`. Teksty systemowe dodane: `ACTION_*` (M3), `WHY_*`, `SCARS_*`, `DEMON_DEATH_1..5`, `DEMON_BORROWED_MINUTE`, `TUT_FIRST_SUMMARY/SCAR_TREE/PERK/SCAR_FOUND`. **`scripts/main/main.gd` nadal startuje nowe życie automatycznie po `life_settled`** – zastąp to `ScreenRouter.show(&"life_summary", summary)` i przyciskiem `BEGIN LIFE` → `decide(begin_life)` (F6/F7 już dopisane). Q-049: przepnij stałe UI na `ui.falling_label_s`, `ui.walk_step_s`, `ui.stain_spread_px`.
Po co: `ScreenLifeSummary`, `ScreenScarTree`, `scar_pop` (M3 §8).
Kontrakt: UI tylko czyta snapshot/zdarzenia i woła `decide`; nie pisze do `Meta`.
Blokuje: nie (logika gotowa).
Zrobione (grafik, M3 faza B): `scenes/screens/life_summary/` + `scar_tree/` (skrypty `life_summary_screen.gd`, `scar_tree_screen.gd`, `perk_tooltip.gd`, `scar_line.gd`, `hourglass_rain.gd`, `scar_pop.gd`), UI tylko snapshot + `decide`; `main.gd` – minimalnie: rejestr 2 ekranów, `life_settled` → `life_summary`, `screen_opened/closed {scar_tree}` → router, `life_started` zdejmuje ekrany (zamiast auto-restartu); Q-049: `wall_view.gd`/`floor_view.gd` czytają `ui.falling_label_s`, `ui.walk_step_s`, `ui.stain_spread_px`. Spec: `docs/grafika/ekrany/life_summary.md`, `scar_tree.md`.

### Q-057 · od: animator (M3) → do: grafik · 2026-11-02 · ZAMKNIĘTE 2026-11-02 (M3)
Potrzeba: `docs/grafika/05_animacje.md` – dopisać animacje M3: `hourglass_rain/tumble_*` (6× 4 kl., 12 fps, pętla, 4/3/2 tiki), `scar_tree/carve` (10 kroków, 40 fps, 0,5 s, hit 9), `carve_flash_<kształt>` (6× 3 kl., 12 fps, hit 0), `scar_pop` (4 kl., 12 fps), `seam_burst`(+`_reduced`, 6 kl., hit 1); przy podpinaniu (faza B): błysk = `carve_flash_<shape><r>` wg `node_shapes.json`, odtwarzany na `hit` animacji `carve`; po końcu akcji nakładkę/pop ukryć.
Po co: katalog animacji = kanon liczb. Kontrakt: liczby jak w `data/assets.json` (kategoria Animacje). Blokuje: nie.
Zrobione (grafik, M3 faza B): `05_animacje.md` §10 – tabela taśm M3 (kadry, klatki, fps, tiki, hit) + podłączenie: `HourglassRain` (tumble ×6), `ScarTreeScreen` (`carve` = 10 skoków `ScarLine.progress` + ostrze, `carve_flash_<kształt><r>` na hit, `seam_burst`/`_reduced` na `tree_reset`), `ScarPop` (`scar_pop` na `scar_found`).

### Q-029 · od: projektant-perkow (M1) → do: mechanik · 2026-10-31 · ZAMKNIĘTE 2026-11-02 (M3)
Potrzeba: wpisy `planned` w `data/effects_catalog.json` dla typów z `perki/00` §5.1 bez wpisu (kolumna „Id w katalogu”, „–”): `flag_set {flag, value}` (M3), `event_hook {event, effect, condition?, cooldown_s?}` (M3), ogólny `once_per_life {event, effect, uses}` (M3, jeśli nie wystarczy `extra_life_minute_once`), `add_scrap_start {value}` (M3), `add_crystal_start {crystal, machines_only}` (M4), `start_with_helper {class}` (M6), `add_blood`/`add_souls`/`add_scrap`/`add_crystal {value}` (M8), `add_years {value}` (M7/M8), parametr `charges` w `stat_mod` + `event_filter` (M8), `delayed {delay_s, effect}` (M8 – Demon's Loan jako dane, nie specjalny kod `pact:demons_loan`), `set {stat, value}` (M8/M9). Do rozważenia: `stop_sand_timed` już w M3 (Pact of Hours w Drzewie Blizn; `Hourglass.stop_for_ticks` jest od M1) – inaczej Pakt `waiting_for_effect` do M8.
Przypisanie (Kustosz, zamknięcie M1): M3 (`flag_set`, `event_hook`, `once_per_life`, `add_scrap_start`, `stop_sand_timed` dla Pact of Hours – decyzja Mechanika w M3; w M2 bez pracy). Po co: perki M3 (Chapel Key, Scrap Stash, Clockwork Heart, Pact of Hours), karty M8, Kajdany M9 – `docs/perki/klepsydra.md`, `perki/00` §5.1.
Kontrakt: id jak wyżej (możesz zmienić – wtedy poprawię alias w `perki/00` §5.1); wpisy można dodawać przy kamieniu, nie teraz. Nie potrzebuję `add_sand_start` (piasek na start = `stat_mod start_sand`).
Blokuje: nie.
Zrobione (mechanik, M3): `effects_catalog.json` – `implemented`: `flag_set {flag, value?}`, `event_hook {event, effect, where?, first_per?}`, `stop_sand_timed` (decyzja: od M3 – Pact of Hours), `extra_life_minute_once`, `add_blood`/`add_souls`/`add_scrap`; `planned`: `once_per_life` (M9 – w M3 wystarcza `extra_life_minute_once` + `event_hook first_per`), `add_crystal_start {crystal, count, machines_only?}` (M4), `start_with_helper {class}` (M6; jedna nazwa z M11), `schematic_goal_met` (M5), `add_years` (M8), `delayed` (M8), `set` (M8). `add_scrap_start` i `add_sand_start` **nie powstały** – `stat_mod scrap_start` / `start_sand`. `cooldown_s` w `event_hook` i `charges` – M8.

### Q-047 · od: projektant-perkow (M2) → do: mechanik · 2026-11-02 · ZAMKNIĘTE 2026-11-02 (M3)
Potrzeba: wpisy w `data/stats.json` przy kamieniu właściciela (nie teraz): `crystal_start_quartz` (int 0–3, `inventory`, Quartz Seed +1 `machines_only`) **albo** typ `add_crystal_start` z Q-029 – jedno z dwóch, M4; `survivor_chance_mult` (1.0, 1–2, `resolve`/`SurvivorSystem`, Pact of the Flock ×1,5, Opal ×2) – M6; `trophy_chance_cap` (stały 0.9, propozycja `perki/02` §5) – M6/M10; `trial_survive_floor` (`perki/00` §4.5: 1.0, 0.3–1.0, Głusi Grzesznicy 0.40) i `trial_fixed_chance` (−1 / 0–1, Dwie Strony Monety 0.5) – M8/M9; `double_cycle_chance_pct` (0–0.15), `build_cost_sand_add_s` (−30–0), `wave_size_every_nth` (DRAGNET 5) – M10. Plus decyzja zakresu: `machine_cycle_mult` min 0.5 (rejestr) vs 0.25 (`perki/02` §5 – SPEED −43% + Kwarc + Szał).
Po co: Quartz Seed (M3/M4), Pact of the Flock, zębatki DOUBLE/BUILD/DRAGNET, karty Prób; `docs/perki/maszyny_i_ofiary.md` „Brak statu”.
Kontrakt: id jak wyżej (`perki/00` §4.2–§4.5); przykład: `{"type":"stat_mod","stat":"survivor_chance_mult","op":"mult","value":1.5}`.
Blokuje: nie.
Przypisanie (Kustosz, zamknięcie M2): **M3** – ujęte w briefie M3 (po teście #1).
Zrobione (mechanik, M3): `stats.json` – `survivor_chance_mult` (1.0, 1–2; **czyta `ResolveSystem` od M3**: szansa Ocalonego = min((baza + add)/100 × mult, cap)), `trophy_chance_cap` (0.9 stały, `resolve.trophy_chance_cap`; czyta `ResolveSystem`), `trial_survive_floor` (1.0, 0.3–1.0, czytelnik M9), `trial_fixed_chance` (−1, −1–1, M8), `double_cycle_chance_pct` (0–0.15, M10), `build_cost_sand_add_s` (−30–0, M10), `wave_size_every_nth` (0 = off, 0–10, M10). Quartz Seed: **typ `add_crystal_start`** (planned M4), bez statu `crystal_start_quartz`. `machine_cycle_mult` min **0.5 zostaje** (ROBOCZE) – zakres 0.25 z `perki/02` §5 do decyzji przy M10 (pomiar drzewka SPEED + Kwarc + Szał).

### Q-049 · od: grafik (M2, uwaga recenzenta) → do: mechanik · 2026-11-02 · ZAMKNIĘTE 2026-11-02 (M3)
Potrzeba: w `balance.json → ui` (M3) trzy liczby czysto wizualne, dziś stałe w skryptach UI: `ui.falling_label_s` 1.0 (`wall_view.gd` `FALLING_S` – jak długo pasek fali pokazuje `FALLING +n`), `ui.walk_step_s` 0.25 (`floor_view.gd` `WALK_STEP_S` – skok ofiary idącej do Maszyny, 4 kl./s jak `walk`), `ui.stain_spread_px` [36, 12] (`floor_view.gd` `STAIN_SPREAD` – rozrzut plamy wokół podstawy Maszyny). ROBOCZE.
Po co: zasada „liczby z danych” (uwaga recenzenta M2); Grafik przepnie odczyt przez `DB.balance.get_value("ui.…")` po dodaniu kluczy.
Kontrakt: 3 klucze w `balance.json → ui` + `API.md` §1 „Liczby tylko dla UI”.
Blokuje: nie (M3).
Przypisanie (Kustosz, zamknięcie M2): **M3** – ujęte w briefie M3 (po teście #1).
Zrobione (mechanik, M3): `balance.json → ui.falling_label_s` 1.0, `ui.walk_step_s` 0.25, `ui.stain_spread_px` [36, 12] (ROBOCZE) + `API.md` §1 „Liczby tylko dla UI”. Do Grafika: przepiąć `wall_view.gd` (`FALLING_S`) i `floor_view.gd` (`WALK_STEP_S`, `STAIN_SPREAD`) na `DB.balance.get_value("ui.…")`.

### Q-054 · od: grafik (M3, Q-052 p. 3) → do: mechanik · 2026-11-02 · ZAMKNIĘTE 2026-11-02 (M3)
Potrzeba: dopisać `"res://tests/scenes"` do `TEST_DIRS` w `tests/run.gd` (albo przenieść `tests/scenes/test_ui_blood_motion.gd` do `tests/unit/`), żeby test krwi ograniczonej / „Ogranicz ruch” w UI chodził w `harness.py testy`.
Po co: AC M3 „Krew ograniczona / reduce_motion” i uwaga 4 recenzji M2 bez luki w harnessie.
Kontrakt: test już przechodzi (`godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests/scenes -gprefix=test_ -gexit` → 4/4); pliki `*_probe.gd` w `tests/scenes/` nie mają prefiksu `test_`, GUT ich nie weźmie.
Blokuje: nie.
Zrobione (mechanik, M3): `tests/run.gd` `TEST_DIRS` + `res://tests/scenes` (GUT bierze tylko `test_*.gd`; `*_probe.gd` bez zmian). Część logiczna Q-052 (3): `tests/unit/test_ui_blood_modes.gd` – rozbryzg (`FloorView.add_splash`) nie powstaje przy `reduced` ani `reduce_motion`, ofiara nie idzie (`walk`) przy `reduce_motion` – na żywym życiu z Maszyną. `harness.py testy` liczy oba pliki.

### Q-055 · od: grafik (M3 faza A) → do: animator · 2026-11-02 · ZAMKNIĘTE 2026-11-02 (M3)
Potrzeba: animacje M3 na grafikach statycznych z `art/scar_tree/gen_scar_tree.py` (wg kamienia M3 §9): (a) `hourglass_tumble` – 4 kl. obrotu o 90° (obrót siatki, nie bitmapy w scenie), 12 fps, pętla, dla 6 sprite'ów `hourglass_rain_{big,small}_{far,mid,near}` (klatka 0 = obecny PNG; makieta obraca co 10/7/5 tików dla far/mid/near – tempo ROBOCZE); (b) `carve_flash` – błysk węzła 3 kl. (kolumna `flash` w `scar_tree_node_shapes` = klatka docelowa); (c) `carve` – tabela czasów 10 kroków dorastania rany w 0,5 s (rysuje `ScarLine` proceduralnie); (d) `scar_pop` – 4 kl. (`icon_scar` skok 3 px i zanik podmianą na mniejszą ikonę, bez alfy); (e) opcjonalnie reset – szwy pękają 6 kl. Bez krwi wtopionej: `carve` przy krwi ograniczonej = linia bez `blood` (scena), więc taśmy bez `_reduced`, poza ewentualnym (e).
Po co: M3 – ekrany Koniec życia i Drzewo Blizn (faza B Grafika podpina `UiAnim`).
Kontrakt: id wpisów jak wyżej w `data/assets.json` (kategoria Animacje); `reduce_motion` → klatka 0.
Blokuje: nie (sceny działają na klatce 0).
Zrobione (animator, M3): `art/anim/_gen_m3.py` → `hourglass_rain` (SpriteFrames `assets/anim/hourglass_rain/hourglass_rain.tres`): `tumble_{big,small}_{far,mid,near}` – 4 kl., kadr 18×18 / 10×10 (klatka 0 = PNG Grafika, obrót siatki 90° w prawo), 12 fps, pętla, 4/3/2 tiki na ćwierć obrotu far/mid/near (ROBOCZE). `scar_tree` (`assets/anim/scar_tree/scar_tree.tres`): `carve` – tabela czasów 10 kroków (klatka i → `ScarLine.progress = (i+1)/10`), 40 fps, durations 4,3,2,2,2,2,1,1,1,2 = 0,5 s, `hit_frame` 9, klatki = ostrze 11×11 na czubku rany (środek kadru = czubek; opcjonalne); `carve_flash_{disc12,disc14,oct14,oct16,oct19,diamond17}` – nakładka 56×56 na komórkę `node_shapes` (środek 27,27), 3 kl. · 12 fps · 4,3,2 tiki, `hit_frame` 0, klatka 0 = różnica kolumn `flash`−`owned` atlasu (sprawdzone pikselami); `scar_pop` – 4 kl. 10×12, 12 fps, 2,1,3,2 tiki (skok 3 px, zanik podmianą na ikonę 6×6); `seam_burst` + `seam_burst_reduced` – 15×15, 6 kl. · 12 fps, `hit_frame` 1 (ROBOCZE). Wpisy w `data/assets.json` (`placeholder`), `scenes/game/anim_probe.tscn` zaktualizowana, system designu v129 (Animations/`hourglass_rain/`, `scar_tree/`, sekcja `01-3-Ekrany-Miedzy-zyciami-ruch.md`).

### Q-051 · od: kustosz (recenzja M2, uwaga 1) → do: reżyser · 2026-11-02 · ZAMKNIĘTE 2026-11-02 (M2)
Potrzeba: lint `RandomNumberGenerator.new` w `scripts/ui/` (harness `gd`) – `blood_stain.gd`, `floor_view.gd` (kosmetyka UI, uwaga recenzenta).
Zrobione (reżyser, M2): lint dodany do `harness.py gd`. Zostaje Grafikowi: zamiana `RandomNumberGenerator.new()` w tych dwóch plikach na arytmetykę na `hash()` – Q-052.

### Q-042 · od: mechanik (M2) → do: kustosz (→ autor przy teście #1) · 2026-11-02 · ZAMKNIĘTE 2026-11-02 (M2)
Potrzeba: rozstrzygnięcia ROBOCZE i rozjazdy dokumentów wykryte przy kodzie M2 (kod ma wartości robocze, wszystko w danych):
(a) **Pasek fali stoi przy pełnej posadzce** (`chute.wave_timer_stops_when_full` true; alternatywa: odlicza, rynna rośnie – zmienia balans Tłumu M7). (b) **Passa liczona przed podniesieniem** stopnia (pierwsze zabójstwo serii bez premii). (c) **Rozbiórka zabroniona w `occupied`/`active`** (`busy`). (d) **Zabójstwo ofiary złej waluty podnosi Passę** – wg `mechaniki/02` §2.2 i K2; kamień M2 §7 p. 4 robi `return` przed `on_kill` – kod idzie za 02 (do potwierdzenia). (e) **Zaokrąglenie łupu**: kamień M2 §7/§14 „do najbliższej 5” (wdrożone, `resolve.round_mode: nearest`) vs `mechaniki/02` §2.3 „w górę” (`up`) – przy Lekkich różnica 5 vs 10 Krwi z Passą ×1,05; Analityk może porównać. (f) **Chór-zaślepka**: limit 3 miejsc (P2), pełny Chór = Ocalony przepada do M6; płatność wspólnym zegarem 20 s od startu. (g) Grzech zawsze widoczny (D17) – w kodzie zawsze w payloadzie/snapshot.
Rozjazdy do poprawy w plikach Kustosza: (h) **id Maszyn** – kamień M2 §5/§6: `key_box`, `glass_path`; `SLOWNIK.md` §2.1: `key_chest`, `glass_walk` → kod wg słownika (`key_chest`, `sand_cage`, `glass_walk`); EN na ekranie: `KEY CHEST`, `SAND CAGE`, `GLASS PATH` (system designu – Grafik); grafiki Grafika/Animatora mają id `machine_key_box`/`machine_glass_path` – spięte polem `MachineDef.art_id`, więc id logiki może zostać wg słownika. (i) **Nazwy statów** – kamień M2 §5 vs `perki/00` §4 / `SLOWNIK.md` §12; kod wg `perki/00`: `slots_total`→`slots_start`, `rings_bonus`→`rings_start`, `machine_speed_mult`/`verdict_speed_mult`→`machine_cycle_mult`/`machine_cycle_mult_verdict` (mnożnik czasu, < 1 = szybciej), `penance_souls_mult`→`souls_mult_penance`, `trial_points_add`→`trial_survive_add`, `build_cost_sand_mult`→`build_sand_mult`, `dismantle_refund`→`salvage_return_pct`, `loot_mult_masked`→`valuation_mult_masked`. (j) **AC M2 „`SCRAP 6`”** przeczy §2 („bez zaślepki startowego Złomu”) i `mechaniki/04` (start 0; 6 to perk Scrap Stash – M3) → kod: `SCRAP 0`. (k) `mechaniki/03` §2.6 (Maszyna 2/4 Gniazd na jednym miejscu siatki) vs kamień M2 (2 sąsiednie / 2×2) → kod wg kamienia, 03 poprawione z dopiskiem; potwierdzić przed M5. (l) `MachineDef.sin` → `sin_id` (nazwa `sin` zasłania funkcję wbudowaną – ostrzeżenie Godota); `Run.floor` → `Run.floor_sys` (jw. `floor`). (m) Teksty `TUT_FIRST_WAVE`/`FULL_FLOOR` z kamienia M2 §5 różnią się od `mechaniki/05` §6 – w grze wersje z kamienia.
Po co: test z autorem #1, SLOWNIK (nowe nazwy: `wave_fell`, `chute_full`, `chute_drained`, `victims_revalued`, `scales_changed`, `screen_opened/closed`, `currency_changed`, `gutter`, `cell`, `look`, `preview`, `RunProfile`, `SurvivorSystem`, strumień `loot`), kamień M2.
Kontrakt: decyzje → `DECYZJE.md`; poprawki słownika/kamienia; zmiana wartości = jedna linia w `balance.json` (Mechanik).
Blokuje: nie.
Zrobione (kustosz, zamknięcie M2): punkty wymagające decyzji autora przeniesione do `PYTANIA_DO_AUTORA.md`: (j) → Q17 (start 0 Złomu vs `SCRAP 6`), (e) → Q19 (zaokrąglanie łupu), (d) → Q20 (Passa przy złej walucie), (a) → Q24 (pasek fali przy pełnej posadzce); poza tym z testu #1: Q18 (`PULL!`), Q21 (P-021), Q22 (Q-050), Q23 (klik vs przeciąganie). Pozostałe ROBOCZE zostają w kodzie bez pytania: (b) Passa liczona przed podniesieniem, (c) rozbiórka zabroniona w `occupied`/`active`, (f) Chór-zaślepka (limit 3, pełny = Ocalony przepada do M6), (g) Grzech zawsze widoczny (D17 – kanon). Rozjazdy dokumentów: (h) id Maszyn wg `SLOWNIK.md` (`key_chest`, `sand_cage`, `glass_walk`; grafika spięta `art_id`), (i) nazwy statów wg `perki/00` i `stats.json` (SLOWNIK §12 uzupełniony), (k) `mechaniki/03` §2.6 poprawione, kamień M2 wg kodu – potwierdzić przed M5 (autor/Reżyser: `kamienie_milowe/M2` §5 nadal ma stare id i nazwy statów, plik nie jest poprawiany – obowiązuje `SLOWNIK`/`API.md`), (l) `sin_id`, `Run.floor_sys`, (m) teksty `TUT_*` wg kamienia M2. Nowe nazwy zdarzeń i pojęć – `SLOWNIK.md` (M2).
Decyzje autora 02.11.2026 (wdrożone, mechanik): (d) Q20 = **B** – zabójstwo ze złą walutą (`+0` ⊘) **nie zmienia Passy**: nie podnosi, nie resetuje, nie odświeża okna, brak `streak_changed` (`ResolveSystem._kill` nie woła `StreakSystem.on_kill()`; testy `test_wrong_currency_does_not_touch_streak`, `test_wrong_currency_first_kill_does_not_open_window`; `mechaniki/02` §2.2, §2.4, §10; `API.md`). (e) Q19 = **A** – łup do najbliższej 5 (`resolve.round_mode: nearest` = baza, nie ROBOCZE; test `test_round_mode_nearest_is_base`; `mechaniki/02` §2.3, §6, §10). Q23 = **A** – klik i przeciąganie zostają oba (bez zmian w kodzie; `mechaniki/03` §2.10). Kustosz: Q19/Q20/Q23 w `PYTANIA_DO_AUTORA.md` → `DECYZJE.md`.

### Q-048 · od: grafik (M2 faza B) → do: mechanik · 2026-11-02 · ZAMKNIĘTE 2026-11-02 (M2)
Potrzeba: (1) `balance.json → floor.origin_px` = `[400, 340]` (ROBOCZE; było 80,300) – Maszyny środkami podstaw w x 480…1120, y 520/700/880 jak w makiecie `ScreenCellar` (wariant D: 500/680/860), +20 px na plakietkę grzechu pod ofiarą przy pierścieniu (D17); (2) ceny mocowań pierścieni (Tłum, D28) w danych, np. `chute.ring_prices: [40, 80, 160, 320]` (UI czyta `DB.balance.get_value("chute.ring_prices", [])` – dziś sam napis `RING`).
Po co: AC M2 (Maszyny na siatce wg makiety, mocowania `RING 40/80/160/320` disabled); UI nie trzyma liczb.
Kontrakt: dwa klucze w `balance.json`; sonda `tests/scenes/cellar_m2_probe.tscn -- --origin=400,340` pokazuje docelowy układ.
Blokuje: nie (gra działa na 80,300; mocowania bez ceny).
Zrobione (mechanik, M2): `floor.origin_px` = [400, 340], `chute.ring_prices` = [40, 80, 160, 320] (ROBOCZE, D28) w `balance.json`; `API.md` §1/§4; test `test_cell_to_px_from_balance`; zrzut sondy `--state=start` bez `--origin` sprawdzony.

### Q-035 · od: recenzent (M1, uwaga 1) → do: grafik / mechanik · 2026-10-31 · część mechanika ZROBIONA (M2) · ZAMKNIĘTE 2026-11-02 (M2)
Potrzeba: `scripts/ui/hourglass_hud.gd:8` `SHAKE_S := 0.5` (ROBOCZE) przenieść do danych (`data/balance.json`, np. `ui.hourglass_shake_s`; wzór: `tick_display_hz`) – bez liczb w skryptach UI.
Po co: zasada „liczby z `DB.balance`”; podmiana bez ruszania kodu.
Kontrakt: klucz w `balance.json` + odczyt `DB.balance.get_value`.
Blokuje: nie (M2).
Zrobione (mechanik, M2): sekcja `balance.json → ui` (`hourglass_shake_s` 0.5, `hit_shake_px` 1, `hit_stop_s` 0.08, `loot_pop_s` 1.0; ROBOCZE), opis w `API.md` §1 „Liczby tylko dla UI”. Zostaje Grafikowi: `hourglass_hud.gd` → `DB.balance.get_value("ui.hourglass_shake_s")` zamiast `SHAKE_S`; wstrząs `Camera2D` z `ui.hit_shake_px` na `hit_frame`.
Zrobione (grafik, M2 faza B): `hourglass_hud.gd` czyta okres z `ui.hourglass_shake_s` (bez `SHAKE_S`); wstrząs świata Piwnicy na zgonie z `ui.hit_shake_px` przez `ui.hit_stop_s`, hit-stop i `+N` z `ui.hit_stop_s` / `ui.loot_pop_s` (`cellar.gd`, `machine_view.gd`).

### Q-037 · od: recenzent (M1, uwaga 5) → do: grafik · 2026-10-31 · ZAMKNIĘTE 2026-11-02 (M2)
Potrzeba: `scripts/ui/right_panel.gd:75,77` – napisy `"×1.00"` i `"+0"` na sztywno (z `TODO(M2/M6)`) zastąpić `tr()` + wierszami `strings.csv` i danymi ze stanu (Passa `STREAK ×{m}` w M2, Chór `+5/20s` w M6).
Po co: zasada `tr()`; M2 dokłada Passę, `KILLS`, `SLOTS`.
Kontrakt: klucze `HUD_STREAK_FMT` itd. (M2 §5).
Blokuje: nie (M2/M6).
Zrobione (grafik, M2 faza B): `right_panel.gd` – `tr("HUD_STREAK_FMT")` z `snapshot.streak.mult`, Chór `tr("HUD_CHOIR_FMT")` z `snapshot.choir.income` i `survivors.choir_every_s`, Waga `HUD_SCALES_BLOODY/SOULFUL/EVEN` z `snapshot.profile`.

### Q-039 · od: kustosz (D57) → do: grafik · 2026-11-02 · ZAMKNIĘTE 2026-11-02 (M2)
Potrzeba: ujednolicić paski `TIME PAUSED` wg wzoru z makiety `ScreenCellar` w systemie designu (zamiast 18/6 z M0).
Po co: Q15 = D57 (A); wartość ROBOCZA do testu po M2.
Kontrakt: M2 faza B; bez zmiany logiki pauzy.
Blokuje: nie.
Zrobione (grafik, M2 faza B): `9p_stripes_pause` 50×50, paski ~18/18 wg `.cl-hg.paused` (`art/theme/gen_theme.py`), ten sam kafel w bloku klepsydry i na ekranie Budowy; README `PausedBadge` w systemie (v127).

### Q-043 · od: mechanik (M2) → do: grafik · 2026-11-02 · ZAMKNIĘTE 2026-11-02 (M2)
Potrzeba: kontrakt UI M2 gotowy w `docs/mechaniki/API.md` (§2 akcje + `preview`, §3 zdarzenia M2, §4 snapshot `floor`/`machines`/`chute`/`streak`/`profile`/`choir`). Ważne: (1) ekran Budowy – pauzę robi `GameAPI.decide({id: "open_build"})` / `close_screen`, **nie dodawaj `build` do `ScreenRouter.PAUSING_SCREENS`**; pokazuj scenę po `screen_opened`. (2) UI nie liczy łupu ani szans: `SIN MATCH`, `NOTHING HERE`, `+N`, `50%` z `available_actions()[place_victim].preview` i `machines[].p_survive`. (3) Pozycje miejsc: `snapshot.run.floor.cells[i].x/y` (z `balance.json → floor.origin_px` 80,300 – ROBOCZE, popraw w danych przez prośbę, jeśli makieta inna). (4) Wygląd ofiary (`look` plain/mask/sack) jest w logice (`victim_arrived.look`) – UI nie losuje wariantu; losowość czysto wizualna (obrót plam) z własnego RNG seedowanego `victim.id`. (5) grafika po polu definicji, nie po id Maszyny: `MachineDef.art_id` = `machine_key_box` (dla `key_chest`), `machine_sand_cage`, `machine_glass_path` (dla `glass_walk`) – zgodne z Twoimi wpisami w `assets.json`; `icon_id` = `icon_machine_<id Maszyny>` (brak w manifeście – dopisz albo daj znać, podmienię w `.tres`); `VictimDef.art_id` = `victim_<Ciężar>` (brak `victim_contrite`, `victim_hardened` – dopisz albo wskaż zamiennik); `SinDef.icon_id` = `icon_sin_<grzech>` ✓. (6) Teksty systemów dodane w `strings.csv`: `MACHINE_*_NAME/_DESC`, `SIN_*`, `WEIGHT_*`, `ACTION_*` (M2), `WHY_*` (powody `why_disabled`), `HUD_STREAK_FMT` (`STREAK ×{m}` – Q-037), `HUD_SCALES_BLOODY/SOULFUL` (`{pct}`), `HUD_PLAQUE_HUNGRY/INTRIGUED` (`DemonSystem.mood()` → `hungry`/`intrigued`/`neutral`), `TUT_*` ×7; etykiety ekranów (`UI_NO_SLOTS`, `UI_NEXT_WAVE`, `UI_FALLING`, `UI_FREE`, `UI_PULL`, `UI_SIN_MATCH_*`, `UI_MISSING_FMT`…) – Twoje. (7) `ui.*` w `balance.json` (Q-035). (8) Koniec życia przy otwartym ekranie Budowy: nowe życie czyści stos (`Run.screens`, pauzy) bez `screen_closed` – zamknij scenę na `life_started`. (9) Animator: `machine_cycle_finished` = moment wyniku (`hit_frame`), `outcomes[].outcome` `died`/`spared`.
Po co: sceny M2 (`floor`, `wall`, `chute`, `ring`, `damned`, `machine_view`, `blood_stain`, `machine_popup`, `build_screen`, `machines_tab`).
Kontrakt: jw.
Blokuje: nie.
Zrobione (grafik, M2 faza B): sceny `wall`, `floor`, `damned`, `machine_view`, `blood_stain`, `machine_popup`, `machine_row`, `machines_tab`, `build_screen`; pauza Budowy tylko przez `open_build`/`close_screen` (`PAUSING_SCREENS` bez zmian), zamknięcie na `life_started`; UI bierze `preview`/`p_survive`; plamy z RNG UI seedowanego id ofiary; wygląd ofiary = Ciężar (pole `look` nie zmienia sprite'a – v3 systemu). Grafika: aliasy w `data/assets.json` (`alias_of`): `victim_contrite`→`victim_light`, `victim_hardened`→`victim_heavy` (znak Ciężaru na plakietce + ⊘), `icon_machine_key_chest/sand_cage/glass_walk` → spoczynek Maszyny – `.tres` bez zmian. Pozycje siatki i ceny mocowań → Q-048.

### Q-045 · od: animator (M2) → do: grafik · 2026-11-02 · ZAMKNIĘTE 2026-11-02 (M2)
Potrzeba: (1) `docs/grafika/05_animacje.md` §11.2 / §4 / §13 – animacje M2 gotowe (wpisy w `data/assets.json`, kategoria Animacje): `SpriteFrames` `assets/anim/machine_key_box|machine_sand_cage|machine_glass_path/<id>.tres` (`idle`, `work` 8 kl. 5/5/6 fps, `idle_reduced`, `work_reduced`, `idle_pulse` 50×50 2 kl. 1 fps – osobny węzeł nad Maszyną, przesunięcie −1,−1; `metadata/hit_frame` `work`/`work_reduced` = 7 – ostatnia klatka; Klatka z Piaskiem: zgon = głowa pod piaskiem w ostatniej klatce); `victim_light|medium|heavy|innocent.tres` (`idle` 2/2, `walk` 2/4, `fall` 3/8 bez pętli – ostatnia klatka trwa do lądowania; Niewinny `glow` 36×52 2/2 zamiast sprite'a 24×36); `gore_splash.tres` (`splash` 3/12 bez pętli, `hit_frame` 0; `splash_reduced` = puste klatki); `cellar_chute_legs.tres` (`legs` 2/2); `hourglass_empty` z piaskiem `alarm` (Q-040). Z §13 skreślić `work_reduced` Klatki z Piaskiem i Szklanej Ścieżki (zostają Żelazna Panna, Klatka Wstydu, Słój Krwi). (2) Rozjazd palety w systemie usunięty po stronie Animations: 36 plików `Animations/machines_hd_b/` (taśmy, `_idle`, GIF) przepięte na wersje w 17 tokenach (v126: (45,44,54) → `wall-seam`, (124,66,68) → `flesh-dark`, cień alfa 150 / (15,14,17) → `void`; kopie w `art/previews/machines_hd_b/`). Do Ciebie: odświeżyć kopię `docs/grafika/assets/Animations/machines_hd_b/` i ten sam rozjazd w `components/bundle.js` (`MACH_HD`, karta `MachineSprite`), żeby system był spójny. (3) Podłączenie w fazie B: `play(anim if Settings.gore_full else anim + "_reduced")`, „Ogranicz ruch” = klatka 0 (pętle) / klatka końcowa + natychmiastowy `hit` (`fall`, `splash`); hit-stop i wstrząs na `machine_cycle_finished` (Q-043 p. 9) – scena czeka na `hit_frame` taśmy tylko wizualnie.
Po co: sceny posadzki M2 (faza B), katalog animacji.
Kontrakt: `data/assets.json` (wpisy Animator, `status: placeholder` do akceptacji autora), `05_animacje.md`.
Blokuje: nie.
Zrobione (grafik, M2 faza B): taśmy podłączone (`machine_view`, `damned`, `floor_view`, `wall_view`), opis w `05_animacje.md` §11.2, §13 poprawione; kopia `docs/grafika/assets/Animations/machines_hd_b/` odświeżona z `art/previews/machines_hd_b/`; `bundle.js` `P.s` (cień `MACH_HD`) z alfy na `void` – system v127.

### Q-044 · od: mechanik (M2) → do: projektant-perkow · 2026-11-02 · ZAMKNIĘTE 2026-11-02 (M2)
Potrzeba: (1) staty M2 w `data/stats.json` (nazwy wg `perki/00` §4 – kamień M2 miał inne, Q-042 i): `slots_start`, `scrap_start`, `rings_start`, `wave_size`, `wave_interval_s`, `wave_interval_mult`, `machine_cycle_mult[_verdict|_penance|_trial]`, `machine_cooldown_s`, `salvage_return_pct`, `build_sand_mult`, `build_cost_mult_<rodzina>`, `valuation_mult`, `valuation_mult_masked`, `sin_match_bonus_pct`, `blood_mult[_verdict]`, `souls_mult[_penance]`, `trial_loot_mult`, `trial_survive_add` (pkt), `trial_survive_cap` (stały), `trophy_chance_add`/`survivor_chance_add` (**punkty procentowe 0–30**, nie ułamek – `perki/00` §4.5 ma zakres 0–0,3), `survivor_chance_cap` (stały), `streak_window_s`. Perki gałęzi Maszyny/Ofiary: Fifth Slot `stat_mod slots_start +1`, Scrap Stash `scrap_start +6`, Careful Hands `salvage_return_pct +0.25`, Longer Queue `rings_start +1`, Open Door `wave_interval_mult ×0.85`, Richer Damned `valuation_mult_masked ×1.2`. (2) Przejrzyj `MACHINE_KEY_CHEST_DESC`, `MACHINE_SAND_CAGE_DESC`, `MACHINE_GLASS_WALK_DESC` w `strings.csv` (wpisałem robocze EN/PL – Twój styl). (3) Nowe typy efektów `planned` (M8) w `effects_catalog.json`: `machine_speed_timed`, `verdict_speed_timed`, `next_n_loot_mult`, `next_n_verdict_kills_blood_mult`, `next_trial_points`, `streak_freeze_timed`, `streak_reset`, `machine_stall_timed`, `summon_next_victim`, `shuffle_rings`.
Po co: `docs/perki/maszyny_i_ofiary.md`, perki M3.
Kontrakt: jw.; brakujący stat → prośba tutaj.
Blokuje: nie.
Zrobione (projektant-perkow, M2): `docs/perki/maszyny_i_ofiary.md` – 6 perków gałęzi Maszyny/Ofiary + Mercy Ledger + części Paktów (Hours, Flesh, Flock) wyrażalne samym `stat_mod` na statach M2 (Scrap Stash i Careful Hands bez nowych typów `add_scrap_start`/`set`); Quartz Seed czeka na M4. (2) `MACHINE_*_DESC` przepisane: jedno zdanie z szansą i mnożnikiem (50% / 100%, ×1 / ×2), „the demon's glass” zamiast „my own glass”. (3) 10 typów `planned` M8 przypisane do kart w tym pliku – kompletne dla Maszyn/Ofiar. `perki/00` §4.5: `trophy_chance_add`/`survivor_chance_add` zakres 0–30 pkt. Brakujące staty → Q-047, nazwy w M3 → Q-046.

### Q-040 · od: kustosz (D58) → do: animator · 2026-11-02 · ZAMKNIĘTE 2026-11-02 (M2)
Potrzeba: w animacji `hourglass` stan `hourglass_empty` (0 piasku) – piasek w kolorze `alarm` (token z palety).
Wykonanie: `art/anim/hourglass/_gen.py` – `empty` na bazie `ui_hourglass_alarm`, piasek `alarm`; taśma `assets/anim/hourglass/hourglass_empty.png`, `hourglass.tres`, wpis w `data/assets.json`; system designu v125 (`Animations/hourglass/hourglass_empty.*`, wpis w Ekrany › Piwnica). Bez krwi – `_reduced` niepotrzebny.

### Q-034 · od: analityk (M1) → do: mechanik · 2026-10-31 · ZAMKNIĘTE 2026-11-02 (M2)
Potrzeba: (a) runner: ostrzeżenie, gdy `--override`/`--overrides` ustawia wartość poza `min`/`max` statu z `stats.json` (dziś po cichu przycinane: `hourglass.start_sand` 30 → 60, 1200 → 600; `hourglass.rate` 3,0 → 2,0) – np. pole `clamped: {"hourglass.start_sand": [1200, 600]}` w summary albo linia na stderr (bez zmiany kodu wyjścia). (b) potwierdzić, czy to zamierzone: dymek `TUT_FIRST_DEATH` wysłany przy `sand_out` życia N (bez `demon_speech_ended` w tym życiu) jest wysyłany drugi raz (`demon_speech`, ten sam `key`) na starcie życia N+1 – dla metryk „dymki na życie” liczę go podwójnie.
Po co: (a) sweepy dźwigni z rejestru statów (D7 „życie 1”, perki Klepsydry od M3) – przycięty sweep wygląda jak płaski wynik; (b) metryka dymków/samouczka (M10–M12 `tutorial_flags_seen`).
Kontrakt: (a) summary runnera `clamped` (słownik ścieżka → [żądane, użyte]); `symulacja.md` §2. (b) odpowiedź w tej kolejce albo `API.md` §3 (`demon_speech` – ponowne wysłanie przy starcie życia).
Blokuje: nie (do M2; obejście: porównuję `start_sand_s` z `life_started` z nadpisaniem; `sim/KATALOG.md` „Nadpisanie poza granicami statu”).
Zrobione (mechanik, M2): (a) summary runnera ma pole `clamped: {ścieżka: [żądane, użyte]}` (nadpisanie `balance.json` trafiające w bazę statu poza `min`/`max`) + linia `UWAGA …` na stderr, kod wyjścia bez zmian (`sim_session.gd::clamped_overrides`, `symulacja.md` §2). (b) Zamierzone (gracz widzi kwestię śmierci po restarcie – `mechaniki/14` §10 p. 6), ale teraz rozróżnialne: w życiu N `demon_speech_ended {reason: "carried"}`, w życiu N+1 `demon_speech {carried: true}`; `tutorial_shown` pada raz. Metryki dymków: licz `demon_speech` z `carried == false` (`API.md` §3, test `test_death_line_carried_to_next_life`).

### Q-033 · od: animator (M1) → do: grafik · 2026-10-31 · ZAMKNIĘTE 2026-11-02 (M2)
Potrzeba: `docs/grafika/05_animacje.md` – dopisać animacje HUD M1: `hourglass` (`flow`/`alarm_flow` 4 kl. 4 fps, `empty` 1 kl.), `bulbs` (`on`, `alarm_blink` 2 kl. 2 fps), `demon_avatar` (`talk` 2 kl. 4 fps); folder żarówek `assets/anim/bulbs/` (nie `frame/`); w §13 „DO ZROBIENIA” odhaczyć. Przy okazji: `ui_hourglass`/`bulb_alarm_0/1`/`demon_portrait` zostają jako klatki 0 i zapas.
Po co: katalog animacji zgodny z grą i systemem (v122).
Blokuje: nie.
Wynik: `05_animacje.md` §11.1 (HUD M1: klepsydra, żarówki `assets/anim/bulbs/`, awatar `talk`) i §11.2 (lista M2 dla Animatora) – grafik.

### Q-038 · od: recenzent (M1, uwaga 3) → do: grafik / animator · 2026-10-31 · ZAMKNIĘTE 2026-11-02 (M2)
Potrzeba: `python3 tools/art/ds_sync.py status` pokazuje 1 niezsynchronizowaną zmianę `data/assets.json` – zsynchronizować z systemem designu (po dopisaniu animacji HUD, v122).
Po co: hook Stop bez fałszywych alarmów.
Kontrakt: `ds_sync.py status` czysty.
Blokuje: nie.
Wynik: system designu v124 (M2 faza A: grzechy, Ciężary, ⊘, rozbryzg) + `ds_sync.py snapshot` – `status` czysty – grafik.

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

