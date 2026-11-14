# Ekran: Otwieranie Koperty + Drobny Druk (`scenes/screens/envelope/envelope_open_screen.tscn`)
> **D237 (14.11.2026):** stół Kopert nie pauzuje piasku – plakietka zasobów `m:ss` bez `PAUSED`; `PausedBadge` widoczny tylko przy faktycznej pauzie (menu Esc). Tło z pasków pauzy (D179) zostaje do decyzji autora (paski = znak pauzy).
Źródło: 03_ekrany §9, makieta `makiety_html/ScreenEnvelopeOpen.html` (HD 28.10), zrzuty `otwieranie_koperty_*`, `drobny_druk_oferta_demona`; DECYZJE E1–E7, D8, D18, D106 (zawartość ukryta cały czas), D108 (choreografia), D109 (Lak), D110, D111; kamień M8 §5, §7–9; `mechaniki/10_koperty_i_karty.md`.
Piasek: **stoi** – pauzę `&"envelope"` robi akcja `buy_envelope` / `open_offer` (UI pokazuje `PausedBadge` i paski).
Stan: **faza B (05.11.2026)** – podpięty prawdziwy stan (`run.envelopes.session`, `shop`, `run.hand`, `available_actions`); ekran otwiera/zamyka Piwnica na `screen_opened/closed {id: envelope}` (warstwa TopLayer). Zrzuty `art/previews/m8_faza_b/` (probe `tests/scenes/m8_screens_probe` – akcje GameAPI, podmiana wylosowanych kart tylko w probe).

## Układ (px ekranu 1920×1080, 1:1 z makiety)
| Strefa | Położenie | Treść |
| --- | --- | --- |
| Scena | 0…1384 × 1080 | tło `void-2` + paski pauzy `9p_stripes_pause` |
| Demon | (24, 24) 132×132 `PanelAvatar` (ramka `scab`), portret `demon_portrait` ×6; dymek `PanelSpeech` (176, 42) szer. 520 | `THE DEMON` + `ENV_SAY_<id>` |
| FINE PRINT | (176, 156) `FinePrintButton` | gdy demon coś podsuwa (nie na ekranie samego Drobnego Druku) |
| PausedBadge | prawy górny róg sceny, 28 od krawędzi | `TIME PAUSED · m:ss` |
| Nagłówek | y 262, środek sceny | nazwa Koperty `LabelPlaque` 32 `bone`, cień `ink` 4,4; pod nią sposób 16 `flesh` |
| Stół | (96, 330) 1192×480 | `void`, krawędź 4 `ink`, wewn. 4 `panel`; pas desek u dołu (`void-2` 64 / spoina `wall-seam` 4, listwa `panel` 4) |
| Koperta | środek stołu, dół 72 | `env_<id>` 66×46 ×3 = 198×138, pod nią `CLICK TO TEAR IT OPEN` 16 `bone-shade` |
| Karty | rząd od y 44 stołu, odstęp 32, wyśrodkowane | `FateCard` 240×344; podpis 16 na y +360 |
| Uwaga | (96, 836) | `THE ODDS ARE NOT SHOWN · RARITY APPEARS ONLY AFTER A CARD TURNS` 16 `flesh-dark` |
| Przyciski | y 900, środek, odstęp 24 | `ButtonSecondary`/`ButtonPrimary` 32, min. 260×88 |
| Prawy panel | x 1384, 528 (+ krawędź 4 `ink`, wewn. 3 `panel`), pad 24/28, odstęp 16 | `HourglassHud`; Krew i Dusze; `ENVELOPES · CLICK = BUY` + `EnvelopeRow` ×4; `HAND · n / m` + `+1 SLOT FROM A PERK` + mini-sloty 56 px (karta – ramka `alarm`, pusty – `9p_slot_dashed`); `ACTIVE EFFECTS · UNDER THE HOURGLASS` + `EffectChips`; dopisek perka |

Nieaktualne w makiecie: przyciski demo (`AGAIN (DEMO)`, `BACK TO THE CELLAR` – ekran zamyka akcja `take_envelope`), Czarna „Three minutes” (cena z danych: 2:00), `REROLL · 1/LIFE` → `REROLL ×n` (kamień), karta `MECHANISM`/`TINKER'S CRATE` (D14 – Złom).

