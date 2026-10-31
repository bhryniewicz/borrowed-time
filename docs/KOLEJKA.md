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

### Q-001 · od: kustosz (pivot) → do: reżyser · 2026-10-31
Potrzeba: przeróbka infrastruktury pod nowy kanon w M0: (a) `tools/harness/` – `harness.py all` ma sprawdzać dane `.tres` **i** `.json` (`balance`, `stats`, `effects_catalog`, `assets`), paletę **17 tokenów** z `docs/grafika/tokens.json`, gd-lint z zakazanymi wywołaniami (`randi/randf/shuffle` poza `rng.gd`), testy GUT (`godot --headless -s tests/run.gd`), headless życie; `tools/sync_palette.py` (nowy) generuje `Pal`; (b) hook `tools/harness/on_edit.py`; (c) `.claude/settings.json` – uprawnienia do starych i nowych narzędzi (`ds_sync.py`, `anim.py`, `anim_ds.py`, `promo.py`, `ffmpeg`/`ffprobe`, `godot --headless`); (d) `project.godot` – 1920×1080, `stretch/mode=canvas_items`, `aspect=expand` (D27), Nearest, autoloady z CLAUDE.md; (e) **zrobione 31.10:** wszystkie `.claude/agents` i `skills` przepisane pod nowy kanon przez agentów i Reżysera; recenzent sprawdził (zostają tylko hook `on_edit.py` i `settings.json`); (f) **usunąć stary kod z drzewa roboczego** (`scenes/`, `scripts/ui|systems|resources`, `art/src`, stare `data/`, `sim/`, `tests/` itd.) – decyzja autora „od zera z odzyskiem”, źródło odzysku: gałąź `archiwum/stary-koncept`; (g) `tools/promo/promo.py` ma BASE 640×360 → przestawić na 1920×1080; (h) animator – narzędzia: paleta 17 w `anim.py`, import taśm PNG→JSON, podział idle/work, `hit_frame` w `assets.json` także w `ds_sync.py`, podglądy na tle `panel`, `anim_ds.py apply` do wybranego pliku sekcji; (i) grafik – narzędzia: `tools/sync_palette.py` nie istnieje (do napisania); `grid_to_png.py` i `ds_sync.py` działają na starym `art/palette.json` i `art/manifest.json` → przejść na `data/assets.json` z nowymi kategoriami; harness `grafika` na 17 tokenów; brak narzędzia SVG→PNG bez antyaliasingu; hook Stop Grafika przypomina o pierwszym snapshocie systemu designu do M0.
Po co: bez tego recenzent i hook sprawdzają zły kanon; M0 AC.
Kontrakt: wg `kamienie_milowe/M0_szkielet_projektu.md`; zmiany w `.claude/`, `tools/`, `project.godot` tylko za zgodą autora.
Blokuje: tak (M0).
(Pamięć „bez commitów do MVP” zaktualizowana przez Reżysera 2026-10-31 – punkt zamknięty.)
(z archiwum Q-007 uprawnienia, Q-013 ścieżki w skillach, Q-018 mapa nazw palety w `ds_sync.py` – zastąpione przez 17 tokenów.)

### Q-002 · od: kustosz (pivot) → do: grafik · 2026-10-31
Potrzeba: system designu (artefakt `https://claude.ai/artifact/DESBMqaefapz9UQQwYWv1K`) – sprawdzić zgodność z paczką: **RING 60/120 → pierścień = poziom Tłumu, ceny 40/80/160/320 Krwi (D28)**; **SEAL 8 → Pieczęć 5 lat (D24)**; ewentualne inne rozjazdy z `DECYZJE.md` §2.16. Przemianować w artefakcie sekcję „Pułapki (02-Pulapki.md)” na „Maszyny” (potem Reżyser poprawi `animacja-pixel/SKILL.md:100`). Odtworzyć w M0 `docs/grafika/DESIGN_SYSTEM.md` i `docs/grafika/ds_snapshot.json` (poprzednie wersje: `archiwum/stary_koncept_2026-10/grafika/`; stare dotyczą 13 kolorów/640×360, więc nie kopiować 1:1) pod 17 tokenów; `tools/art/ds_sync.py` ma porównywać z `docs/grafika/tokens.json`.
Po co: system designu jest źródłem prawdy o wyglądzie; hook Stop i `ds_sync.py status` nie powinny dawać fałszywych alarmów.
Kontrakt: raport rozjazdów + zaktualizowany rejestr i snapshot; zmiany w artefakcie wg skilla `system-designu`.
Blokuje: nie (ale przed M2, które używa pierścieni).

