---
name: animacja-pixel
description: "Proces tworzenia animacji pixel art do „Borrowed Time” (Full HD, paleta 17 tokenów) i utrzymywania animacji w systemie designu (grupa zasobów Animations + opisy w sekcjach) – zasady ruchu (spoczynek, praca Maszyn, akcja z hit_frame, zębatki), format źródeł art/anim/<rzecz>/<id>.json, taśmy PNG, GIF-y i SpriteFrames narzędziem tools/art/anim.py, warianty _reduced, „Ogranicz ruch”, wpisy w data/assets.json, publikacja do systemu designu (tools/art/anim_ds.py, nigdy jako komponent). Używaj przy każdej nowej lub zmienionej animacji Maszyny, postaci, karty, Koperty albo efektu."
---

# Animacja pixel art

Kanon: `docs/grafika/05_animacje.md` (katalog, format, DO ZROBIENIA), `docs/grafika/01_przeniesienie_do_godota.md` §7–§9, `docs/STYL_GRAFICZNY.md` §1, §2, §5. Przy sprzeczności liczb wygrywa taśma z systemu designu; rozjazd zgłoś Kustoszowi w `docs/KOLEJKA.md`.

## 1. Zasady ruchu

1. **Poza bazowa najpierw.** Klatka 0 = spoczynek / stan bazowy ze sprite'a z systemu designu; akcja kończy się powrotem do niej. Klatka 0 musi czytać się sama – „Ogranicz ruch” na niej staje.
2. **Jeden kadr na rzecz**, stopy (dół płyty) w tym samym pikselu. Większy zamach → większy kadr dla wszystkich animacji tej rzeczy.
3. **Spoczynek postaci:** 6 kl. · 6 fps · pętla, oddech 1 px (dół stoi), mrugnięcie najwyżej raz.
4. **Maszyny (seria B, 48×48):** spoczynek = 1 klatka, nieruchomo (pusta Maszyna). Praca = ofiara w środku, pętla 6–12 kl. · 4–8 fps. Taśma `<kod>Hd_strip.png`: klatka 0 = spoczynek, 1…n = praca. Wynik (zgon/wyjście/los) – osobne krótkie sekwencje 4–6 kl. · 8 fps.
5. **Akcja** (egzekucja, ocalenie): 12 fps, bez pętli. Przygotowanie (dłużej) → cięcie 1 klatka ze smugą `bone-shade` → **`hit_frame`** → przytrzymanie 2–4 tiki → powrót. Czasy w `durations` (tiki), nie przez kopiowanie klatek.
6. **Zębatki i obroty:** tylko klatkami, ząb przesuwa się o **ćwierć zęba na klatkę**; `dir = -1` = kolejność wsteczna. Obroty dużych rzeczy skokami 90° (4 klatki na obrót).
7. **Czytelność w skali 1:** obrys 1 px `void` (ofiara w Maszynie ma własny), krawędzie przy osiach, bez interpolacji, obrotu bitmapy, rozmyć, półprzezroczystości. Dither zamiast alfy.
8. **Krew:** rozprysk (`alarm`/`blood`) tylko w klatce uderzenia i przytrzymania; plamy na podłodze to `BloodStain`, nie taśma. Każda krwawa animacja ma `<animacja>_reduced` (Maszyny `work_reduced`) – ten sam ruch, czasy i `hit_frame`.
9. **Zieleń** (`grace`, `grace-dark`) tylko łaska i substancje (promień Spowiednika, kwas, gaz, prąd, kroplówka). `alarm` tylko zagrożenie i błysk.
10. **Efekty silnika, nie pikseli:** hit-stop ~0,08 s i wstrząs ≤ 1 px robi gra na `hit`. Nie kopiuj znaków „Piły”.

## 2. Skale i kadry (rysujesz w skali 1)

