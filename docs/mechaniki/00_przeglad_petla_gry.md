# 00 · Przegląd i pętla gry

**Stan na:** 29.10.2026 · **Kanon:** `../DECYZJE.md` (sekcje F1–F15, C1, O1, P1, Z3, S1, E1, L1, B1, H1, W1, T1; 2.16: D1, D13/D13b, D14/D14b/D14c)
**Źródła:** Koncept v2 §2–§4, §10; Kolejka ofiar v3 §1, §9; Krew i Dusze v3 §1; Lata v3 §1–§2; Perki (Drzewo Blizn) §1–§2; Postacie §1; Piwnica v4 §1; Analityk v3 §6; Plan implementacji (Start_i_plan_M) §1.
**Kamień:** M3 – koniec życia, Blizny, Drzewo Blizn (zaimplementowane: logika M3 – §10; ekrany – Grafik) · **Liczby robocze** – `data/balance.json → life`, `scar_tree`, `data/perks/*.tres`, `data/stats.json`.
**Zasada:** wszystkie liczby w tym pliku są robocze i żyją w danych (`data/*.tres`, `data/balance.json`), nie w kodzie. Gdy ten plik różni się od `DECYZJE.md`, obowiązuje `DECYZJE.md`.

---

## 1. Idea w jednym akapicie

„Borrowed Time” to inkrementalna gra 2D w pixel arcie (Godot 4, GDScript, Full HD 1920×1080) o demonie czasu. Gracz siedzi w **Piwnicy** demona z **Klepsydrą**, z której bez przerwy ucieka piasek (1 s/s). Przez **Zsyp** w ścianie spadają falami **Potępieni**; gracz kładzie ich do **Maszyn** trzech rodzin (**Wyrok** zabija → **Krew**, **Pokuta** oszczędza → **Dusze**, **Próba** losuje → jedno albo drugie ×2). Za Krew i Dusze buduje kolejne Maszyny, ulepsza Zsyp, kupuje czas i rzadkie rzeczy na **Ladzie Demona**, otwiera **Koperty**, rozwija **Zaplecze**. Równolegle zbiera **Lata** (reset co życie); dojście do Progu (Krąg I: 100) dwa razy w jednym życiu kończy grę. Gdy piasek spadnie do 0, życie się kończy, gracz dostaje **Blizny** i wydaje je na **Drzewie Blizn** – jedyną rzecz, która zostaje na zawsze. Każde kolejne życie jest dłuższe i bogatsze; pierwsze trwa ok. 3 minuty i uczy pętli.

---

## 2. Zasady szczegółowe

### 2.1 Dwie pętle

| Pętla | Zakres | Co zostaje po niej | Ekran końcowy |
| --- | --- | --- | --- |
| **Życie** (`life`) | od `life_started` do `life_ended` (piasek = 0) | tylko Blizny, odblokowania postaci, statystyki konta, wiedza o Maszynach (czarne sylwetki) | `ScreenLifeSummary` → `ScreenScarTree` |
| **Gra / kampania** (`campaign`) | od pierwszego życia do drugiego dojścia do Progu Lat w jednym życiu | odblokowanie kolejnego Kręgu | krótka scenka (demon zdenerwowany, 2 kwestie) → ekran `NEW CIRCLE UNLOCKED` → menu (D11) |

### 2.2 Pętla jednego życia (kroki)

1. **Start życia:** postać (H1), Maszyna startowa stoi na posadzce, piasek `start_sand` = 3:00 (C4) + perki Klepsydry, 4 Gniazda (M4), 4 pierścienie, 2 Haki, 3 miejsca Chóru, 1 kocioł Alembiku, 2 miejsca pomocników, Ręka 2 sloty, Lata = 0, drzewko schematów zresetowane (tylko Maszyna startowa).
2. **Fala:** 2 ofiary na start, potem 2 co 15 s (O1). Ofiary stają przy pierścieniach z wyceną nad głową.
3. **Decyzja gracza:** klik ofiary → klik Maszyny (O8). Maszyna pracuje `work_time` s (M11), wypłaca łup automatycznie (K6).
4. **Łup:** Krew / Dusze do liczników; dodatkowy łup: **Trofeum** (`+1 TROPHY` → taca w Hakowni) albo **Ocalony** (karta przy Maszynie: CHÓR / ALEMBIK / REKRUTUJ).
5. **Inwestycja:** Stół kreślarski (schemat) → budowa Maszyny; Zsyp (Tłum/Sito); Zaplecze (Haki, Chór, kotły, Złomowisko, klucze); Koperty; Lada Demona (czas, boosty, kryształy, najem, Lata).
6. **Presja:** piasek ucieka; +1 s za zabójstwo (limit 0:15/min, C3); Upust/Okup; alarm < 30 s; Ostatnia Szansa za 12 lat.
7. **Lata i demon:** Lata rosną z czasem i z Naznaczonych; progi 25/50/75/90% → Kajdany; 100% → Scena Demona; 100% drugi raz → koniec gry.
8. **Śmierć:** piasek = 0 i brak pauzy → najpierw Ostatnia Szansa, jeśli jej nie ma – Scena Demona (jeśli należna), potem śmierć (D25) → `life_ended` → podsumowanie → Blizny → Drzewo Blizn → (plansza odblokowania postaci, jeśli jest) → wybór postaci (jeśli odblokowano kogoś) → nowe życie.

