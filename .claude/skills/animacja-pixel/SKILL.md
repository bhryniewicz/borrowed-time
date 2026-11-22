---
name: animacja-pixel
description: "Proces animacji „Borrowed Time” w wersji v3 (taśmy z ilustracji paczki v3, filtr liniowy, Full HD) i utrzymywania animacji w systemie designu (grupa zasobów Animations + opisy w sekcjach) – zasady ruchu (spoczynek, praca Maszyn, akcja z hit_frame, obroty), opisy art/anim_v3/<rzecz>.json, taśmy PNG, podglądy i SpriteFrames narzędziem tools/art/anim_v3.py, warianty _reduced (pary v3 albo przemalowanie), „Ogranicz ruch”, wpisy w manifeście, publikacja do systemu designu (tools/art/anim_ds.py, nigdy jako komponent). Używaj przy każdej nowej lub zmienionej animacji Maszyny, postaci, karty, Koperty albo efektu."
---

# Animacja v3

Kanon: `docs/grafika/05_animacje.md` (katalog, DO ZROBIENIA), `docs/grafika/01_przeniesienie_do_godota.md` §7–§9, `docs/STYL_GRAFICZNY.md` §5. Od 09.11.2026 animacje w grze to **taśmy z paczki v3** (`/Users/bartoszhryniewicz/Downloads/borrowed-time-v3-game`, zmienna `BT_V3_ROOT`) – ilustracje, nie pixel art w 21 tokenach. Stare narzędzie i siatki liter: `tools/archiwum/anim_pixel.py`, `art/archiwum/anim_pixel/` – **nie uruchamiać**. Przy sprzeczności liczb wygrywa paczka v3 / system designu; rozjazd zgłoś Kustoszowi w `docs/KOLEJKA.md`.

## 1. Zasady ruchu