| Rzecz | Kadr | W grze | Folder `assets/anim/` | Kopia z systemu |
| --- | --- | --- | --- | --- |
| Maszyny HD (12) | 48×48, zaczep (24, 45) | ×2 | `machines/` | `Animations/machines_hd_b/` |
| Kat HD (sprite 32×48) | 53×74, stopy (26, 73) | ×2 | `executioner/` | `executioner_hd/` |
| Spowiednik HD (32×48) | 26×64, stopy (13, 63) | ×2 | `confessor/` | `confessor_hd/` |
| Karty / efekty kart | 120×172 / 144×196, ilustracja 108×72 | ×2 | `cards/` | `cards_hd/`, atlasy `Cards/hd/` |
| Koperty | 66×46 / 66×90 | ×3 | `cards/` | `cards_hd/` |
| Świat (ofiary, Zsyp, Zaplecze) | 24×36, 36×52, 48×48 | ×3 | `<rzecz>/` | `Characters/`, `Backroom/` |
| Zębatki, węzły, napęd | 16/24/32/48, 24, 40 | ×3 | `machine/` | `machine/` |

Liczby klatek, fps i `hit_frame` każdej istniejącej animacji: `05_animacje.md` §2–§11. Istniejące taśmy są **robocze** – importujesz je jako punkt startu, potem poprawiasz klatki.

## 3. Litery palety (17 tokenów)

`V` void, `v` void-2, `A` panel, `w` wall-seam, `p` pause-stripe, `a` ash-light, `B` bone, `b` bone-shade, `F` flesh, `f` flesh-dark, `R` alarm, `r` blood, `D` scab, `G` grace, `g` grace-dark, `K` ink, `.` przezroczyste. `bulb-glow` (półprzezroczysty) nie wchodzi do klatek. Litery krwi: `R`, `r`, `D`. Źródło mapowania: `art/palette.json` → `letters` (generuje grafik z `docs/grafika/tokens.json`); nie wpisuj hexów ręcznie.

## 4. Format źródła

`art/anim/<rzecz>/<id>.json`, id `<rzecz>_<animacja>` (np. `executioner_execute`, `machines_sandCage_work`). `<rzecz>` = pole `character` = folder w `assets/anim/` i w grupie Animations.

```json
{
  "id": "executioner_execute", "character": "executioner", "animation": "execute",
  "out": "assets/anim/executioner/executioner_execute.png",
  "fps": 12, "loop": false,
  "durations": [2, 2, 1, 1, 1, 1, 2, 2, 1, 1],
  "hit_frame": 4,
  "gore": "full",
  "frames": [["...53 znaki...", "..."], ["klatka 2"]],
  "title": "Execute",
  "note": "1–2 przysiad, 3–4 wzniesienie, 5 cięcie, 6 uderzenie, 7–8 przytrzymanie, 9–10 powrót."
}
```

