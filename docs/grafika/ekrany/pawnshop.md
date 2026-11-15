# Ekran: Lombard Ciała (`scenes/screens/pawnshop/pawnshop_screen.tscn`)

Źródło: DECYZJE D249 (zastępuje Kaplicę / Pokój Ofiary Z5), D237 (czas płynie), `mechaniki/08_trofea_haki_zaplecze_lada.md` §2.4, `mechaniki/API.md` (`run.backroom.sacrifices[]`, akcja `sacrifice`, zdarzenia `body_part_sacrificed`, `head_only_reached`, powód śmierci `body_gone`). Brak makiety – układ jak dawna Kaplica v3 (rama `RoomFrameV3`), siatka kart 3×2. Zrzut: `~/Downloads/v3-zrzuty/pawnshop.png` (sonda `tests/scenes/m4_screens_probe.tscn -- --state=pawnshop|pawnshop_reduced|pawnshop_last|pawnshop_head`).
Piasek: **płynie** (otwarcie `open_room {room: pawnshop}` z mapy Zaplecza, stos `[backroom, pawnshop]`; bez pauzy).

## Układ (px ekranu 1920×1080)

| Strefa | Rect | Treść |
| --- | --- | --- |
| Górny pasek | 12, 12, 1896×60 | `‹ BACK TO THE CELLAR`, tytuł `FLESH PAWNSHOP` (`ROOM_PAWNSHOP_NAME`), zasoby, piasek |
| Ilustracja | 24, 108, 602×862 | tymczasowo `scene_chapel` (ołtarz z tasakiem) + podpis `THE BLOCK` / `UI_PAWNSHOP_CAP` |
| Nagłówek | 648, 110, 1240×32 | `FLESH PAWNSHOP` 24 + `SAND NOW · A PENALTY UNTIL DEATH` 16 `flesh-dark` |
| Karty części | 648, 152, 1240×690 | 6 kart 402×337 (3×2, odstęp 16) w kolejności `data/sacrifices.json`: FINGER, EAR, EYE / HAND, LEG, HEAD; węzeł `Parts` = cel samouczka `pawnshop_block` |
| Zasada + znaczki | 648, 858, 1240×110 | `UI_PAWNSHOP_HELP` (Pixelify 22), `SOLD n / 13`, znaczki rodzajów `icon_sacrifice_<part>_mini` ×2 z `×n` (sprzedane ramka `scab`, reszta przygaszona) |
| Dolny pas | y 984 | okruszki `BACKROOM › PAWNSHOP`, demon z dymkiem, `EACH PIECE ONCE PER LIFE` |

## Karta części

| Element | Węzeł / komponent | Dane (snapshot `run.backroom.sacrifices[i]`) | Akcja |
| --- | --- | --- | --- |
| Ramka | `J4Box` ink 3 + `panel` 2 (głowa: `blood` 3; głowa `fatal`: `alarm` 3; zablokowana / wyprzedana: `flesh-dark`, tło `void`) | `head`, `fatal`, `locked_why`, `left` | – |
| Ikona 84×84 | `UiAssets.boxed(blood_variant(icon_id))`, rozbryzg `sacrifice_splash` pod ikoną, gdy `given > 0` i krew pełna | `icon_id` (głowa bez żetonu → `sacrifice_head_32`) | – |
| Nazwa | `LabelPlaque` 32 | `name_key` | – |
| Piasek | klepsydra + `+M:SS` `LabelTitle` 24; obok `FIRST ×1.5`, gdy `first_sand_mult > 1` i nic jeszcze nie sprzedano | `sand_s` (już z mnożnikiem), `first_sand_mult`, `sacrificed` | – |
| Sztuki | `n / m LEFT` 16 + kwadraty 14×14 (sprzedane `scab`, wolne `bone-shade`) | `left`, `count` | – |
| Kara | ramka `scab`: `UNTIL DEATH` + tekst kary (Pixelify 22); głowa: `LOCKS EVERY OTHER PIECE` (`bone`) albo przy `fatal` `LAST PIECE · SELLING IT KILLS YOU` (`alarm`, ramka `alarm`) | `penalty_key` + `penalty_args` | – |
| Przed → po | żeton `scab` `×1.03 > ×1.13` / `8 S > 6.4 S` (tylko gdy można sprzedać) | `now`, `preview`, `stat`, `op` | – |
| Przycisk | `Button` 16 `SELL`; `fatal` → `ButtonWarn` `SELL · DIE`; zablokowany – tekst `WHY_<why>` (`HEAD SOLD`); wyprzedana – pieczęć `PanelStamp` `SOLD` | `available_actions` `sacrifice {part}` (`enabled`, `why_disabled`) | `GameAPI.decide({"id": "sacrifice", "params": {"part": …}})` |

## Stany

- domyślny – wszystko do sprzedania, liczby zawsze widoczne (F9);
- pierwsza sprzedaż z perkiem (Pawn Ticket) – `FIRST ×1.5` przy piasku;
- część wyprzedana (`left == 0`) – ramka `flesh-dark`, ikona przygaszona, pieczęć `SOLD`, bez żetonu przed → po;
- głowa sprzedana wcześniej (`locked_why == head_gone`) – pozostałe karty przygaszone, przycisk `HEAD SOLD`;
- została sama głowa (`fatal`) – karta głowy w ramce `alarm`, ostrzeżenie i `SELL · DIE`, piasek `+0:00` (śmierć, bez piasku);
- krew ograniczona – ikony `_reduced`, bez rozbryzgu; „Ogranicz ruch” – ekran bez animacji.

## HUD – kary (Piwnica v4)

`PenaltyStack` (`scripts/ui/j4/penalty_stack.gd`) w prawym panelu przy niszy klepsydry (x 278, y 26 panelu): jedna plakietka na rodzaj części (żetony `run.chips` zgrupowane po `id` – `EffectChips.group_penalties`), ramka `scab`, `icon_sacrifice_<part>_mini` ×2 + `×n`, podpowiedź = tekst kary. Ta sama grupa w `EffectChips` (PenaltyBadge z `×n`) i w podpowiedzi niszy klepsydry.

## Koniec życia

`reason: body_gone` → tytuł podsumowania `SOLD TO THE BONE` (`UI_BODY_GONE`), reszta jak zwykła śmierć (D249 uściślenie 2).

## Brakująca grafika (placeholdery)

- `map_pawnshop`, `map_pawnshop_locked`, `map_pawnshop_work` – obiekt mapy (dziś grafika Kaplicy);
- panorama Zaplecza `backroom_panorama` – w miejscu Lombardu nadal zabita deskami Kaplica z kłódką (myli: Lombard jest otwarty od startu);
- ilustracja pomieszczenia (dziś `scene_chapel` – witraż z krzyżem);
- `sacrifice_leg_32` (+`_reduced`) – dziś Dłoń; `sacrifice_head_32` (+`_reduced`) – dziś maska Trofeum;
- `icon_sacrifice_leg_mini`, `icon_sacrifice_head_mini` – siatki 8×8 (placeholder, do akceptacji).
