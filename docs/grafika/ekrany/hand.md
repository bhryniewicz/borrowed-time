# Komponent: Ręka – przycisk i okno (od J4: `scripts/ui/j4f/hand_fan_j4.gd`, `hand_overlay_j4.gd` + `FateCard`)

> 10.11.2026: stare sceny `hud/hand_button.tscn`, `hud/hand_window.tscn`, `components/hand_slot.tscn` (i ich skrypty) usunięte – zastąpione wachlarzem Ręki J4 (v3). Opis niżej to historia faz M8.
Źródło: 03_ekrany §1 (dolny pasek, okno Ręki), zrzut `piwnica_otwarta_reka_klik_w_karte_zagranie.webp`; DECYZJE E4, E5, D8i, D18, D111 (3); kamień M8 §5.
Piasek: **płynie** (okno Ręki nie pauzuje).
Stan: **faza B (05.11.2026)** – podpięte w Piwnicy na prawdziwym stanie (`cellar.gd`); zrzuty `art/previews/m8_faza_b/m8b_cellar*.png` (`tests/scenes/m8_screens_probe --state=cellar|cellar_fx`).

## Układ (px ekranu)
| Element | Położenie | Treść |
| --- | --- | --- |
| `HandButton` | BottomBar (16, 6) → ekran (44, 974), min. 176×68 (pad 10/12, odstęp 8 – mieści `HAND 2/2` przed awatarem demona) | `icon_hand` ×2 + `HAND n/m` (24); ramka 4 `scab`, pełna Ręka `bone` |
| `HandWindow` | PlayField (44, 470), ok. 816×480, `void-2`, krawędź 4 `ink`, pad 20/16 | `HAND` (24) + `n / m · CLICK A CARD TO PLAY IT` (16 `bone-shade`); sloty co 24 |
| `HandSlot` | 240×396 | karta `FateCard` 240×344 + podpis na y 356: najechana `CLICK · PLAY NOW` (plakietka `bone`, tekst `void`), Ofiara `GOES TO · THE CHUTE`, Pakt `SIGNED WITH · THE DEMON`; pusty – `9p_slot_dashed` + `EMPTY`; zablokowany (3. slot bez Deeper Pockets, D18) – paski 45° + `+1 SLOT · SCAR TREE PERK` |
| `FinePrintButton` (`live`) | BottomBar (1050, −4) (miejsce `OfferButton`) | `env_fine_print_small` ×2, `FINE PRINT`, `THE DEMON OFFERS · CLICK TO READ`, pasek `flesh`, `0:14` (`run.demon.offer {type: fine_print, left_s, ttl_s}`); oferta schematu i Drobny Druk nie stoją naraz (`OfferButton` chowa się przy `fine_print`) |
| `DemonSpeech` | BottomBar (240, 2) (przesunięty o 16 px – miejsce na `HAND`) | kwestia oferty (`ENV_SAY_FINE_PRINT`) i komentarze demona (`DEMON_RUN_*`) – `demon_speech` |
| Toast `NAME · PLAYED` | PlayField (44, 884), `PanelPull` | `card_played` (2 × `ui.loot_pop_s`) |

## Zachowanie
Klik `HAND` → `decide(open_hand)` (otwarte – `close_hand`); okno widoczne, gdy `run.hand.open` (bez pauzy, czas płynie). Klik karty → `decide(play_card {index})` (E4: bez celowania) – system zamyka okno, toast `NAME · PLAYED` (`card_played`). Esc / klik obok → `close_hand`. Ręka trzyma tylko Ofiary i Pakty (D8i). Dane: `run.hand {cards, slots, max_slots, open}` (API §4.6); 3. slot zablokowany, gdy `slots < max_slots`. Przy otwartym stole Koperty okno Ręki jest schowane (Ręka widać w panelu stołu).

## Pokrewne w Piwnicy (M8 faza B)
- `MachineView`: plakietka pod Maszyną (krawędź `alarm`) `STALLED 0:19` (`stalled_s`) / `DOOMED` (`doomed`).
- `WallView`: `SUMMONED · HEAVY ×n` pod paskiem fali (`chute.summons`); `Damned`: przyzwana ofiara (`summoned`) – plakietka wartości z krawędzią `alarm`.
- Zakładka `ENVELOPES` (`EnvelopesTab`) – sklep z `run.envelopes.shop`, darmowa z Talii (`buy_envelope {free: true}` z `available_actions`), `FINE PRINT · NEXT m:ss`.
- `EffectChips`: ładunki `5×`, dług `−2:30 IN 2:46` (ramka `alarm`), Łaska stała (ramka `bone`).

## Brakujące
Grafika: `icon_hand` (placeholder), docelowe żetony M8 (placeholdery 16×16 – `04_assety.md` DO NARYSOWANIA).
