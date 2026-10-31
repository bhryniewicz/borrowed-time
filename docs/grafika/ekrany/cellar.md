# Ekran: Piwnica (`scenes/cellar/cellar.tscn`)

Źródło: `03_ekrany.md` §1, makieta `makiety_html/ScreenCellar.html` (HD v4), zrzut `assets/Ekrany_zrzuty/piwnica_hd_1920_1080_v4_zsyp_i_demon_na_dolnym_pasku.webp`, DECYZJE W1–W3, D27, D28; `mechaniki/13_piwnica_hud_demon.md`.
Piasek: płynie (M1). Stan M0: **pusta rama** – prostokąty z Theme, bez rur, żarówek, ściany i HUD.
Skrypt: `scripts/ui/cellar.gd` – tylko `tr()` i `EventBus.settings_changed` / zmiana języka; nic nie liczy, nic nie zapisuje.

## Układ (px ekranu 1920×1080, zmierzone na zrzucie v4)

| Strefa | Węzeł | Pozycja / rozmiar | Kotwice (aspect=expand, D27) |
| --- | --- | --- | --- |
| Tło | `Background` (`ColorRect` `void`) | cały ekran | pełne |
| Lewa strefa (rama + pole gry) | `PlayField` (`Control`) | (12, 12), 1512×1056 | pełne; prawa krawędź −396, dół −12 → rośnie z oknem |
| Rama | `PlayField/Frame` (`Panel`, `PanelFrame`) | cała `PlayField`; ink 4, blik `ash-light` 4 u góry, `panel`, cień 6 | pełne |
| Pole gry | `PlayField/Field` (`Panel`, `PanelField`) | wcięcie 60 lewo/góra, 28 prawo/dół → (72, 72)…(1496, 1040) | pełne |
| Pas rury i żarówek | – (M1) | lewo i góra ramy, 56 px (x 16…72, y 16…72) | – |
| Tablica stanu | `PlayField/Plaque` (`PanelContainer`, `PanelPlaque`) + `PlaqueLabel` (`LabelPlaque`, 32, `uppercase`) | 620×76, środek na środku `PlayField`, y 16 (abs. x 458…1078) | góra-środek |
| Dolny pasek | `PlayField/BottomBar` (`Control`, pusty) | wys. 80, x 40…1496, y 980…1060 (dół −28) | dół, rozciąga się w poziomie |
| Prawy panel | `RightPanel` (`PanelContainer`, domyślny `9p_panel`) | (1536, 12), 372×1056 (cień do 1914) | prawa krawędź, pełna wysokość |
| Nagłówek panelu | `RightPanel/VBox/SandHeader` (`LabelTitle`, 24, `uppercase`) | treść od (1552, 28) – content margin 16 | – |

Margines ekranu 12, odstęp rama–panel 12. Na 21:9 / 16:10 pole gry się rozciąga, panel zostaje 372 px przy prawej krawędzi (zrzut kontrolny `tests/scenes/cellar_aspect_probe.tscn`).

**Rozjazd z plikiem M0 §5:** M0 podaje `PlayField` 1512×1056 od (24, 12) i `RightPanel` od x = 1524 – to się nakłada (24 + 1512 = 1536). Zrzut v4 daje ramę od x = 12 do 1524 i panel od 1536 do 1908 – przyjęte wartości ze zrzutu. `03_ekrany.md` §1 („pole x 4…1548, panel 1548…1920”) opisuje strefy w przybliżeniu (bez marginesów).

### Nieaktualne w makiecie (nie przenosić)
- `RING 60 / RING 120` → `RING 40 / 80 / 160 / 320` Krwi (D28) – M2.
- Wszystko poza ramą to M1+ (klepsydra, zasoby, ściana z Zsypem, Maszyny, Ręka, demon na pasku).

## Elementy

| Element | Węzeł / komponent | Wariant Theme | Dane (odczyt / zdarzenie) | Akcja `GameAPI.decide` | Grafika (`id`) |
| --- | --- | --- | --- | --- | --- |
| Tablica stanu | `Plaque` / `PlaqueLabel` | `PanelPlaque`, `LabelPlaque` | `tr("HUD_PLAQUE_DEFAULT")` (M1+: nastrój demona) | – | `theme_9p_plaque` |
| Rama | `Frame` | `PanelFrame` | – | – | `theme_9p_frame` |
| Pole gry | `Field` | `PanelField` (`StyleBoxFlat`) | – | – | – |
| Prawy panel | `RightPanel` | `PanelContainer` | – | – | `theme_9p_panel` |
| Nagłówek | `SandHeader` | `LabelTitle` | `tr("HUD_SAND")` | – | – |

## Stany
domyślny (M0 jedyny). Alarm (rama i żarówki `alarm`), pauza, krew ograniczona, ogranicz ruch – od M1/M2.

## Juice
Brak w M0.

## Brakujące API i grafika
- Brak w M0. Rura `flesh-dark`, żarówki `bone` + `bulb-glow` → M1 (Grafik).
- Debug overlay `tick · seed · fps` (M0 §8) – w `scenes/main/` (Mechanik), nie w Piwnicy.
