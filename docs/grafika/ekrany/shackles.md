# Ekran: Wybór Kajdan + Lata w HUD (`scenes/screens/shackles/shackle_pick.tscn`, `scenes/ui/hud/years_bar.tscn`)
Źródło: 03_ekrany §1 („do uzupełnienia: `YEARS n / 100`, ikony Kajdan”), §18 (brak makiety); DECYZJE L1–L6, D24 (Pieczęć 5, wybór przy 2 Kajdanach), D31, D83 (rozstrzygnięcia M9: 18 Kajdan, bez WAGER, `unrest_stage` + etykiety SLOWNIK); kamień M9 §2, §5, §8–9; `mechaniki/11_lata_kajdany_final.md`; `perki/03` §5, §8 (ramka Kajdan `blood`, Ostatnich `alarm`).
Piasek: **stoi** przy wyborze – pauzę `&"shackles"` robi system (próg Niepokoju), UI tylko pokazuje. Pasek Lat w HUD – piasek płynie.
Stan: **faza B (07.11.2026) – na prawdziwym stanie** (`run.years_state`, akcje `GameAPI`, API.md §2.4/§3 M9/§4.7); zrzuty `art/previews/m9_faza_b/` (probe `tests/scenes/m9_screens_probe` – stany `live_*`; stany bez prefiksu = widoki przykładowe z fazy A).

## Układ – Wybór Kajdan (px ekranu 1920×1080; wzór okna oferty schematu `ScreenSchematicOffer`)
| Strefa | Położenie | Treść |
| --- | --- | --- |
| Tło | cały ekran | paski pauzy `theme_9p_stripes_pause` (Tile) |
| Okno | (232, 176), szer. 1080, wys. z treści (~620) | `PanelOffer` |
| Nagłówek | góra okna | oko Niepokoju `icon_unrest_<etap>` ×4 + `THE DEMON IS WATCHFUL · 25 / 100 YEARS` (`LabelTitle` 24 `bone`), pod nim `PICK ONE SHACKLE · 1 OF 2 · UNTIL DEATH` (16 `flesh`); wariant Pieczęci: `YOUR SEAL HOLDS ONE OF THESE · PICK WHICH` (16 `bone-shade`) |
| Karty | rząd 3 × `ShackleCard` 240×344, odstęp 40 (Krąg V: 2 karty, odstęp 120) | pod każdą przycisk 240×64 `TAKE THIS ONE` (`ButtonPrimary`) / `SEAL THIS ONE` (`ButtonSecondary`) |
| Demon | dół okna | portret `demon_portrait` ×3 w `PanelAvatar` (ramka `scab`) + `PanelSpeech` z kwestią `SHACKLE_SAY_<etap>` (Projektant) |

