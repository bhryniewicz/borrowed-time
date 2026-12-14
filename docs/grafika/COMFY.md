# COMFY – jak generujemy grafiki (stan 08.12.2026)

> Czytaj na starcie każdej sesji, która ma coś generować. Kanon stylu: `BIBLIA.md`, `BIBLIA_TLA.md`, `BIBLIA_POSTACIE.md`, `PALETA.md` (D271, D272). Ten plik mówi **jak** – co jest gotowe, gdzie leży i jak pracujemy z autorem.

## Zasady pracy z autorem (ważne)

- **Wszystko robi ComfyUI.** Żadnych własnych skryptów Pythona do tworzenia/obróbki obrazów.
- **Po jednej sztuce, potem ocena autora.** Nie puszczaj dużych kolejek bez akceptacji. Gdy autor napisze „stop” – natychmiast czyść kolejkę (`POST /api/queue {"clear":true}` + `/api/interrupt`).
- **Nie zmieniaj zatwierdzonych ustawień** (niżej) – zmieniasz tylko źródło i TEMAT.
- Wyniki pokazuj z dokładną nazwą pliku w `~/ComfyUI-Shared/output/bt/`.

## Praca z czatu (CLI) – tak autor chce pracować

Autor pisze w Claude Code np. „zrób ikonę świecy”, „przerób ilustrację garnet”. Claude:
1. bierze gotowy zestaw API z `art/bible/comfy/api/` (nie buduje od zera):
   - `ikona_z_obrazu.json` – ikona z istniejącej grafiki; zmień węzeł `3` (`image`), `5`/`7` (bok kwadratu = dłuższy bok + 12), `6`/`8` (x,y = środek), TEMAT w `11`, `filename_prefix` w `26`;
   - `ikona_z_opisu.json` – ikona z samego opisu; zmień przedmiot w `50` (krok 1), TEMAT w `11`, `seed` w `53`, `filename_prefix` w `26`;
   - `ilustracja.json` – ilustracja karty z wzorca; zmień `image` w `6` (`bt_wzor_przedmiot_*.png`), rozmiar w `7` (dłuższy bok 512, wielokrotność 8), TEMAT na końcu `9`, `denoise` w `11` (0.4; złożone sceny 0.3), `filename_prefix` w `13`;
2. kopiuje źródło do `~/ComfyUI-Shared/input/` (nazwa `bt_*.png`), wysyła zestaw do `POST http://127.0.0.1:8188/prompt` (albo `run_workflow` z comfy-mcp), czeka, aż kolejka się opróżni;
3. ogląda wynik (`~/ComfyUI-Shared/output/bt/<prefix>_0000N_.png`) i pokazuje autorowi nazwę pliku + krótką ocenę; **1 sztuka, potem decyzja autora**.

Zmiana zatwierdzonych ustawień tylko na wyraźną prośbę autora – wtedy zaktualizuj też zestaw w `art/bible/comfy/api/` i ten plik.

## Instalacja (Comfy Desktop na Macu autora)

| Co | Gdzie |
| --- | --- |
| Serwer | `http://127.0.0.1:8188` (aplikacja Comfy Desktop; autor woli kiedyś serwer w przeglądarce – do zrobienia) |
| Wejścia / wyniki | `~/ComfyUI-Shared/input/`, `~/ComfyUI-Shared/output/bt/` |
| Modele | `~/ComfyUI-Shared/models/` (Desktop) + `~/ComfyUI-Installs/ComfyUI/ComfyUI/models/` |
| Model bazowy | `sd_xl_base_1.0.safetensors` |
| LoRA | `pixel-art-xl.safetensors` (styl pikseli; potem nasze `bt_*`) |
| IPAdapter | `ip-adapter-plus_sdxl_vit-h.safetensors` (dowiązanie w `~/ComfyUI-Shared/models/ipadapter/`) + `CLIP-ViT-H-14-laion2B-s32B-b79K.safetensors` |
| Usuwanie tła | `birefnet.safetensors` (`models/background_removal`) |
| Dodatki | `ComfyUI_IPAdapter_plus`, `ComfyUI-PixelArt-Detector` (konwerter palety) |
| Palety (konwerter) | `custom_nodes/ComfyUI-PixelArt-Detector/palettes/1x/borrowed-time-*.png` – **pliki muszą być w trybie „P”** (inaczej konwerter bierze kolory webowe). Kopie: `art/bible/comfy/palety/` |
| Układy (workflows) | `~/ComfyUI-Installs/ComfyUI/ComfyUI/user/default/workflows/BT - *.json`; kopie: `art/bible/comfy/workflows/` (po zmianie w Comfy – skopiuj tutaj) |