### 2.3 Diagram pętli

```mermaid
flowchart TD
    A[Start życia<br/>postać · Maszyna startowa · 3:00 piasku] --> B[Zsyp: fala ofiar<br/>2 na start, 2 co 15 s]
    B --> C{Gracz / pomocnik<br/>klik ofiary → klik Maszyny}
    C -->|Wyrok| D[Śmierć → Krew<br/>+1 s piasku, Passa]
    C -->|Pokuta| E[Przeżycie → Dusze]
    C -->|Próba| F{Los}
    F -->|śmierć| D2[Krew ×2 · Trofeum 30/40/60%]
    F -->|przeżycie| E2[Dusze ×2 · Ocalony 30/40/60%]
    D --> G[Trofeum? → taca → Hak +5% / Piec +0:10]
    E2 --> H[Ocalony → Chór / Alembik / Rekrutuj]
    D --> I[Inwestycje]
    E --> I
    D2 --> G
    G --> I
    H --> I
    I --> I1[Stół kreślarski → nowa Maszyna]
    I --> I2[Zsyp: Tłum / Sito]
    I --> I3[Lada Demona: czas · boosty · kryształy · najem · Lata]
    I --> I4[Koperty → Karty Losu → Ręka]
    I --> I5[Zaplecze: Haki · Chór · Alembik · Złomowisko · klucze]
    I1 --> B
    I2 --> B
    I3 --> B
    I4 --> B
    I5 --> B
    B -.->|cały czas| J[Klepsydra ucieka 1 s/s<br/>Lata rosną 1–2/min]
    J --> K{Lata ≥ Próg?}
    K -->|pierwszy raz| L[Scena Demona: −10% lat<br/>Ostatnie Kajdany]
    L --> B
    K -->|drugi raz| M[KONIEC GRY<br/>odblokowanie Kręgu]
    J --> N{Piasek = 0?}
    N -->|Ostatnia Szansa 12 lat| B
    N -->|tak| O[Śmierć → Blizny]
    O --> P[Drzewo Blizn → perki na zawsze]
    P --> Q[Odblokowanie postaci?]
    Q --> A
```

### 2.4 Co płynie, a co stoi

Piasek zatrzymuje się **wyłącznie** przez `Hourglass.push_pause(reason)` / `pop_pause(reason)` (C1). Lata z czasu stoją razem z piaskiem (Lata 3.1). Liczniki efektów na czas (karty, boosty z Lady) stoją w pauzie (E6).

| Ekran / stan | Piasek | Lata z czasu | Timery Maszyn i fal | Powód pauzy (`reason`) |
| --- | --- | --- | --- | --- |
| Piwnica (`ScreenCellar`) | **płynie** | płyną | działają | – |
| Zaplecze (`ScreenBackroom` i pomieszczenia) | **płynie** | płyną | działają | – |
| Budowa Maszyny (`ScreenBuildMachine`) | stoi | stoją | stoją | `build` |
| Stół kreślarski (`ScreenSchematics`), Krąg I–II | stoi | stoją | stoją | `drafting` |
| Stół kreślarski, Krąg III+ | **płynie** (C2) | płyną | działają | – |
| Otwieranie Koperty (`ScreenEnvelopeOpen`) | stoi | stoją | stoją | `envelope` |
| Lada Demona (`ScreenDemonCounter`) | stoi | stoją | stoją | `counter` |
| Wybór Kajdan (`ScreenShackleChoice`) | stoi | stoją | stoją | `shackles` |
| Oferta schematu (`ScreenDemonOffer`) | stoi | stoją | stoją | `offer` |
| Scena Demona (`ScreenDemonScene`) | stoi | stoją | stoją | `demon_scene` |
| Drzewko Maszyny (`ScreenUpgradeTree`) | stoi | stoją | stoją | `upgrade_tree` |
| Menu pauzy | stoi | stoją | stoją | `menu` |
| Wybór Paktu (`ScreenPactChoice`, Krąg V+), wybór postaci, Drzewo Blizn, podsumowanie | poza życiem – piasek nie istnieje | – | – | – |
| Karta Ocalonego przy Maszynie, Ręka otwarta, tooltipy, dymek demona | **płynie** | płyną | działają | – |

Stos pauz: wiele powodów naraz jest dozwolonych; piasek rusza, gdy stos jest pusty. Pauza decyzyjna może mieć limit `decision_pause_s` (po nim `decision_pause_expired(reason)`; w MVP limit wyłączony = 0).

