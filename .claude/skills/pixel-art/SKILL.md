---
name: pixel-art
description: Rysowanie pikselowych elementów UI i ikon „Borrowed Time” w 21 tokenach palety Full HD (od D175 ilustracje świata – Maszyny, postacie, pomieszczenia, karty, demon, tła – to ilustracja tuszem v3, nie pixel art) – skale (świat ×3, Maszyny/pomocnicy/karty ×2, rekwizyty ×5), 14 twardych zasad, rampy materiałów, warianty _reduced, siatki art/src → PNG, podgląd i wpis w data/assets.json. Używaj przy każdej nowej lub poprawianej grafice UI/ikonie pikselowej.
---

# Pixel art

**Zakres (D175, 09.11.2026):** pixel art i 21 tokenów obowiązują tylko w **UI** (ikony, ramki, panele, NinePatch, elementy HUD, fonty pikselowe). Ilustracje świata (Maszyny, postacie, pomieszczenia, karty, demon, tła) to **ilustracja tuszem v3** – dowolne kolory, przezroczystość, antyaliasing, wpis w `data/assets.json` z `filter: "linear"` + `display_scale`; zasady treści (krew osobno + `_reduced`, zieleń tylko łaska, `alarm` tylko zagrożenie, bez znaków „Piły”, twarze zakryte) obowiązują także tam. Skale ×3/×2 poniżej dotyczą starego pixel artu i elementów pikselowych.

Źródło prawdy: system designu (artefakt `https://claude.ai/artifact/DESBMqaefapz9UQQwYWv1K`) opisany w `docs/grafika/00_styl_i_zasady.md` (paleta §1, mapowania §2, zasady §5, skale §6, wzory §7, rampy §8, ikony §10) i `04_assety.md` (istniejące assety, **DO NARYSOWANIA**). Ten skill to skrót roboczy.

## Paleta – 21 tokenów (`docs/grafika/tokens.json`; UI i kolory w kodzie)

| Token | Litera siatki | Hex | Rola (skrót) |
| --- | --- | --- | --- |
| `void` | `V` | `#1b1a1d` | tło, **obrys 1 px każdego sprite'a**, dither przyciemniający |
| `void-2` | `v` | `#24232a` | panele, kafle, karty, wnętrza |
| `panel` | `A` | `#353441` | panele, cegły, żelazo (środek) |
| `wall-seam` | `W` | `#2c2b37` | spoiny cegieł – **tylko tło** |
| `pause-stripe` | `P` | `#201f24` | paski 45° pauzy – **tylko wzór tła** |
| `ash-light` | `a` | `#4b4a5a` | najjaśniejsze żelazo, rzadkość 1, zablokowane |
| `bone` | `B` | `#f3d8d8` | światło, kość, maski, blik |
| `bone-shade` | `b` | `#d8b5b5` | cień kości, płótno, pergamin, Pokuta |
| `flesh` | `F` | `#b18b8b` | **piasek = czas**, skóra, rdza, Próba |
| `flesh-dark` | `f` | `#8a6a6c` | drewno (środek), worki, rzadkość 2 |
| `alarm` | `R` | `#ef1a1a` | **tylko zagrożenie**, błysk krwi w efekcie, oczy Kata, Legendarne |
| `blood` | `r` | `#ac1717` | świeża krew, Wyrok, rzadkość 5 |
| `scab` | `D` | `#6e1719` | zaschnięta krew, najciemniejsze drewno, rzeczy trwałe |
| `grace` | `G` | `#9ad37f` | **tylko łaska**: Spowiednik, kwas/gaz/prąd/kroplówka |
| `grace-dark` | `g` | `#4f8a4c` | cień i opary łaski |
| `ink` | `K` | `#000000` | krawędzie UI i twarde cienie (NinePatch) – **nie w sprite'ach świata, nie jako wypełnienie** |
| `void-deep` | `X` | `#0d0c0f` | najgłębsza czerń tabliczek przycisków (D262) |
| `iron-shadow` | `I` | `#141317` | cień żelaza tabliczek (D262) |
| `scab-dark` | `S` | `#3a1416` | ciemna rdza/krew na tabliczkach (D262) |
| `scab-deep` | `s` | `#2a1517` | najciemniejsza rdza/krew (D262) |
| `bulb-glow` | – | `rgba(243,216,216,0.08)` | poświata żarówki – jedyna alfa, rysowana w scenie, **nie w PNG** |

PNG: alfa tylko 0 albo 255, kolory tylko z tokenów (harness `grafika` sprawdza każdy plik). Wyjątek alfy: przygaszone ikony niewyrytych perków robi scena (`modulate`), nie plik. Rampa za krótka → dither 2 tokenów; nowy kolor tylko przez propozycję w `docs/DECYZJE.md`.

## Rampy materiałów (§8)

| Materiał | Cień → światło | Blik |
| --- | --- | --- |
| Żelazo, stal, nity | `void` → `void-2` → `panel` → `ash-light` | `flesh-dark` |
| Drewno, lakier, skóra fartucha | `scab` → `flesh-dark` → `flesh` | `bone-shade` |
| Piasek, kość, płótno, maska | `flesh` → `bone-shade` → `bone` | `bone` |
| Krew | `scab` → `blood` (→ `alarm` tylko błysk efektu) | – |
| Kwas, gaz, prąd, kroplówka | `grace-dark` → `grace` | – |

Ofiary: skóra `flesh` z blikiem `bone-shade`, łachmany `bone-shade`, spodnie `panel`, worek `flesh-dark` zszyty `scab`, maska `bone`.

## 14 twardych zasad (§5) – lista kontrolna przed oddaniem (UI i ikony pikselowe)