### Q-003 · od: kustosz (pivot) → do: analityk · 2026-10-31
Potrzeba: start silnika symulacji w M0 (`DECYZJE.md` A2): `tools/sim/sim_run.py`, `sim/KATALOG.md` (wpisy „czeka” dla wszystkich elementów kanonu), `sim/stan_silnika.json`, `sim/scenariusze/regresja/m0_pusty.yaml`. Stary katalog `sim/` i `tools/harness/balance_sim.py` / `sim_targets.json` dotyczą starego modelu – przeczytać, nie przenosić 1:1.
Po co: AC M0 i M13; kamień nie jest zamknięty bez potwierdzenia Analityka, że umie go zmierzyć.
Kontrakt: wg `kamienie_milowe/M0_szkielet_projektu.md` (Analityk) i `Analityk – plan.md` §6, §9; nadpisywanie wartości tylko w pamięci symulatora. Pliki w `sim/` (`README.md`, `stan_silnika.json` itd.) są sprzed pivotu – do przepisania w M0.
Blokuje: nie (po zamknięciu M0).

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

### Q-011 · od: kustosz → do: mechanik · 2026-10-31 (zawarte w Q-014)
Potrzeba: w `mechaniki/00_przeglad_petla_gry.md` i `mechaniki/01_klepsydra_i_czas.md` zamienić stare nazwy `GameState`, `MetaState`, `Stats`, `Data` na `Run`, `Meta`, `EffectSystem`/`StatLayer`, `DB` (SLOWNIK §11). Zob. `DECYZJE.md` §7 P-010.
Po co: spójność ze słownikiem przed M0.
Kontrakt: tylko nazwy, bez zmian zasad.
Blokuje: nie.

### Q-012 · od: kustosz (decyzje D36–D53) → do: projektant-perkow · 2026-10-31
Potrzeba: `perki/00_zasady_projektowania_perkow.md` i `perki/02_drzewko_maszyny.md`: folder `data/machine_tree/` → `data/upgrade_nodes/` (D36); `perki/00` §5.3 wzór statu zostaje, a §5.1 typy efektów uzgodnić z Mechanikiem w M0 (D44, `effects_catalog.json` zakładacie razem); §3 dopisywanie do `assets.json` tylko nowe id `missing` (D37); generator `gen_upgrade_nodes.py` uruchamiasz, narzędzie tworzy Reżyser (D39).
Po co: spójność plików z decyzjami z 31.10.2026 (`DECYZJE.md` §2.18).
Kontrakt: termin M0; tylko poprawki spójności, bez zmiany zasad.
Blokuje: nie.

### Q-013 · od: kustosz (decyzje D36–D53) → do: grafik · 2026-10-31
Potrzeba: `docs/grafika/01_przeniesienie_do_godota.md`: `Settings.gore_full` → `Settings.blood_mode` (D51); ścieżki scen §6 (`scenes/counter/` itd.) → `scenes/screens/<ekran>/` (D52); NinePatch – rozmiar ustalasz w M0 przy Theme i zgłaszasz kamieniowi (D53). `docs/STYL_GRAFICZNY.md` §5.7: akcja pomocników 10 klatek / hit 5 (D41) – plik STYL jest w Twojej domenie wg ZESPOL; `grafika/05_animacje.md` rozszerz o format JSON taśmy i `hit_frame` liczony od 0 (D40, tabele „od 1” opisać).
Po co: spójność plików z decyzjami z 31.10.2026 (`DECYZJE.md` §2.18).
Kontrakt: termin M0; tylko poprawki spójności, bez zmiany zasad.
Blokuje: nie.

### Q-014 · od: kustosz (decyzje D36–D53) → do: mechanik · 2026-10-31
Potrzeba: `mechaniki/00_przeglad_petla_gry.md`, `01_klepsydra_i_czas.md`: `GameState`/`MetaState`/`Stats`/`Data` → `Run`/`Meta`/`EffectSystem`+`StatLayer`/`DB` (D46, to dawne Q-011); `mechaniki/11_lata_kajdany_final.md`: „Krzywy Bęben” → „Krzywa Kość” (D48), akcje w przykładach `decide({type:…})` → `decide({id:…, params})` (D45); `mechaniki/15_hazard_i_ryzyko.md` §7: „Ruletka i Zakłady” oznaczyć jako wycofane / POZA_MVP (D49); pole `milestone` w schemacie `effects_catalog.json` (D47) i nazwy typów efektów (D44); `scripts/sim/` – runner i `bot_base.gd` Twoje, `bot_*.gd` Analityka (D50).
Po co: spójność plików z decyzjami z 31.10.2026 (`DECYZJE.md` §2.18).
Kontrakt: termin M0; tylko poprawki spójności, bez zmiany zasad.
Blokuje: nie.

### Q-015 · od: kustosz (decyzje D36–D53) → do: analityk · 2026-10-31
Potrzeba: `docs/agenci/Analityk – plan.md`: wzmianki o Ruletce i zakładach oznaczyć jako wycofane / POZA_MVP (D49; plik jest identyczny z `docs/zrodla/Analityk_plan.md`, zrodla zostaje bez zmian); boty strategii `scripts/sim/bots/bot_*.gd` piszesz Ty od M2, runner i `bot_base.gd` Mechanik (D50).
Po co: spójność plików z decyzjami z 31.10.2026 (`DECYZJE.md` §2.18).
Kontrakt: termin M0; tylko poprawki spójności, bez zmiany zasad.
Blokuje: nie.

## Zamknięte

(brak)
