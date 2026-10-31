---
name: balans
description: "Gdzie są liczby balansu „Borrowed Time” (data/balance.json, data/*.tres, data/stats.json, docs/balans.md) i kto je zmienia, cele balansu D7 (zatwierdzone 29.10 na teraz), liczby robocze strojone przez Analityka, czytanie alarmów, zasada jednej zmiany naraz, typowe dźwignie i format dziennika docs/balans/LOG.md. Używaj przy każdej propozycji zmiany liczby, przy nowych perkach/Maszynach i gdy gra jest za łatwa, za trudna lub stoi w miejscu."
---

# Balans

## Gdzie są liczby

Liczby żyją w danych, nigdy w kodzie (F11). Zmiana balansu = edycja danych przez właściciela, po decyzji autora.

| Co | Gdzie | Kto zmienia |
| --- | --- | --- |
| Parametry systemów (piasek, tempo, alarm, fale Zsypu, łup, Passa, ceny Lady, Lata, Niepokój, Blizny, `time.tick_seconds`) | `data/balance.json` (sekcje per system; w grze `DB.balance`) | Mechanik |
| Rejestr statów (co mogą zmieniać perki, karty, Kajdany, postacie) | `data/stats.json` | Mechanik |
| Typy efektów (`planned` / `implemented`) | `data/effects_catalog.json` | Mechanik |
| Maszyny, kryształy, części (Złom), grzechy, ofiary, pomocnicy, pomieszczenia, postacie | `data/machines/`, `crystals/`, `parts/`, `sins/`, `victims/`, `helpers/`, `rooms/`, `characters/` (`.tres`) | Mechanik |
| Perki, Karty Losu, Koperty, węzły drzewka Maszyny, Kajdany, schematy (cele, ceny) | `data/perks/`, `fate_cards/`, `envelopes/`, `upgrade_nodes/`, `shackles/`, `schematics/` (`.tres`) | Projektant perków |
| Arkusz wszystkich liczb roboczych + źródła | `docs/balans.md` (§2–7 liczby, §5.3 cele, §7 szanse, §8 alarmy) | Kustosz po decyzji autora |
| Cele i progi symulacji | `sim/cele.yaml` (od M13), `sim/KATALOG.md` | Analityk |

Analityk nadpisuje wartości **tylko w pamięci** (`--override`, `--overrides`, `DB.override_def`). Oznaczenia w `balans.md`: **[K]** ustalone przez autora, **[R]** robocze, **[Q]** otwarte. Wartość robocza w danych ma `# ROBOCZE` / pole `note`.

## Cele (D7 – zatwierdzone 29.10.2026 na teraz)

| Cel | Wartość | Klucz w `cele.yaml` |
| --- | --- | --- |
| Życie 1 | ok. 3–4 min | `life_1_s: [180, 240]` |
| Życie 5 | ok. 6–8 min | `life_5_s: [360, 480]` |
| Życie 10 | ok. 10–15 min | `life_10_s: [600, 900]` |
| Pierwsze udane życie (koniec Kręgu I) | po 15–25 życiach, trwa 40–50 min | `lives_to_first_win: [15, 25]`, `win_life_s: [2400, 3000]` |
| Kampania Krąg I | ok. 6–10 h | – |
| Żaden styl nie wygrywa > 60% | | `max_style_share: 0.60` |
| Krwawy i duszny dochodzą do Progu w podobnym czasie | 35–45 min | `bloody_vs_soulful_time_to_threshold_s: [2100, 2700]` |
| Skok mocy po jednym zakupie | ≤ 1,8× | `max_power_jump: 1.8` |
| Życia bez zakupu perka | ≤ 2 z rzędu | `max_lives_without_purchase: 2` |
| Hazard kończy runy hazardzisty | < 30% | `gambler_runs_ended_by_gamble_max: 0.30` |
| Szansa w UI = kod | ± 1 pp | `ui_vs_code_odds_pp: 1` |
| Postać vs Skazaniec | ± 10% | `character_delta_pct: 0.10` |
| Jedno źródło Lat | ≤ 10% Progu | `single_years_source_max_pct_of_threshold: 0.10` |