## Komponenty
| Element | Węzeł / komponent | Wariant / grafika | Dane (widok) | Akcja |
| --- | --- | --- | --- | --- |
| Karta Kajdan | `ShackleCard` (`scripts/ui/shackle_card.gd`, TextureRect 240×344) | `shackle_card_frame` 120×172 ×2 (ramka `blood`, okno 108×72 w (6,6)); ikona Kajdan ×6 (Ostatnie ×4) w oknie; plakietka `YOUR STYLE` (`scab`) / `ANY STYLE` (`panel`) u góry okna; plakietka tagu (krawędź koloru tagu) u dołu okna; nazwa 16 `bone`; efekt liczbami Pixelify 22 `bone-shade`; stopka `BREAK · 12 YEARS` 16 `flesh` (Ostatnie: `CANNOT BE BROKEN` `alarm`); stan `sealed` – dither `void` na oknie + `SEALED` (`scab`, 24); `selected` – obrys `bone` 3 | `id`, `name_key`, `desc_key`, `desc_args`, `icon`, `tag`, `is_final`, `style` | klik = jak przycisk |
| Ikona Kajdan w HUD | `ShackleIcon` (PanelContainer) | ikona 16×16 ×2 w ramce 3 `blood` na `void-2`; Ostatnie 24×24 ×2 w ramce `alarm`, pierwsze w rzędzie | jak wyżej + `break_price` → tooltip: nazwa, efekt, `BREAK · 12 YEARS` / `CANNOT BE BROKEN` | – (Zerwanie na Ladzie) |
| Blok Lat w HUD | `YearsBar` (VBox, w `HourglassHud` pod tempem – `set_years_bar`) | ikona Lat ×2 + `YEARS 47 / 100` (`LabelTitle` 24 `bone`); pasek 20 px: `void` + krawędź 3 `ink`, wypełnienie `blood` z blikiem 3 px `alarm` (system: `Meter kind="years"`), kreski progów 3 px `bone`, zaliczone `scab` + skos `bone-shade` (przekreślenie), Próg – kreska `bone` na końcu; oko Niepokoju ×2 + etap 16 (`CALM`/`WATCHFUL`/`UNEASY`/`WRATHFUL`/`FURIOUS`; Gniew/Furia `bone`, oko z `alarm`); rząd `ShackleIcon` (HFlow, odstęp 6) | `years`, `threshold`, `stage`, `stage_pcts`, `stage_years`, `stage_counts`, `stages_done`, `shackles`, `final_shackles`, `break_price` | – |
| Ostatnia Szansa | `LastChanceButton` (440×86, alarm) | stany: `buy` (`LAST CHANCE` + `12 YEARS · ONCE A LIFE`, puls normal ↔ `dim` co 0,25 s), `armed` (`ARMED` + `AT 0:00 · +1:00`, tło `scab` z ramką `bone` 4), `used` (`USED THIS LIFE`), `no_years` (`NEED 12 YEARS`), `not_yet` (zaślepka M1) | `show_view {state, years, sand_s, visible}` | `use_last_chance` (kupno = uzbrojenie, brief P3) |

Kolory tagów (plakietka na karcie): `kill` `blood`, `spare` `bone-shade`, `gamble` `bone`, `automation` `ash-light`, `time` `flesh`, `economy` `flesh-dark`, Ostatnie domyślne `alarm` (`ShackleBits.TAG_COLOR`). Cena w latach na Ladzie – bez nowego koloru: plakietka `PanelPriceScab` + ikona Lat (L6 „osobny kolor” = `scab` z ikoną; propozycja kamienia `bone-shade` – nie wprowadzona, tekst ceny `bone` na `scab`).

## Dane (faza B – Q-170 zrobione)
Widok `run.years_state` (API.md §4.7): `years`, `threshold`, `stage`, `stage_pcts`, `stage_years`, `stage_counts`, `stages_done`, `seal_armed`, `break_price`, `shackles` / `final_shackles` (`ShackleDef.to_json` – `desc_args` już sformatowane), `offer {cards [+style], stage, pick_index, pick_count, seal_pick, seal_required}`, `say_key`, `scene {…}`, `last_chance {…}`. Ekran wyboru (`live`) odświeża się po `shackle_offer` / `shackle_picked` / `stage_sealed` (kolejna trójka w tej samej nakładce; jedno `screen_opened {shackle_pick}` na cały ciąg). Przyciski: `TAKE THIS ONE` (`pick_shackle {shackle}`) i przy Pieczęci także `SEAL THIS ONE` (`seal_pick {shackle}`) – enabled i podpowiedź `WHY_*` z `available_actions` (np. `seal_required` na drugiej trójce etapu z Pieczęcią). Stopka `BREAK · 12 YEARS` stoi pod kartą (długie opisy Kajdan – do 5 wierszy – zajmują dół karty; `ShackleCard.show_foot = false`). Demon: `demon_portrait_angry`, usta `demon_avatar_angry_talk` w czasie pisania kwestii. Pasek Lat w HUD – widok co 0,25 s i po zdarzeniach (`HourglassHud`); uzbrojona Pieczęć (`seal_armed`) – blok `scab` 9 px z kropką `bone` na najbliższej niezaliczonej kresce + `SEAL ON THE NEXT MARK` w podpowiedzi paska. Nakładka leży na TopLayer w ramie pola (nad Ladą – Danina może przekroczyć próg), ma własną plakietkę `TIME PAUSED · m:ss`.

