---
name: pixel-art
description: "Przewodnik pixel artu „Borrowed Time” – paleta 11 kolorów (D-003), zasady twarde ze STYL §3 (kontur 1 px VOID, ALARM tylko zagrożenie, piasek zawsze SAND, bez gradientów/AA), rozmiary sprite'ów z planszy, krew i tryb ograniczony, animacje, oraz workflow sprite'ów z siatki (tools/art/grid_to_png.py) z oglądaniem podglądu. Używaj przy każdej nowej lub poprawianej grafice."
---

# Pixel art

Źródło prawdy: `docs/STYL_GRAFICZNY.md` (§2 paleta, §3 zasady, §6 sprite'y, §7 elementy, §9 animacje) i plansze `design/styl/plansza/01–05`. Ten skill to skrót roboczy.

## Paleta (D-003) – tylko te kolory

| Nazwa w `art/palette.json` | Stała `Pal` | Hex | Rola |
| --- | --- | --- | --- |
| `void` | `VOID` | `#1b1a1d` | tło, **kontur 1 px każdego sprite'a**, twardy cień |
| `void_2` | `VOID_2` | `#24232a` | wnętrza paneli, sloty, aktywna zakładka |
| `ash` | `ASH` | `#353441` | panele, ściany piwnicy |
| `ash_light` | `ASH_LIGHT` | `#4b4a5a` | metal pułapek, ramka Common, tekst nieaktywny |
| `bone` | `BONE` | `#f3d8d8` | tekst główny, światło żarówki, maski ofiar |
| `bone_shade` | `BONE_SHADE` | `#d8b5b5` | cień kości/skóry, ramka Epic |
| `sand` | `SAND` | `#b18b8b` | **piasek = czas**, tekst drugorzędny, rdza, kurz |
| `flesh_dark` | `FLESH_DARK` | `#8a6a6c` | ramka Uncommon, etykiety, wyłączone |
| `alarm` | `ALARM` | `#ef1a1a` | **tylko zagrożenie**: alarm < 30 s, śmiertelne szanse, klątwy, Legendary |
| `blood` | `BLOOD` | `#ac1717` | rozlana krew, przyciski kosztu |
| `scab` | `SCAB` | `#6e1719` | zakrzepła krew, tło Klątwy/Paktu i części Legendary |

Bez półprzezroczystości (alfa 0 albo 255). `#000` wyłącznie w Theme na cienie paneli UI – nie w sprite'ach. Harness (`grafika`) sprawdza każdy PNG. Rampa za krótka → najpierw dithering 2 kolorów; nowy kolor tylko przez propozycję w `docs/DECYZJE.md` i zgodę autora.

## Zasady twarde (STYL §3)

1. **ALARM tylko dla zagrożenia.** Krew rozlana = BLOOD i SCAB, nigdy ALARM.
2. **Piasek zawsze SAND.** W alarmie piasek w klepsydrze → ALARM (sprite `hourglassAlarm`).
3. **Kontur 1 px VOID** na każdym sprite'cie; linie wewnętrzne kolorem ciemniejszym od wypełnienia.
4. **Bez gradientów, zaokrągleń, antyaliasingu.** Wzory (paski, kratka) pikselowo – tekstura albo shader z kwantyzacją.
5. **Twardy cień** pod panelami i kartami: 2 px w prawo-dół w 640×360.
6. **Plamy krwi zostają** do końca życia: warstwa `Decals`, `stain1–3`, losowy obrót 0/90/180/270° i odbicie.
7. **Gore wprost, ale w pikselach**; tryb ograniczony – bez plam i rozprysków, śmierć kończy się wyciemnieniem.
8. **Nie kopiujemy „Piły”** (lalka na rowerku, maska świni, „I want to play a game”).

## Rozmiary (1 px sprite'a = 1 px gry, 640×360)

| Element | Rozmiar | Źródło |
| --- | --- | --- |
| Portret demona | 20×20, wyświetlany ×2 | `board/demon` |
| Klepsydra HUD | 14×21 (+ alarm), ×2 w HUD | `board/hourglass*` |
| Ikony zasobów (Dusze, Krew, Blizny, Lata) | 8–10 px | `board/soul`, `blood`, `scar`, `years` |
| Części | 10–12 px w ramce rzadkości (`Pal.PART_FRAME`) | `board/spring`… |
| Ofiary | 16×18 (twarz/maska/worek) | `board/victim*` |
| Pomocnicy | 17×15, 16×14 | `board/kat`, `confessor` |
| Pułapki | ~15–17 × 7–16 (czyste/użyte) | `board/pendulum*`, `trapdoor*`, `scale`, `drum` |
| Plamy krwi | 8–10 px | `board/stain1–3` |
| Ikona perka | 16×16 | `assets/sprites/icons/` |
| Gniazdo (okno pułapki) | ok. 100×86 w panelu 112×128 | plansza 06 |

Nowe sprite'y: wymiary podobne do istniejących z tej samej kategorii (STYL §6).

## Styl

- **Kształt przed detalem:** test sylwetki – wypełnij jednym kolorem; nadal ma być wiadomo, co to jest.
- **Światło:** żarówka u góry; góra obiektów jaśniejsza (BONE/BONE_SHADE/SAND), dół w ASH/VOID.
- **Ofiary:** ludzkie sylwetki, twarze zakryte maską lub workiem (P-003).
- **Tekst w grafice:** nie – napisy robi UI fontem (tłumaczenia).
- Dithering oszczędnie: tylko duże przejścia.

## Krew i tryb ograniczony (D-004)

- Element krwi = **osobny sprite/warstwa**, nigdy wtopiony w postać czy pułapkę (wyjątek: istniejące `*Used` z planszy – przy `blood_full == false` pokazujemy wersję czystą).
- Przy `Settings.blood_full == false`: brak plam, rozprysków i cząsteczek krwi; animacja śmierci kończy się wyciemnieniem (STYL §3.7).
- Nowe warianty: `<id>_gore.png` + `<id>_gore_reduced.png` (ciemna plama BLOOD/SCAB, bez fragmentów ciała), oba w manifeście.

## Animacje

Tempo i lista z STYL §9. Klatki w PNG poziomo, każda tej samej wielkości; manifest podaje `size` klatki i `frames`. Shake tylko o całe piksele; respektuj `Settings.reduce_motion`.

## Workflow

1. **Brief elementu:** co, rozmiar, stany/animacje, tło, wariant gore? Najpierw obejrzyj odpowiednią planszę (Read).
2. **Miniatury:** 2–3 wersje `art/src/<id>_v1.json`… → `python3 tools/art/grid_to_png.py art/src/<id>_v1.json --preview 8`.
3. **Obejrzyj podglądy** (`art/previews/<id>_v1_x8.png`) narzędziem Read: sylwetka, czytelność w 1×, kontur, zgodność z planszą.
4. **Dopracuj** jedną → `art/src/<id>.json` z `out` w `assets/sprites/<kategoria>/<id>.png`.
5. **Manifest:** wpis w `art/manifest.json` (`status: placeholder`, `source` = plik siatki).
6. **Harness:** `python3 tools/harness/harness.py grafika`.
7. **Do autora:** podgląd; po akceptacji `status: final`. Pliki Aseprite: `art/aseprite/`, eksport PNG nadpisuje plik w `assets/`.

## Format siatki

```json
{
  "id": "icon_perk_zapas_piasku",
  "out": "assets/sprites/icons/icon_perk_zapas_piasku.png",
  "legend": {".": null, "V": "void", "A": "ash", "S": "sand", "B": "bone", "R": "blood"},
  "frames": [["................", "...16 znaków..."], ["klatka 2…"]]
}
```
Każdy wiersz tej samej długości; każda klatka tej samej liczby wierszy; `.` = przezroczyste; nazwy kolorów z tabeli wyżej.
