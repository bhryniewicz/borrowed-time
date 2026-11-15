# Ekran: Lada Demona (`scenes/screens/counter/counter_screen.tscn`)
Źródło: M4 §8, makieta systemu `ScreenDemonCounter` (v138, D56 – wzór; demon wariant B, D73), `03_ekrany.md` §2, DECYZJE Z6, D24, D69–D76, `mechaniki/08` §2.5, `mechaniki/API.md` (akapit „Lada i Zaplecze”, Q-086).
Piasek: **płynie** (D237, 14.11.2026) – `decide(open_counter)` otwiera nakładkę, `close_screen` zamyka; bez `push_pause`. Notka zakładki DEMON i podpowiedź karty: „The sand keeps falling”.

## Z08 – kucie pierścieni i Sito w Ladzie (14.11.2026, D207, D220, D223) – OBOWIĄZUJE

- Półka Krwi: `crowd` **WYKUJ PIERŚCIEŃ** w miejscu dawnej Daniny (230, 354); półka Dusz: `sieve` **SITO** (1190, 516). Zakup `buy_counter {item}`; karta: kategoria `CHUTE`, linia stanu `CROWD n / max` / `SIEVE n / max` z `preview {level, max}` akcji, cena liczbą. Ikony `counter_crowd` / `counter_sieve` – placeholdery (ikony Tłumu/Sita 64 px), towary DO NARYSOWANIA.
- Danina (`tribute`) usunięta z Lady (D223) – wpisy `counter_tribute`, `counter_item_tribute` zdjęte z manifestu (plik `item-tribute.png` zostaje do Daniny Z24).
- Wykucie → w Piwnicy `ring_forged {index}`: nowy pierścień opada skokami i sypie iskry (`RingForgeFx` – placeholder kodem; taśma `cellar_ring_forge_sparks` – Animator, Q-282). Tooltip Zsypu tylko pokazuje poziomy (bez przycisku Sita).
- Pole gry sięga dołu ekranu (Z05) – przy otwartej nakładce Ręka i dymek Piwnicy są schowane (nakładka ma własnego demona).

## Układ (px pola 1416×960 = makieta `.ov`)
- Tło `bg_counter` 472×320 ×3; tablica ramy `THE DEMON'S COUNTER`; `PausedBadge` Piwnicy tylko przy faktycznej pauzie (D237: Lada nie pauzuje).
- Napisy działów `PanelRoomWall`: `PAID IN BLOOD` (42,196), `PAID IN SOULS` (994,196), `PAID IN YEARS` (592,630, nad ladą).
- Demon 74×81 ×3, oś x 708, góra 330; lada `counter_desk` ×3 (y 556), ręce ×3 (y 548).
- Towary ×5 – środek podstawy: lewa ściana `discount` (100,354), `crowd` (230,354; Z08 – dawniej `tribute`), `hire_executioner` (360,354), `frenzy` (100,516), `quartz` (230,516); prawa `ransom` (1060,354), `grace` (1190,354), `hire_confessor` (1320,354), `garnet` (1060,516), `sieve` (1190,516); lada `seal` (510,570), `break_shackle` (600,570), `last_chance` (906,570). Cena `PanelPtag` 8 px pod podstawą; wybrany towar uniesiony o 6 px + strzałka `counter_arrow` ×3.
- Dymek demona `PanelSpeech` (dół-środek 708,300, maks. 380): `THE DEMON` + `say_key` wybranego / powitanie / zakup / brak środków.
- Karta wybranego `PanelOffer` (438,700, 540): nazwa 32 + kategoria 16, opis (Pixelify 22), linia stanu 16 `flesh`, wybór Maszyny (Szał), cena 32 + `BUY`. Bez wyboru `PanelOfferHelp`: podpowiedź + notka o Onyksie/Opalu.
- `BACK TO THE CELLAR` (`ButtonSecondary`, 40 od lewej, 22 od dołu), Esc.

## Elementy
| Element | Węzeł / komponent | Wariant Theme | Dane | Akcja | Grafika |
| --- | --- | --- | --- | --- | --- |
| Towar | `TextureRect` ×5 (klik) | – | `run.counter.items[]` (`icon_id`, `section`) | wybór (stan UI) | `counter_<item>` (aliasy → `counter_item_*`, `icon_crystal_*`, `icon_helper`, `icon_confessor`) |
| Cena | `PanelPtag` / `PanelPtagDone`; **M9: cena w latach** – plakietka `scab` (krawędź 3 `ink`) + ikona Lat ×2, liczba `bone` (L6 „osobny kolor” = `scab` + ikona, bez nowego tokena) | `LabelDark`; brak środków `alarm`; NOT YET – cena `flesh-dark`; SOLD OUT / MAX | `price`, `currency`, `why` | – | `icon_blood`, `icon_soul`, `icon_years` |
| Demon | `TextureRect` + `UiAnim` | – | `section` wybranego, `counter_bought` | klik = odznacz | `demon_counter_idle/look_left/look_right/pleased` (taśmy), `demon_counter_centre` |
| Karta | `PanelOffer` | `LabelPlaque`, `LabelBody`, `LabelMuted` | `name_key`, `desc_key`, `effect` → kategoria, oferta `offer`/`offer_max` + `restock_left_s` (`OFFER 2 / 2 · RESTOCK 4:59`), Okup `ransom_pct`/`ransom_cap`, `uses`/`limit`, `milestone` | `BUY` → `buy_counter {item[, machine]}`; zablokowany → `WHY_*` | – |
| Szał – Maszyna | `HFlowContainer` przycisków 16 | `ButtonSecondary` / wybrana `Button` | akcje `buy_counter {item: frenzy, machine}` | wybór (UI) → `BUY` | – |
| Skrót w panelu | `DemonTab` (zakładka DEMON) | `PanelMapLabel` | items M4 | `open_counter` / `close_screen` | – |

