# Szkic: perki i karty z paczki agentów

Źródło: `gra-agenci/data/perks/blizny.json` i `data/fate_cards/karty_losu.json` (JSON, wielopoziomowe perki, 8 gałęzi). Zgodnie z D-005/D-006 nie przenosimy JSON-a; to jest **materiał wejściowy** dla Projektanta w M4 (karty) i M5 (perki): 7 gałęzi × 3 tiery, `PerkDef` z `modifiers` na pola `Balance`. Liczby ROBOCZE.

## Perki → nasze gałęzie

| Id (stare) | Gałąź | Tier | Efekt (z paczki) | Uwagi do przeniesienia |
| --- | --- | --- | --- | --- |
| zapas_piasku | HOURGLASS | 1 | +30 s piasku na start | `start_sand` add 30; ikona `icon_perk_zapas_piasku` (placeholder jest) |
| waskie_gardlo | HOURGLASS | 2 | piasek –5% wolniej | `sand_rate` mult 0.95; wymaga zapas_piasku |
| drugie_gniazdo | TRAPS | 1 | +1 Gniazdo, +1 miejsce w kolejce, ofiary o 20% częściej | `start_nests` +1, `queue_size` +1, tempo ofiar ×0.8 (stat do dodania w M2) – symulator paczki: samo Gniazdo nic nie daje bez szybszych ofiar |
| hartowana_stal | TRAPS | 2 | nowe pułapki +2 użycia | stat trwałości (M2) |
| glodny_demon | VICTIMS | 1 | ofiary o 15% częściej, Dusza –5% | kompromis; wymaga statów tempa ofiar i wartości Duszy |
| pamietne_blizny | HOURGLASS lub ENVELOPES? | 3 | +10% Blizn za życie | `scar_mult` ×1.1; do decyzji gałąź (w KONCEPT §10 brak) |
| klucz_warsztatu | KEYS | 1 | otwiera Warsztat | flaga/klucz (M6/M8) |
| klucz_kaplicy | KEYS | 2 | otwiera Kaplicę z Pokojem Ofiary | M8, P-010 |
| okaleczony_zysk | – (gałąź „okaleczenie” nie istnieje u nas) | – | każda oddana część ciała: +10% piasku z ofiar do końca życia | **wstrzymany**: czeka na decyzję o Pokoju Ofiary (P-010) |

Brakujące gałęzie wg KONCEPT §10 (do zaprojektowania w M5): HELPERS (miejsce na pomocnika, szybsze nawracanie, 1 pomocnik zostaje), ENVELOPES (tańsze Koperty, większa ręka, mniej Przekleństw), GAMBLE (lepsze kursy w Zakładzie – limit uczciwości, darmowe przelosowanie Czarnej Koperty).

## Karty Losu

| Id (stare) | Typ | Rzadkość | Użycie | Koperty | Efekt | Uwagi |
| --- | --- | --- | --- | --- | --- | --- |
| garsc_piasku | TIME | 1 | INSTANT | grey, red | +45 s piasku | `AddSand(45)` |
| dwa_lancuchy | PARTS | 1 | INSTANT | grey | 2× Łańcuch | `AddParts(chain, 2)` – w paczce był draft z błędnym efektem, u nas efekt istnieje w katalogu |
| pospieszna_klepsydra | CURSE | ? | INSTANT | ? | piasek 2× szybciej przez 20 s | `SandSpeedMult(2.0, 20)` – AC M4 |

## Koperty (z `balance.json` paczki, ROBOCZE)

| Koperta | Waluta | Cena | Kart | Wagi rzadkości 1–7 |
| --- | --- | --- | --- | --- |
| grey (Szara) | Krew | 5 | 3 | 60, 25, 10, 4, 1, 0, 0 |
| red (Czerwona) | Krew | 20 | 3 | 30, 30, 20, 12, 6, 2, 0 |
| black (Czarna) | piasek | 120 | 1 | 0, 0, 30, 30, 25, 12, 3 |
| wax (Lakowa) | zdarzenie | 0 | 5 | 0, 0, 0, 0, 70, 25, 5 |