1. Obrys 1 px `void` (ofiara w Maszynie ma własny). 2. Światło z góry; Maszyny, obiekty Zaplecza, postacie i ikony z lewej-góry (lewa krawędź jaśniejsza), cień pod bryłą z ditheru. 3. Dither zamiast przezroczystości. 4. Bez zaokrągleń, gradientów, AA, rozmytych cieni – łuki schodkami. 5. Krew osobno (`BloodStain`), nigdy wtopiona w sprite; każdy krwawy element ma `_reduced`. 6. Ruch tylko klatkami (bez obrotu bitmapy, interpolacji). 7. Zieleń tylko łaska. 8. `alarm` tylko zagrożenie. 9. Tylko skale całkowite. 10. Rzadkości nie widać przed odsłonięciem. 11. Trzy drzewka = trzy materiały (metal / pergamin / skóra). 12. Bez znaków „Piły”. 13. Twarze ofiar zakryte lub uproszczone. 14. Tylko tokeny; materiał 4–6 odcieni z rampy.

Do tego: tekstu w grafice nie rysujemy (napisy robi UI fontem – tłumaczenia); kształt przed detalem – test sylwetki jednym kolorem.

## Rozmiary i skale (piksele grafiki → skala w 1920×1080)

| Rzecz | Grafika | Skala |
| --- | --- | --- |
| Ofiary v3 | 24×36 (20×32 + obrys) | ×3 |
| Rzadcy z poświatą | 36×52 | ×3 |
| Maszyny HD seria B | płyta 48×48, zaczepienie = środek dolnej krawędzi (wiersz 45), widok 3/4 z góry | ×2 |
| Kat / Spowiednik HD | postać 32×48 (kadr 53×74 / 26×64) | ×2 (okna ×3–×5) |
| Karty Losu | 120×172, ilustracja 108×72 | ×2 |
| Koperta | 64×44 na stole ×3 / 32×22 ikona ×2 | – |
| Obiekty mapy Zaplecza | 48×48 | ×3 |
| Kotły, piec, Trofea, towary Lady | 48×48 / ok. 10–17 px | ×5 |
| Tła postaci i pomieszczeń | 640×360 / 472×320 | ×3 |
| Plamy krwi `stain-*` | 8×6, 9×9, 10×6 | ×3 |
| Ikony UI, premii, pomieszczeń, grzechów, Kajdan | 16×16 | ×2–×4 |
| Ikony perków Drzewa Blizn | 24×24 | ×2 / ×3 |
| Mini ikony kar HUD | 8×8 | ×2 |
| Ikony zasobów | klepsydra 14×21, dusza 8×8, krew 8×10, blizna 10×9, lata 8×12 | ×2–×4 |

Nowy sprite: wymiary jak istniejące z tej samej grupy (`04_assety.md`). Pełna tabela: §6.

## Krew i tryb ograniczony (F4)

- Plamy = osobny węzeł `BloodStain` (3 warianty), widoczny tylko przy `Settings.blood_mode == full`.
- Krwawy sprite/animacja/ikona → para `<id>.png` + `<id>_reduced.png` (ten sam rozmiar, ruch i czasy; bez krwi, np. opatrunek, ciemniejsze tło, haki bez kropel). Obie w `data/assets.json`.
- Animacje to zakres Animatora – Ty dostarczasz sprite statyczny i jego `_reduced`.

## Workflow

1. **Brief elementu:** co, rozmiar i skala, stany, tło, wariant `_reduced`? Sprawdź `04_assety.md` – może już jest w `docs/grafika/assets/` (bez `_archiwum_stare_wersje/`). Obejrzyj zrzut ekranu, na którym element stoi.
2. **Miniatury:** 2–3 wersje `art/src/<id>_v1.json`… → `python3 tools/art/grid_to_png.py art/src/<id>_v1.json --preview 8`.
3. **Obejrzyj podglądy** (`art/previews/<id>_v1_x8.png`) narzędziem Read: sylwetka, czytelność w skali docelowej, obrys, światło, zgodność z grupą.
4. **Dopracuj** jedną → `art/src/<id>.json` z `out` w `assets/sprites/<grupa>/<id>.png` (grupy: `cellar`, `machines`, `victims`, `helpers`, `ui`, `backroom`, `counter`, `cards`, `characters`, `trophies`, `gore`…).
5. **Manifest:** wpis w `data/assets.json` (`id`, `file`, `size`, `scale`, `frames`, `category`, `status: "placeholder"`, `source` = siatka).
6. **Harness:** `python3 tools/harness/harness.py grafika`.
7. **System designu:** siatka/asset do kategorii (skill `system-designu`), potem `ds_sync.py snapshot`.
8. **Do autora:** podgląd; po akceptacji `status: "ok"`.

## Format siatki

```json
{
  "id": "icon_sin_greed",
  "out": "assets/sprites/ui/icon_sin_greed.png",
  "legend": {".": null, "V": "void", "v": "void-2", "F": "flesh", "b": "bone-shade", "B": "bone"},
  "frames": [["................", "...16 znaków..."]]
}
```

Siatki `art/src` służą elementom pikselowym UI (ilustracje v3 nie powstają z siatek). Wartości `legend` = nazwy tokenów z `tokens.json` (litery z tabeli wyżej; `V v A a B b F f R r D` = `PALETTE` w `bundle.js` systemu, litery `G g W P K` sprawdź w bundlu przy pierwszej synchronizacji i ujednolić). Każdy wiersz tej samej długości, każda klatka tej samej liczby wierszy, klatki obok siebie w poziomie, `.` = przezroczyste.
