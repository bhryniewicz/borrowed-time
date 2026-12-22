# docs/perki – jak projektujemy zawartość

Właściciel: Projektant perków. Kanon: `docs/DECYZJE.md`. Zasady i checklista: `00_zasady_projektowania_perkow.md`.

| Plik | Treść |
| --- | --- |
| `00_zasady_projektowania_perkow.md` | warstwy, zasady twarde, checklista §3, rejestr statów §4, typy efektów §5, wzór składania §5.3 |
| `01_drzewo_blizn.md` | Drzewo Blizn (32 perki) |
| `02_drzewko_maszyny.md` | drzewko Maszyny (70 zębatek) |
| `03_laski_pakty_i_modyfikatory.md` | Łaski, Pakty z kart, Kajdany, modyfikatory postaci |
| `klepsydra.md` | przegląd zawartości Klepsydry pod staty i efekty M1 (wyrażalne / brak typu / brak statu) |
| `maszyny_i_ofiary.md` | przegląd gałęzi Maszyny i Ofiary (+ zbiegi, Pakty, karty Maszyn) pod staty i efekty M2; opisy `MACHINE_*_DESC` |
| `schematy.md` | M5: treść 12 Maszyn (`MACHINE_*` z `desc_args`), cele i teksty celów, ceny schematów (profile `balance.json`), perki Kreślarza, `OFFER_SAY_*`, przegląd atrakcyjności tier II/III |
| `pomocnicy.md` | M6: perki Pomocników i Pact of the Flock (`implemented`), teksty pomocników i kwestii `TUT_FIRST_*`, tabela Alembiku i format tooltipu, Szczególni w Chórze (`CHOIR_SPECIAL_*`), One Stays 16 Blizn (P-037 A, było 38) |
| `trofea_i_zsyp.md` | M7: 7 rodzajów Trofeów (teksty spalenia z `desc_args`), Haki vs Piec – hipoteza H-M7-1 dla Analityka, 5 Szczególnych (Trofeum / Chór), Tłum i Sito, przegląd perków Zsypu (Longer Queue, Open Door – nowe opisy), kwestie `TUT_FIRST_*` M7, P-042 (wariant latowy) |
| `koperty_i_karty.md` | M8: 5 Kopert i 74 Karty Losu (D107 – kubełki Koperta × rzadkość × dobre/złe, 25 wariantów na istniejących typach, Lak D109), teksty `CARD_*`/`ENV_*` bez cyfr, ikony i żetony do narysowania, hipotezy dla Analityka |
| `postacie.md` | M11: 5 postaci (motto, styl, plus/minus z liczbami z `balance.json → characters`, odblokowanie), teksty `CHAR_*`, ikony `icon_boon_*`/`icon_bane_*`, uzasadnienie H4 ±10%, kwestie demona `PACT_SAY_*` na `ScreenPactChoice` |

## Proces: najpierw `planned`, potem dane

1. Projekt w `docs/perki/` – efekt składany tylko ze statów z `data/stats.json` i typów z `data/effects_catalog.json`.
2. Brak statu albo typu → prośba w `docs/KOLEJKA.md` do Mechanika (id, parametry, kiedy działa, kto czyta, przykład wpisu, kamień). Mechanik dopisuje wpis `planned` (D44: typy efektów zatwierdza Mechanik).
3. Dane `.tres` z typem `planned` → `status = waiting_for_effect` (perk widoczny, efekt nie działa). Kod + test GUT Mechanika → typ `implemented` → status `ready`.
4. Teksty w `locale/strings.csv`, ikona w `data/assets.json` (tylko nowe id `missing`).
5. `python3 tools/harness/harness.py dane` musi być OK; potem prośba o symulację do Analityka (liczby robocze: `# ROBOCZE` w polu `note`).

## Formaty

| Co | Folder | Klasa |
| --- | --- | --- |
| Perki Drzewa Blizn (w tym Pakty, `branch = pact`) | `data/perks/` | `PerkDef` |
| Zębatki drzewka Maszyny | `data/upgrade_nodes/` (D36; dawna nazwa `data/machine_tree/` nieaktualna) | `MachineNodeDef` |
| Karty Losu (w tym `kind = pact`) | `data/fate_cards/` | `FateCardDef` |
| Koperty | `data/envelopes/` | wg `00_przeglad.md` §3.4 |
| Kajdany | `data/shackles/` | `ShackleDef` |
| Schematy (cele, ceny) | `data/schematics/` | wg `00_przeglad.md` §3.4 |
| zarezerwowane | `data/pacts/` | tylko gdy Mechanik wprowadzi osobną klasę |

Efekt w `.tres`: `{"type": "<id typu>", "stat": "...", "value": ..., ...}` – tylko parametry z `params` typu. `source` nadaje `EffectSystem` (`perk:<id>`, `card:<id>`, `node:<id>`…).