### 2.5 Zasoby: skąd, na co, co po śmierci

| Zasób | W kodzie | Skąd | Na co | Po śmierci |
| --- | --- | --- | --- | --- |
| Piasek (czas) | `sand` (float, s) | start 3:00; +1 s/zabójstwo (max 0:15/min); Upust; spalone Trofea +0:10 (w limicie C3, D101); Okup (wolniej); karty; Zegarmistrz w Chórze; Kaplica; Ostatnia Szansa; Kwarc w Pokucie +3 s/ofiara | budowa Maszyn, schematy, Koperty (Czarna: sam piasek), rekrutacja 0:15, utrzymanie Spowiednika, Drzewko Maszyny | znika |
| Krew | `blood` (int, wielokrotności 5) | Wyrok, przegrana Próba (×2), karty, Sakiewka, Lichwiarz? (nie – Lichwiarz daje Dusze) | Maszyny Wyroku/Próby, Tłum, Haki, Koperty Szara/Czerwona, Upust, Danina, Szał, Kwarc, najem Kata, Złomowisko (część), utrzymanie Kata | znika |
| Dusze | `souls` (int, wielokrotności 5) | Pokuta, wygrana Próba (×2), Chór (+5/20 s na Ocalonego), Alembik ×3, Lichwiarz, karty | Maszyny Pokuty/Próby, Sito, miejsca Chóru, kotły, Popielata, Okup, Łaska, Granat, najem Spowiednika, Złomowisko (część) | znikają |
| Złom (jedyna część, D14, D14c) | `scrap` | start 0 (perk Scrap Stash 6); Złomowisko 5/min; rozbiórka 50%; karty; Kowal; Młot (Warsztat **nie** produkuje – daje −15% piasku na budowę, D14b) | Maszyny tier II–III (tier I tylko piasek), schematy | znika |
| Kryształy (4) | `crystals[quartz/garnet/onyx/opal]` | Alembik, Lada (Kwarc, Granat), Koperty, perk Quartz Seed | slot Maszyny tier II–III, schematy tier II Seria / III | znikają (także te w Maszynach) |
| Trofea | `trophies[]` (taca max 4) | Wyrok II/III 5/10%, Próba 30/40/60%, Szczególny zawsze, Naznaczony w Wyroku II+ | Hak +5% Krwi / Piec +0:10 (w limicie C3, D101) lub efekt specjalny | znikają |
| Ocaleni | `survivors` | wygrana Próba 30/40/60%, Pokuta II/III 5/10%, Opal | Chór, Alembik, rekrutacja | znikają (perk One Stays: 1 pomocnik przechodzi) |
| Pomocnicy | `helpers[]` (max `helper_slots` = 2) | rekrutacja (0:15), najem (100, ×1,5) | automatyczna obsługa Maszyny | znikają (perk One Stays) |
| Klucze | `keys` | karta `KEY` | przy użyciu wybór (D1): otwarcie Warsztatu / Kaplicy **albo** +1 Gniazdo do końca życia; +1 rok tylko gdy gracz nie chce żadnego | znikają |
| Lata | `years` | czas 1/1,5/2 na min; Naznaczeni; Danina; Krwawa Godzina; karty; Klepsydra Naznaczonego; klucz | Ostatnia Szansa 12, Pieczęć 5 (D24), Zerwanie Kajdan 12, reroll oferty 3+ | **zerują się** (L1) |
| Kajdany | `shackles[]` | progi Niepokoju | – (kara) | znikają |
| Karty w Ręce | `hand[]` (2 sloty, max 3 – D18) | Koperty (tylko Ofiary i Pakty) | zagranie klikiem | znikają |
| Gniazda | `slots_total` | start 4; perki; Klucz `+1 SLOT` (D1 – ponad limit perków, nie ponad 15 miejsc) | pojemność Maszyn (1/2/4) | reset do bazy |
| Blizny | `scars` (`Meta`) | podsumowanie życia (wzór dobiera Analityk po M3 – D6; robocze lata×0,5 + minuty×1 + premie); w trakcie życia bardzo rzadko: losowo (nie zawsze, szansa 50% ROBOCZE – D6b) ze spalenia specjalnego Trofeum, czasem z Alembiku (wynik Onyks/Opal → +1 Blizna, ROBOCZE) – tylko krótkie `+1`, bez licznika w HUD | Drzewo Blizn | **zostają** |
| Perki | `perks_owned` (`Meta`) | Drzewo Blizn | na zawsze | **zostają** (reset drzewa darmowy) |
| Postacie | `characters_unlocked` (`Meta`) | odblokowania (H3) | wybór przed życiem | **zostają** |
| Wiedza o Maszynach | `machines_known` (`Meta`) | każda Maszyna kiedykolwiek kupiona | czarna sylwetka na Stole | **zostaje** |

### 2.6 Przepływ ekranów

