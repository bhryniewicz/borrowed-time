# Stan projektu

Właściciel: Kustosz. Aktualizowany po każdym zamkniętym kamieniu/zadaniu. Kamienie i kryteria akceptacji: `docs/PLAN_IMPLEMENTACJI.md` §2.

_Ostatnia aktualizacja: 2026-10-28 (M9 zamknięty w wersji okrojonej; przed przeróbką mechanik)_

## Zrobione

- Koncept (`docs/KONCEPT.md`), plansza stylu (`docs/STYL_GRAFICZNY.md`, `design/`), 28 sprite'ów z planszy.
- **M0 – szkielet projektu**: `project.godot` (640×360, integer, Nearest, snap), fonty bez AA (Silkscreen z fallbackiem Pixelify Sans), `assets/theme/main_theme.tres`, puste autoloady, scena `scenes/main/cellar.tscn` (480+160, same panele), `localization/strings.csv`.
- **Zespół agentów**: role i kontrakty (`docs/agenci/ZESPOL.md`), harness pod `.tres` (`tools/harness/`), paleta 11 kolorów w `art/palette.json`, manifest `art/manifest.json`, GUT 9.7.1 w `addons/gut`, test dymny autoloadów.

- **M1 – Klepsydra i HUD**: `Balance` (`data/balance.tres`, `docs/mechaniki/STATY.md`), `Hourglass` (upływ, stos pauz, mnożniki czasu, alarm, `life_ended`, F1/F2/F3 w debug), `Run.stat()` + modyfikatory, HUD w Piwnicy (czas na żywo, alarm: `hourglassAlarm` + czerwona ramka i czas, pauza, „1 S/S · ŻYCIE n”). AC: 4/4 potwierdzone testami GUT (29 testów) + zrzuty; do sprawdzenia ręcznie: tykanie na żywo i F1–F3.

