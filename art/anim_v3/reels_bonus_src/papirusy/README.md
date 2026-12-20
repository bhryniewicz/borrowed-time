# Papirusy wyboru roli Ocalonego (17.12.2026, Animator)

Po linii Ocalonych (symbol `survivor` na zwykłym automacie) gra pokazuje **trzy papirusy**: Kat, Spowiednik,
Alembik. Gracz wybiera jeden. Pergamin w kości i ciele, nawinięty na dwa wałki z gałkami-czaszkami, bordowe
zacieki spod górnego wałka, bryzgi krwi, pieczęć z laku (czaszka demona) i dwie wstążki u dołu.
**Jeden zestaw taśm dla wszystkich trzech** – rolę rozróżniają ilustracja i tekst, które wstawia kod.
Status: `placeholder`. Rysuje `gen.py` (kod, tylko 21 tokenów, alfa 0/255, obrys 1 lp void).

- Generator: `python3 gen.py [--sheet <png>]` → `assets/anim/reels_scrolls/*.png` + `out/meta.json`.
- Wniesienie: `python3 art/anim_v3/reels_bonus_wnies.py --only-scrolls --assets` (tylko `reels_scrolls.tres` i wpisy `reel_scroll_`).
- Paleta: `python3 art/anim_v3/reels_bonus_paleta.py --check` (grupa w `NATIVE` – bez przetwarzania).

## Skala, płótno, miejsce

- 1 lp = 2 px ekranu: `display_scale 2`, NEAREST. Płótno **148×256 lp** (296×512 px) – każda klatka ma to samo płótno
  (atlas z przyciętymi klatkami, `AtlasTexture.margin` odtwarza płótno).
- Zaczep: **(74, 0)** = środek górnej krawędzi płótna. Zalecane miejsce: środki x **600 / 960 / 1320**, góra **y 250**
  (ekran 1920×1080), pod spodem przyciemnienie sceny. Warstwa: nad automatem i HUD, pod napisami ekranowymi.

## Treść (kod) – prostokąty w lp płótna (×2 = px)

| prostokąt | x, y, w, h (lp) | px | co |
| --- | --- | --- | --- |
| `illustration` | 26, 26, 96, 104 | 192×208 | ilustracja roli: *contain*, wyrównanie do dołu i środka, `texture_filter` z manifestu (LINEAR) |
| `title` | 22, 136, 104, 14 | 208×28 | nazwa roli, `BTSilkscreenPL` 16 px, WIELKIE LITERY, kolor `void`, wyśrodkowana |
| `desc` | 22, 156, 104, 40 | 208×80 | opis, Pixelify Sans 16 px, 2–4 wiersze, kolor `scab-deep`, wyśrodkowany |

Pieczęć: środek (74, 212), promień 11 lp – nie zasłaniać. Ilustracje (istniejące id w `data/assets.json`):
Kat `helper_executioner_hd` (301×456), Spowiednik `helper_confessor_hd` (174×386), Alembik `alembic_idle` (480×480).

**Ruch treści:** każdy wpis ma `content_offset[i] = [dx, dy]` (lp) i `content_clip[i] = [y0, y1]` albo `null`.
Treść rysować w `rect + content_offset[klatka]`, przyciętą do pasa wierszy płótna `y0 ≤ y < y1` (już z przesunięciem);
`null` = treść ukryta. Pola `rects`, `seal_center`, `illustration_ids`, `text_colors` są w każdym wpisie.
Treść stoi w miejscu (uwaga autora 18.12.2026): `content_offset` ≠ 0 tylko w klatkach, w których treść i tak jest
ukryta (spadanie zwoju w `scroll_in` / `scroll_reject`); najechanie nie unosi papirusu, gra nie dodaje drgnięcia.

**Wydłużenie (`ReelScroll.set_extra_lp`):** wiersze od `stretch_y` (180) w dół zjeżdżają o szczelinę wypełnioną
powtarzanym pasem `[stretch_y − stretch_band, stretch_y)` bieżącej klatki. Szczelina = `extra_lp` przy pergaminie
rozwiniętym i maleje liniowo z `roll_len[i]` (długość pergaminu w klatce, lp): 0, gdy pergamin kończy się nad
`stretch_y` (`par_y0 + roll_len ≤ stretch_y`), pełna przy `full_len`. Dlatego w pasie taśmy rysują tylko pergamin
(bez pęknięć, bryzgów, iskier), a wałek i linia ognia przechodzą przez szczelinę płynnie. `scroll_pick_over` (warstwa nad
treścią) zostawia szczelinę pustą i dzieli się w wierszu `split_y[i]` (kl. 0–6: 130 – sygnet w zamachu jedzie z pieczęcią).

