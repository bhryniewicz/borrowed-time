# RENDER PIPELINE – ComfyUI: generowanie i trening na biblii

> **Jak generować w praktyce (ustawienia, układy, zasady pracy):** `docs/grafika/COMFY.md`.

> **Paleta (D272):** wyłącznie 34 kolory z `docs/grafika/PALETA.md` (+ `bulb-glow`) – innych kolorów w projekcie nie ma.

> **Status:** obowiązuje od 08.12.2026 (D271). Decyzja autora: **wszystko robi ComfyUI** – generuje obrazy z opisu albo z obrazu, który mu damy, i **trenuje się** na naszych wzorcach i opisach. Biblie (`BIBLIA.md`, `BIBLIA_TLA.md`, `BIBLIA_POSTACIE.md`, ten plik, `UI_STYLE_GUIDE.md`) są danymi dla ComfyUI: prompty do generowania i captions do treningu. Żadnych własnych skryptów obróbki. Liczby (kroki, rank, rozdzielczości) są **robocze**.
>
> Zasada nadrzędna: **„Czy gracz uwierzy, że to zrobił ten sam artysta?”** Najwyższy wzorzec: `art/bible/wzorce/tla/ekran_gry_wzorzec.png`.

## 1. Gdzie co jest

| Co | Ścieżka |
| --- | --- |
| Wzorce (dane treningowe) | `art/bible/wzorce/{postacie,przedmioty,ilustracje_kart,tla}/` |
| Układy ComfyUI | `~/ComfyUI-Installs/ComfyUI/ComfyUI/user/default/workflows/` (w ComfyUI: lewy pasek → **Workflows**) |
| Wejścia ComfyUI (obrazy do img2img, zestawy do treningu) | `~/ComfyUI-Shared/input/` |
| Wyniki | `~/ComfyUI-Shared/output/bt/` |
| Model bazowy | `sd_xl_base_1.0` (SDXL) |
| Wytrenowane LoRA | `models/loras/bt_*.safetensors` |

## 2. Generowanie

| Droga | Kiedy | Układ |
| --- | --- | --- |
| **Z opisu** (txt2img) | nowy asset bez wzorca | `BT - postacie`, `BT - ilustracje` (ilustracje kart – styl zatwierdzony), `BT - ikony` (glify: SDXL + LoRA pixel-art, potem `bt_glify`), `BT - UI`, `BT - tla` – blok stylu z biblii + temat po `TEMAT:` |
| **Z obrazu** (img2img) | jest obraz, który ma być przerobiony / przerysowany | `BT - ilustracje` (IPAdapter z wzorców + przerysowanie), `BT - ikony`: obraz → przerysowanie, `denoise` 0,35 (blisko obrazu) … 0,6 (więcej zmian); tła – z `tla/tlo_cellar12.png`, żeby został układ gry |
| **Z LoRA** (docelowo) | po treningu | ten sam układ + węzeł `LoraLoader` z `bt_<kategoria>` i słowo wyzwalające w prompcie |

Zmienia się tylko to, co po `TEMAT:`. Zmiana stylu = zmiana bloku w biblii → przepisanie promptu w układzie (i opisów treningowych).

Bez LoRA sam SDXL trzyma styl słabo (test 08.12: karta płaska jak wektor, tło jako korytarz w perspektywie, glif jako ozdobna rozeta) – dlatego trenujemy.

## 3. Trening (LoRA w ComfyUI)

ComfyUI ma wbudowane węzły treningu (kategoria `model/training`): **Load Image-Text (from Folder)** → **Make Training Dataset** (VAE + CLIP) → **Train LoRA** → **Save LoRA Weights** (+ **Plot Loss Graph**).

| LoRA | Dane | Słowo wyzwalające | Biblia (captions) |
| --- | --- | --- | --- |
| `bt_glify` – **pierwsza** (decyzja autora 08.12: najpierw ikony panelu bocznego) | zatwierdzone glify panelu | `btglyph` | `BIBLIA_POSTACIE.md` „Prompt – ikony (glify)” |
| `bt_ilustracje` | `wzorce/przedmioty/` + `wzorce/ilustracje_kart/` + zatwierdzone ilustracje z `BT - ilustracje` | `btillu` | „Ilustracje kart – charakter i styl” + „Prompt – karty, przedmioty” |
| `bt_postacie` | `wzorce/postacie/` | `btchar` | „Prompt – postacie” |
| `bt_tla` | `wzorce/tla/` | `btroom` | `BIBLIA_TLA.md` prompt |

Zestaw treningowy = folder w `~/ComfyUI-Shared/input/<zestaw>/`: każdy obraz `nazwa.png` + opis `nazwa.txt`. Opis = słowo wyzwalające + temat + skrót bloku stylu z biblii, np. `btglyph, carved stone glyph, crown, single flat symbol, large pixels, monochrome stone gray, dark background`.

Ustawienia startowe (ROBOCZE, M4 Pro 24 GB): rozdzielczość 512 (glify) / 1024 (reszta), `rank` 8, `learning_rate` 0,0005, `steps` ok. 800, `batch_size` 1, `gradient_checkpointing` wł., `training_dtype` bf16. Ok. 20–40 obrazów na LoRA.

Cykl: trening → test w układzie `BT - …` z LoRA → autor ocenia → zaakceptowane wyniki dochodzą do wzorców → kolejny trening (doskonalenie).

## 4. Odbiór (zawsze)

- [ ] Obok wzorca z tej samej kategorii i na ekranie gry (z UI).
- [ ] Sylwetka czytelna po zmniejszeniu.
- [ ] Nic bardziej szczegółowego niż postacie-wzorce; glify prostsze niż obecne ikony HD.
- [ ] Brak szumu pikseli i szachownicy; duże plamy.
- [ ] Kolory z gamy biblii / tokenów; akcent kolorem = znaczenie (zieleń = łaska, czerwień = Krew, `alarm` = zagrożenie).
- [ ] Tło: jeden punkt skupienia, ciemność dominuje, ciche strefy UI.
- [ ] „Ten sam artysta?” – od razu **tak**.

## 5. Czego pipeline nie robi

- Animacji (Animator, `tools/art/anim_v3.py`).
- Wdrożenia do gry (Grafik: `assets/`, `data/assets.json`).
- Kopiowania cudzych gier: Slotbound tylko jako zasada łączenia tła z UI, nigdy jako dane treningowe ani obraz do img2img.