- **Integracja agentów (2026-10-23)**: nowy Grafik (system designu: artefakt https://claude.ai/artifact/DESBMqaefapz9UQQwYWv1K, rejestr `docs/grafika/DESIGN_SYSTEM.md`, snapshot `docs/grafika/ds_snapshot.json`, `tools/art/ds_sync.py`, hook Stop), **Animator** (`.claude/agents/animator.md`, `tools/art/anim.py`, `anim_ds.py`) i **Promotor** (`.claude/agents/promotor.md`, `tools/promo/promo.py`, `promo/`). Zespół ma teraz 7 ról + Reżyser (`docs/agenci/ZESPOL.md`).
  - Test Grafika: Wahadło HD `art/src/trap_pendulum_hd.json` → `assets/sprites/traps/trap_pendulum_hd.png` (33×48, pivot 16,9, placeholder); w systemie asset `pendulum-hd.svg`, `GRIDS.pendulumHd`, TrapCard. 1. sesja bez narzędzia Artifact (definicja agenta jeszcze nie wczytana), 2. sesja zaktualizowała system.
  - Test Animatora: `art/anim/pendulum/` (`pendulum_swing` 10 kl./10 fps pętla, `pendulum_strike` 8 kl./12 fps, hit_frame 4, `pendulum_strike_reduced`), `assets/anim/pendulum/pendulum.tres` (SpriteFrames); system: sekcja Animacje + 6 assetów Animations/pendulum/. Zainstalowano też animacje kata (`art/anim/executioner/`). Wersja artefaktu 1792757217-5d21.
  - Test Promotora: klip `promo/clips/2026-10-23_nowa-pulapka-wahadlo/` (devlog 13 s, wide 1920×1080 + vertical 1080×1920 + 2 okładki + opis). Nic nie opublikowano.
  - Recenzent: ZATWIERDZONE Z UWAGAMI, harness all OK, paleta OK, `board/` i Theme nietknięte. Uwaga o 13 px ALARM w `executioner_execute_reduced` to fałszywy alarm (limit jest na klatkę, max 2/klatkę).
  - Oba nowe agenty trafiły na odrzucenie pierwszej publikacji do artefaktu: wymagany pełny odczyt (bez `paths`); dopisano do skilli.
- Grafik 2026-10-23: Q-012 zamknięte (snapshot systemu designu zgodny z paletą i manifestem, bez publikacji do artefaktu).
- Grafik 2026-10-23: `docs/grafika/ekrany/build_screen.md` – wydajność z `ResolveSystem.schematic_yield` (Q-005).
- **M2 – Gniazda i Wyrok** (brief `docs/briefy/2026-10-21-m2.md`, gałąź `m2-nests-verdict`): kod + testy GUT, AC 4/4 w testach, recenzja ZATWIERDZONE Z UWAGAMI. Test autora #1 **pominięty decyzją autora** (autor uznał M2 za OK; brak wrażeń z gry, `start_nests` = 2 i inne wartości ROBOCZE bez weryfikacji). **Niezacommitowane** (decyzja autora: na razie bez commitów). Decyzje: D-012 (zwrot `ceili`), D-013 (6 autoloadów), D-014 (`start_nests` = 2).
- Decyzja D-011 (2026-10-23): okno gry 1920×1080 (skala ×3); baza 640×360 i integer bez zmian; plansze w `design/` nadal ×2.
- Grafik 2026-10-23: system designu – duże podglądy 5 ekranów w ×3 (1920×1080, klik = 1:1) jako karty `Screen*` w grupie Ekrany, README/Views zaktualizowane do okna ×3 (D-011); potem: klik = pełny ekran w całkowitej skali, usunięte duplikaty (wycinki perków, miniatury w Views.md, archived/Screen*).
- **Runda HD (2026-10-23, Q-016 zamknięte)**: Grafik – paleta 13 kolorów (`grace`/`grace_dark` w `art/palette.json` i `pal.gd`), Kat HD `char_executioner_hd.png` i Spowiednik HD `char_confessor_hd.png` (32×48, księga czarno-czerwona, ognik grace), wpisy w manifeście (placeholder); system designu v17. Animator – `art/anim/executioner_hd/` (idle, execute hit_frame 5, execute_reduced; kadr 53×74) i `art/anim/confessor_hd/` (idle, spare hit_frame 4; kadr 26×64), SpriteFrames w `assets/anim/`; system designu v20 (10 assetów Animations). Stare `executioner/` nietknięte. Wszystko placeholder, czeka na akceptację autora (P-022..P-027).
- Grafik 2026-10-23: system designu (wersja 1792767624-e2a6) – na prośbę autora usunięty stary Kat (`executioner.svg`, `GRIDS.executioner`) i stary Spowiednik (`GRIDS.confessor`); makiety Piwnica/Między życiami/Zabić czy ocalić przepięte na `executionerHd`/`confessorIcon`, karty `Screen*` wyrenderowane od nowa. Pliki gry bez zmian (`data/helpers/executioner.tres` używał `board/kat.png` jako ikony - od 2026-10-24 ikona `helper_executioner_icon`). Stare animacje Kata/Spowiednika w systemie czekają na Animatora.

- **M3 – Grzechy i Próba: zabić czy ocalić** (brief `docs/briefy/2026-10-23-m3.md`, gałąź `m3-sins-trial`): zakres kompletny. Recenzent: ZATWIERDZONE Z UWAGAMI; `harness.py all` OK, gra startuje bez błędów. **Niezacommitowane** (decyzja autora). Test autora: brak (kolejny punkt testu po M5). Q-019, Q-020, Q-022 zamknięte; Q1/Q2 rozstrzygnięte (D-015, D-016), D-017, D-018.
  - AC1 szansa UI = kod: `tests/unit/test_trial_chance.gd` (10 000 rzutów `Rng`, ±1% dla 4 szans) – zielone. AC2 SIN MATCH z danych (`Balance.sin_match_*`, `SinDef`/`TrapDef`): `tests/unit/test_sin_match.gd` – zielone.
  - Mechanik: `SinDef` ×7, `VictimDef` ×3 (twarz/maska/worek), `HelperDef` ×2, Waga (`data/traps/scale.tres`, `scale_1` startowy), `ResolveSystem.trial_*`/`pull_lever` (pauza `&"trial"`), `ConversionSystem` (Ocalały, pasek nawrócenia, `choose_class`, `open_choice`/`close_choice` z pauzą `&"convert"`, `required_steps_for`), nastrój demona (`Run.demon_mood`, `demon_mood_changed`), 10 pól `Balance` (ROBOCZE), `docs/mechaniki/trap_trial.md`, `API.md`, `STATY.md`.
  - Projektant: `scale_1.tres` + `SCHEM_SCALE_1`.
  - Grafik: ekran 08 `scenes/trial/trial_screen.tscn` (szansa tylko z `trial_chance`, HELP/HINDER, OUTCOMES, PULL, wynik z napięciem; bez PLACE A BET; krew ograniczona = wyciemnienie i czysta Waga, D-018), Piwnica: „OSĄDŹ” → `open_trial`, tabliczki grzechu + SIN MATCH, dymek literka po literce, pasek nastroju, HELPERS x/`helper_capacity()`, zakładka POMOCNICY, okno `scenes/ui/class_choice.tscn`; grafiki: `trap_scale_used.png` (17×11) i `helper_confessor_icon.png` (16×16, `art/src/helper_confessor_icon.json`) – placeholdery; zrzuty `tests/scenes/m3_*_shot.tscn`; specyfikacje `docs/grafika/ekrany/trial_screen.md`, `survivors.md`, `cellar_demon.md`; system designu wersja 1792768052-c79b. `board/confessor.png` nietknięty, nieużywany.

- Badacz 2026-10-24: raport `docs/research/tematy/czesci-materialy.md` (Części: werdykt „za dużo w obecnym kształcie”, role paliwo/komponent/relikwia, katalog 20 kanałów pozyskiwania dla Projektanta perków, uwagi do Q2/Q7 briefu M4), karty gier w `docs/research/gry/` (Loop Hero, Dome Keeper, Universal Paperclips, Brotato), `docs/research/tematy/hazard-oceny.md`; propozycje w KOLEJKA Q-026, Q-027 (czekają na decyzję autora).

- **M4 – Koperty i Karty Losu** (brief `docs/briefy/2026-10-24-m4.md`): zakres kompletny. Recenzent: ZATWIERDZONE Z UWAGAMI; `harness.py all` OK (48 `.tres`), gra startuje bez błędów. **Niezacommitowane** (decyzja autora). Q1–Q5 rozstrzygnięte (D-022..D-026), Q-030 (autoload w `project.godot`) wykonane.
  - AC 3/3 w testach GUT: rozkład rzadkości wg wag (`tests/unit/test_envelope_rarity.gd`), „2× FALL” podwaja tempo na 20 s i wraca (`test_effect_sand_speed_mult.gd`), Schemat na stałe, przeżywa `start_new_life` (`test_effect_unlock_schematic.gd`).
  - Zakres: 4 `EnvelopeDef` (Szara, Czerwona, Czarna za piasek, Lakowa `wax` = EVENT, bez zakupu), 19 `FateCardDef`, 7 efektów `CardEffect` (`AddSand`, `AddParts`, `UnlockSchematic`, `SummonVictim`, `SandSpeedMult`, `NextTrialForceKill`, `UnlockKey`), autoload `EnvelopeSystem` (pauza `&"envelope"`), `Run.hand` / `hand_size`, Pakt = `Run.forced_trial_kills`, Kronika = `Meta.chronicle`, nowe schematy poziomu II, `Meta.to_dict/from_dict` (plik zapisu w M5, D-024).
  - Grafik: ekran koperty `scenes/envelope/envelope_screen.tscn` (karty odkrywane po kolei, zapowiedź rzadkiej, ręka 3 sloty), zakładka ENVELOPES z szansami, znacznik klątwy z odliczaniem (Q-031), widok Kroniki; 4 koperty 24×16, 7 ikon kart 16×16, rewers 64×96 (placeholdery z `art/src/`), ramki rzadkości 1–7 w kodzie, `demonic_holo.gdshader` bez zmian. System designu wersja 1792835850-108b (grupa Cards), ikona `helper_executioner_icon` podpięta w `data/helpers/executioner.tres`.
  - Poprawka czytelności: Pixelify Sans 10 px rysuje się źle (spacje znikają, 2→8), więc nowe elementy M4 używają 11 px (`assets/fonts/pixelify_body.tres`, `UiUtil.BODY_NATIVE_SIZE`). Theme (`default_font_size` 10) nietknięty - propozycja w DECYZJE.
  - **Do sprawdzenia przez autora na żywo:** czucie szans w kopertach (wagi rzadkości i ceny kopert ROBOCZE, D-019/Q10 briefu), czytelność kart 64×96 i opisów.

- **M5 – Śmierć i Między życiami** (brief `docs/briefy/2026-10-24-m5.md`): **zrobiony, AC 4/4**. Testy GUT 3/3 + **test autora #2 wykonany 2026-10-24**: „było jasne, nic się nie zepsuło” - pętla życie -> ekran 09 -> perk -> nowe życie oraz zapis działają. **Niezacommitowane** (D-049). Wrażenia: czas podczas decyzji może lecieć zbyt wolno (P-047), kart jest za mało (Q-039).

- **M6 – Pomocnicy i automatyzacja** (brief `docs/briefy/2026-10-24-m6.md`): **zrobiony, AC 1/1 w testach**. Recenzent: ZATWIERDZONE Z UWAGAMI; `harness.py all` OK, gra startuje bez błędów. **Niezacommitowane** (D-049). Bez testu autora po kamieniu (następny: #3 po M7). Q1-Q6 rozstrzygnięte (D-050..D-055), decyzje autora z zamknięcia: D-056..D-063. Q-040, Q-041, Q-042, Q-043 zamknięte.
  - AC „pełna automatyzacja bez kliknięć”: `tests/unit/test_full_automation.gd` (600 s symulacji, tylko cele Konstruktora w Meta, 0 klatek pauzy, Próba czeka na gracza) - zielony. D-051 (piasek leci przy Próbie Spowiednika): `tests/unit/test_trial_confessor.gd` - zielony. Reszta: `test_helpers.gd`, `test_automation_stages.gd`, `test_chute.gd`.
  - Mechanik: `HelperSystem` (Kat odpala Wyroki; Spowiednik prowadzi Próby i rozmawia z Ocalałymi, `led_by`; utrzymanie Kat 2 Krwi/min, Spowiednik 6 s piasku/min, stan `idle`; nierównowaga: znudzony = Dusze -25%, zły = klątwy x1,5), `AutomationSystem` (etapy 1-7, naprawa, Warsztat z przełącznikiem w `Meta`, Konstruktor z celem w `Meta`, Kolejka, zsyp co 450 s), `Events.trap_hit` (Q-009/Q-017), `TrapSystem.repair*`, `docs/mechaniki/helpers.md`, `automation.md`, `API.md`, `STATY.md`.
  - Projektant: 8. gałąź AUTOMATION (Rdzawy Mechanik 8, Kościany Murarz 20, Szereg Skutych 40 Blizn), `workshop_key` odblokowuje Warsztat (25 Blizn), `shared_cell` +1 `imbalance_threshold`, skrócone nazwy perków (Q-042); `docs/perki/perki_m6.md`. Drzewko 8 x 3.
  - Grafik: panel AUTOMATYZACJA (etapy 1-7, zsyp z szansami, Warsztat z przełącznikiem WŁ./WYŁ.), pomocnicy HD na podłodze pod gniazdem, NAPRAW + koszt, cel Konstruktora pod gniazdem, „PIASEK LECI” (gniazdo i ekran 08), utrzymanie w panelu POMOCNICY, wskaźnik nierównowagi, błysk i wstrząs 1 px na `trap_hit`, ekran 09 z 8 kolumnami (kafelek 54 x 56); specyfikacje `docs/grafika/ekrany/cellar_helpers.md`, `cellar_automation.md`; zrzuty `tests/scenes/m6_*`.
  - Reżyser usunął śmieć `tmp_probe/` (test fontu Grafika z M4).
  - **Do sprawdzenia ręcznie w teście autora #3:** (1) pełna automatyzacja w naturalnym życiu (nie tylko w teście 600 s), (2) czytelność panelu AUTOMATYZACJA, (3) Próba Spowiednika kontra ręczna (piasek leci, bonus szansy), (4) nierównowaga (znudzony/zły - czy gracz to zauważa i rozumie), (5) ekran 09 z 8 kolumnami w PL i EN.

- **M7 – Ruletka i hazard** (brief `docs/briefy/2026-10-24-m7.md`): **zrobiony; test autora #3 zaliczony 2026-10-27 (D-080: „jest ok, idziemy do M8…”, bez szczegółowych wrażeń).** Recenzent: ZATWIERDZONE Z UWAGAMI; `harness.py all` OK (GUT 358+), gra startuje bez błędów. **Niezacommitowane** (D-049). Decyzje: D-064..D-072 (zakres), D-073..D-079 (zamknięcie).
  - AC (kod): każda stawka pokazuje szanse i wypłatę przed potwierdzeniem; EV z danych = symulacja. Dowody: `test_gamble_roulette`, `test_trial_bet`, `test_gamble_system`, `test_black_envelope`, zrzuty `tests/scenes/m7_*`, UI nie liczy reguł (Q-053). AC „test autora #3” otwarte.
  - Zakres: Bęben/Fiolki/Koło (Ruletka), Zakład o Próbę, Czarna Koperta (PRZYJMIJ/PRZELOSUJ, `second_draw`), Lakowa z gwarantowaną Legendarną, Gra z Demonem (k6), Ostatnia Szansa (+ „UŻYTA” na ekranie 09), odbicie, `Run.spend_blood` (Q-044), `Balance.upkeep_unit` (Q-045), `FateCardDef.envelopes` (Q-051/052), Warsztat tylko części znanych schematów, perk `both_scales` (−0,02 `trial_bet_edge`), `data/gamble/` u Mechanika.
  - Zrobione przed testem: bramka okien hazardu (Q-054, Q-055), poprawki UI (Q-056, Q-057), opis `second_draw` (Q-058).
  - Rozstrzygnięcia po teście #3: D-080..D-083 (koszt przelosowania zmienny, `second_draw` +2 za 45 Blizn - Q-059, P-048..P-052 załatwione).
  - Lista ręczna testu #3 (zrealizowana):
    1. Bęben 1/3/5 naboi: szanse, mnożnik i kwota widoczne przed potwierdzeniem; ofiara wolna po wygranej.
    2. Trzy Fiolki: seria, PIJ DALEJ / WYPŁAĆ, wypłata.
    3. Koło Demona: pola, sektor śmierci w SCAB, odbicie w ALARM.
    4. Zakład o Próbę: kursy, blokady (HELP/HINDER, Pakt), Spowiednik.
    5. Czarna Koperta: DOBRA/ZŁA, PRZYJMIJ, PRZELOSUJ; Lakowa z Legendarną.
    6. Gra z Demonem: oferta ok. co 45 s, 15 s na decyzję, bez pauzy.
    7. Ostatnia Szansa: alarm, wybór nagrody, raz na życie, „UŻYTA” na ekranie 09.
    8. Nakładanie okien (Próba + hazard, Koperta + oferta) i koniec życia przy otwartym oknie.
    9. Krew ograniczona i `reduce_motion` w oknach hazardu.
    10. Warsztat wyrabia tylko części znanych schematów.
    11. Z M6: pełna automatyzacja w naturalnym życiu, czytelność panelu AUTOMATYZACJA, Próba Spowiednika vs ręczna, nierównowaga (znudzony/zły), ekran 09 z 8 kolumnami w PL/EN.
    12. Czucie: życie ~3-4 min, ceny, czas podczas decyzji (P-047, Q-034).
- **M8 – Klucze, pomieszczenia, Pokój Ofiary** (brief `docs/briefy/2026-10-27-m8.md`): **zrobiony, AC 2/2**. Recenzent: ZATWIERDZONE Z UWAGAMI; `harness.py all` OK, konsola czysta. **Niezacommitowane** (D-049). Decyzje: D-084 (zakres), D-085..D-090 (zamknięcie). Brak stopu na test autora (D-007).
  - AC1 każdy klucz realnie odblokowuje: `tests/unit/test_rooms_keys.gd` (bez klucza zablokowane, po `Meta.has_key` działa, klucz przeżywa `start_new_life` i zapis) + zrzuty `tests/scenes/m8_rooms_*`, `m8_archive_*`, `m8_trial_room`. AC2 Pokój Ofiary respektuje krew ograniczoną: `tests/unit/test_sacrifice.gd::test_blood_mode_does_not_change_sand_or_penalty` + zrzuty `m8_chapel_after` vs `m8_chapel_after_limited`.
  - Mechanik: `Rooms` i `SacrificeSystem` (klasy statyczne, bez nowych autoloadów), `data/sacrifice/` ×4 (palec, ucho, oko, dłoń; kary do końca życia, ROBOCZE), `PerkDef.grants_keys` / `requires_perk`, `LifeSystem.PerkState.KEY_OWNED`, etap 5 automatyzacji przez `Meta.has_key(&"workshop")` (stat `automation_workshop` usunięty), `docs/mechaniki/rooms.md`, `API.md`, `STATY.md`.
  - Projektant: perki kluczy bez `coming_soon`, `maimed_profit` (odnoga pod `chapel_key`), `second_draw` +2 (Q-059), karty `key_trial_room`, `key_chapel`.
  - Grafik: zakładka POMIESZCZENIA, Kaplica (4 części, piasek i kara przed decyzją), Sala Prób (panel wiedzy), Archiwum za kluczem, plakietki kar w HUD, ekran 09 (KEY_OWNED, odnogi); `docs/grafika/ekrany/rooms.md`.
  - W toku (drobne uwagi Recenzenta, Grafik): Q-062 lista KOPERT pod zakładką, Q-063 ucięty opis oka, Q-064 linia kary w EN.

- **M9 – Szlif (okrojony, D-091)** (brief `docs/briefy/2026-10-27-m9.md`): **zrobiony, AC 5/5 w testach**. Recenzent: ZATWIERDZONE Z UWAGAMI; `harness.py all` OK (GUT 0 błędów), konsola czysta. **Niezacommitowane** (D-049). Decyzje: D-092..D-097. Brak stopu na test autora (D-007), ale lista ręczna poniżej. M10 odłożone (D-091).
  - AC1 menu główną sceną, KONTYNUUJ tylko z zapisem: `test_game_flow` + zrzuty `tests/scenes/m9_*`. AC2 ustawienia przeżywają restart: `test_settings_roundtrip`. AC3 samouczek raz, flaga w `Meta`, „pomiń samouczki”: `test_tutorials`. AC4 SFX na właściwych sygnałach i szyny głośności: `test_audio` (+ `test_pause_menu` dla menu pauzy). AC5 kupno perka z menu, intro pomijalne, wybór krwi respektowany: `test_menu_perk_buy` + `test_game_flow`.
  - Reżyser: `tools/audio/` (synth/sfx/music, źródła JSON w `tools/audio/src/`, czysty Python + ffmpeg), 38 SFX (`assets/sfx/`), 6 utworów (`assets/music/`: menu, cellar, tension, between_lives, gamble, intro), autoloady `Audio`, `GameFlow`, `TutorialSystem`, główna scena `scenes/menu/main_menu.tscn`; poprawił `assets/music/README.md` (pętle ustawia kod z `audio_map.tres`, nie `.import`).
  - Mechanik: `Audio` + `AudioBuses` (szyny w kodzie) + `AudioMap` (`data/audio/audio_map.tres`), `GameFlow` (stany menu/intro/life/between_lives, `open/close_pause_menu` – Q-065), `TutorialSystem` + `TutorialDef` (9 kroków `data/tutorials/`), `LifeSystem.abandon_life` / `Hourglass.stop_life` (P-057), flagi `Meta.tutorials_seen` / `tutorials_skipped`, `can_buy_perk` poza `is_settled`; specyfikacje `docs/mechaniki/audio.md`, `tutorial.md`, `game_flow.md`, `API.md`.
  - Grafik: menu główne (NOWA GRA z potwierdzeniem, KONTYNUUJ, USTAWIENIA, DRZEWKO PERKÓW z kupowaniem, WYJŚCIE), ustawienia (Master/Muzyka/SFX, krew, ogranicz ruch, pełny ekran, pomiń samouczki), intro (ostrzeżenie PEGI 18 + wybór krwi + plansze, pomijalne), dymek samouczka, menu pauzy (Esc; `docs/grafika/ekrany/pause_menu.md`).
  - **Do ręcznego sprawdzenia przez autora (M9):**
    1. Odsłuch 38 SFX i 6 utworów: męczliwość (tykanie, alarm, pętle) i przester przy nakładaniu dźwięków.
    2. Szwy pętli muzyki i przejścia między stanami (menu → intro → Piwnica → napięcie przy alarmie → hazard → Między życiami).
    3. Suwaki głośności Master / Muzyka / SFX (czy każdy robi to, co obiecuje; poziom 0 = cisza).
    4. Pełny przepływ: NOWA GRA (z potwierdzeniem; kasuje obejrzane samouczki, ustawienia zostają) → intro → życie; KONTYNUUJ; Esc → menu pauzy → wyjście do menu (życie przepada bez Blizn, P-057).
    5. Ustawienia po restarcie gry (w tym pełny ekran, krew, ogranicz ruch).
    6. Kupno perka z drzewka w menu (Blizny schodzą, perk działa w następnym życiu).
    7. Samouczki: czy dymki wyskakują w sensownych momentach, czy pauzują piasek i czy „pomiń samouczki” działa; czytelność w PL i EN.
    8. Krew ograniczona w intro i menu; stopka menu „PEGI 18 · WERSJA ROBOCZA”.
  - Uwagi Recenzenta (nie blokują): brudny log w `test_unknown_key_rejected` (Q-066), możliwe kolory spoza palety w cieniu paneli Theme (Q-067, P-058), OGG kodowane prostym koderem (Q-070).

- Reżyser 2026-10-28: nowy agent **Analityk** (faza 0 – analiza papierowa): `.claude/agents/analityk.md`, skille `symulacja` i `raport` (+ `szablon.html`), `sim/` (`README.md`, `KATALOG.md`, `stan_silnika.json`, `scenariusze/_szablon.yaml`), `docs/balans/raporty/`, wpis w `docs/agenci/ZESPOL.md`. Uruchamianie ręczne `claude --agent analityk`, poza orkiestracją. Silnik `tools/sim/` po MVP; wymagania wobec kodu – Q-071. Niezacommitowane.

## W toku

- Brak kamienia w toku. Następny krok: decyzja autora o przeróbce mechanik (D-080, D-091).

- *(zamknięte, patrz Zrobione)* M5 – szczegóły wykonania: kod gotowy, test autora #2 zaliczony (D-007 - STOP po kamieniu). **Niezacommitowane** (decyzja autora). Q1-Q6 rozstrzygnięte (D-034..D-039). Recenzent: DO POPRAWY z jedną usterką (F1 po śmierci -> zawieszenie); poprawione przez Mechanika (`life_system.gd`: flagi `_paid`/`_settled`, ponowna emisja `life_settled` bez dublowania; test `test_revive_f1_then_second_death_resettles_without_double_count`). `harness.py all` OK, gra startuje bez błędów.
  - AC 3/3 w testach GUT: trzy życia z rozliczeniem i `Meta.lives` (`tests/unit/test_three_lives.gd`), perki zmieniają `Run.stat()` w kolejnym życiu, `Balance` bez zmian (`test_perks_next_life.gd`), postęp po restarcie (`test_save_roundtrip.gd`). Punkt 4 AC (test autora) zaliczony.
  - Zakres: `PerkDef`, 21 perków (`data/perks/`, `docs/perki/perki_m5.md`; GAMBLE III i KEYS I-III `coming_soon`), `LifeSystem` (rozliczenie Blizn/Lat, `buy_perk`, `perk_state`), `Save` (`user://save.json`, F10 reset), podgląd grzechów (`sin_preview_count`), ekran 09 `scenes/between_lives/between_lives.tscn` (Ostatnia Szansa i Pokój Ofiary zablokowane), Theme 11 px (D-027), pieczęć Czerwonej BLOOD (D-028), adapter symulatora (D-039).
  - **Lista do ręcznego sprawdzenia w teście #2:**
    1. Pełna pętla: życie -> ekran 09 -> kupno perka -> BEGIN LIFE -> perk działa.
    2. Śmierć przy otwartej Próbie, Budowie, Kopercie i oknie wyboru klasy.
    3. Zamknięcie okna i restart zachowuje postęp (Blizny, Lata, perki); F10 zeruje.
    4. Stany kafelków (OWNED / AVAILABLE / TOO_EXPENSIVE / LOCKED / wkrótce) i zablokowane Ostatnia Szansa / Pokój Ofiary.
    5. Podgląd grzechów („ZA DRZWIAMI”) i niższy koszt budowy z perkiem.
    6. Czytelność tekstu 11 px i polskich znaków (Q-004).
    7. Krew ograniczona na ekranie 09 i w Piwnicy.
    8. Balans: długość życia 1 (symulator 760 s vs cel 180-240 s, Q-034) i ceny perków.
- **Test autora #2 (2026-10-24)**: autor potwierdził „tak” dla propozycji P-038..P-046 (D-040..D-048); wrażenia z gry zapisane w Zrobione (M5). Autor zdecydował: nie commitujemy niczego do przejścia pierwszego MVP (D-049). P-045 i P-046 wykonał Reżyser (13 kolorów, Pixelify 11 px, skille); w toku: pieczęć Lakowej w BLOOD (Q-036, Grafik; `STYL_GRAFICZNY.md` l. ok. 120 do aktualizacji po zmianie sprite'a), osobny strumień `Rng` dla kosmetyki (Q-037, Mechanik).
- Decyzje autora 2026-10-23: paleta 13 kolorów (D-008), kierunek grafik HD (D-009), Spowiednik z księgą (D-010).


## Następne

| Kamień | Zakres (skrót z PLAN) | Agenci |
| --- | --- | --- |
| M5 (zrobiony) | `LifeSystem`, Między życiami (ekran 09), 7×3 perki, `Save` → test autora #2 zaliczony | Mechanik → Projektant → Grafik |
| M6 (zrobiony) | Pomocnicy i automatyzacja | Mechanik → Projektant → Grafik |
| M7 (zrobiony) | Ruletka i hazard; test autora #3 zaliczony (D-080) | Mechanik → Projektant → Grafik |
| M8 (zrobiony) | Klucze, pomieszczenia, Pokój Ofiary w wersji minimalnej (D-084); poprawki UI Q-062..Q-064 w toku | Mechanik → Projektant → Grafik |
| ~~Przeróbka mechanik albo M9~~ (autor wybrał M9, D-091) | **Decyzja autora.** Autor zapowiedział: „po M8 przerabiamy wszystkie mechaniki” (D-080); zakres nieznany, brief dopiero po decyzji. Alternatywa: M9 jak w PLAN | wszyscy |
| M9 (zrobiony) | Okrojony (D-091): dźwięk, muzyka, menu, ustawienia, intro, samouczki; do ręcznego sprawdzenia przez autora (lista w Zrobione) | wszyscy |
| M10 (odłożone, D-091) | Steam; gra będzie najpierw refaktorowana | autor + Reżyser |

## Stan gry przed przeróbką mechanik (2026-10-28)

**Co działa (M1-M9 gotowe w wersji roboczej, niezacommitowane, harness OK):**
- Klepsydra z HUD, alarm, stos pauz. Gniazda i Wyrok (Kat), Próba z grzechami i SIN MATCH, Ocalały, nawrócenie w Kata/Spowiednika, nastrój demona. Budowa pułapek z części i schematów.
- Koperty i 19 Kart Losu z rzadkościami 1-7, ręka kart. Śmierć i Między życiami: Blizny, Lata, 8 gałęzi perków po 3 (+ odnoga), zapis `user://save.json`.
- Pomocnicy i automatyzacja (etapy 1-7, zsyp, Warsztat, Konstruktor, Kolejka). Hazard w 5 miejscach: Ruletka (Bęben, Fiolki, Koło), Zakład o Próbę, Czarna Koperta, Gra z Demonem, Ostatnia Szansa.
- Klucze (perk lub karta) otwierają zakładkę POMIESZCZENIA: Warsztat, Kaplica (Pokój Ofiary: 4 części, kara do końca życia), Sala Prób (panel wiedzy), Archiwum (Kronika). Krew ograniczona działa w nowych elementach.
- Oprawa (M9): menu główne, ustawienia, intro z ostrzeżeniem, 9 samouczków, menu pauzy (Esc), drzewko perków z kupowaniem w menu, 38 SFX i 6 utworów chiptune (`tools/audio/`).

**Znane problemy do przeróbki:**
- Q-034 długość życia: życie 1 = 760 s w symulatorze vs cel 180-240 s; życie 5 i 10 też poza celem (1278 s, 1289 s). Dźwignie: `soul_sand_value`, `victim_interval_s`, `start_nests`, `start_parts`.
- P-047 czas podczas decyzji: piasek stoi przy Budowie, Kopercie, Próbie; może brakować presji (opcje A-E w DECYZJE, bez rekomendacji).
- Q-039 za mało Kart Losu (19, cel 35-50); karty rzadkości 6-7 dorabia Projektant.
- Brak ikon: 24 ikony perków (Q-035/Q-046), ikony etapów 4-7 i zsypu, ikony pomieszczeń i części ciała (placeholdery), grafiki M4 i pomocnicy HD to placeholdery (manifest: 85 placeholder, 32 missing, 0 final).
- D-071 „Maszyny v3”: pułapki zostają frontalne w MVP; migracja na rzut 3/4 po MVP.
- Liczby ROBOCZE: ceny perków, Blizny/Lata, wagi i ceny Kopert, automatyzacja (D-055), kary Pokoju Ofiary, `maimed_profit` (P-055). Symulator nie modeluje `bone_constructor`, `chain_queue`, `workshop_key` ani Pokoju Ofiary.
- Dług techniczny: `Run.blood -=` bezpośrednio w `helper_system.gd` i `automation_system.gd` (zamiast `Run.spend_blood`), `UPKEEP_UNIT` poza `Balance` (Q-044/Q-045 oznaczone jako zamknięte w M7 - do weryfikacji).
- Brak: logo i ikony gry (Q-011), ilustracji menu i intro, animacji przesypywania piasku. Dźwięk i muzyka są (M9), ale nieodsłuchane przez autora.

## Znane braki

- **Do zrobienia po MVP (D-071):** migracja pułapek z widoku frontalnego na „Maszyny v3” (rzut 3/4) z systemu designu; do zaplanowania w kolejnych kamieniach.

- M6, grafiki `missing`/tymczasowe: ikony etapów 4-7, ikona zsypu, 24 ikony perków (21 z M5 + 3 z AUTOMATION; Q-035); `board/cog` tymczasowo jako ikona zsypu i AUTOMATY (D-063); pomocnicy HD to placeholdery. Liczby automatyzacji (utrzymanie, progi, zsyp 450 s) ROBOCZE do M9 (D-055). Brak złomu (Warsztat bez złomu, D-061). Symulator nie modeluje `bone_constructor`, `chain_queue`, `workshop_key`.
- M6, dług techniczny (nie blokuje): `Run.blood -=` bezpośrednio w `helper_system.gd:183` i `automation_system.gd:142` zamiast `Run.spend_blood(n, reason)`; `UPKEEP_UNIT` poza `Balance` (Q-044, Q-045).
- **Do przemyślenia (P-047): czas podczas decyzji.** Autor: piasek stoi przy decyzjach, więc może lecieć za wolno i brakować presji. Opcje A-E w DECYZJE -> Propozycje, bez rekomendacji. Powiązane z Q-034 (długość życia 1, nadal otwarte - autor nie zgłosił uwag).
- Karty Losu: za mało (19), prośba Q-039 do Projektanta perków (cel 35-50).

- Paleta 13 kolorów (D-008): `art/palette.json`, `pal.gd`, od 2026-10-24 także `CLAUDE.md` i `STYL_GRAFICZNY.md` §2 (D-047).

- Q-004: kropka nad „Ż” niewidoczna w etykietach 8 px (fallback Pixelify); Grafik zaproponuje osobną propozycję fontu po teście #2.
- M5: brak 21 ikon perków 16×16 (manifest `missing`, kafelki z placeholderem; prośba do Grafika w KOLEJCE); Q-034 (życie 1 ≈ 760 s vs cel 180-240 s) czeka na decyzję po teście #2; ceny perków i liczby Blizn/Lat ROBOCZE; `cellar.gd` losuje plamy przez `Rng` (zużywa zapisywany strumień - D-046, Q-037).
- Animacja przesypywania piasku (STYL §9) – brak grafiki, klepsydra statyczna.

- Symulator balansu pominięty, dopóki w `data/` nie ma `Balance` i `PerkDef` (adapter w `tools/harness/balance_sim.py`).
- Grafiki do narysowania: `docs/grafika/README.md`.
- `.claude/` zainstalowane (agenci, skille, hook); `docs/agenci/INSTALACJA.md` jest już historyczny.
- M4: wagi rzadkości i ceny kopert ROBOCZE (balans M5); klucze z kart tylko zapisują się w `Meta.keys` do M8; `board/kat.png` usunięty z dysku (patrz DECYZJE, propozycja czeka na autora); grafiki M4 (koperty, ikony kart, rewers) to placeholdery.
- Wahadło HD i animacje (`pendulum_*`, `executioner_*`) to placeholdery i nie są podpięte w grze: czekają na Q-009/Q-017 (sygnał uderzenia). Dotyczy też Kata HD i Spowiednika HD (placeholdery, niepodpięte). Brak wariantów gore `trap_pendulum_hd_gore` i logo gry (Q-011, Q-014).
- `ds_sync.py palette` fałszywie zgłasza niezgodność nazw gra↔system (Q-018).
- Promo: drafty bez napisów `drawtext` (obejście Pillow), brak logo (Q-008, Q-011).
- Stan harnessu 2026-10-23: `harness.py all` OK (wg Recenzenta).
- 2026-10-23 animator: system designu – usunięty stary Kat (`executioner/`) i stary Spowiednik (`confessor/`) z sekcji Animacje i grupy Animations (10 rekordów, bloby zostają); pliki gry `art/anim/executioner/`, `assets/anim/executioner/` nietknięte, nieużywane w scenach; `ANIM_GRIDS` w bundlu → Q-021 (grafik).
- M3, placeholdery do finału: `trap_scale_used`, `helper_confessor_icon`; brak ofiary/Wagi w dużej skali na ekran 08 i ogonka dymka (KOLEJKA Q-023); przechył Wagi – animacja w M9 (Q-024). Liczby Próby, nawrócenia i nastroju ROBOCZE do balansu w M5 (D-019).
- Uwaga procesowa: Grafik dopisywał własne wpisy do `STAN.md` (domena Kustosza) – skonsolidowane 2026-10-24, dalej wyniki zgłasza Reżyserowi/Kustoszowi w raporcie (KOLEJKA Q-025).
- 2026-10-24 animator (zgoda autora): usunięte z repo stare animacje Kata `art/anim/executioner/` i `assets/anim/executioner/` (nic się nie odwoływało) oraz trwale 10 blobów starego Kata i Spowiednika (idle/execute/execute_reduced, idle/spare; .gif+.png) z magazynu systemu designu; `executioner_hd/` i `executioner.svg` nietknięte.
