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

### Q-321 · od: kustosz (D261) → do: grafik · 2026-11-15
Potrzeba: przejrzeć zrzutami ciasne okna, gdzie przyciski urosły do 64 px: karty Ocalonych, okno Maszyny, Próg. (Opcje klasy i okna Klucza już na `PlaqueButton` – D261.)
Poza zakresem do decyzji autora (nie zamienione na `PlaqueButton`): `OfferButton`, `FinePrintButton`, `LastChanceButton`, lista rozwijana w Ustawieniach.
Blokuje: nie

### Q-005 · od: kustosz (z archiwum Q-011, Q-069) → do: grafik · 2026-10-31
Potrzeba: logo gry w PNG (tokeny z palety), ikona aplikacji, ilustracje do menu i intro.
Po co: menu (M12), plansze końcowe materiałów promo, strona Steam (M14). Sprawdzić w `docs/grafika/04_assety.md`, co już jest.
Kontrakt: plik pod stałym `id` w `data/assets.json`.
Blokuje: nie.
Przypisanie (Kustosz, M3): **M12** (menu), M14 (Steam).
Stan (grafik, M12): robocze `logo_mark` (48×48, znak + napis fontem), `menu_cellar` (tło menu), 6 plansz intro (`intro_*`, złożenia ze sprite'ów) – `placeholder`, `art/menu/gen_menu.py`. Zostaje: docelowe logo, ikona aplikacji (M14), ilustracje intro rysowane ręcznie.
Stan (kustosz, M12 zamknięty): docelowe logo i ilustracje intro – po MVP / przy nowym systemie designu; ikona aplikacji – M14.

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

### Q-009 · od: kustosz (z archiwum Q-070) → do: reżyser · 2026-10-31
Potrzeba: przed wydaniem przekodować OGG lepszym koderem Vorbis (`tools/audio/` używa prostego kodera).
Po co: jakość i rozmiar muzyki w buildzie (M14).
Kontrakt: `assets/music/*.ogg` bez zmiany nazw i pętli.
Blokuje: nie (przed wydaniem).
Przypisanie (Kustosz, M3): **M12/M14** (przed wydaniem).
Stan (kustosz, M12): generator `tools/audio/` usunięty (D166); pętle OGG powstają z `art/audio/gen_sfx.py` (placeholder). Lepszy koder Vorbis i odsłuch autora – przed wydaniem (M14).

### Q-010 · od: kustosz (z archiwum Q-025) → do: reżyser · 2026-10-31
Potrzeba: uwaga procesowa – Grafik i inni agenci nie dopisują własnych wpisów do `docs/STAN.md` (domena Kustosza; wyjątek: Badacz i Analityk dopisują linie wg `ZESPOL.md`); wyniki zgłaszają w raporcie, własne specyfikacje trzymają w swoich folderach. Przypomnieć w briefach.
Po co: jeden spójny STAN.
Kontrakt: zapis w briefach / `.claude/` (domena Reżysera).
Blokuje: nie.
Przypisanie (Kustosz, M3): stałe – przypomnienie w każdym briefie (brief M4: tak).

### Q-132 · od: kustosz (zamknięcie M6; Q-093, Q-126 c, uwagi Grafika/Animatora M6) → do: grafik, animator · 2026-11-04
Potrzeba: **M7:** (a) demon ze stałym miejscem na ekranach Zaplecza (W2; makiety v3 – portret z dymkiem w lewym górnym rogu; D82 dotyczyło tylko mapy Zaplecza) – w Hakowni i Piecu, potem pozostałe ekrany; (b) tekst efektu Szczególnego na ekranie Chóru (`TextFmt.text(wpis choir_specials)`); (c) do narysowania z M6: **bryły 2/4 Gniazd** (podest roboczy – Seria), animacja `parchment_burn` (Animator); (d) **wszystkie nowe assety M6 to placeholdery** (karta Ocalonego, Chór, Alembik, Próg, pomocnicy, ikony) – do akceptacji autora i podmiany w systemie designu.
Po co: czytelność M6–M7, Q-093 (zamknięte tą prośbą).
Kontrakt: `data/assets.json`, `docs/grafika/ekrany/`, system designu (D56); 17 tokenów.
Blokuje: nie (a, b – M7; c, d – przy okazji).
**Stan (kustosz, 2026-11-05, M7 zamknięty): (a), (b), (c) zamknięte (RoomDemon, tekst Szczególnego w Chórze, bryły 2/4 Gniazd statyczne, `parchment_burn`; ruch brył → Q-138). Otwarte tylko (d): akceptacja autora wszystkich placeholderów M6–M7 i podmiana w systemie designu.**
Zrobione (grafik, M7 faza A/B): (a) RoomDemon w Hakowni, Chórze, Alembiku, Kaplicy; (b) tekst Szczególnego w Chórze; (c) bryły 2/4 Gniazd – statyczne `plinth_2` 96×48 / `plinth_4` 96×96 ×3 (`FloorView`, placeholdery), `parchment_burn` podpięty (`ParchmentBurn` przed `ScreenLifeSummary`, ROBOCZE D83); ruch brył → **Q-138** (Animator). (d) zostaje – akceptacja autora.
Częściowo zrobione (animator, M7, 2026-11-04): (c) `parchment_burn` – `schematics_parchment_burn` (nakładka 445×323 ×3, 8 kl. · 8 fps, hit 7; `05_animacje.md` §9.3, system v151). Bryły 2/4 Gniazd to sprite'y statyczne (96×48 / 96×96) – zostają u Grafika; po ich narysowaniu Animator robi `idle`/`work` brył.

### Q-134 · od: kustosz (D97) → do: analityk · 2026-11-04
Potrzeba: **M12** – bot `nowicjusz` z opóźnieniami 2–6 s (prawdziwy gracz) i pomiar liczb pomocników (życie z/bez rekrutacji, `helper_waiting_share`); P-041 opcja B (pomocnik czeka X s) tylko jeśli pomiar pokaże, że pomocnik nadal skraca życie > 10%.
Po co: D97.
Kontrakt: `scripts/sim/bots/bot_nowicjusz.gd`, `sim/boty/`, `docs/balans/LOG.md`.
Blokuje: nie. Przypisanie: **M12**.
Stan (kustosz, M12): **pominięte decyzją autora** (D174) – przy wznowieniu kamieni (M13). Przypisanie: **M13** (po pauzie, D173).

### Q-138 · od: grafik (M7 faza B; Q-132 c) → do: animator · 2026-11-04
Potrzeba: ruch brył 2/4 Gniazd – `plinth_2` (96×48 ×3) i `plinth_4` (96×96 ×3) są statyczne (`assets/sprites/cellar/`, siatki `art/src/plinth_*.json`); opcjonalnie `idle`/`work` (np. drganie nitów/blachy przy pracy Maszyny – klatka 0 = sprite statyczny, ten sam kadr); bez krwi (bez `_reduced`). Podpięcie po stronie Grafika: `FloorView._plinth` → `UiAssets.show_art` z taśmą `plinth_<n>_work`, gdy Maszyna `active`.
Po co: czytelność Serii (Q-132 c, M5 §2).
Kontrakt: `data/assets.json` (wpisy animacji), `05_animacje.md`, 17 tokenów.
Blokuje: nie. Przypisanie: przy okazji (M8+).

### Q-146 · od: kustosz (zamknięcie M7) → do: grafik, animator · 2026-11-05
Potrzeba: lista „Do narysowania” po M7 (wszystko placeholdery do akceptacji autora – Q-132 d): `bg_hooks_reduced`, `hooks_hook_reduced` (jeśli potrzebny), `map_hooks_0..2` (stany mapy Zaplecza), finalne grafiki 5 specjalnych Trofeów i ikony zawodów Szczególnych, Naznaczony z klepsydrą (sprite), finalne podesty 2/4 Gniazd, ikona Tłumu, Różaniec; animacje `furnace_flare`, `trophy_pop`, `parchment_burn` (placeholdery), ogień Pieca w pętli jest prawie statyczny; idle/work podestów – Q-138.
Po co: czytelność i spójność wizualna przed testem zbiorczym.
Kontrakt: `data/assets.json`, `docs/grafika/04_assety.md`, `05_animacje.md`, system designu.
Blokuje: nie.

### Q-165 · od: analityk (M8, Q-131) → do: reżyser, kustosz · 2026-11-06 · decyzja D115 → D149 (strojenie po M10, z P-063 B)
Potrzeba: decyzja o osobnym zadaniu strojenia krzywej D7 (Q-113 b): po M6–M8 życie 5 i 10 nadal ≈ 50% celu (kampania `2026-11-05-m8-kampania`), tier II pojawia się dopiero ok. życia 15, Warsztat bez pomiaru. Dźwignie wg skilla `balans`: tańsze perki Klepsydry/Zsypu, wzór Blizn (D6). Rekomendacja: strojenie po M9 (Lata i Próg zmieniają długość życia i Blizny), w M9 Analityk mierzy krzywą od nowa.
Po co: D7, D85, D88, Q-131.
Kontrakt: `DECYZJE.md` (Propozycje po decyzji), plan kamieni.
Blokuje: nie.
Stan (kustosz, 2026-11-07): **D115** – strojenie krzywej D7 **po M9**; w M9 Analityk mierzy krzywą od nowa (życie 5 / 10 / 15 vs D7, kampanie konto nowe → późne), zlicza wpływ Lat, Progu i Kajdan na długość życia i Blizny (powrót `scars_per_minute` 1,0 + Lata × 0,5 – D69). Przypisanie: **M9** (pomiar), strojenie – osobne zadanie po M9 (dźwignie wg skilla `balans`).
Stan (kustosz, 2026-11-07, M9 zamknięty): pomiar krzywej D7 w M9 zrobiony (kampanie `m9-kampania-{nowe,pozne}`: życie 5/10/15/40 = 362/505/530/505 s krwawy; udane życie 6–13 min) → **D145/D149**: cel D7 40–50 min zostaje, dźwignie (C3 do 30 s/min, Okup do 30%) budują węzły M10 (Q-187); **strojenie krzywej i cen drzewka – po M10** (kampania Analityka).
Stan (kustosz, 08.11, zamknięcie M10): pomiar po M10 zrobiony (P-067…P-070); D150/D151 (węzły D145, Okup −40%) i D152 (bramki botów, skok ŁAŃCUCHA jako wyjątek); **reszta chybień D7 (godziny kampanii, życie 1 krwawego, duszny/pol-na-pol bez wygranych) i P-067 → M13 (D153)**. Przypisanie: **M13**.

### Q-188 · od: kustosz (zamknięcie M9; Q-178, P-059) → do: analityk · 2026-11-07
Potrzeba: **M13** – (a) bot wybierający najtańszą kartę Kajdan (pomiar `shackle_pick_share[id]`: żadne > 60% wyborów w tagu, żadne < 5%; ocena D141 od nowa); (b) pomiar Głuchego Kata (żaden profil nie zatrudnia Kata – nie do zmierzenia dziś); (c) Czarna wariant B (D143) w strojeniu M13; (d) Sito bez ujścia w czas (P-047 B, ROBOCZE).
Po co: D141, D143, `sim/KATALOG.md`.
Kontrakt: `scripts/sim/bots/bot_*.gd`, `sim/scenariusze/`.
Blokuje: nie.

### Q-193 · od: mechanik (M10) → do: reżyser · 2026-11-07
Potrzeba: harness – dopisać do części `dane` krok `python3 tools/data/gen_upgrade_nodes.py --check` (kod 1 = `.tres` niezgodne z tabelą `perki/02`; kod 2 = błąd tabeli). Dziś sprawdza to test GUT `test_upgrade_tree_system.gd::test_generated_data_matches_table` (`OS.execute` python3; bez python3 – pending). `tools/harness/` poza domeną Mechanika – nic tam nie zmieniałem.
Po co: AC M10 6 („regeneruje `.tres` bez diffu” – Recenzent).
Kontrakt: `tools/harness/validate_data.py` albo `harness_config.json`.
Blokuje: nie.
Stan (kustosz, 08.11): **czeka na zgodę autora** (`tools/harness/` poza domeną agentów; Reżyser zmienia za zgodą autora – ZESPOL); do tego czasu pilnuje test GUT `test_generated_data_matches_table`.
Stan (kustosz, M12): razem z Q-207 i kontrolami M12 (D168) w jednej prośbie o zgodę autora: **Q-238**.

### Q-207 · od: grafik (M11) → do: reżyser (zgoda autora – `tools/harness/`) · 2026-11-08
Potrzeba: status `sketch` w `data/assets.json` (brief M11, kamień §9: postacie i tła jako szkice). Harness `validate_data.py` zna tylko `ok`/`placeholder`/`missing` – dziś szkice mają `status: placeholder` + `"sketch": true`. Dodać `sketch` do `ASSET_STATUSES` (wymaga pliku jak `placeholder`) albo potwierdzić obecny zapis.
Po co: rozróżnienie szkiców od placeholderów w raportach.
Blokuje: nie.
Stan (kustosz, 08.11): **czeka na zgodę autora** (`tools/harness/` poza domeną agentów); do tego czasu szkice = `status: placeholder` + `sketch: true`. Raport harnessu zlicza 31 szkiców jako placeholdery.

### Q-213 · od: analityk (M11, Q-212) → do: analityk (domena `bot_*.gd`); mechanik tylko jeśli klucz w `bot_base.gd` · 2026-11-08 · **PRZESUNIĘTE NA M13 (D165)**
Potrzeba: parametry bota zależne od postaci – w `bot_strategy.gd` (albo `BotBase`) klucz `params.character_patch: {<character_id>: {<klucz params>: wartość}}`, nakładany (`merge` nadpisujący) na `params` na początku każdego życia wg `snapshot().character` (lub `life_started.character`), np. w `sim/boty/duszny.json`: `"character_patch": {"penitent": {"build_list": ["key_chest", "glass_walk"], "schematics_patch": {"buy": ["key_chest", "glass_walk", "needle_chair", "breath_chamber"]}}}`. Bez klucza – zachowanie jak dziś (Skazaniec i regresja m0–m10 bez zmian).
Po co: po P-072 (Skrzynia Kluczy za 0) zwykłe profile botów nie kupują jej Pokutnikiem/Rzeźnikiem (stały `build_list`; dla Skazańca ta sama lista zbudowałaby drugą Skrzynię) – macierz `m11/m11_macierz` pokazuje Pokutnika −18 / −26% (0 Krwi w 100% żyć), choć z botem, który ją dokupuje, jest −6…−9% (`m11/m11_adapt4_*` – dziś 5 osobnych scenariuszy z `bot.build_list` w wariancie). Z kluczem jedna macierz mierzy wszystkie postacie „rozsądnym” botem; M13 optymalizator i tak potrzebuje profilu per postać.
Blokuje: nie (pomiar obejściem działa).
Stan (kustosz, 08.11): D165 – poza M11; zadanie M13 (optymalizator profili per postać, obserwacja D151 Pokutnika ze Skrzynią −0,003 s/s). Przypisanie: **M13**.

### Q-225 · od: mechanik (M12) → do: analityk · 2026-11-08
Potrzeba: (1) determinizm **save → load → continue** na prawdziwej logice: `Save.run_to_dict()` → JSON → `GameAPI.resume_from_save(d)` w środku życia (ten sam obiekt bota), `--override=save.resume_greeting=false`; dziennik B = A poza `run_suspended`/`run_loaded`/`run_saved` (test GUT `test_continue_deterministic` przechodzi dla `balanced` seed 5, 140 s; proszę o szerszy zestaw seedów/botów i kampanię); (2) metryki samouczka: `tutorial_shown {life, seen, priority}`, `tutorial_queued`, `tutorial_dropped {reason}` (`tutorial_lost_share`, `tutorial_flags_seen_by_life` – alarm > 15 w życiu 1), `snapshot.run.tutorial`; (3) uwaga do regresji: od M12 kwestie samouczka czekają, aż demon skończy mówić (kolejka) – dziennik dymków przesuwa się względem punktu `m11-postacie`; logika gry bez zmian poza botem `random` (klika `dismiss_speech`, lista akcji zależy od dymka); akcje `kind: menu` pomijane przez `BotBase.legal()`; (4) bot `nowicjusz` (Q-134) – `first_life_s`, `tutorial_flags_seen ≤ 15`; dźwignie `tutorial.queue_max`, `queue_ttl_s`, `immediate_priority`.
Po co: AC M12 (pełna regresja, determinizm zapisu, bot nowicjusz).
Kontrakt: `docs/mechaniki/symulacja.md` §M12, `ustawienia_i_zapis.md` §3.5, §8.
Blokuje: nie.
Stan (kustosz, M12): **pominięte decyzją autora** (D174) – regresja Analityka i `nowicjusz` przy wznowieniu (M13). Do tego czasu determinizm zapisu pilnują testy GUT (`test_continue_deterministic`). Uwaga do regresji: dziennik dymków przesuwa się względem punktu `m11-postacie` (kolejka samouczka).

### Q-230 · od: kustosz (M12, D170, D174) → do: grafik · 2026-11-08 · ODŁOŻONE (polecenie autora)
Potrzeba: dokończyć font polskich liter: `BTSilkscreenPL.ttf` jest wpięty (`silkscreen*.tres`, `art/theme/gen_theme.py`), ale **brak opisu w systemie designu** (Fundamenty → typografia) i brak oceny wyglądu PL w 24/32/64 px. Prace przerwane na polecenie autora.
Po co: D170, czytelność PL w całym UI.
Kontrakt: `docs/grafika/typografia.md`, `STYL_GRAFICZNY.md`, system designu; licencja `assets/fonts/OFL_BTSilkscreenPL.txt`.
Blokuje: nie. Przypisanie: razem ze zmianą całego systemu designu (zapowiedź autora).

### Q-231 · od: kustosz (recenzja M12, D174) → do: mechanik · 2026-11-08 · ODŁOŻONE (polecenie autora)
Potrzeba: (a) `scripts/main/audio.gd` `_exit_tree` – zwolnić odtwarzacze i streamy; przy wyjściu konsola pokazuje `8 ObjectDB instances leaked` / `4 resources still in use` (pętle `menu_loop.ogg`, `cellar_loop.ogg`, StringName `Music`). (b) Dopisać do `mechaniki/ARCHITEKTURA.md` wyjątek: własny `RandomNumberGenerator` tylko w prezentacji (`audio.gd`, `screen_fx.gd`), logika gry go nie czyta.
Po co: czysta konsola (jedyny punkt blokujący recenzji M12, odłożony przez autora); D167.
Kontrakt: `scripts/main/audio.gd`, testy `tests/unit/test_audio_*`.
Blokuje: nie (gra działa; błąd tylko przy wyjściu).

### Q-232 · od: kustosz (recenzja M12, D174) → do: grafik · 2026-11-08 · ODŁOŻONE (polecenie autora) · dotyczy tylko UI po D175 (09.11.2026)
Potrzeba: `Color(0,0,0,1)` w `main_theme.tres` (poza 17 tokenami palety) – zamienić na token (`Pal.VOID`) w generatorze `art/theme/gen_theme.py`.
Po co: CLAUDE.md (tylko 17 tokenów); odłożone, bo autor zaraz zmienia cały system designu.
Kontrakt: `main_theme.tres`, `art/theme/gen_theme.py`.
Blokuje: nie.

### Q-233 · od: kustosz (z Q-220 c, Q-224 d) → do: projektant-perkow · 2026-11-08
Potrzeba: (a) `TUT_FIRST_OFFER` – zamienić „One of three” na `{n}` (Mechanik wystawia `args.n` = `schematics.offer_count`); (b) `MACHINE_CLOCK_COLLAR_DESC` „+{pts} to live” – dopisać jednostkę „pts” (EN/PL).
Po co: F9/F11 (liczba w tekście = liczba w danych), PL bez ucięć.
Kontrakt: `locale/strings.csv`, `data/tutorial.json`.
Blokuje: nie. Odłożone (pauza kamieni).

### Q-234 · od: kustosz (z Q-220 b) → do: projektant-perkow, grafik · 2026-11-08
Potrzeba: ujednolicić polską nazwę limitu zabójstw: `UI_UT_SHORT_KC` „ZABICIA”, `UI_UT_SHORT_STAT_KILL_BONUS_CAP_S_PER_MIN` „ZABÓJSTWA”, `STAT_KC_NAME` „LIMIT ZABÓJSTW” → jedna forma (rekomendacja: „LIMIT ZABÓJSTW” w pełnej nazwie, „LIMIT” w skrócie – zgodnie z Q27 A).
Po co: spójność PL.
Kontrakt: `locale/strings.csv` (`UI_*` – Grafik, `STAT_*` – Projektant).
Blokuje: nie. Odłożone.

### Q-235 · od: kustosz (M12, D166) → do: autor (`ZESPOL.md` importowany przez `CLAUDE.md`) · 2026-11-08
Potrzeba: zdecydować o zmianie `docs/agenci/ZESPOL.md`: w tabeli „Własność plików” dźwięk (`assets/sfx/`, `assets/music/`, `art/audio/`, `docs/grafika/dzwiek.md`) przepisać z Reżysera na **Animatora**, a z wiersza Reżysera usunąć `assets/sfx/`, `assets/music/`. Kustosz nie edytuje tego pliku.
Po co: D166 – dziś `ZESPOL.md` przeczy kamieniowi M12 i praktyce.
Kontrakt: `docs/agenci/ZESPOL.md`, `.claude/agents/animator.md`.
Blokuje: nie.

### Q-236 · od: kustosz (z Q-229) → do: reżyser (wskazanie właściciela; rekomendacja: grafik) · 2026-11-08
Potrzeba: założyć `data/credits.json` wg formatu z nagłówka `scripts/ui/credits_screen.gd` (`{"sections": [{"title_key"|"title", "lines": [...]}]}`, format ROBOCZY): autor, narzędzia, fonty. Fonty (Silkscreen, BT Silkscreen PL, Pixelify Sans – SIL OFL) dopisuje dziś skrypt – przy powstaniu pliku nie dublować. Kustosz nie pisze danych, a `ZESPOL.md` nie przypisuje tego pliku.
Po co: brief M12, zgodność licencji przed Steam (M14).
Kontrakt: `data/credits.json`.
Blokuje: nie (fallback: pusty ekran + linie fontów).

### Q-237 · od: kustosz (recenzja M12, uwaga 3) → do: reżyser (decyzja autora), mechanik, grafik · 2026-11-08
Potrzeba: odsłanianie zakładek i elementów UI wraz z postępem (`Meta.ui_unlocked`, `mechaniki/14` §2.2) jest **niewdrożone** – UI pokazuje wszystko od początku (D172). Zdecydować: wdrożyć po MVP albo zostawić (POZA_MVP).
Po co: stopniowe wprowadzanie gracza; dziś rolę pełni kolejka samouczka.
Kontrakt: `mechaniki/14_samouczki.md`, `Meta`.
Blokuje: nie.

### Q-238 · od: kustosz (M12, D168) → do: reżyser (zgoda autora – `tools/harness/`) · 2026-11-08
Potrzeba: przenieść do harnessu kontrole M12 pilnowane dziś testami GUT (literały w `.tscn`, `reduce_motion` w skryptach z `AnimatedSprite2D`, komplet `strings.csv`, brak `debug_` w release); razem z Q-193 i Q-207.
Po co: kamień M12 §5 (nowe kontrole w harnessie).
Kontrakt: `tools/harness/`.
Blokuje: nie.

### Q-239 · od: kustosz (uwagi autora z gry 09.11) → do: analityk · 2026-11-09
Potrzeba: zmierzyć tempo zdobywania Blizn („10 min gry → dużo drzewka”) i wyrównać balans przynajmniej po M5 (P-077).
Po co: uwaga autora z gry. Kontrakt: raport w `docs/balans/`, propozycje w `DECYZJE.md` §7. Blokuje: nie.

### Q-241 · od: kustosz (D179, D180, D182, D183, D190) → do: grafik, animator · 2026-11-09
Potrzeba: wdrożenie D177–D190: 26 ilustracji kart v3; ekran rostera i odblokowania; Koniec życia pełnoekranowy + animacja śmierci demona (paszcza, zielone światło); fazy demona wg Niepokoju (ok. 6 taśm ust); przejścia v3 (szybkie); BUILD A MACHINE; oferta schematu pełnoekranowa; Koniec gry (THE CIRCLE IS CLOSED); przygaszenie zamiast pasków na Kajdanach; nowe tło drzewka Maszyny; poprawa grafik postaci.
Kontrakt: `data/assets.json`, `_reduced` dla krwi. Blokuje: nie.

### Q-242 · od: kustosz (uwagi autora 09.11) → do: grafik, animator · 2026-11-09
Potrzeba: podnieść jakość grafiki, płynniejsze animacje (więcej klatek/fps), zmienić demona na Ladzie, nowy koncept Alembiku, poprawić prawy panel Piwnicy – **po odpowiedziach autora** (J4, demon Lady, koncept Alembiku – otwarte; P-078, P-079).
Blokuje: tak (czeka na autora).

### Q-244 · od: mechanik (v3, D179) → do: reżyser (`project.godot`) · 2026-11-09
Potrzeba: akcje wejścia ekranu Koperty v3 (`SPACE TEAR IT OPEN · R REROLL · ESC BACK TO THE CELLAR`) w `[input]`: `envelope_tear` = Space (`physical_keycode` 32), `envelope_reroll` = R (`physical_keycode` 82); Esc – istniejące `ui_cancel` / `pause_menu` (4194305), bez nowej akcji. Wpisy w formacie jak `toggle_fullscreen` (`"deadzone": 0.2`, `InputEventKey` z `physical_keycode`).
Po co: UI mapuje klawisze na istniejące akcje `GameAPI` (`tear_envelope` → `reveal_all` → `take_envelope`; `reroll_envelope`) – logika tego nie potrzebuje, tylko Grafik (alternatywa: `event.physical_keycode == KEY_SPACE` w `_unhandled_input` ekranu, bez zmiany `project.godot`).
Kontrakt: `project.godot` (Reżyser), `API.md` §2.3 „Klawisze ekranu Koperty”.
Blokuje: nie.

### Q-245 (b) · od: mechanik (v3) → do: kustosz → autor · 2026-11-09
Potrzeba: Piwnica J4 – `HELPERS · TALK 0:15` i `DEMON · UPKEEP 0:40` nie mają odpowiednika w grze (podstawione: najbliższe UPKEEP pomocnika i najbliższe zdarzenie demona w `run.cellar_panel`). Rekomendacja: przyjąć i zmienić napisy w makiecie. Część (a) → Q-245a (zamknięte).
Blokuje: nie. Czeka na autora (Piwnica J4).

### Q-248 · od: analityk (P-077 „wyrównanie po M5”, Q-113, D85) → do: mechanik, kustosz → autor (M13) · 2026-11-09
Potrzeba: decyzja o zasadzie dla Maszyn tier III (i płatnego tier II) – jedna liczba tego nie domyka. Pomiar [sim] (pełna gra, konto średnie, 4 boty × 6 seedów 31000–36000, `sim/wyniki/2026-11-09-przeglad-m5*/`): **tier III 0/252 żyć** (cel 60 ofiar spełniony u krwawego w 83–100% żyć ok. 7:00, u próby 50–83%); tier II kupowany prawie wyłącznie z darmowej oferty 5:00. Zapas piasku krwawego po spełnieniu celu: mediana 37 s, maks. 83 s (seed 31000) – cena 3:00 jest nieosiągalna. Dźwignie: `schematics.cost.tier3.sand_s` 180 → 90 – wynik identyczny co do setnej; → 60 – tier III u krwawego 1/6 żyć i życie −12% (958 → 847 s); `tier2.sand_s` 75 → 30 – krwawy −32%, próba +37% (szum 6 seedów, brak kierunku). Tier II/III to dziś „pułapka czasu” (D85) – zakup skraca życie.
Po co: martwy element (< 5%) w Stole; autor prosi o wyrównanie balansu do M5.
Stan: autor 09.11.2026 (D193): „pomyślimy później” – zostaje otwarte do M13.
Kontrakt: propozycja zasady (np. piasek w cenie tier III → waluta/Złom; zwrot czasu z ofiar tier III; tier III bez piasku za kryształy) – Kustosz do `PYTANIA_DO_AUTORA.md`, pomiar Analityka w M13 (`m13/przeglad_m5_stol_piasek` jako szablon).
Blokuje: nie.

### Q-250 · od: analityk (Q-249, Q-225 p. 1) → do: mechanik · 2026-11-10
Potrzeba: flaga runnera do pomiaru determinizmu **save → load → continue** na prawdziwej logice: `--resume-at-s=<s>` (lista dozwolona, np. `--resume-at-s=60,140`) – w danej sekundzie życia `Save.run_to_dict()` → JSON (tekst) → `GameAPI.resume_from_save(d)` z tym samym obiektem bota, dalej jak zwykle; w summary pole `resumed: [{at_s, ok}]`, w dzienniku `run_saved`/`run_loaded` jak w grze (Analityk porównuje dziennik z przebiegiem bez flagi z pominięciem `run_suspended`/`run_loaded`/`run_saved`).
Po co: Q-225 p. 1 („szerszy zestaw seedów/botów i kampania”) – dziś determinizm zapisu pilnuje tylko `test_continue_deterministic` (balanced, seed 5, 140 s); w `sim/KATALOG.md` element ma status `nie do zmierzenia`. Z flagą: `regresja/m12_samouczek` dostaje wariant z zapisem w 60 s i 140 s × 4 boty × 6 seedów × 3 życia (≈ 2 min).
Kontrakt: `scripts/sim/sim_session.gd` (`_parse_args`, `_play_lives`), `docs/mechaniki/symulacja.md` §M12, `ustawienia_i_zapis.md` §3.5. Bez zmian w logice gry.
Blokuje: nie.

### Q-251 · od: analityk (Q-249, Q-225 p. 2) → do: mechanik, kustosz → autor · 2026-11-10
Potrzeba: rozstrzygnąć cel gęstości samouczka i – jeśli zostaje „≤ 15 kwestii w życiu 1” (Q-225) – rozłożyć kwestie życia 1 w `data/tutorial.json` (`delay_s` / warunek „od życia 2” dla wybranych flag). Pomiar [sim] (`sim/wyniki/2026-11-10-m12-samouczek/`, `…-m12-samouczek-kolejka/`, konto nowe, 6 seedów × 3 życia): **życie 1 = 19,5–25 kwestii** (min–max 13–28; nowicjusz 21) przy życiu ~200 s – demon mówi ~50% życia 1 (5 s/kwestia); 31–45% kolejki przepada (`queue_full`); nowicjusz seed 1 – 8 kwestii w pierwszych 36 s (m.in. `FIRST_UPGRADE_INSTALLED` w 0:16, `FIRST_SCHEMATIC_BOUGHT` w 0:26, `FIRST_HOOK`/`FIRST_TROPHY` wyrzucone w 0:08–0:13). Równocześnie **do końca życia 3 tylko 26–31 z 73 flag** (mechaniki/14 §7 chce 35–60; 40–47 niepokazanych – Lata/Kajdany/tier III/drzewo nie pojawiają się w 3 krótkich życiach). Dźwignia `tutorial.queue_max` 1/2/3/5 **nie działa**: życie 1 = 17,5–22, do życia 3 = 25,5–27,5 (zmienia się tylko udział przepadłych 0,22–0,59).
Po co: Q-225 (alarm > 15 w życiu 1) i mechaniki/14 §7 (35–60 do życia 3) to dziś dwa sprzeczne progi; czytelności i odczucia „demon gada za dużo” symulacja nie mierzy – decyzja autora po playteście.
Kontrakt: `data/tutorial.json` (`delay_s`, ewentualnie nowe pole `from_life`), `docs/mechaniki/14_samouczki.md` §7; pomiar po zmianie: `regresja/m12_samouczek` (pasma w scenariuszu do przestawienia).
Blokuje: nie.

### Q-267 · od: animator (Z02) → do: grafik/autor (ilustracje v3) · 2026-11-14
Potrzeba: brakujące stany animacji świata (nie da się ich złożyć z obecnych klatek v3): (1) **pomocnik niesie ofiarę** – Kat i Spowiednik `carry` (droga z pierścienia do Maszyny; dziś ta sama taśma `walk` tam i z powrotem, ofiara przeskakuje); (2) **ofiara niesiona/wleczona** (para do (1)); (3) **Szczególni** (Zegarmistrz, Hazardzista, Kapłan, Kowal, Lichwiarz) – brak `fall`/`walk`, idą do Maszyny pulsem `glow`; (4) `walk` ofiar zwykłych w v3 ma 2 pozy (klatki 0 = 2, 1 = 3) – chód „drepcze”. Taśmy w kadrze istniejących (`helper_*` 170×256, `victim_*` 170×256), `walk` 4 kl. · 8 fps pętla; `carry` bez krwi (albo z `_reduced`).
Po co: Z02 „każdy sprite w każdym stanie”; Z03 (pomocnik bez przestojów – widać niesienie).
Kontrakt: pliki do `art/anim_v3/src/` albo paczka v3 → Animator buduje `anim_v3.py`, wpisy `helper_<klasa>_carry`, `victim_<id>_{fall,walk}`; sygnał/stan „niesie” w snapshot pomocnika (`fetch_victim` + faza powrotu) – Mechanik, jeśli `helper_fetching.fetch_s` nie wystarczy.
Blokuje: nie.

### Q-284 · od: kustosz (recenzja przeglądu 13.11, Z24, Z25, D194) → do: analityk · 2026-11-14
Potrzeba: dług symulacyjny po wdrożeniu serii Z01–Z26 (Analityk pominięty poza Z26, D217): (1) pomiar Z25 na prawdziwej mechanice (skalowanie ofiar, Maszyn ×1,3, cena Drzewa Blizn `(base+n)×1,03^n`; „w późnej grze nie da się w kilka minut kupić wszystkiego”); (2) boty i Danina – `scripts/sim/bots/bot_strategy.gd` (po usunięciu `SIN MATCH`, `pay_tribute`, zdarzenia `tribute_*`), sprawdzenie, że gracz nie zaniża dochodu przed Daniną i czy pomijanie co drugiej Daniny się opłaca; (3) regresja m12+v3 (Q-249 / D194), w tym pominięcia z D174 (bot `nowicjusz`); (4) Lata bez upływu czasu (D227) i Kajdany/Progi.
Po co: autor pominął Analityka w tej serii (D217); dług do spłaty przed M13.
Kontrakt: `tools/sim/`, `sim/KATALOG.md`, `sim/stan_silnika.json`; propozycje → `DECYZJE.md` „Propozycje”.
Blokuje: nie.

### Q-285 · od: mechanik (recenzja 13.11, Z24/Z25, D225–D227) → do: analityk · 2026-11-14
Potrzeba: dług symulacji po wdrożeniu serii Z (D217 – Analityk pominięty poza Z26; kontynuacja długu Q-249/D194): (1) regresja na kodzie z Daniną (`TributeSystem`, `pay_tribute`), Latami tylko z Daniny (D227: `years.time_rates` [[0, 0]]) i skalowaniem Z25 (`chute.years_wave_*`, `machines.same_tier_growth`, `scar_tree.price_growth`) – czy liczby z raportu Z26 trzymają się na prawdziwej logice; (2) boty: `BotBase.tribute_step()` (płaci walutą, której ma więcej, gdy stać; polityka Lat `{tribute: false}` wyłącza), `bot_strategy.gd` przepięty minimalnie przez Mechanika za zgodą Reżysera (Tłum/Sito → `buy_counter {item}`, usunięte `sin_match`), martwe: bramka `rings_gate` (D220), metryki `chute_full_s` (D204), `sin_match_rate` (D218), `tribute_mult` (D223); (3) nowe zdarzenia do metryk: `tribute_*`, `wave_lost`, `ring_forged`, `demon_speech.cause`.
Po co: recenzja `docs/recenzje/przeglad_13_11.md`; D226 („świadome ryzyko” – ~30 dobrych żyć) i D227 bez pomiaru na kodzie.
Kontrakt: `docs/mechaniki/17_danina.md` §7, `API.md` §3, §4.12.
Blokuje: nie (do M13 / po decyzji Reżysera).

### Q-286 · od: kustosz (zamknięcie serii przeglądu 13.11, Z05, Z22, Z08) → do: grafik/autor (ilustracje v3) · 2026-11-14
Potrzeba: elementy Piwnicy v4 do narysowania (dziś placeholdery/kompozyty): ściana v4 (niższa, ciemna cegła, pierścienie na łańcuchach), światło zielono-czerwone nad Zsypem, drzwi na Zaplecze (z animacją uchylenia), drewniany słup 32 px z łańcuchem, towary Lady (ikony pozycji: kucie pierścieni, Tłum, Sito).
Po co: Z05, Z08, Z14, Z22 – wygląd 1:1 z makietą v4 (D222); autor sprawdza Z05.
Kontrakt: `data/assets.json` (te same `id`, podmiana plików; status `placeholder` do dostawy).
Blokuje: nie.

### Q-287 · od: reżyser (recenzja 13.11, runda 2) → do: grafik · 2026-11-14
Potrzeba: generator `art/v3/gen_j4f.py` nadal tworzy `stairs_level2_locked.png` (schody `LEVEL 2` usunięte, D216/Z06) – usunąć z generatora, żeby plik nie wracał.
Po co: martwe pliki po Z06.
Kontrakt: `art/v3/gen_j4f.py`, ewentualnie wpis w `data/assets.json`.
Blokuje: nie.

### Q-288 · od: kustosz (D237, D238) → do: analityk · 2026-11-14
Potrzeba: regresja i przestrojenie po „czas leci zawsze” i starcie 600 s: `pause_total_s` liczy tylko menu/Lata/debug; bot bezczynny żyje 600 s; scenariusze z `start_sand` 400/600 i odniesienia 180 s w `tools/sim/bots.md` do przeliczenia; ttl oferty i Drobny Druk lecą przy otwartym ekranie.
Po co: pomiary sprzed D237/D238 nie opisują obecnej gry.
Kontrakt: `tools/sim/`, `sim/KATALOG.md`; propozycje → `DECYZJE.md` „Propozycje”.
Blokuje: nie (przy M13 lub na polecenie autora).

### Q-289 · od: kustosz (D237) → do: grafik/mechanik (kto ma klucz samouczka) · 2026-11-14
Potrzeba: tekst `TUT_FIRST_UPGRADE_TREE` („It all stops when you do” / „Wszystko staje, gdy ty staniesz”) jest niejednoznaczny po D237 (drzewko nie pauzuje piasku); do przeformułowania (`locale/strings.csv`, `mechaniki/14` §7). Sprawdzić też inne teksty „pauza/stoi” przy ekranach decyzji.
Po co: tekst sugeruje pauzę, której już nie ma.
Blokuje: nie.

### Q-296 · od: mechanik (D249) → do: grafik · 2026-11-14
Potrzeba (stan 14.11: ekran, mapa, popup i ikony zrobione przez Grafika; **zostaje grafika „DO NARYSOWANIA”**):
(1) panorama Zaplecza z Lombardem Ciała; (2) ilustracja Lombardu zamiast Kaplicy (`map_pawnshop*`, dziś tymczasowo `map_chapel*`); (3) Noga i Głowa v3 (`sacrifice_leg_32`, `sacrifice_head_32` + ilustracje). Pierwotny zakres prośby (wszystko poza tym już wykonane): ekran `pawnshop` (zamiast `chapel_screen`), mapa Zaplecza bez Kaplicy za kluczem, `KeyChoicePopup` bez `OPEN · CHAPEL`, art `map_pawnshop*` (pomieszczenie używa tymczasowo `map_chapel*` w `data/rooms/pawnshop.tres`), ikony `sacrifice_leg_32`, `sacrifice_head_32`, tytuł podsumowania dla `reason: body_gone`, `hint_target` samouczka `pawnshop_block`, `screen_music.pawnshop` (dopisane w `data/audio.json`). Kontrakt: `docs/mechaniki/API.md` (akcja `sacrifice`, `snapshot.run.backroom.sacrifices[]`, `body_part_sacrificed`, `head_only_reached`), `08` §2.4 i §4.
Blokuje: nie (logika działa headless).

### Q-297 · od: mechanik (D249) → do: analityk · 2026-11-14
Potrzeba: metryki Lombardu Ciała: `body_part_share`, `sacrifice_sand_s`, `head_only_rate`, `body_gone_rate`; `tools/sim/metrics.py:2250` liczy jeszcze `key_used target == chapel` (cel już nie istnieje). Polityka botów: `economy.sacrifice` + nowy klucz `sacrifice_head: true` (domyślnie bot nie oddaje Głowy – `BotBase.allow_head`); bot losowy sprzedaje teraz części od startu (Lombard Ciała bez Klucza). Liczby ROBOCZE: `backroom.sacrifice.<part>.{count, sand_s, value}` – dźwignie `--override`.
Zrobione (Analityk, 14.11): metryki `body_part_share`, `body_part_sand_by_part`, `sacrifice_sand_s`, `sacrifice_first_at_s`, `head_given(_at_s)`, `head_only_rate`, `body_gone_rate`, `tribute_*` (w tym `tribute_sand_lost_by_n`) w `tools/sim/metrics.py`; grupa lat `chapel` usunięta; `sim/boty/*.json` bez `chapel`; scenariusze Kaplicy w `sim/scenariusze/archiwum/`, nowe `sim/scenariusze/d247/`; wynik `sim/wyniki/2026-11-14-d247-lombard/`, propozycja P-096.
Blokuje: nie.

### Q-301 · od: analityk (D249) → do: mechanik · 2026-11-14
Potrzeba: klucz polityki `economy.sacrifice_after_s` (bot sprzedaje z listy `sacrifice` dopiero po tylu sekundach życia, dodatkowo do `sacrifice_below_sand_s`) w `scripts/sim/bots/bot_strategy.gd` – dziś Głowę w minucie ~2 / ~10 da się tylko emulować progiem piasku (bot zamienia piasek w węzły, więc „< 450 s” = sekunda 12, a nie minuta 2). Opcjonalnie: dwa progi (`sacrifice_head_below_sand_s`), by sprzedać części na początku, a Głowę w kryzysie.
Po co: pomiar Głowy w ustalonej minucie (D249 pkt Głowa).
Blokuje: nie.

### Q-290 · od: kustosz (D240–D246, propozycja `perki/propozycja_2026-11-14_perki_specjalne.md` §6) → do: mechanik · 2026-11-14
Potrzeba: (1) **Z1–Z15** z propozycji §6 (D240, D241): `MachineNodeDef.requires_all` + `UpgradeTreeSystem.reachable()` (`neighbors.any` AND `requires_all.all`, rury jednokierunkowe bok → środek, tooltip/`node_json`); Z2 węzeł z listą `effects` (`EffectSystem.apply_effect(..., "node:<id>")`); nowe staty/efekty Z3–Z13 (`wave_lead_kind`, `victim_weight_mult_hardened/contrite`, `wave_extra_chance_pct`, `hooks_add`, `free_build_first`, `cycle_double_every_n`, `double_cycle_sand_s`, `trial_death_souls_pct`, `blood_to_sand_s_per_100`, `hire_free_first`, `helper_bonus_mult`, `salvage_scrap`); Z14 pozycje Lady wg D240 (L1 `press` i L3 `temper` odblokowane węzłami NOTABLE; L2 `bloodletting`; L5 `lantern`; **bez** L4 `spare_stool` i L6 `blood_for_years`); Z15 `choir_slots_add` max 2 → 3; wpisy `planned` → `implemented` z testami. (2) **Pomocnicy bez limitu miejsc** (D242): zdjąć limit `helper_slots_start`/max 4, hamulec = rosnąca cena najmu + utrzymanie, ≤ liczba Maszyn; przerobić perk `third_hand` we współpracy z Projektantem. (3) **Lada `+1 SLOT`** (D243): pozycja za Krew, cena rosnąca, do 15 miejsc (ROBOCZE ceny w `balance.json`). (4) **Kajdany 6 etapów** (D244): progi 20/40/55/70/80/90% Progu, po 1 Kajdanach, `unrest_stage` 0–6, 100% = Scena Demona −10 lat; wyższe Kręgi proporcjonalnie 6 etapów (ROBOCZE); mapowanie faz demona 0–2 → 1, 3–4 → 2, 5–6 → 3 (D245). (5) **Danina:** `tribute.announce_s` 10 → 30 (D246), stan „licznik do następnej Daniny” w snapshot dla UI.
Po co: seria „feedback 14.11” (test gry autora): perki zbyt generyczne, brak ujść Krwi, limity pomocników i Maszyn.
Kontrakt: `data/stats.json`, `data/effects_catalog.json`, `data/balance.json`, `docs/mechaniki/API.md`; docs/mechaniki/ aktualizuje Mechanik równolegle; nowa klasa pozycji Lady w `data/counter_items.json`.
Blokuje: tak (Projektant i Grafik czekają na staty i `requires_all`).

### Q-291 · od: kustosz (D240–D242) → do: projektant-perkow (generator: reżyser) · 2026-11-14
Potrzeba: dane perków wg D240/D241: (1) przeróbki 19 węzłów drzewka Maszyny (tabela §3 propozycji) **bez** STOŁKA `drive_hs_6` (zastąpić innym efektem; pomocnicy bez limitu, D242); `spring_notable` → PRASA, `drive_notable` → HARTOWANIE (odblokowanie pozycji Lady); (2) 8 przeróbek Blizn (§5; te same miejsca i ceny) + przeróbka `third_hand` (D242); (3) środkowy tor z `requires_all` od pierścienia 2 – `tools/data/gen_upgrade_nodes.py` (Reżyser go posiada, Projektant uruchamia); (4) teksty `NODE_*`, `PERK_*` w `locale/strings.csv`; nowe ikony `icon_*` jako `missing` w `data/assets.json`; status `waiting_for_effect` do czasu wdrożenia efektów (Q-290). Drobna poprawka: stara nazwa `data/machine_tree/` w `perki/00` i `02` – po sprawdzeniu w worktree nie występuje (jest tylko w `perki/README.md` jako „nieaktualna”).
Po co: audyt – 68/70 węzłów to płaski procent (propozycja §1).
Kontrakt: `data/upgrade_nodes/`, `data/perks/`, `locale/strings.csv`, `docs/perki/`.
Blokuje: nie (dane `planned` można wpisać przed kodem).

### Q-292 · od: kustosz (D241, D243, D244, D246) → do: grafik · 2026-11-14
Potrzeba: UI do serii „feedback 14.11”: (1) Lada – pozycja `+1 SLOT` (ikona `counter_slot`, cena rosnąca, licznik `n / 15`) oraz PRASA / HARTOWANIE / UPUST / LATARNIA wg propozycji §4 (po Q-290); (2) **stały licznik nadchodzącej Daniny** w HUD/dymku (D246, zapowiedź 30 s); (3) drzewko Maszyny – **zablokowany węzeł środkowy** (wymaga obu sąsiadów: lista kwadracików w tooltipie, rury jednokierunkowe z boku do środka); (4) HUD Lat – 6 kresek progów (20/40/55/70/80/90%) i rząd 6 ikon Kajdan; faza demona wg etapu (D245); (5) ikony nowych węzłów i perków (`icon_*` `missing` z Q-291).
Po co: czytelność nowych mechanik; D56/D235 – opis wyglądu w `docs/grafika/` (system designu wstrzymany).
Kontrakt: `data/assets.json`, snapshot z `GameAPI` (nazwy z Q-290).
Blokuje: nie.

### Q-293 · od: kustosz (propozycja Projektanta §7, D240–D246) → do: analityk · 2026-11-14
Potrzeba: pomiary ryzyk z §7 propozycji: (1) reguła `requires_all` – czy środkowy tor nie jest martwy (`share < 5%`), czas do pierwszego NOTABLE, sweep `keystone_requires`; (2) Kat/Spowiednik za węzeł + pomocnicy **bez limitu** (skok mocy ≤ 1,8×, UNPAID); (3) Zsyp (`wave_lead_kind`, `victim_weight_mult_*`, `wave_extra_chance_pct`) – dominacja stylu < 60%; (4) „nieskończone życie” (`blood_to_sand_s_per_100`, `double_cycle_sand_s`, Upust + Okup) – limit 0:15/min; (5) `trial_death_souls_pct` bez zmiany 50/50 (F9); (6) ujścia Lady: kurs PRASY ≥ 3:1 rosnący, TEMPER + Upust, **`+1 SLOT` (cena i sufit 15 miejsc)**; (7) darmowa Koperta + `free_build_first`; (8) Pakt Stada vs darmowy pomocnik; (9) **Kajdany 6 etapów** (tempo wyboru, wpływ na długość życia) i **Danina z zapowiedzią 30 s** (czy gracz zdąży się przygotować; wpływ na Q-284/Q-285).
Po co: wszystkie liczby ROBOCZE; Analityk strojenie po wdrożeniu Q-290.
Kontrakt: `tools/sim/`, `sim/KATALOG.md`; propozycje → `DECYZJE.md` „Propozycje”.
Blokuje: nie (po Q-290).

### Q-294 · od: analityk (pomiar serii feedback 14.11) → do: mechanik · 2026-11-14
Potrzeba: boty strategii (`scripts/sim/bot_base.gd` `economy()`, `bot_strategy.gd`) kupują nowe pozycje Lady: `floor_slot` (+1 SLOT), `bloodletting` (Upust Krwi), `press` (Prasa), `temper` (Hartowanie, per Maszyna). Klucze `sim/boty/<profil>.json → economy`: `floor_slot: bool|max`, `bloodletting: bool|max`, `press_when_blood_over: n`, `temper: bool`; domyślnie wyłączone (punkty odniesienia bez zmian). Bot musi też zajmować dodatkowe miejsca (dziś buduje 1–3 Maszyn przy 4 miejscach, więc +1 SLOT nic nie zmienia – sweep `floor.slots_start` 4/5/6/8 dał identyczne życia co do sekundy).
Po co: Q-293 pkt 2, 3, 6: „czy Krew ma ujście”, „nieskończone życie przez Upust”, „kurs Prasy”, „TEMPER + Upust” – bez zakupu przez bota to `nie do zmierzenia` (zmierzone tylko: Krew niewydana przy śmierci rośnie ×1,4 – 430 / 1775 / 4905 Krwi na koncie nowym / średnim / późnym).
Kontrakt: tylko akcje z `available_actions()` (`buy_counter {item: …}`); wynik `sim/wyniki/2026-11-14-feedback/`.
Blokuje: pomiary Q-293 pkt 2, 3, 6.
Status: **zrobione 15.11** (Mechanik; klucze `sim_bot.economy.*` domyślnie wyłączone – `docs/mechaniki/symulacja.md`); pomiary z włączonymi kluczami – Analityk.

### Q-295 · od: analityk (pomiar serii feedback 14.11) → do: mechanik · 2026-11-14
Potrzeba: (a) metryki/zdarzenia dla `+1 SLOT` i Upustu w dzienniku – `counter_bought {item}` wystarcza, ale `floor_slot_added`, `machine_tempered` i `trial_death_souls` nie mają metryk w `tools/sim/metrics.py` (dopiszę po Q-294); (b) numer Q-290 wystąpił dwa razy (kustosz: perki specjalne; analityk: rezerwa bota na Daninę, niezacommitowane na main) – jedno przenumerować; (c) boty `balanced`/`novice` płacą Daninę w 0–25% na koncie późnym (kwota 30 s dochodu rośnie z Krwią ×1,4, a `can_blood`/`can_souls` fałsz przy żądaniu) – polityka „rezerwa na Daninę” (opis w Q-290 analityka) jest teraz bardziej potrzebna, bo zapowiedź 30 s nic nie zmienia dla bota.
Po co: Q-285, Q-293 pkt 9.
Kontrakt: jak Q-294.
Status: **zrobione 15.11** (Mechanik; klucze `sim_bot.economy.*` domyślnie wyłączone – `docs/mechaniki/symulacja.md`); pomiary z włączonymi kluczami – Analityk.

### Q-300 · od: reżyser (ofiary v4, 14.11) → do: grafik · 2026-11-14

Po zdjęciu pauzy systemu designu (D235): wykonać w artefakcie (instrukcja paczki ofiary-v4 usunięta 16.11 – kroki poniżej wystarczą) – podmienić 9 sprite'ów i 12 klatek poświaty w grupie Characters, usunąć 38 plików grupy Animations (`victim_*`, `cellar_chute_legs`) i 15 plików grupy Cast (`victims/*`, `victims2/` poza pomocnikami), zaktualizować bloby w `components/bundle.js`, podglądy `Damned`, `DamnedRoster`, `SurvivorCard`, `SurvivorRow`, `HelperStatus`, `ScreenCellar*.html`, README Characters („Ofiary v4, 14.11”) i `Damned`; wpis w dzienniku: „14.11 – ofiary v4, stare grafiki i animacje ofiar usunięte”. W grze zrobione (gałąź `z-ofiary-v4`).

### Q-303 · od: mechanik (samouczek modalny, fala 1) → do: analityk · 2026-11-14
Potrzeba: runner ma nowy argument `--tutorial=skip|modal|legacy`, **domyślnie `skip`** (wszystkie flagi samouczka ustawione przed pierwszym życiem) – dzienniki bez `tutorial_*` i bez dymków `TUT_*`, więc porównanie z wcześniejszymi przebiegami: `--tutorial=legacy` (stare zachowanie). Do zmierzenia (`--tutorial=modal`): liczba okien w życiu 1–3, czas okien (tick `tutorial_closed` − `tutorial_shown`, w życiu stoją w pauzie – nie skracają życia), czy kolejka okien nie rośnie bez końca (`tutorial_queued {modal: true}` bez `tutorial_shown`). `BotBase.tutorial_step()` zamyka okna; `BotBase.decide` ponawia akcję odrzuconą z `tutorial_modal`.
Po co: D250 – okna zatrzymują grę; metryka „nowicjusza”.
Kontrakt: `docs/mechaniki/symulacja.md` (argument), `API.md` §3.m12.
Blokuje: nie.

### Q-304 · od: kustosz (zamknięcie samouczka modalnego) → do: reżyser/autor · 2026-11-14
Potrzeba: (1) teksty samouczka (`data/tutorial.json`, `strings.csv`) i cele podświetleń są ROBOCZE – do redakcji autora; (2) brak celów `demon` i `scrapyard_build` w UI (krok bez ramki); (3) przy merge `z-samouczek` do `main` sprawdzić kolizję numerów: w `main` Q-288/289 i D237–D239 (tu użyto Q-290…293 i D250), zwłaszcza §2.34/§2.35 i §3 w `DECYZJE.md`, `STAN.md`.
Blokuje: nie.

### Q-302 · od: analityk (Danina – pomiar 14.11) → do: mechanik · 2026-11-14
Potrzeba: polityka bota „rezerwa na Daninę” w `scripts/sim/bot_base.gd`: po `tribute_announced` (stan `announced`) bot wstrzymuje wydatki w walucie spłaty, aż `run.tribute.quote` będzie pokryte, i wybiera walutę po koszcie względem dochodu (nie „której ma więcej”). Parametry w `sim/boty/<profil>.json → years`: `tribute_reserve: bool`, `tribute_currency: "auto"|"blood"|"souls"`. Domyślnie wyłączone (punkty odniesienia bez zmian).
Po co: dziś żaden bot nie odkłada – pierwsza Danina spłacona w 0,46, automation 0,29, pol-na-pol 0,46; alarm 17 §7 „spłacone < 50%” wynika częściowo z bota, nie z gry. Bez tego nie da się zmierzyć zapowiedzi 30 s (decyzja autora 14.11) ani człowieka, który widzi `TRIBUTE IN`. Raport: `docs/balans/raporty/2026-11-14-danina-regresja/raport.html`.
Kontrakt: tylko akcje z `GameAPI.available_actions()` (wym. 4); czytanie `snapshot().run.tribute` (`state`, `next_s`, `quote`).
Blokuje: nie.

### Q-315 · od: kustosz (D255–D258) → do: mechanik · 2026-11-15
Potrzeba: wdrożyć `perki/propozycja_2026-11-15_drzewko_waluty_i_czas.md` §1.6 i §5: (1) `MachineNodeDef`: `cost_blood`, `cost_souls`, `cost_sand_s` (dopłata); `balance.json → upgrade_tree`: `price_mode=currency` (obok `formula`/`node`), `currency_by_branch {drive: blood, floor: blood, spring: souls, hook: souls}`, klucze cen i dopłat (`cost_blood_base` 20, `cost_souls_base` 12, `cost_growth` 1,6, `notable_*`, `keystone_*`, `notable_sand_s` 15, `keystone_sand_s` 45), walidator, snapshot trójki cen, powody `need_blood/need_souls/need_sand` w `GameAPI.decide`; (2) pozycje Lady `hour_vial`, `soul_wick`, `credit_hour` (`data/counter_items.json`, efekt `add_sand_instant`, limity i ceny ×1,5 z §2.1); (3) `pay_tribute {overpay:true}` (+0:10, 2× kwota) i stat `tribute_amount_mult` (mult 1,0); (4) zdarzenia `survivor_to_choir`, `trophy_burned` w `API.md` + licznik ładunków (`charges`) dla T5/T7; (5) wpisy `planned` w `effects_catalog.json`; (6) prośba do Reżysera o `tools/data/gen_upgrade_nodes.py` (pola walutowe). Testy GUT, wpis w `API.md`.
Po co: D255 (drzewko za waluty), D256 (T1–T7), cele D258. Boty Analityka mają reguły „kup węzeł po rezerwie Krwi na Maszyny”.
Kontrakt: nazwy jak wyżej; liczby w `balance.json`, nie w kodzie; wlewy skończone (D228), nie liczą się do `kill_bonus_cap_s_per_min`.
Blokuje: tak (Q-316 dane, Q-317 UI, Q-318 pomiar).

### Q-316 · od: kustosz (D255–D258) → do: projektant perków · 2026-11-15
Potrzeba: (1) dane cen drzewka wg D255 / §1.3 propozycji (po wdrożeniu generatora przez Reżysera: `tools/data/gen_upgrade_nodes.py`); dopłaty piasku 15 s NOTABLE / 45 s KEYSTONE; `docs/perki/02_drzewko_maszyny.md` §2.1 i `balans.md` (ceny w walutach zamiast sekund); (2) **T5 Hymn Chóru** – `extra` węzła SURVIVOR k=3 (FLOOR); **T6 Długa Noc** – karta `pact` Czerwonej Koperty (talia 1 szt., +3:00, kara 2 Daniny +50%); **T7 Klepsydra z Popiołu** – nowy perk Drzewa Blizn (gałąź `victims`, +0:10 za spalone Trofeum, 5×, cena wg D226; **35. perk** – zaktualizować liczniki w `docs/perki/`); (3) **nowa premia `hook_rc_3`** zamiast +15 cap zabójstw (`extra[0].value` 0, D257): np. dodatkowy limit Okupu albo Dusze – propozycja do akceptacji autora; (4) teksty `UPG_PRICE_BLOOD/_SOULS/_SAND`, `PERK_*`, `CARD_*` PL/EN; nowe id `missing` w `data/assets.json` (`icon_item_hour_vial`, `icon_item_soul_wick`, `icon_card_long_night`); żaden perk `grant_on_life_start` nie przekracza 20 Krwi.
Po co: D255–D257.
Kontrakt: tylko efekty z `effects_catalog.json` (`planned` → po Q-315 `implemented`).
Blokuje: częściowo (T5–T7 czekają na Q-315).

### Q-318 · od: kustosz (D255–D258) → do: analityk · 2026-11-15
Potrzeba: po Q-315/Q-316 pomiar celów D258 – mediana i p10 `life_length_s` (nowe/średnie konta × 3 style), `net_drain_s_per_s` w oknach 5 min (0,60 → ≤ 0,25 do 20. min), wygrany run ok. 60 min, `time_to_first_notable_s` i pierwszy zakup ≥ 45 s, niewydana Krew/Dusze, `time_to_threshold_s` per styl; scenariusze (a)–(e) z §3 propozycji (`price_mode=currency` vs piasek; sweep `cost_growth` 1,4/1,6/1,8 i cen ×0,7/×1/×1,4; T1–T7 osobno i stos; P-098 po zmianie walut); reguły botów „kup węzeł po rezerwie”. **Skoordynować z wynikami drugiego Analityka (równoległa sesja na `main`, pomiary ujścia Krwi / długości życia, np. P-099–P-104)** – nie dublować scenariuszy; P-097 i P-095 rozstrzygnięte (D255, D257).
Po co: strojenie liczb ROBOCZYCH, M13.
Kontrakt: tylko nadpisania w pamięci, bez zmian danych; wyniki jako podsumowania.
Blokuje: nie.

### Q-319 · od: kustosz (D255–D258) → do: projektant perków / autor · 2026-11-15
Potrzeba: **przebudowa drzewka Maszyny jako całości** – autor 15.11: „drzewko perków działa nie za dobrze, ale to przy kolejnych iteracjach”. Bez decyzji i bez terminu; punkt wyjścia: nierówne efekty gałęzi (P-097: krwawy/duszny prawie nic, gałęzie pol-na-pol rozpędzają życie), P-098 (Hartowanie), `perki/propozycja_2026-11-15_drzewko_waluty_i_czas.md`. Autor wskaże kierunek; do tego czasu stoi D255.
Blokuje: nie.

### Q-308 · od: analityk (P-099, rozdział stylów) → do: mechanik · 2026-11-15
Potrzeba: przełączniki w `balance.json` (domyślnie wyłączone = gra bez zmian), żeby zmierzyć P-099 przed decyzją autora: (1) `streak.break_on_spare: bool` – Pokuta i ocalenie w Próbie zerują Passę; (2) `streak.marked_years_per_level: float` – zabity Naznaczony daje `marked_kill_years + stopień Passy × x` (K2); (3) `tribute.paid_years_blood_streak: {min_level, years}` – Danina Krwią przy Passie ≥ min daje `years` (K4); (4) `survivors.choir_network_pct: float` – tick Chóru × (1 + x × liczba głów) (D1 b); (5) `survivors.first_contrite_survives: bool` (D3); (6) `profile.style_engines: bool` – Waga włącza silnik stylu (P-099 pkt 1 B: Passa/Krwawa Godzina tylko przy Wadze krwawej, (4) tylko przy dusznej). Zdarzenia/summary bez zmian poza polami źródła Lat.
Po co: dziś każda dźwignia z danych wzmacnia 50/50 (P-099); bez przełączników rozdziału stylów nie da się zweryfikować.
Kontrakt: `--override` działa na każdym kluczu; testy GUT dla wariantu włączonego.
Blokuje: nie.
Aktualizacja 15.11 (decyzja autora przy P-099): **priorytet (1) `streak.break_on_spare` i (2) `streak.marked_years_per_level`** (Krwawa Godzina powtarzalna = dane: `years.blood_hour_cooldown_s`). Pozycje (3), (4), (5) – później; (6) `profile.style_engines` – niepotrzebne (wariant B odrzucony).
Zrobione 15.11 (mechanik): (1) `streak.break_on_spare` (false) – `StreakSystem.on_spare()` z `ResolveSystem._spare`, `streak_changed {reason: "spare"}`; (2) `streak.marked_years_per_level` (0.0) – `StreakSystem.marked_years(base, level)` w `_kill` i w podglądzie `victim.marked_years.kill`. Obie w `balance.json → streak` (`_note_q308`, ROBOCZE), `--override=streak.break_on_spare=true` działa (JSON bool). Testy `tests/unit/test_streak_style_switches.gd` (wył./wł.). Otwarte: (3)–(5).

### Q-323 · od: kustosz (D263–D266) → do: animator / grafik · 2026-11-19 (zaktualizowane po D266, paczka 3)
Stan: komplet 12 Maszyn w v6 z animacją pracy (16 kl.), Glass Walk też. Autor 19.11: prawdziwe `_reduced` (dziś placeholdery dla `blood_jar`, `iron_maiden`, `needle_chair`, `rack`, `glass_walk`, `breath_chamber`, `gibbet`) **na razie niepotrzebne**; taśma odbicia Słoja – może zostać sam napis −m:ss.
Potrzeba (odłożona): `_reduced` Maszyn v6, gdy autor poprosi.
Kontrakt: `data/assets.json`, `tools/art/machines_v6.py`.
Blokuje: nie.

### Q-324 · od: kustosz (D264) → do: analityk · 2026-11-19
Potrzeba: sprawdzić wpływ `floor.one_cell_per_machine: true` – posadzka 15 miejsc nie ogranicza już dużych Maszyn (limitem zostają Gniazda); porównać z `false`.
Po co: D264 jest ROBOCZE, zmienia tempo rozbudowy.
Kontrakt: `--override floor.one_cell_per_machine=false`.
Blokuje: nie.

## Zamknięte

Zamknięte prośby są w [`KOLEJKA_ARCHIWUM.md`](KOLEJKA_ARCHIWUM.md) (D236). Wykonawca przenosi tam prośbę z linią „Zrobione: …”, a w tym pliku zostają tylko otwarte.

### Q-307 · od: analityk (pomiar Q-293, 15.11) → do: mechanik · 2026-11-15
Potrzeba: `sim_bot.economy.fill_slots` zajmuje wolne miejsca zawsze pierwszą dostępną Maszyną z listy (trasa bota zmienia się: same Klatki wypierają Skrzynię Kluczy, same Skrzynie – Wyrok; Krew/min −39…−44% to w części artefakt). Prośba: tryb miksu rodzin, np. klucz `fill_balance: true` (Maszyna rodziny z najmniejszą liczbą sztuk na Posadzce) albo `fill_slots` jako lista par `{machine, max}`. Do tego pole snapshotu/zdarzenie z liczbą ofiar oczekujących w kolejce przy śmierci (`victims_waiting_at_death`), żeby odróżnić brak ofiar od bezczynności bota.
Po co: pomiar „+1 SLOT daje dochód?” (Q-293 pkt 6); dziś górna granica kosztu.
Kontrakt: tylko akcje z `available_actions()`; domyślnie wyłączone.
Blokuje: nie.