## Grafika (`data/assets.json`, wszystko `placeholder`)
- Kajdany 16×16 ×2 (`assets/sprites/ui/shackles/`, źródło `art/shackles/gen_m9.py` → `art/src/`): `icon_shackle_heavy_sand`, `_short_fuse`, `_usury`, `_year_thief`, `_dry_veins`, `_dull_blades`, `_cold_choir`, `_forged_envelopes`, `_crooked_die`, `_rusted_gears`, `_deaf_executioner`, `_blind_confessor` (symbol stylu + żelazna obręcz z nitami).
- Ostatnie 24×24 ×2: `icon_final_cracked_glass`, `_slaughterhouse_shut`, `_deaf_sinners`, `_house_closed`, `_mutiny`, `_dry_spring` (symbol + obręcz z kłódką).
- Niepokój 16×16 ×2: `icon_unrest_0..4` (oko demona: zamknięte → przymknięte → otwarte → tęczówka `blood` z brwiami → wytrzeszcz `alarm` z żyłkami).
- Karta: `shackle_card_frame` 120×172 ×2 (`assets/sprites/cards/`).
- Id ikon są robocze (wg nazw EN z `perki/03` §5) – Projektant wpisuje je w `ShackleDef.icon`; inne id Kajdan → ikona po `icon`, nie po id.

## Stany
domyślny / Pieczęć (`SEAL THIS ONE`, karta `SEALED`) / drugi wybór (`2 OF 2`) / Krąg V (2 karty) / krew ograniczona – ikony bez krwi (kropla `dry_veins` pusta), nic do zmiany / ogranicz ruch – bez zatrzasku `shackle_lock` (ikona od razu), bez pulsu Ostatniej Szansy.

## Juice
Zatrzask nowej ikony w rzędzie `shackle_lock_<klucz>` 3 kl.; świeca `years_tick` przy każdym pełnym roku; oko `unrest_to_<n>` przy zmianie etapu (05_animacje §11.3); typewriter kwestii demona 30 ms/znak; toast `SEAL HOLDS · NO SHACKLE` po `stage_sealed`; puls Ostatniej Szansy co 0,25 s.

## Brakujące API i grafika
API – brak (Q-170 zamknięte). DO NARYSOWANIA: docelowe ikony Kajdan (dziś placeholdery z symboli), ilustracje kart Kajdan 108×72 (dziś ikona ×6), kajdany na postaci (portret/wybór postaci – M11), animacje (Q-171).

## Feedback 14.11 – 6 etapów Niepokoju (D244, D245, Q-292)
- Etykiety ze stanu (`run.years_state.label_key`, `stages[].label_key`): CALM, WATCHFUL, UNEASY, TENSE, ANGRY, WRATHFUL, FURIOUS (`UI_UNREST_*`). `ShackleBits.unrest_name/unrest_icon(stage, key)` – oko `icon_unrest_<n>`, n = indeks etykiety (0–6), nie numer etapu.
- YearsBar: kreski progów z `stage_pcts` (Krąg I: 6 kresek 20/40/55/70/80/90%), podpowiedź paska z nazwą etapu przy każdym progu; WRATHFUL/FURIOUS – etykieta `bone`.
- Ikony: `icon_unrest_3` (tense) i `icon_unrest_4` (angry) to dawne oczy wrathful/furious (placeholder), `icon_unrest_5/6` – kopie tych oczu (placeholder). Animacje `unrest_to_3..6` do przerobienia (Animator).
- Koniec gry: 6 kafli progów następnego Kręgu (odstęp 16 px).