## Tryby i stany
| Tryb (`mode`) | Koperta | Przyciski | Podpisy kart |
| --- | --- | --- | --- |
| `all` | Szara, Czerwona | `REVEAL ALL` (off, gdy wszystko odkryte) · `REROLL ×n` (gdy perk) · `TAKE` (gdy wszystko odkryte) | `CLICK TO REVEAL`, `BAD CARD` (`alarm`) |
| `one_of` | Popielata | `REVEAL ALL` · `REROLL ×n` · `TAKE THE PICKED` | `CLICK TO PICK` / `PICKED` (obrys `bone` 4); klauzula na karcie (`CLAUSE · …` `alarm`) widoczna przed wyborem; po wzięciu reszta `BURNED` |
| `blind` | Czarna | jak `all` (1 karta) | – |
| `all_or_nothing` | Drobny Druk | `REFUSE` · `SIGN` | dobra odkryta; zła rewersem z 1–3 pieczęciami `HIDDEN · n SEALS` – **bez rodzaju klątwy (D106)** |
| stan `hand_full` | po `TAKE` | `DISCARD` (po wyborze karty) | podtytuł `HAND IS FULL · PICK ONE TO DISCARD`, karty Ręki `IN HAND` + nowe `NEW` |

Stany logiki (`state`): `reveal` (są zakryte – klik = `reveal_card`) → `pick` (Popielata – klik = `pick_card`; dwie płoną `card_burn`, popiół zostaje, `BURNED`) → `ready` (`TAKE`); Drobny Druk `sign` (`REFUSE`/`SIGN`) → `ready`; po TAKE przy pełnej Ręce `hand_full`. Stanu `sealed` nie ma (Q-151 p. 2) – rozerwanie to taśma `env_<id>_open` przy otwarciu (klik pomija, „Ogranicz ruch” – bez). Przyciski: `enabled`/`why_disabled` (`WHY_*`) z `available_actions`; `TAKE` czeka na koniec obrotu (stan UI). Panel boczny: sklep (wiersze nieaktywne w trakcie – `WHY_ENVELOPE_OPEN`), `HAND · n / m`, żetony, dopisek `REROLLS LEFT THIS LIFE · n` / `FREE ×n`.

Krew ograniczona: ilustracje/efekty `_reduced` od Animatora (iskry `blood`), żeton haka `chip_hook_reduced`. Ogranicz ruch: karta od razu w stanie końcowym (bez obrotu, wstrząsu, pętli), holo rz. 7 statyczne (`frozen`).

## Juice (D108 – rosnąca choreografia, bez fałszywego near-miss)
Sekwencja gra dopiero, gdy stan pokazuje kartę odkrytą (wynik ustalony w `card_revealed`): [Drobny Druk po SIGN – `card_seal_break_<n>`] → [wahanie nad rewersem: rz. 5–6 `card_hesitate` 0,33 s, rz. 7 `card_hesitate_r7` 0,67 s, drżenie 1 px – D108, Reżyser] → obrót `card_flip` (taśma, taki sam dla każdej karty; bez skali ułamkowej) → awers → efekt wg prawdziwej rzadkości `card_reveal_r1..r7` (rz. 5 `_reduced` przy krwi ograniczonej), rz. 6 + wstrząs 2 px, 7 + holo zostaje (shader `demonic_holo` – tokeny `bone/alarm/blood` przesuwane skokowo `floor(TIME*6)`), zła `card_reveal_bad` + drganie 1 px ×4. REVEAL ALL – karty po kolei co 0,2 s. Podpis pod kartą pojawia się po obrocie. Brak taśmy → krok pominięty.

## Elementy
| Element | Węzeł / komponent | Dane | Akcja `GameAPI.decide` | Grafika (`id`) |
| --- | --- | --- | --- | --- |
| Karta | `FateCard` (`scenes/ui/components/fate_card.tscn`) | karta sesji | `reveal_card {index}` / `pick_card {index}` / `discard_for_hand {index}` | `card_back`, `card_back_seal1..3`, `card_frame_r1..7`, `card_frame_bad_r1..6`, `card_art_<id>`, `card_art_missing` |
| Rozerwanie | `TextureRect` + `UiAnim` | `envelope` (przy otwarciu) | – (sesja startuje rozerwana) | `env_<id>_open` |
| Wiersz Koperty | `EnvelopeRow` (`scenes/ui/components/envelope.tscn`) | `shop.rows` / `available_actions` | `buy_envelope {envelope}` | `env_<id>_small`, `icon_blood`, `icon_soul`, `ui_hourglass_small` |
| Oferta | `FinePrintButton` (`scenes/ui/hud/fine_print_button.tscn`) | `demon.offer` | `open_offer` | `env_fine_print_small` |
| Żetony (ikona 16×16 ×2 = 32 px, odstęp 8 – jak `.bt-chip`) | `EffectChips` | `run.chips` | – | `chip_*`, `icon_effect_*` |
| Przyciski | `Button` | `available_actions` (`enabled`, `why_disabled`) | `reveal_all`, `reroll_envelope`, `take_envelope`, `sign_fine_print`, `refuse_fine_print` | Theme |