`hit_frame` w JSON-ie i `data/assets.json` liczony **od 0** (= indeks klatki w Godocie); tabele w `05_animacje.md` liczą od 1, więc „hit 5” → `4`. Klatki ręcznie albo skryptem `art/anim/<rzecz>/_gen.py` (pozy z części sprite'a; poprawka = zmiana liczby i ponowne uruchomienie).

## 5. Narzędzia

```
python3 tools/art/anim.py build art/anim/<rzecz>/<id>.json   # taśma PNG + art/previews/<id>.gif + <id>_sheet.png
python3 tools/art/anim.py tres <rzecz>                        # assets/anim/<rzecz>/<rzecz>.tres (SpriteFrames, wszystkie animacje)
python3 tools/art/anim.py check                               # walidacja źródeł (paleta, klatki, krew w _reduced)
python3 tools/art/anim_ds.py files <json>...                  # art/previews/<id>_ds.gif + <id>_ds_strip.png dla systemu
python3 tools/art/anim_ds.py apply <plik sekcji.md> <json>... [--part "<nagłówek>"] [--group "Kat"]   # wpis animacji w sekcji
```

**Zawsze obejrzyj** `art/previews/<id>_sheet.png` narzędziem Read (klatka uderzenia w czerwonej ramce) i popraw, aż sylwetka czyta się w każdej klatce, narzędzie jest widoczne, ruch ma przygotowanie i powrót, a kadr niczego nie ucina. GIF jest dla autora.

### Do zmiany w narzędziach w M0 (zmiany w `tools/` robi Reżyser za zgodą autora – zgłoś w `docs/KOLEJKA.md`)

1. **Paleta 17 tokenów:** `anim.py` `DEFAULT` ma 11 liter – dodać `w p G g K` (litery z §3); `art/palette.json` ma mieć `letters` dla wszystkich 16 kolorów nieprzezroczystych; `check` odrzuca `bulb-glow` i kolory spoza tokenów.
2. **Import taśm PNG → JSON:** `anim.py import <strip.png> --frame W H --id … --fps …` (PNG z systemu → litery), bo istniejące animacje są taśmami, nie siatkami.
3. **Taśmy Maszyn:** jedna taśma → dwie animacje `idle` (klatka 0) i `work` (1…n) – pole np. `"split": {"idle": [0, 0], "work": [1, n]}` w `tres`.
4. **Metadane:** `tres` dopisuje `hit_frame` do meta animacji; `build` dopisuje/aktualizuje wpis w **`data/assets.json`** zamiast `art/manifest.json` (także w `ds_sync.py`: lista skanowanych plików i kategorie).
5. **Podglądy:** GIF na tle `panel`, skala wg rzeczy (Maszyny ×3, postacie i karty ×2, zębatki ×5–×9), start od spoczynku 0,5 s.
6. ~~**`anim_ds.py apply`:** parametr pliku sekcji i nagłówka części~~ – zrobione (Q-020): pierwszy argument = dowolny plik sekcji, `--part "<tekst nagłówka>"` = część (`##`/`###`), na której końcu dopisuje wpis.

Sprawdzenie pipeline'u (M0): taśmy `docs/grafika/assets/Animations/machine/*.png` → `art/anim/machine/*.json` (import) → `assets/anim/machine/machine.tres` (8 animacji: `gear_16_flesh`, `gear_16_ash`, `gear_24_ash`, `gear_32_panel`, `gear_48_panel`, `node_owned`, `node_next`, `hub`; fps z `05_animacje.md` §8) → `scenes/game/anim_probe.tscn` ×3; format opisany w `docs/grafika/animacje.md`.

## 6. Godot

- `assets/anim/<rzecz>/<rzecz>.tres` → `AnimatedSprite2D.sprite_frames`; `speed` = fps, `duration` = tiki, klatki jako `AtlasTexture` `Rect2(i*w, 0, w, h)`; nazwy animacji = pole `animation` (`idle`, `work`, `work_reduced`, `execute`, `execute_reduced`, `spare`, `spin`, `open`…).
- Krew: `play(anim if Settings.gore_full else anim + "_reduced")` – wariant istnieje zawsze, gdy animacja ma krew.
- „Ogranicz ruch” (`Settings.reduce_motion`): pętle `stop()` + `frame = 0`; akcje → stan końcowy i natychmiastowy `hit`; hit-stop i wstrząs wyłączone.
- `hit_frame`: `frame_changed` → zdarzenie gry. Sygnał i reakcję pisze mechanik – brakujący zamawiasz w `docs/KOLEJKA.md`.
- Wpis w **`data/assets.json`** (plik grafika, wpisy animacji Twoje): `{"id": "<id>", "file": "assets/anim/<rzecz>/<id>.png", "category": "Animacje", "size": [w, h], "frames": n, "fps": …, "loop": …, "hit_frame": …, "gore": "full|reduced", "status": "placeholder", "source": "art/anim/<rzecz>/<id>.json"}`. Po akceptacji autora `status: "ok"`.

## 7. System designu – animacje

Link: https://claude.ai/artifact/DESBMqaefapz9UQQwYWv1K (rejestr `docs/grafika/DESIGN_SYSTEM.md`). Format plików opisuje `SKILL.md` systemu (odczyt z `path: "SKILL.md"`) – nadrzędny w sprawach formatu.

| Część systemu | Co | Kto |
| --- | --- | --- |
| Components | wszystko **statycznie** (klatka 0) | grafik |
| grupa zasobów **Animations** (`project/assets/Animations/<folder>/`) | para na animację: GIF podglądu (tło `panel`, powiększony) + taśma PNG skala 1; README z jednym zdaniem na folder | **Ty** |
| opisy animacji w sekcjach: **Maszyny** (`02-Pulapki.md` – plik ma starą nazwę, sekcja nazywa się „Maszyny”), **Pomocnicy** (`03-Pomocnicy.md`), **Koperty i karty** (`04-Koperty-i-karty.md`), **Ekrany · Perki w grze** (zębatki) | tabela i taśma klatek przy danej rzeczy | **Ty** – tylko części o ruchu; reszta sekcji należy do grafika |

Osobnej sekcji `Animacje.md` obecnie nie ma (stan 31.10). Animacji nigdy nie dodajesz jako komponentu i nie zmieniasz komponentów, `bundle.js`, `index.d.ts` ani ekranów. Ruchomy podgląd komponentu → prośba do grafika.

### Synchronizacja – po każdej nowej lub zmienionej animacji, w tej samej sesji

1. `python3 tools/art/ds_sync.py status --scope anim`.
2. `python3 tools/art/anim_ds.py files art/anim/<rzecz>/<id>.json …` → `art/previews/<id>_ds.gif` + taśma `assets/anim/<rzecz>/<id>.png`. **Obejrzyj** `art/previews/<id>_ds_strip.png`.
3. Odczyt plików jednym wywołaniem (`paths`): `project/design-system.json`, sekcja, której dotyczy zmiana, `project/assets/Animations/README.md`; kopia sekcji do scratchpadu `<dir>/project/<sekcja>.md`. **Przed publikacją jeden odczyt całego artefaktu (`action: "read"` tylko z `url`, bez `path`/`paths`)** – bez niego publikacja zostanie odrzucona.
4. `anim_ds.py apply <dir>/project/<sekcja>.md <json>… --part "<nagłówek rzeczy>"` (np. `02-Pulapki.md --part "Wyrok"`, `03-Pomocnicy.md --part "Kat"`) – podmienia istniejący wpis animacji w całym pliku albo dopisuje go na końcu części, której nagłówek `##`/`###` zawiera ten tekst (brak nagłówka → błąd, nic nie zapisuje). Bez `--part` – część „## … `<rzecz>/`” albo nowa przed „## Dodawanie animacji”/na końcu pliku. Ostrzeżenie o rozmiarze (> 180 KB) → przenieś część do nowej sekcji `<sekcja>-<rzecz>.md` z jednym zdaniem odsyłającym.
5. Zasoby: `Artifact` `publish` z `url`, `asset: true`, `file_paths` (GIF + PNG). W indeksie `assetGroups.Animations.files` dopisz/podmień rekordy `<folder>/<id>.gif` i `<folder>/<id>.png` (`name` = klucz, `blob` = id z wyniku, `size`, `type`) i klucze parami w `order`. Nowy folder → jedno zdanie w README grupy. Starych blobów nie usuwasz.
6. Jedna publikacja: `root` = `<dir>`, `files` = zmienione sekcje (+ README), `file_path` = indeks odczytany ponownie tuż przed publikacją, zmienione tylko rekordy Animations i `lastChange` = `{"by": "Barti", "at": <teraz>, "via": "Claude Code · animator", "note": "…"}`.
7. `python3 tools/art/ds_sync.py snapshot --scope anim --note "<co>"` i aktualizacja `docs/grafika/05_animacje.md` przez prośbę do grafika (plik jego) – nowe liczby klatek/fps.

Odrzucenie, bo ktoś zapisał w międzyczasie → ponowny odczyt, ponowne `apply` na świeżej kopii, jedna publikacja; drugie odrzucenie → zgłoś autorowi. Bez prośby autora niczego nie usuwasz.

## 8. Raport

Tabela: animacja, kadr, klatki, fps, pętla, `hit_frame`, warianty krwi, pliki. Pod tabelą: ścieżki podglądów (`art/previews/…_sheet.png`, `.gif`), wpisy w `data/assets.json`, zmiany w systemie designu (zasoby `Animations/<folder>/`, wpisy w sekcjach), prośby do kolejki (sygnał dla mechanika, sprite dla grafika, zmiany narzędzi dla Reżysera), pytania o styl ruchu do autora.