```
Boot → (ostrzeżenie gore, raz) → MainMenu
  → [od Kręgu V, gdy ≥2 wyryte Pakty; przy 1 włącza się sam – D13c] ScreenPactChoice (jeden aktywny Pakt albo NO PACT na całą grę na tym Kręgu – D13/D13b, `16`)
  → [jeśli odblokowano ≥1 postać poza Skazańcem] ScreenCharacterSelect
  → ScreenCellar  ⇄  ScreenBackroom ⇄ pomieszczenia (Chór, Alembik, Hakownia+Piec, Złomowisko, Warsztat, Kaplica)
        ⇄ nakładki z pauzą: ScreenBuildMachine, ScreenSchematics, ScreenEnvelopeOpen,
                            ScreenDemonCounter, ScreenShackleChoice, ScreenDemonOffer, ScreenUpgradeTree
        → ScreenDemonScene (pierwszy Próg)  → ScreenCellar
        → ScreenGameEnd (drugi Próg: scenka z demonem → NEW CIRCLE UNLOCKED, D11) → MainMenu (nowy Krąg)
  → ScreenLifeSummary → [ScreenCharacterUnlock ×n] → ScreenScarTree (opcjonalnie) → ScreenCharacterSelect / ScreenCellar
```

Esc: z pomieszczenia na mapę Zaplecza, z mapy do Piwnicy, z nakładki do Piwnicy (Kolejka §9).

### 2.7 Docelowe długości (zatwierdzone 29.10 na teraz – D7)

| Miara | Cel |
| --- | --- |
| Życie 1 | 3–4 min |
| Życie 5 | ok. 6–8 min |
| Życie 10 | 10–15 min |
| Udane życie (finał) | 40–50 min |
| Żyć do pierwszego finału | 15–25 |
| Udział jednego stylu w wygranych | ≤ 60% |
| Skok mocy z jednego zakupu | ≤ 1,8× długości życia |
| Żyć z rzędu bez zakupu na Drzewie Blizn | ≤ 2 |

---

## 3. Przypadki brzegowe i interakcje

- **Piasek = 0 w trakcie pauzy:** niemożliwe (piasek nie spada w pauzie). Jeśli karta/klauzula odejmuje piasek na ekranie z pauzą, minimum to 0:05 (E2) – przekleństwo nigdy nie zabija.
- **Piasek = 0 w Piwnicy:** najpierw perk Borrowed Minute (darmowa minuta, raz na życie), potem przycisk Ostatniej Szansy (12 lat, raz na życie); jeśli Ostatniej Szansy nie ma, a należy się Scena Demona – Scena, potem śmierć (D25). Oba ratunki dają nowy odcinek życia bez resetu stanu. Szczegóły: `01_klepsydra_i_czas.md`.
- **Śmierć z Ocalonym na karcie / na Progu / w kotle:** wszystko przepada; podsumowanie liczy ich jako „ocaleni”.
- **Śmierć w trakcie fali / pracy Maszyny:** przerwana; łup nie wpada.
- **Koniec gry a Blizny:** drugie dojście do Progu to też koniec życia – podsumowanie Blizn jest normalne, potem scena końcowa.
- **Kilka odblokowań postaci naraz:** kilka plansz po kolei (H3), przed Drzewem Blizn.
- **Zapis w trakcie życia:** tak, `CONTINUE` w menu (D29); wczytanie nie może dać darmowego piasku (czas systemowy nie liczy się).
- **(M3) Koniec życia przy otwartym ekranie Budowy / w pauzie:** zero piasku w pauzie czeka na jej koniec (LifeSystem stoi w pauzie); `end_life` z innego powodu (debug, `restarted`) rozlicza normalnie, nowe życie czyści stos ekranów i pauz.
- **(M3) Każdy powód końca życia jest rozliczany** (`sand_out`, `end_life_action`, `max_ticks`, `restarted`, `test`) – Blizny za czas liczone z czasu bez pauz (`life_time_ticks`). `restarted` (nowe życie przy trwającym) też daje Blizny – tylko narzędzia/testy, UI tego nie wywołuje.
- **(M3) Borrowed Minute i zero w tym samym ticku co inne zdarzenia:** `LifeSystem` jest ostatni w `Run.tick()`, więc najpierw kończą się cykle Maszyn i łup (zabójstwo +1 s może już podnieść piasek), dopiero potem ratunek/śmierć. Ratunek dodaje 60 s do 0 (nie ustawia), `sand_out` może paść drugi raz → śmierć.
- **(M3) Perk wyryty, ale bez definicji** (np. stary zapis po zmianie danych): zostaje w `Meta.perks_owned` (nie przepada), liczy się do dopłaty ceny, `EffectSystem` go pomija z jednym ostrzeżeniem. Perk `waiting_for_effect`: kupowalny, efekty typu `planned` pomijane z jednym ostrzeżeniem na typ, `stat_mod` na stacie bez czytelnika nakłada się bez skutku.
- **(M3) Reset drzewa przy aktywnym Pakcie** czyści `Meta.active_pact`; reset jest dostępny tylko między życiami (akcje Drzewa nie istnieją w życiu – F6).
- **(M3) Zapis:** po rozliczeniu, po każdym zakupie i resecie (`Save.save_meta()`); w symulacji/testach wyłączony. Wczytanie zapisu z nowszego schematu Meta – `read_only` (gra go nie nadpisuje).
- **Ustawienie „krew ograniczona”:** nie zmienia żadnej liczby, tylko warianty `_reduced` i ukrycie `BloodStain`.
- **Odniesienia:** czas → `01`; waluty → `02`; Maszyny → `03`; części → `04`; ofiary → `05`; Ocaleni → `06`; pomocnicy → `07`; Zaplecze i Lada → `08`; schematy → `09`; Koperty → `10`; Lata → `11`; postacie → `12`; HUD → `13`; samouczek → `14`; ryzyko → `15`.

