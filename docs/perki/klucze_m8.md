# Klucze i Pokój Ofiary – zawartość M8

Data: 2026-10-27 · Projektant perków · Brief `docs/briefy/2026-10-27-m8.md`, D-084, D-082, D-040, D-050/D-057. Spec: `docs/mechaniki/rooms.md`. Liczby ROBOCZE.

## Luka
Klucze KEYS były „wkrótce” (archive, chapel) albo działały przez stat (`automation_workshop`); Sala Prób nie miała źródła, a Pokój Ofiary – perka, który robi z okaleczenia styl gry.

## Zmiany w danych
| id | nazwa PL | typ | efekt | koszt | źródło klucza |
| --- | --- | --- | --- | --- | --- |
| `workshop_key` | Klucz do Warsztatu | perk KEYS I | `grants_keys = [workshop]` – etap 5 automatyzacji; usunięty modyfikator `automation_workshop` | 25 Blizn | perk + karta `key_workshop` (rz. 7) |
| `archive_key` | Klucz do Archiwum | perk KEYS II | `grants_keys = [archive]` – Kronika; zdjęte `coming_soon` | 40 Blizn | perk + karta `key_archive` (rz. 6) |
| `chapel_key` | Klucz do Kaplicy | perk KEYS III | `grants_keys = [chapel]` – Pokój Ofiary; zdjęte `coming_soon` | 60 Blizn | perk + karta `key_chapel` (rz. 7, nowa) |
| `key_trial_room` | Klucz do Sali Prób | karta KEY, rz. 6, PERMANENT | `UnlockKey(trial_room)` – tablica szans Prób × grzech | – | tylko karta (D-040) |
| `key_chapel` | Klucz do Kaplicy | karta KEY, rz. 7, PERMANENT | `UnlockKey(chapel)` | – | drugie źródło Kaplicy (Q-039) |
| `maimed_profit` | Okaleczony zysk | perk-odnoga KEYS (`requires_perk = chapel_key`, tier 3 opisowo) | `sacrifice_sand_per_part` +0,2 | 35 Blizn | – |
| `second_draw` | Drugie losowanie | perk GAMBLE III | `black_redraws` +1 → +2 (D-082, Q-059) | 45 Blizn (bez zmian) | – |

## Gdzie wypadają karty kluczy
Typ KEY (6) dopuszczają tylko Czarna (`allowed_types` 0, 4, 6; rzadkości 5–7) i Lakowa (0, 2, 3, 5, 6; rzadkości 3–7, gwarancja 7). Szara i Czerwona – nie. `key_trial_room` (rz. 6) i `key_chapel` (rz. 7) trafiają więc do Czarnej i Lakowej bez zmian w kopertach. W puli rzadkości 6 typu KEY są teraz `key_archive` i `key_trial_room`, w 7 – `key_workshop` i `key_chapel`. Karta klucza, który gracz już ma, jest `is_redundant()` (rooms.md, przypadki brzegowe).

## Okaleczony zysk – liczby (ROBOCZE)
Wzór (rooms.md): piasek = `sand_ratio` × `start_sand` × (1,0 + 0,2 × części oddane wcześniej w tym życiu). Przy `start_sand` = 180 s i kolejności od najtańszej części:

| Kolejność | Bez perka | Z perkiem (+0,2) |
| --- | --- | --- |
| palec (0,20) | 36 s | 36 s (×1,0) |
| ucho (0,25) | 45 s | 54 s (×1,2) |
| oko (0,35) | 63 s | 88 s (×1,4) |
| dłoń (0,60) | 108 s | 173 s (×1,6) |
| razem | 252 s | 351 s (+39%) |

Kompromis zostaje: pełny zysk wymaga oddania wszystkich 4 części, czyli wszystkich 4 kar do końca życia (droższa budowa, droższe nawracanie, tańsze Dusze, szybszy piasek). Odrzucone: +0,25 (+49%, za blisko „zawsze oddawaj wszystko”), +0,1 (+19%, nie zmienia decyzji). Faza: późna (po `chapel_key`, 60 + 35 Blizn).

## Opisy
- Warsztat: „Na stałe otwiera Warsztat: etap 5 automatyzacji…” (liczby 30 s i 3–5 Krwi z dotychczasowego opisu; zmiana `data/` Mechanika = zmiana tekstu).
- Archiwum: Kronika kart i kompletów.
- Kaplica: 4 części, każda raz na życie, piasek teraz i kara do końca życia.
- Drugie losowanie: „2 razy na życie…”; reszta jak Q-058 (`hazard_m7.md`).

## Symulator
Żaden z tych perków nie jest modelowany (`nie modelowany ()`); `harness all` OK. Uwaga dla adaptera (P-008, Mechanik): symulator kupuje `maimed_profit` (życie 9) przed `chapel_key` (życie 16) – nie czyta `requires_perk`. Bez wpływu na wyniki (perk niemodelowany), ale kolejność zakupów w raporcie jest nierealna.

## Ikony
`maimed_profit` – pole puste, `icon_perk_maimed_profit` `missing` w `art/manifest.json`. Karty kluczy używają wspólnej `card_icon_key.png`.