## Dane (API.md §2.3, §4.6 – Q-151)
`EnvelopeOpenScreen.refresh()` czyta `Run.snapshot()` co 1/4 s i po zdarzeniach (`card_revealed`, `card_picked`, `card_burned`, `envelope_rerolled`, `fine_print_signed`, `hand_full`):
```
run.envelopes.session = {envelope, mode, state: reveal|pick|ready|sign|hand_full, phase, picked, reroll_left, say_key,
  cards: [{revealed:false, seals, index} | {revealed:true, index, id, rarity, is_bad, kind, timing, name_key, desc_key,
          desc_args, art_id, chosen, burnt, clause {} | {id, key, desc_key, args}}],
  hand_pending {cards: [... + new: bool]}, free, price, rerolled, can_reroll}
run.envelopes.shop[] {envelope, mode, cards, price, bought, enabled, why, free_ok}, free, fine_print_next_s
run.hand {cards, slots, max_slots, open}
```
Zakryta karta nie niesie `id`/`rarity`/`is_bad` (E2/D106). Liczby na karcie tylko w opisie (`desc_args`, TextFmt) – bez osobnych pól ładunków/czasu; pasek karty `RODZAJ · NOW|HAND|LIFE`. Opis: Pixelify 22, max 4 linie (z klauzulą 2), dłuższy – wielokropek, pełny tekst w podpowiedzi karty. Żetony (`run.chips`) – `charges`, `debt_s` + `remaining_s`, `kind: blessing` + `permanent`.

| Żeton | `icon_id` | Karta |
| --- | --- | --- |
| Naoliwione Tryby | `chip_oil` | OILED GEARS |
| Pełne Ręce | `chip_hands` | FULL HANDS |
| Łut Szczęścia | `chip_luck` | STROKE OF LUCK |
| Rzeźnicki Hak | `chip_hook` (+`_reduced`) | BUTCHER'S HOOK |
| Osełka | `chip_whetstone` | WHETSTONE |
| Passa | `chip_streak` | HOT STREAK |
| Cichy Piasek | `chip_quiet` | QUIET SAND (Łaska) |
| Szczerość | `chip_candour` | CANDOUR (Łaska) |
| Ciepły Chór | `chip_cell` | WARM CELL/CHOIR (Łaska) |
| Łaska Prób | `chip_mercy` | MERCY OF TRIALS (Łaska) |
| Welon | `chip_veil` | MOURNING VEIL (Łaska) |
| Pokuta | `chip_atonement` | ATONEMENT (Łaska) |
| Zatrzymana Klepsydra | `chip_stilled` | STILLED GLASS |
| Pożyczka (dług) | `chip_loan` (= `icon_effect_debt`) | DEMON'S LOAN |
| Lak (D109) | `chip_wax` | `WAX 1×` |
| Przekleństwa | `icon_effect_curse` | karty złe z czasem/ładunkiem |

## Brakujące API i grafika
- API: brak (Q-151 zamknięte). Teksty: opisy kart dłuższe niż 4 linie Pixelify 22 (EN `torn_down`; PL m.in. `last_trial`, `torn_down`) – Q-162 (Projektant).
- Ilustracje: 25 kart D107 + Lak (`card_art_<id>`, status `missing` → `card_art_missing`), przerysowanie `scrap_handful`/`scrap_crate`/`warm_choir` (dziś aliasy starych `mechanism`, `tinkers_crate`, `warm_cell`); żetony M8 placeholdery (`04_assety.md` DO NARYSOWANIA).
- `env_black_idle` – bez miejsca w grze (brak stanu zamkniętej Koperty).