---

## 4. Na ekranie

- **Piwnica** (`ScreenCellar`): rama z rurami i żarówkami, tablica stanu u góry, ściana z Zsypem i pierścieniami (ok. 180 px), posadzka z siatką 5×3 Maszyn, dolny pasek (Ręka, demon tylko przy dialogu/ofercie), prawy panel 372 px. Pełny opis: `13_piwnica_hud_demon.md`.
- **Komponenty z systemu designu używane w pętli:** `HourglassHud`, `Meter` (sand/blood/years), `ResourceCounter`, `Damned`, `MachineCard`/`Machine`, `DemonSpeech`, `HandSlot`, `Envelope`, `FateCard`, `ShopTabs`, `PausedBadge`.
- **Podsumowanie** (`ScreenLifeSummary`): `LIFE n · ENDED`, `THE SAND RAN OUT`, `TIME SURVIVED mm:ss`, lista źródeł Blizn, wynik `+N`, saldo `SCARS a > b`, kafelki zabici/ocaleni/Ocalali/Maszyny, przyciski `SCAR TREE · N to spend` i `BEGIN LIFE n`.

---

## 5. Dane i kod

| Element | Nazwa | Uwagi |
| --- | --- | --- |
| Autoloady | `Pal`, `Rng`, `EventBus`, `DB`, `Settings`, `Meta`, `Run`, `Hourglass`, `Save`, `GameAPI`; staty przez `EffectSystem`/`StatLayer` | kolejność jak w liście (`kamienie_milowe/00_przeglad.md` §3.2, D46; `Hourglass` = dawny `SandClock`, wg C1); szczegóły: `ARCHITEKTURA.md`, `API.md` |
| Systemy | `ChuteSystem`, `FloorSystem`, `MachineSystem`, `ResolveSystem`, `SurvivorSystem`, `HelperSystem`, `TrophySystem`, `BackroomSystem`, `CounterSystem`, `SchematicSystem`, `EnvelopeSystem`, `YearsSystem`, `DemonSystem`, `CharacterSystem`, `LifeSystem`, `TutorialSystem`, `UpgradeTreeSystem` | propozycja nazw; każdy ma własny strumień `Rng.stream(&"<system>")` |
| Stan życia | `Run.sand`, `.blood`, `.souls`, `.scrap`, `.crystals`, `.years`, `.years_peak`, `.life_index`, `.life_time_s` (czas bez pauz), `.run_seed` | `life_time_s` steruje falami, ofertami, postępem życia |
| Stan meta | `Meta.scars`, `.perks_owned`, `.perks_paid`, `.characters_unlocked`, `.machines_known`, `.lives_played`, `.circle_unlocked`, `.tutorial_flags` | `user://save.json` (JSON z `version`; `Save`, `API.md` §5) |
| Sygnały pętli | `life_started`, `life_ended`, `life_settled`, `campaign_won`, `pause_pushed`, `pause_popped` – jeden argument `payload: Dictionary` (`API.md` §3) | `reason`: `sand_out` / `threshold_second` |
| GameAPI | `GameAPI.available_actions() -> Array[Dictionary]`, `GameAPI.decide(action: Dictionary) -> Dictionary` (`{ok, reason, result}`, D45), `DB.balance.override(path, value)`, `Meta.load_from_dict(dict)` | F12; UI i boty wołają to samo |
| Klasa (M3) | `PerkDef` (`scripts/resources/perk_def.gd`) | `id`, `name_key`, `desc_key`, `branch` (hourglass/machines/draftsman/victims/helpers/gamble/junction/pact/capstone), `tier` (1–4; 0 zbieg/Pakt/szczyt), `base_cost`, `requires`, `requires_any` (0 = wszystkie), `effects`, `price_effects` (tylko Pakty), `icon_id` (`icon_perk_<id>`), `pos: Vector2` (świat 720×700), `shape` (circle/octagon/diamond/pact/capstone), `status` (implemented/waiting_for_effect/placeholder), `effect_milestone`, `note`; `_validate()` + `DB._validate_perks()` (katalog, rejestr, `requires`, teksty) |
| Systemy (M3) | `LifeSystem.settle/before_death/add_found`, `ScarTreeSystem` (statyczny – stan w `Meta`), `EffectSystem.apply_life_start` | §10; `API.md` §1 |
| Akcje (M3) | `begin_life`, `buy_perk {perk}`, `reset_tree`, `open_scar_tree`, `close_scar_tree`, `debug_add_scars` | `API.md` §2 – tylko między życiami (poza debug) |
| Zdarzenia (M3) | `perk_carved`, `tree_reset`, `scars_changed`, `scar_found`, `borrowed_minute_used`, `effect_triggered`; `life_started.perks`, `life_settled` (summary §4.5 `API.md`) | |
| `balance.json` (M3) | `life {scars_per_minute 2.0 (P-025, decyzja autora 2026-11-02 – do M9; w M9 wraca 1.0 + Lata × 0,5), scars_per_year 0.5, first_bonuses [...], scar_sources [], death_lines 5}`, `scar_tree {price_step_per_perk 1, one_active_pact_from_circle 5}` | wszystko ROBOCZE (D6 – Analityk po M3) |
| Balans | `data/balance.json`: `start_sand` 180, `sand_rate` 1.0, `alarm_threshold_s` 30, `start_slots` 4, `start_rings` 4, `start_hooks` 2, `start_choir_slots` 3, `start_cauldrons` 1, `start_helper_slots` 2, `hand_slots` 2, `years_threshold` 100 | wszystkie nadpisywalne przez `DB.balance.override` / `--override` |