## Liczby robocze strojone przez Analityka

| Co | Teraz | Kiedy |
| --- | --- | --- |
| Wzór Blizn (D6) | `lata × 0,5 + minuty × 1 + premie`; dobre życie ≈ 80–90 Blizn; drzewo 772 bazowo (≈ 1333 z dopłatą +1/perk) w 15–17 dobrych życiach | po M3 |
| Złom tier II/III (D14d) | 3 / 6 / 10 | po M5 |
| Cele schematów (D5b) | 30 / 60 (+1 Trofeum/Ocalony dla tier III) | po M5 |
| Warsztat (D14b) | −15% piasku na budowę | po M4/M5 |
| +1 Blizna ze specjalnego Trofeum / Onyksu–Opalu (D6b) | 50% | po M7 |
| Ceny drzewka Maszyny (D3b) | `10 × 1,6^k` | po M10 |

## Jak czytać alarmy

- **Nieskończone życie** – dochód piasku ≥ odpływ (1 s/s) > 60 s. Limity: zabójstwa max 0:15/min, Okup max −15%. Pilne.
- **Skok mocy** – życie po zakupie > 1,8× poprzedniego: podnieś cenę albo obniż wartość.
- **Zastój** – Blizny rosną wolniej niż ceny: tańsze perki wczesne albo więcej Blizn za życie.
- **Martwy element** – udział < 5% u zestrojonego bota: wąskie gardło gdzie indziej (np. Maszyna bez ofiar – Zsyp, Tłum).
- **Dominacja** – styl/rodzina > 60%, wybór > 80%: zmień cenę albo łup przewagi, nie osłabiaj wszystkiego.
- Pełna lista: `docs/balans.md` §8 i `sim/KATALOG.md`.

## Zasady zmian

1. **Jedna zmiana naraz** – jedna liczba (albo jeden element), symulacja, porównanie z tym samym zestawem seedów.
2. **Przed/po w `docs/balans/LOG.md`** (plik startuje od nowa po pivocie):
   ```
   ## YYYY-MM-DD · analityk · <co> · [papier|sim]
   Scenariusz: sim/wyniki/<data>-<nazwa>/ · commit <sha> · <N> sesji/wariant · seedy <…>
   Przed: <metryki, mediana ± IQR>, alarmy: …
   Po (nadpisanie <plik>.<pole> = <wartość>): …
   Wniosek / propozycja: … (status: propozycja | zatwierdzone przez autora | wdrożone)
   ```
3. **Koszty przed efektami** – gracz lepiej czuje „droższy” niż „słabszy”.
4. **Mnożniki blisko 1** (0,9–1,15 na zakup); liczby w wielokrotnościach 5 (F8).
5. **Meta przyspiesza wszystko** – mocne perki Drzewa Blizn drogie i daleko od korzenia.
6. Cel nieosiągalny bez zmiany zasad = problem mechaniki → prośba w `KOLEJKA.md`, nie strojenie na siłę.
7. Propozycja trafia do `DECYZJE.md` „Propozycje”; dane zmienia Mechanik/Projektant po decyzji autora; potem regresja.

## Typowe dźwignie

| Problem | Pierwsza dźwignia | Druga |
| --- | --- | --- |
| Życie 1 za krótkie/długie | `start_sand` (180) | piasek za zabójstwo / Okup |
| Późne życia za krótkie | tańsze perki Klepsydry i Zsypu | wzór Blizn |
| Za szybki postęp meta | ceny wysokich węzłów i Paktów | Blizny za minutę/rok |
| Krew dominuje Dusze (lub odwrotnie) | udział drugiej waluty w cenach tier II–III (≈ 20%) | łup Maszyn, Passa |
| Maszyny tier II stoją | Złom 3/6/10 | cele schematów |
| Hazard za opłacalny | rozkład Słoja Krwi (40/45/15) / Czarnej Koperty | koszt wejścia |