Uwaga: otwarta karta w Comfy potrafi nadpisać plik układu starą wersją – przed zmianą pliku poproś autora o zamknięcie karty.

## Zatwierdzone modele (układy)

### BT - ikony (z obrazu) – ZATWIERDZONE
Wzorzec: `art/bible/wzorce/ikony/ikona_crown_v3_paleta34_00001_.png`; gotowe: korona, kaptur, młot, zwój, zębatka, czaszka (`output/bt/ikona_*_v3_paleta34_00001_.png`), kolba alembiku (`ikona_alembic_kolba_v2_00001_.png`).

Kroki: źródło z przezroczystością (ikona ~85 px) → kwadrat na tle `void` → 512 → przerysowanie SDXL + LoRA pixel-art **1.0**, **denoise 0.2**, cfg 5, 25 kroków → siatka **128** → 256 → **paleta ikon 5 kolorów** (`borrowed-time-ikony-1x.png`: `#24232a #2c2b37 #353441 #3e3c47 #4b4a5a`) → alfa ze źródła (próg 0.5, czyszczenie ±2) → PNG 256 z przezroczystością.

Źródło kolorowe (np. grafika z Zaplecza) najpierw do szarości (kanał zielony) i **zmniejsz do ~90 px** – inaczej wynik jest za szczegółowy i w złych kolorach.

### BT - ikony z opisu – DZIAŁA (do dopracowania)
Krok 1: szkic z opisu (SDXL bez LoRA, „strict side view… heavy chunky simple shapes, dark iron and stone…”) → szarość → **zmniejsz do 90 px** → krok 2 = ustawienia `BT - ikony`. Słabość: szkic bywa zestawem kilku przedmiotów – wtedy wytnij jeden (ImageCrop + CropMask) i przepuść przez `BT - ikony`.

### BT - ilustracje (ilustracje kart) – ZATWIERDZONE
Wzorzec stylu: `art/bible/wzorce/przedmioty/przedmiot_candour_surowy_00003_.png` („brudny, malowany”). IPAdapter ze wszystkich wzorców `wzorce/przedmioty/` (siła 0.5), LoRA pixel-art **0.4**, **denoise 0.4** (złożone sceny 0.3), 1 sztuka, ~512 px, kolory jak we wzorcu (bez kroku palety). Charakter: `BIBLIA_POSTACIE.md` „Ilustracje kart – charakter i styl”.

### Jeszcze niezatwierdzone
`BT - tla`, `BT - postacie`, `BT - UI` – tylko z opisu, bez IPAdapter; testy dały słabe wyniki. Przedmioty (inne niż ilustracje) – osobne podejście później.

## Trening LoRA na tym Macu (pomiar 08.12.2026)

- SDXL LoRA **mieści się tylko z wymianą na dysk** (~23 GB swapu): `rank` 8, `offloading` wł., `quantized_backward` wł., `gradient_checkpointing` wł., 512×512, bf16, batch 1.
- **~5,3 min na krok.** 180 kroków ≈ 16 h – puszczać na noc; Comfy w tym czasie nic innego nie liczy.
- Przerwanie: węzeł treningu ignoruje pojedynczy `/api/interrupt` – wysłać kilka razy co 5 s.
- Pilnuj swapu (`sysctl vm.swapusage`); przy > 60 GB przerwać.
- Zestaw: `~/ComfyUI-Shared/input/bt_lora_ilustracje/` (37 obrazów + `.txt`, słowo `btillu`); układ API: `art/bible/comfy/api/trening_ilustracje.json`. Wynik: `~/ComfyUI-Shared/output/loras/bt_ilustracje_*.safetensors` → skopiować do `~/ComfyUI-Shared/models/loras/`.
- Pierwszy pełny trening `bt_ilustracje`: start 08.12.2026 21:34, 180 kroków, lr 0.0005.

## Następne kroki
1. Trening LoRA `bt_glify` / `bt_ilustracje` w ComfyUI (węzły `model/training`) na zaakceptowanych wynikach – `RENDER_PIPELINE.md` §3.
2. Serwer ComfyUI w przeglądarce zamiast aplikacji (prośba autora).