## Stany
domyślny (nic nie wybrane, demon `idle`) / wybrany towar (strzałka, spojrzenie w lewo/prawo) / brak środków (cena `alarm`, `BUY` → `CAN'T AFFORD`, dymek `UI_COUNTER_SAY_POOR`) / kupiony (`pleased` 1,5 s) / wyprzedany (`SOLD OUT`) / kolejny kamień (`NOT YET · M6/M9`, cena liczbą) / ogranicz ruch – demon na klatce 0 / krew ograniczona – bez zmian (brak krwi na ekranie).

## Nieaktualne w makiecie
`SEAL 8` (D24: 5 – z danych), Furia = Szał `FRENZY` (+50%, ROBOCZE), ceny – z danych; awatar demona w lewym górnym rogu ramy (v3) – w grze bez (W2: demon stoi za ladą).

## Brakujące API i grafika
Brak (Q-086 zamknięte). Kwestie demona `COUNTER_*_SAY` – Projektant; teksty `UI_COUNTER_SAY_*` robocze (Grafik).

## M9 – dział Lat (faza B, 07.11.2026)
- Na ladzie (`PAID IN YEARS`): Pieczęć `seal` (510, 570), Zerwanie `break_shackle` (600, 570), Ostatnia Szansa `last_chance` (906, 570) – aktywne od M9; cena w latach na plakietce `scab` z ikoną Lat. Danina (`tribute`) stoi na półce Krwi (płacona Krwią, daje +2 lata).
- Zerwanie: karta wybranego towaru pokazuje przyciski noszonych Kajdan (`small_button`, nazwa; podpowiedź – efekt liczbami) – wybór = stan UI, `BUY` → `buy_counter {item: break_shackle, shackle}`; bez wyboru przycisk `PICK THE SHACKLES TO BREAK`; Ostatnie Kajdany nie mają akcji (nie do zerwania); bez Kajdan – `NO SHACKLES` (`why: no_shackle`).
- Odświeżanie po `years_changed`, `shackle_picked/broken`, `seal_armed`, `stage_sealed`, `last_chance_armed`.

## Feedback 14.11 – nowe pozycje (D243, Z14, Q-292)
- Półki: `+1 SLOT` (`floor_slot`) na drugiej półce Krwi (360, 516); „na posadzce” pod półkami Krwi (dół 692): Upust Krwi `bloodletting` (90), Prasa `press` (194), Hartowanie `temper` (290) – rząd przesunięty w lewo, żeby kowadło nie wchodziło na świece (feedback 14.11). Towary – placeholdery v3 `counter_floor_slot`, `counter_bloodletting` (+ `_reduced`), `counter_press`, `counter_temper` (`display_scale` 0,4).
- `requires_unlock` (Prasa, Hartowanie) przed odblokowaniem (`why: locked`): sylwetka towaru (`modulate` `ash-light`), plakietka `LOCKED` (jak MAX / SOLD OUT), w karcie `UNLOCKED BY A COG OF THE MACHINE TREE`, przycisk `LOCKED`.
- Hartowanie: wybór Maszyny w karcie jak Szał, przy przycisku poziom `· TEMPER n`; cena w karcie = `cost` akcji wybranej Maszyny (`price.mode machine_level`); koniec listy cen → `MAX` (`why: limit`).
- `+1 SLOT`: linia stanu `FLOOR SLOTS n / max` (`slots_total` ze snapshotu, `max` z `desc_args`); `why: floor_full` → plakietka `FLOOR FULL`.
- Najem pomocnika: `why: no_free_machine` → przycisk `NO FREE MACHINE` (D242).

## Waluty 15.11 – czas za waluty (D256, Q-317)
- Półki (`SHELF`, środek podstawy): `hour_vial` (Fiolka Godziny, Krew) – (386, 692), koniec rzędu 3 działu Krwi; `soul_wick` (Knot Duszy, Dusze) – (1320, 516), wolne miejsce rzędu 2 działu Dusz; `credit_hour` (Godzina na Kredyt) – (1190, 692), posadzka pod półkami Dusz (płaci Danina, nie Krew – brak miejsca w dziale Krwi).
- Ikony v3 (placeholdery, `art/v3/gen_waluty_15_11.py`, 240×280 ×0,4): `counter_hour_vial` (fiolka-klepsydra, wosk), `counter_soul_wick` (świeca z kości, blady płomyk), `counter_credit_hour` (weksel z klepsydrą i pieczęcią, łańcuch). Bez krwi – bez `_reduced`.
- Kredyt (efekt `sand_on_credit`, cena 0): plakietka ceny zamiast „0 Krwi” – kielich Daniny (`icon_tribute`, `_reduced` przy krwi ograniczonej) + `+50% ×2` (`desc_args`); powody `debt_active` / `no_tribute` – ciemna plakietka `IN DEBT` / `NO TRIBUTE`, przycisk z powodem; linia stanu `1 / 2 · DEBT ×1.5 · 2`.
- Zrzuty: `16_waluty/q317_counter.png`, `q317_counter_debt.png`.