## Taśmy (`reels_scrolls.tres`, id wpisu `reel_scroll_<nazwa>`)

| animacja | kl. | fps | pętla | hit | opis |
| --- | --- | --- | --- | --- | --- |
| `scroll_in` | 20 | 30 | nie | 4 | zwinięty papirus spada (0–3), kl. 4 ląduje (łoskot, kurz), rozwija się w dół (5–14), odbicie wałka (15–19); pieczęć i wstążki od kl. 13 (cały lak odsłonięty); `next` = loop |
| `scroll_loop` | 16 | 12 | tak | – | wiatr: dół pergaminu i dolny wałek ±1 lp (treść stoi), wstążki trzepoczą, pieczęć żarzy się, kropla zjeżdża po zacieku; **kl. 0 = „ogranicz ruch”** |
| `scroll_hover_in` | 5 | 30 | nie | – | najechanie: papirus stoi (bez uniesienia), bordowa obwódka, pieczęć rozpala się; `next` = hover |
| `scroll_hover` | 12 | 12 | tak | – | najechany: w miejscu, obwódka pulsuje (dither), wiatr |
| `scroll_hover_out` | 5 | 30 | nie | – | = `scroll_hover_in` od tyłu; `next` = loop |
| `scroll_pick` | 30 | 30 | nie | 3 | wybór, warstwa POD treścią: **kl. 3 hit** (biała obwódka), pęknięcia od kl. 3 (zostają do spalenia), rant w krwi (4–11), pergamin płonie od dołu (7–25), górny wałek w popiół (22–25), kl. 29 pusta |
| `scroll_pick_over` | 30 | 30 | nie | 3 | wybór, warstwa NAD treścią (start razem z `scroll_pick`): sygnet z zamachem (0–2) wbija pieczęć (3), odskakuje i znika (4); bryzg laku (3–5); **kl. 5–6 pieczęć pęka na kliny i gaśnie, wstążki odpadają w kl. 5 – od kl. 7 pieczęci nie ma** (pieczęć tylko na nienaruszonym pergaminie, nigdy sama); linia żaru, zwęglona krawędź, iskry (7–25); popiół z wałka opada i rzednie (26–28), kl. 29 pusta |
| `scroll_reject` | 22 | 30 | nie | – | odrzucenie: zwija się w górę (0–9; treść wjeżdża pod wałek stopniowo, pieczęć i wstążki znikają w kl. 2, gdy wałek dochodzi do laku – bez skrawka laku na wałku), zwój spada (10–21) i rozsypuje się w ditherze (16–21) |

## Zalecana oś czasu (silnik)

1. Koniec pokazu linii Ocalonych (`win_survivor`, okrzyk `shout_3_survivor`) → przyciemnienie, trzy `scroll_in`
   z przesunięciem 0,1 s (lewy, środek, prawy); kl. 4 – dźwięk lądowania, bez wstrząsu (treść stoi). Treść wg `content_clip`.
2. `scroll_loop` (start w różnych klatkach, żeby nie falowały razem). Najechanie → `scroll_hover_in` → `scroll_hover`;
   zjechanie → `scroll_hover_out` → `scroll_loop`.
3. Klik → wybrany: `scroll_pick` + `scroll_pick_over` (1,0 s; hit kl. 3: hit-stop, dźwięk pieczęci); pozostałe:
   `scroll_reject` 0,1 s po hicie. Decyzja przez `GameAPI.decide()` w chwili hitu; po 1,0 s ekran znika.

„Ogranicz ruch”: bez in/hover/pick/reject – od razu `scroll_loop` kl. 0 (zatrzymana) z treścią; najechanie = obwódka
z `scroll_hover` kl. 0 (bez przesunięcia); wybór = natychmiastowe ukrycie papirusów.
