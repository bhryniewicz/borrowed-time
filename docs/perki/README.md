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