## Teksty – `locale/strings.csv`

Kolumny `key,en,pl`; EN na ekranie, PL przez `tr()`; tekst z przecinkiem w cudzysłowie; jedno zdanie z liczbą (cyfry, czas `0:30`, `%`).

| Prefiks | Klucze |
| --- | --- |
| `PERK_` | `PERK_<ID>_NAME`, `PERK_<ID>_DESC` |
| `CARD_` | `CARD_<ID>_NAME`, `CARD_<ID>_DESC` |
| `ENV_` | `ENV_<ID>_NAME`, `ENV_<ID>_DESC`, `ENV_<ID>_SAY` |
| `NODE_` | `NODE_<ID>_NAME` |
| `SHACKLE_` | `SHACKLE_<ID>_NAME`, `SHACKLE_<ID>_DESC` |
| `PACT_` | `PACT_<ID>_*` |
| `SCHEM_` | `SCHEM_<ID>_*` |

`<ID>` = id zasobu WIELKIMI LITERAMI.

## Zmiany 22.12 (decyzje autora)

Waluta Akt pracownika to „Udziały” (Shares), dawne Drzewo Blizn to „Akta pracownika” (Staff File); w tych dokumentach stare nazwy czytaj jako nowe (identyfikatory `scar*` bez zmian). Rozgrywka to „zlecenie”, nie „życie”.

Po usunięciu Lat, Chóru, Daniny, Okupu i Ostatniej Szansy (liczby ROBOCZE):

| Pozycja | Teraz |
| --- | --- |
| `floor_ch_1` | czas Alembiku −10% |
| `floor_ch_2` | każdy Ocalony +4 s piasku |
| `floor_ch_3` | +4 pkt szansy przeżycia Próby |
| `hook_sz_2` | +8 pkt na dodatkowego Potępionego w fali |
| `spring_so_2` | śmierć w Próbie daje 10% wyceny w Duszach |
| `hook_dr_3` | pierwszy z fali Skruszony, +5% Dusz |
| `spring_so_3` (NOTABLE) | +10% Dusz, śmierć w Próbie daje 20% wyceny w Duszach (bez Prasy Krwi) |
| `warm_choir` | Ciepły Kocioł: Alembik 25% szybciej (`cards.warm_choir_mult`) |
| `long_night` | +3:00 piasku, sypie się ×1,5 przez 3:00 |
| `decade_returned` | Sakiewka Demona: Krew, Dusze, Złom |
| `year_reclaimed` | Skrzynka Narzędzi: Kwarc i Złom |
| `lost_year` | Stracona Noc: −1:00 piasku i Passa 0 |
| `snuffed_candle` | −20% Dusz przez 0:30 |
| Kajdany `cold_choir` | Zimne Kadzielnice (nowe): Pokuta 30% dłużej |
| Kajdany `rusted_gears` | Maszyny z pomocnikiem 25% wolniej |
| Kajdany `short_fuse` | piasek +5%, alarm 0:30 wcześniej |
| Kajdany `year_thief` | usunięte |
| perk `one_more_chance` | drugi ratunek 0:30 na zlecenie |
| perk `quick_recruit` | Sprawne Ręce: Maszyna z pomocnikiem +10% tempa |
| `spring_so_1` | Pokuta +8% Dusz |
| `spring_so_4` | Pokuta +25% Dusz, Maszyny Pokuty 10% wolniej |
| karta `candour` | utrzymanie pomocników −20% |
| karta `gentle_hands` | śmierć w Próbie daje 20% wyceny w Duszach |
| perk `mercy_ledger` | Pokuta +15% Dusz |
| perk `pact_of_the_flock` | zamiast szansy na Ocalonego: Dusze +15% |
| Hazardzista | zamiast szansy na Ocalonego: +5 pkt szansy przeżycia Próby |

Ocalony pochodzi tylko z automatu (Maszyny ich nie dają); staty `survivor_chance_*`, `recruit_cost_mult`, `hire_free_first` są martwe (`"dead": true`) – nie używać. Ostatnie Kajdany (6 sztuk) usunięte. Wcześniejsze tabele w `01`–`03`, `koperty_i_karty.md` i `postacie.md` opisują stan sprzed tych zmian.

## Zlecenia Kręgów – tytuły i opisy (23.12)

27 unikalnych tytułów i opisów (po 3 na Krąg: rozpoznanie, interwencja, zamknięcie sprawy) w `locale/strings.csv`, klucze `UI_LEVEL_<krąg>_<poziom>_NAME/_DESC`. Tytuł: jedno słowo, maks. 12 znaków. Czeka na kod: `LevelSystem` bierze jeszcze wspólne `UI_LEVEL_<poziom>_*` z `data/levels.json`; po przełączeniu usunąć sześć starych wierszy.