---

## 6. Samouczek

Pętla życia jest tematem **pierwszego życia** (T2): fala → Maszyna startowa → łup → alarm → śmierć → Blizny → perk. Demon mówi raz na całą grę przy każdym „pierwszym razie”. Pierwsza kwestia w ogóle (po wejściu do Piwnicy, flaga `tutorial_seen.welcome`):

> EN: *„Three minutes of sand. Make them count – or make them bleed.”*
> PL: „Trzy minuty piasku. Wykorzystaj je – albo wykrwaw.”

Pełny scenariusz: `14_samouczki.md`.

---

## 7. Co sprawdza Analityk

| Metryka | Jak | Alarm, gdy |
| --- | --- | --- |
| `life_length_s` na życiach 1/5/10 | mediana z 30–50 sesji, bot `nowicjusz` i `optymalizator` | poza celami D7 (§2.7) o > 25% |
| `sand_income_vs_drain` | dochód piasku / odpływ w oknie 60 s | ≥ 1,0 przez > 60 s (nieskończone życie) |
| `lives_to_campaign_win` | kampania do finału | poza 15–25 |
| `style_share_in_wins` | udział kill/spare/gamble w wygranych | > 60% jeden styl |
| `power_jump` | długość życia po zakupie / przed | > 1,8× |
| `idle_lives` | życia bez zakupu na Drzewie Blizn | > 2 z rzędu |
| `pause_share` | czas w pauzie / czas życia | > 40% (gra „w menu”) |
| `scars_per_life` (M3) | `life_settled.scars_total` (rozbicie: `scars_time`, `scars_bonus`, `scars_found`) | dobre życie poza 80–90 po strojeniu (D6) |
| `perks_bought_per_life` (M3) | `perk_carved` między `life_settled` a następnym `life_started` (runner: `lives[].perks_bought`) | – |
| `lives_without_purchase` (M3) | ciąg żyć z `perks_bought` pustym przy dostępnym perku | > 2 z rzędu (D7) |
| `life_length_by_index` (M3) | `life_settled.time_s` wg `life` | krzywa malejąca w trendzie (AC M3) |
| `power_jump` (M3) | `time_s` życia po zakupie / przed (te same seedy) | > 1,8× (D7) |
| `bonus_share` (M3) | `scars_bonus / scars_total` | > 50% (premie dominują nad czasem) |
| `rescues_per_life` (M3) | `borrowed_minute_used` | – (kontrola, że perk działa) |

---

## 8. Poza MVP / odrzucone

- Kontrakt na start życia (wybór stylu z góry) – odłożony (Koncept v2 §6b).
- Wymiana Krew ↔ Dusze – poza MVP (K5).
- Automatyzacja etapów 4–7 (Mechanik, Konstruktor, Kolejka) – poza MVP (P8).
- Legendarne Maszyny, Serce Demona – poza MVP (M14, M15).
- Stary koncept z kartami kolekcjonerskimi – archiwum.

---

## 9. Tabela decyzji