1. **Klatka 0 = stan bazowy** i musi czytać się sama – „Ogranicz ruch” na niej staje (pętle: klatka 0; akcje: stan końcowy + natychmiastowy `hit`). Akcja kończy się powrotem do niej.
2. **Jeden kadr na rzecz** = kadr klatki v3; stopy / dół płyty w tym samym pikselu. Nie skalujesz klatek pojedynczo – przycięcie i skala (`crop`, `resize`) są wspólne dla całej taśmy.
3. **Maszyny:** taśma `<rzecz>_work` = klatka 0 spoczynek (`machines_hd_b/<kod>Hd_idle.png`) + praca v3; animacje `idle` = `[0]`, `work` = `[1…n]` (pętla 4–8 fps), osobno `idle_pulse`. W manifeście `durations`/`hit_frame` liczone w taśmie (spoczynek = 1 tik, hit + 1).
4. **Akcja** (egzekucja, ocalenie, odsłonięcie): 12 fps, bez pętli; przygotowanie → uderzenie (**`hit_frame`**) → przytrzymanie → powrót. Czasy w `durations` (tiki), nigdy przez kopiowanie klatek.
5. **Obroty i pętle** tylko podmianą klatek v3; `_rev` / `dir = -1` = klatki wstecz. Bez tweenów, obrotu ani skalowania sprite'a w scenie.
6. **Hit-stop i wstrząs** (~0,08 s, ≤ 1 px) robi gra na `hit` – nie rysujesz drgań.
7. **Krew zawsze pełna (D270):** nie tworzysz wariantów `_reduced` ani plam `BloodStain`. (Historycznie: `<animacja>_reduced` z **tymi samymi klatkami, czasami, fps, pętlą i `hit_frame`** i tym samym kadrem. Źródło: para v3 (`*_reduced.png`); brak pary → przemalowanie (`deblood`, reguła G8: czerwień → brąz-szarość, `mode` `lift` na postaciach, `luma` na ciemnych tłach, `protect` dla oczu/światła); spoczynek Maszyny → `remap` (mapa kolorów pary work → work_reduced). Plamy to `BloodStain`, nie taśma.
8. Nie kopiuj znaków „Piły”.

## 2. Wygląd v3 w Godocie

- **Skala 1 + `display_scale`** (plik × `display_scale` = rozmiar na ekranie), **filtr liniowy** na węźle (`texture_filter = LINEAR`), nie Nearest. Integer scale i siatka ×2/×3 nie dotyczą ilustracji.
- **Przezroczystość i miękkie krawędzie dozwolone** (alfa z v3). PNG z `process/fix_alpha_border=true` (build to ustawia), `AtlasTexture.filter_clip = true` (filtr liniowy nie łapie sąsiedniej klatki).
- **Kolory spoza 21 tokenów są dozwolone w ilustracjach v3** – `anim_v3.py` nie sprawdza palety. Tokeny nadal obowiązują UI (Theme, panele, tekst) i podglądy.

## 3. Folder i nazwy

`<rzecz>` = folder `assets/anim/<rzecz>/` = plik `assets/anim/<rzecz>/<rzecz>.tres` = opis `art/anim_v3/<rzecz>.json`. Taśma `assets/anim/<rzecz>/<id>.png`, `id` = `<rzecz>_<animacja>` (Maszyny: `_work` niesie `idle` i `work`). Nazwy animacji w `.tres`: `idle`, `work`, `work_reduced`, `execute`, `execute_reduced`, `spare`, `glint_*`, `open`…; kolejność animacji w opisie = kolejność w `SpriteFrames`. Klatki spoza paczki v3 (poprawione ręcznie) kładziesz w `art/anim_v3/src/`.

## 4. Format opisu `art/anim_v3/<rzecz>.json`

```json
{
 "thing": "machine_rack", "filter_clip": true, "sub_order": "anims",
 "strips": [
  {"id": "machine_rack_work",
   "frames": [
    {"image": "v3:assets/Animations/machines_hd_b/rackHd_idle.png"},
    {"split": "v3:assets/Animations/machine_rack/machine_rack_work.png", "n": 6}
   ],
   "source": "assets/Animations/machines_hd_b/rackHd_idle.png + …", "gore": "full", "display_scale": 1}
 ],
 "animations": [
  {"name": "idle", "strip": "machine_rack_work", "frames": [0], "durations": [1], "fps": 6, "loop": false, "hit_frame": null},
  {"name": "work", "strip": "machine_rack_work", "frames": [1, 2, 3, 4, 5, 6], "durations": [1, 1, 1, 1, 1, 1], "fps": 6, "loop": true, "hit_frame": 3}
 ]
}
```

- Ścieżka `v3:<rel>` = paczka v3; inne – względem repo (`art/anim_v3/src/…`).
- **Segmenty** (`frames` taśmy, sklejane po kolei): `split` (taśma v3 → `n` klatek; `crop_w` = lewa część klatki, reszta musi być pusta), `image` / `images`, `remap` (`{"image", "work", "reduced", "n"}`), `deblood` (`{"deblood": <segment>, "mode", "protect", "feather"}`). Do każdego: `crop` [x0,y0,x1,y1] → `resize` [w,h] (LANCZOS) → `pad` [px,py]; `same_as` = klatka 0 musi równać się plikowi.
- `strips` w kolejności `ExtResource` 1…n; `sub_order` `anims` (domyślnie) albo `strips` (numeracja `AtlasTexture`, tylko dla małych diffów).
- `hit_frame` **od 0, w animacji** (nie w taśmie); `gore`: `full` / `reduced` / `none`; `source` trafia do manifestu jako `"v3: …"`; `display_scale`, `note` – opcjonalnie.

## 5. Narzędzia (zawsze `python3 -I`)

```
python3 -I tools/art/anim_v3.py build [rzecz…]        # taśmy (zapis tylko przy zmianie pikseli) + .png.import + <rzecz>.tres
python3 -I tools/art/anim_v3.py check [rzecz…] [--deep] # opis ↔ .tres ↔ taśma ↔ manifest, pary _reduced; --deep = piksele vs v3
python3 -I tools/art/anim_v3.py preview <rzecz> [anim…] # art/previews/<rzecz>_<anim>_sheet.png + .gif
python3 -I tools/art/anim_v3.py manifest <rzecz>…       # wpisy {"update": {id: …}} do manifestu
python3 -I tools/art/anim_ds.py files <rzecz>[:<anim>]…  # art/previews/<id>_ds.gif + <id>_ds_strip.png dla systemu
python3 -I tools/art/anim_ds.py apply <sekcja.md> <rzecz>:<anim>… [--part "<nagłówek>"] [--group "Kat"]
```

Proces: klatki v3 → opis JSON → `build` → **obejrzyj** `preview` (`_sheet.png` narzędziem Read; klatka uderzenia w czerwonej ramce) → `_reduced` → `check` zielone → `manifest` → wpisy. Nowa animacja: GIF i arkusz autorowi, `status: "ok"` dopiero po akceptacji. Nowy `.png` bez `.import`: uruchom Godota (`godot --headless --path . --quit-after 120`), potem ponownie `build` (ustawi `fix_alpha_border`).

**Manifest:** wpisy animacji (`category: "Animacje"`, `scale: 1`, `display_scale`, `filter: "linear"`, `frames`, `fps`, `loop`, `durations`, `hit_frame`, `gore`, `spriteframes`, `animations`, `status`, `source: "v3: …"`). Do scalenia przez Reżysera: pakiet `art/v3/manifest_<pakiet>.json` (`update`/`add`); `check` czyta `data/assets.json` nadpisany pakietami `art/v3/manifest_*.json`.

## 6. Godot

- `AnimatedSprite2D.sprite_frames` = `<rzecz>.tres`; `speed` = fps, `duration` = tiki; `texture_filter` liniowy.
- Krew: `play(anim if Settings.gore_full else anim + "_reduced")`.
- „Ogranicz ruch” (`Settings.reduce_motion`): pętle `stop()` + `frame = 0`; akcje → stan końcowy i natychmiastowy `hit`.
- `hit_frame` w `metadata/hit_frame` (`{animacja: klatka}`); `frame_changed` → zdarzenie gry. Sygnał pisze mechanik – brakujący zamawiasz w `docs/KOLEJKA.md`.

## 7. System designu – animacje

Link: https://claude.ai/artifact/DESBMqaefapz9UQQwYWv1K (rejestr `docs/grafika/DESIGN_SYSTEM.md`). Format plików opisuje `SKILL.md` systemu (odczyt z `path: "SKILL.md"`) – nadrzędny w sprawach formatu.

| Część systemu | Co | Kto |
| --- | --- | --- |
| Components | wszystko **statycznie** (klatka 0) | grafik |
| grupa zasobów **Animations** (`project/assets/Animations/<folder>/`) | para na animację: GIF podglądu (tło `panel`) + taśma PNG; README z jednym zdaniem na folder | **Ty** |
| opisy animacji w sekcjach: **Maszyny** (`02-Pulapki.md`), **Pomocnicy** (`03-Pomocnicy.md`), **Koperty i karty** (`04-Koperty-i-karty.md`), **Ekrany · Perki w grze** (zębatki) | tabela i taśma klatek przy danej rzeczy | **Ty** – tylko części o ruchu |

Animacji nigdy nie dodajesz jako komponentu i nie zmieniasz komponentów, `bundle.js`, `index.d.ts` ani ekranów. Mechanika nie trafia do systemu.

### Synchronizacja – po każdej nowej lub zmienionej animacji, w tej samej sesji

1. `python3 tools/art/ds_sync.py status --scope anim` (zakres: `art/anim_v3/`, `assets/anim/`).
2. `anim_ds.py files <rzecz>:<anim> …` → **obejrzyj** `art/previews/<id>_ds_strip.png`.
3. Odczyt plików jednym wywołaniem (`paths`): `project/design-system.json`, sekcja, `project/assets/Animations/README.md`; kopia sekcji do scratchpadu. **Przed publikacją jeden odczyt całego artefaktu (`action: "read"` tylko z `url`).**
4. `anim_ds.py apply <dir>/project/<sekcja>.md <rzecz>:<anim>… --part "<nagłówek rzeczy>"` – podmienia wpis albo dopisuje na końcu części; > 180 KB → przenieś część do `<sekcja>-<rzecz>.md` z jednym zdaniem odsyłającym.
5. Zasoby: `Artifact` `publish` z `url`, `asset: true`, `file_paths` (GIF + PNG); w indeksie `assetGroups.Animations.files` rekordy `<folder>/<id>.gif` i `.png` (`name`, `blob`, `size`, `type`) parami w `order`. Starych blobów nie usuwasz.
6. Jedna publikacja: `root` = `<dir>`, `files` = zmienione sekcje (+ README), `file_path` = indeks odczytany tuż przed publikacją, `lastChange` = `{"by": "Barti", "at": <teraz>, "via": "Claude Code · animator", "note": "…"}`.
7. `python3 tools/art/ds_sync.py snapshot --scope anim --note "<co>"`; nowe liczby klatek/fps w `05_animacje.md` – prośba do grafika.

Odrzucenie publikacji → ponowny odczyt, `apply` na świeżej kopii, jedna publikacja; drugie odrzucenie → autor. Bez prośby autora niczego nie usuwasz.

## 8. Raport

Tabela: animacja, kadr, klatki, fps, pętla, `hit_frame`, warianty krwi, pliki. Pod tabelą: podglądy (`art/previews/…_sheet.png`, `.gif`), wynik `check`, wpisy manifestu, zmiany w systemie designu, prośby do kolejki (sygnał – mechanik, klatki/sprite – grafik, narzędzia – Reżyser), pytania o ruch do autora.