| Temat | DECYZJE.md |
| --- | --- |
| Fundamenty gry, silnik, rozdzielczość, gore | F1–F4 |
| Klepsydra = czas i waluta, alarm, 0 = śmierć | F5, C4, C5 |
| Blizny tylko między życiami | F6, B3 |
| Lata kończą grę, reset co życie | F7, L1 |
| Dwie waluty | F8 |
| Liczby w danych, Rng z seedem, GameAPI, EventBus | F11, F12 |
| Gdzie stoi piasek | C1, C2 |
| Fale przez Zsyp | O1 |
| Ocalony przy Maszynie, Chór | P1, P2 |
| Zaplecze jako mapa | Z3 |
| Drzewko schematów reset co życie | S1 |
| Demon tylko na dolnym pasku | W2 |
| Samouczek głosem demona, pierwsze życie ~3 min | T1, T2 |
| Cele balansu | D7 |

---

## 10. Śmierć, rozliczenie i Drzewo Blizn – reguły dla kodu (M3)

Decyzja gracza: „Gracz wybiera, **na który perk wydać Blizny** (albo czy oszczędzać na droższy), bo każdy perk zmienia wszystkie kolejne życia, a cena rośnie o 1 za każdy wyryty” (B3). Reset całego drzewa jest darmowy – decyzja jest odwracalna, ale nie w trakcie życia (F6).

### 10.1 Koniec życia (kolejność w ticku)

1. `Hourglass` doprowadza piasek do 0 → `sand_out` (raz; ponownie po dodaniu). `LifeSystem` jest **ostatni** w `Run.tick()` i stoi w pauzie.
2. `LifeSystem.tick()`: `Hourglass.is_out()` → `before_death()`: pierwszy niezużyty ratunek z `EffectSystem.rescues` (typ `extra_life_minute_once`, rejestrowany przy `apply_life_start`) → `Hourglass.add_sand(value_s, źródło)` → `borrowed_minute_used` → dymek `DEMON_BORROWED_MINUTE` → `true` (życie trwa). M9: Ostatnia Szansa, Scena Demona.
3. Brak ratunku → `GameAPI.end_life(&"sand_out")` → `Run.is_alive = false` → `life_ended` (`TutorialSystem` → `FIRST_DEATH`, dymek przechodzi na następne życie) → `_settle()`.

### 10.2 Rozliczenie (`LifeSystem.settle`)

1. `time_s` = czas życia bez pauz (`Run.life_time_ticks`); `minutes = time_s / 60`.
2. `scars_time = floor(minutes × life.scars_per_minute)` (2.0 do M9 – P-025; w M9 1.0 + Lata × 0,5); `scars_years = floor(years × life.scars_per_year)` (lata = 0 do M9).
3. Premie `life.first_bonuses`: każda `{id, scars, label_key, when}` daje `scars`, gdy **wszystkie** pola summary z `when` mieszczą się w `[min, max]` (null = bez granicy). Robocze (kamień M3 §5): `first_survivor` (`survivors ≥ 1`), `no_wrong_currency` (`wrong_currency = 0` i `victims_processed ≥ 1`), `three_machines` (`machines_built ≥ 3`, płatne) – po +2.
4. `scars_found` = suma `scar_found` w życiu. `scars_total = scars_time + scars_years + Σ premii + scars_found` (≥ 0).
5. Meta: `scars += total`, `lives_played += 1`, `totals {kills, spared, survivors, trials_won, lives, time_s}`, `best_life_s`, `machines_known ∪` Maszyny z posadzki (budowa i tak dopisuje przy pierwszej sztuce).
6. Kwestia demona: pierwszy raz w grze `TUT_FIRST_SUMMARY` (flaga `FIRST_SUMMARY`, `tutorial_shown {target: life_summary}`), potem `DEMON_DEATH_n`, n z `Rng` `flavor` (1…`life.death_lines`) – strumień nie rusza stanu gry.
7. `scars_changed {source: life}` → `Save.save_meta()` → `between_screen = life_summary` → `life_settled(summary)` (pełne pola: `API.md` §4.5).

### 10.3 Blizny w trakcie życia (D6, B4)

`balance.json → life.scar_sources` (pusta w M3): wpis `{id, amount, event, where?, nth?, chance?}` – `LifeSystem` łączy się ze zdarzeniem `event`; payload zgodny z `where` → licznik +1; `nth > 0` = tylko n-te zdarzenie; `chance < 1` = rzut `Rng` `scars` (D6b: 50% – M6/M7). Wynik → `add_found(amount, id, machine)` → `scar_found {amount, source, total, machine?}`. Bez licznika w HUD; UI pokazuje `+1` nad Maszyną (pole `machine`) albo nad klepsydrą.

### 10.4 Drzewo Blizn (`ScarTreeSystem`, akcje w stanie `between_lives`)

1. Cena: `price = round((base_cost + n × scar_tree.price_step_per_perk) × scar_tree.price_growth^n)`, n = |perks_owned| (Z25, D226 – 14.11.2026; growth 1,03 ROBOCZE; wcześniej bez mnożnika, B3). D6 („drzewo w 15–17 dobrych życiach”) przestaje obowiązywać – ok. 30 dobrych żyć.
2. Odblokowanie: `requires_any = 0` → wszystkie z `requires`; `> 0` → co najmniej tyle (Druga Szansa: 2 z 3 Paktów). Gałąź liniowa (II wymaga I…), zbieg wymaga III obu sąsiednich gałęzi, Pakt – IV trzech (dane Projektanta).
3. `buy_perk {perk}` dostępne, gdy: definicja istnieje, nie `placeholder`, nie wyryty, odblokowany, `scars ≥ price` (powody w tej kolejności: `unknown`, `placeholder`, `owned`, `locked`, `no_scars`). `waiting_for_effect` **nie blokuje** (ROBOCZE: widoczny z `NOT YET IN GAME`).
4. Zakup: `scars −= price`, `perks_owned.append`, `perks_paid[id] = price`, zapis, `scars_changed`, `perk_carved`; pierwszy w grze → `tutorial_shown {FIRST_PERK, target: scar_tree}`.
5. `reset_tree` (gdy coś wyryte): `scars += Σ perks_paid`, oba puste, `active_pact = ""`, zapis, `tree_reset {count, refund, scars}`. Zawsze darmowy (B3).
6. Pakty: poniżej Kręgu `scar_tree.one_active_pact_from_circle` (5) działają wszystkie wyryte – efekty **i** ceny; od Kręgu V tylko `Meta.active_pact` (wybór – `ScreenPactChoice`, M11; do tego czasu na Kręgu V+ żaden Pakt nie działa).
7. Ekrany: `open_scar_tree` / `close_scar_tree` przełączają `between_screen` (`life_summary` ↔ `scar_tree`) i emitują `screen_opened/closed {id: scar_tree}`; bez pauzy (piasek nie istnieje). `begin_life` (z dowolnego ekranu między życiami) = `start_life`.

### 10.5 Start życia z perkami (`EffectSystem.apply_life_start`)

Przed `LifeSystem.on_life_start()` (piasek startowy czyta już stat po perkach) i przed `Run.start_floor()` (`scrap_start`, `slots_start`, `rings_start`): dla każdego `id` z `perks_owned` (kolejność zakupu) → definicja (brak → ostrzeżenie raz) → `placeholder` pomijany, Pakt nieaktywny pomijany → `effects` ze źródłem `perk:<id>`, `price_effects` ze źródłem `pact:<id>`. Typy M3 (`effects_catalog.json`): `stat_mod`, `add_sand_instant`, `stop_sand_timed` (Zatrzymana Klepsydra – nie pauza), `add_blood/add_souls/add_scrap`, `flag_set` (flagi z `stats.json` kind `flag`), `event_hook {event, effect, where?, first_per?}` (np. Clockwork Heart `machine_built where {free: false}` → `add_sand_instant 10`; Pact of Hours `victim_died first_per machine` → `stop_sand_timed 15`; Pact of Flesh `victim_died` → `add_souls 5`, `victim_spared` → `add_blood 5` – po łupie, bez wpływu na Passę), `extra_life_minute_once {value}`. Hooki działają tylko w trwającym życiu i są rozłączane przy następnym starcie (`dispose`). Kolejność później: perki → postać (M11) → Kajdany (M9).

### 10.6 ROBOCZE (do decyzji / strojenia)

Wzór Blizn i premie (D6 – Analityk), `price_step_per_perk` 1 (B3), widoczne `NOT YET IN GAME` (kamień M3 §2), `death_lines` 5 (kwestie), interpretacja premii („pierwszy Ocalony” = ≥ 1 w życiu, „trzy Maszyny” = 3 płatne budowy), `restarted` rozliczany jak każde życie.

### 10.7 Testy (M3)

- [x] Cena = baza + wyryte; `requires` wszystkie i 2 z 3; zakup odejmuje i zapisuje `perks_paid`; reset – pełny zwrot, darmowy; nie dwa razy; nazwy stanów; Pakty < V wszystkie, ≥ V jeden (`tests/unit/test_scar_tree_system.gd`).
- [x] Sand Reserve → 3:30; Sand + Deep → 4:30; Fifth Slot `SLOTS 5`, Longer Queue 5 pierścieni; cena Paktu; hook budowy +0:10, bez darmowej; Pact of Hours raz na Maszynę; Pact of Flesh +5/+5; nieznany typ/perk – ostrzeżenie bez crasha; `remove_all` (`tests/unit/test_effect_perks.gd`).
- [x] 9 min → 9 Blizn (+ mnożnik z danych); 2:59 → 2; Borrowed Minute raz na życie i w każdym życiu; premie; źródła `scar_found` na fixture; `machines_known`; akcje między życiami; strumień `flavor` nie rusza stanu (`tests/unit/test_life_system.gd`).
- [x] Migracja Meta 1 → 2, round-trip, plik z nowszego schematu `read_only` (`tests/unit/test_meta_migration.gd`).
- [x] 3 życia bota krwawego z zakupami, `--meta` z perkami → 4:30, determinizm 3 żyć (`tests/sim/test_three_lives.gd`).
