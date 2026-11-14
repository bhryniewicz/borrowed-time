# Ekran: Stół kreślarski + oferta schematu (`scenes/screens/schematics/`)
> **D237 (14.11.2026):** Stół kreślarski nie pauzuje piasku – pigułka `m:ss` bez `TIME PAUSED`, sam licznik odświeżany w `_process` (płynący piasek nie przebudowuje ekranu).
Źródło: kamień M5 §8, makieta systemu `ScreenSchematics` (v141, kanon S1–S7, D4, D5b, D15 – D56), `03_ekrany.md` §14, okno oferty `ScreenSchematicOffer` (system, faza B – wzór okna Drobnego Druku), `mechaniki/09_schematy.md`, `mechaniki/API.md` §2 „Stół kreślarski i oferta”, Q-104, Q-107.
Piasek: **stoi** – `open_drafting` → `push_pause(&"drafting")`, `open_offer` → `push_pause(&"offer")` (ttl oferty też stoi); `close_screen` / `pick_offer` / `decline_offer` zdejmują pauzę. Piwnica pokazuje sceny po `screen_opened {id: drafting|offer}` (Stół na warstwie `TopLayer` nad prawym panelem, oferta w `PlayField/BuildLayer`), zamyka po `screen_closed`.

## Stół – układ (px ekranu 1920×1080)
- Tło: `theme_9p_stripes_pause` (Tile) na całym ekranie (D57).
- Pergamin `schem_parchment` (`_reduced` przy krwi ograniczonej) ×3 od siatki (10,34) = (30,102).
- Kolumny rodzin (siatka 640×360): Wyrok 84, Próba 231, Pokuta 378; tier II ±32 (strona wg `pos.x` węzła względem tier I rodziny); rzędy: tier I 292, II 216, III 140, legendarny 76; nagłówki rodzin y 38 (`VERDICT · 2 / 4 · BLOOD`, kwadracik rodziny 16, `LabelTitle` `void` + waluta `flesh-dark`).
- Linie tuszu (Bresenham ×3, `SchemEdges`): oba kupione – ciągła 2 px `void`; poprzednik kupiony – kreski 3/5 `void`; legendarna – 2/4 `scab`; reszta – kropki co 3 `flesh-dark`. Szyna 47 px siatki pod środkiem wyższego węzła (pod podpisem).
- Węzeł 58×58 ×3 (`SchemBits.node_art`): ramka `schem_node_<bought|available|goal|locked|legendary>`, rysunek `schem_ink_<machine>` (kupiony/dostępny), sylwetka `silhouette_<id>` (cel + `known`), kłódka `icon_lock_closed` (legendarny), pieczęć `schem_seal` (kupiony, poza startową), `schem_seal_goal` (cel), `schem_node_selected` (wybrany). Nieznana Maszyna (cel/zamknięty tier II+ bez `known`) – `???` (40 `flesh-dark`) i nazwa `???`.
- Podpis pod węzłem: nazwa 16 `void` na `bone-shade` + stan (`STARTING`, `BOUGHT`, `BOUGHT · OFFER`, `LOCKED`, `VERDICT 34/30`, `BUY · 1:15`) w kolorze stanu (`scab` / `void` / `flesh-dark`). Cena bez piasku (tier I, P-032) – bez „0:00”: `BUY · 15 SOULS` (waluty/Złom z `price`), cena zerowa `BUY · FREE` (`UI_PRICE_FREE`); w ramce kosztu wiersz piasku tylko przy `sand_s > 0`; piasek po zniżce Warsztatu (P-036) zaokrąglany w górę (`SchemBits.price_short` / `sand_text`, Q-116). Tooltip: nazwa · stan + cel `SCHEM_GOAL_*` (Q-107).
- Górny pasek 96 px (`void`, krawędź 4 `ink`): `DRAFTING TABLE` 40 + `Schematics · this life only` (Pixelify 22 `flesh`), pigułka `TIME PAUSED · m:ss` (`bone`), `MACHINES n / 12`, Krew, Dusze, Złom, 4 kryształy, `BACK` (`ButtonSecondary`).
- Panel boczny (1368, 96, 548×984, `void-2`, lewa krawędź 4 `ink`, margines 28/20): karta węzła ×3 (66 px `bone-shade`), nazwa 24, `BUILDS` + Maszyna ×2 (`art_id`), linia `VERDICT · TIER II · 2 SLOTS`, plakietki `SERIES n` / `SIN · …` (`scab`) / `CRYSTAL SLOT`, opis z `desc_args` + reguła (`TextFmt.text(def, "rule_key")`), ramka kosztu (`SCHEMATIC COST` / `PAID`: Krew, Dusze, piasek „paid at once”, Złom `have / need`, kryształy `have / need` + kafle wyboru `SPEND WHICH CRYSTAL?` – podświetlony automat `crystals_auto`, klik dodaje/zdejmuje), ramka celu (`GOAL` / `GOAL MET!`: wiersze `SCHEM_GOAL_FAMILY_FMT` + tier III `SCHEM_GOAL_LOOT_<F>_FMT` z paskami; ominięty – `UI_SCHEM_GOAL_WAIVED`), przypomnienie D15 (`flesh`), przycisk `ButtonLg` na dole.

## Oferta – układ
- Przycisk na dolnym pasku (`OfferButton`, `.bt-fpo`, x 1078 / y 942 ekranu): krawędź 4 `scab`, `schem_seal` ×3, `SCHEMATIC OFFER` 24, `CLICK TO SEE` 16 `flesh`, pasek 200×8 (`flesh`, `left_s / schematics.offer_ttl_s`), czas `0:20`. Widoczny, gdy `schematics.offer` niepusta i nic nie jest otwarte; dymek demona `OFFER_SAY_n` obok (W2).
- Okno (pole gry 232,176; 1080×680, `PanelOffer`): `SCHEMATIC OFFER` 32 + `PICK ONE · OR NONE` 16 `flesh`, pigułka `OFFER LEFT · 0:20`; trzy karty `schem_offer_card` ×2 (240×344, odstęp 40) – rysunek tuszem ×2 w oknie karty (72,36), nazwa 16 `void`, rodzina · tier (`scab`), tier II `FREE · YOURS NOW` / `NO GOAL · NO PRICE`, tier III `NO GOAL · PAY LATER` + cena liczbami (F9); pod kartą `PICK` (`ButtonPrimary`); nota (Pixelify `flesh`); `REFUSE` (`ButtonSecondary`), `REROLL · 3 YEARS` (disabled, tooltip `WHY_NOT_YET` – M9).

## Elementy
| Element | Węzeł / komponent | Wariant | Dane | Akcja | Grafika |
| --- | --- | --- | --- | --- | --- |
| Węzeł | `SchemBits.node_art` + `RoomBits.clickable` | – | `schematics.nodes[]` (`state`, `known`, `offered`, `pos`, `requires`) | wybór (stan UI) | `schem_node_*`, `schem_ink_*`, `silhouette_*`, `schem_seal*`, `icon_lock_closed` |
| Przycisk zakupu | `Button` `ButtonLg` | disabled `void-2` | akcja `buy_schematic` (`enabled`, `why_disabled`, `preview.crystals_auto`) | `buy_schematic {schematic, crystals?}` | – |
| Kafle kryształów | `SchemBits.box` | krawędź `bone` = wybrany | `run.crystals` (zapas ogólny) | – (parametr `crystals`) | `icon_crystal_*` |
| `BACK` / Esc | `ButtonSecondary` | – | – | `close_screen` | – |
| Przycisk oferty | `OfferButton` | `.bt-fpo` | `schematics.offer.left_s` | `open_offer` | `schem_seal` |
| Karta oferty | `schem_offer_card` + `PICK` | `ButtonPrimary` | `offer.cards[]` (`id`, `family`, `tier`, `free`, `price`) + węzeł | `pick_offer {schematic}` | `schem_offer_card`, `schem_ink_*` |
| `REFUSE` / `REROLL` | `Button` | `ButtonSecondary` / disabled | akcja `reroll_offer` (`cost.years`, `why_disabled`) | `decline_offer` / `reroll_offer` | – |

## Stany
domyślny (pierwszy węzeł `available`, potem `goal`) / brak środków (wiersz kosztu `alarm`, przycisk `NO BLOOD`, `MISSING n SCRAP`, `NO SAND`, `NO CRYSTAL`) / cel niespełniony (`COMPLETE THE GOAL`) / zamknięty (`NEEDS TIER I VERDICT`) / kupiony (`BOUGHT · BUILD IN MACHINES`, startowa `STARTING MACHINE`) / legendarny (`NOT IN THIS LIFE`) / krew ograniczona (`schem_parchment_reduced`) / ogranicz ruch (zakup bez taśm tuszu i pieczęci – od razu stan końcowy).

## Juice
Zakup: `schematics_ink_blot` (×3, nad węzłem) i `schematics_seal_stamp` (w rogu pieczęci) raz, potem statyczna pieczęć. Pergamin płonie przy końcu życia – później (§13 `05_animacje.md`).

## Na posadzce i w HUD (M5)
- Seria: dymek `PanelPull` `1/2 · WAITING 0:07` nad Maszyną w stanie `occupied` (`victims_count`, `series_size`, `series_wait_left_s`).
- Podest bryły 2/4 Gniazd: płyta `void-2` (krawędź `void`, blik `panel`) 48 px przy dolnej krawędzi zajętych komórek (robocze do docelowych brył).
- Grzech Maszyny: `icon_sin_<sin>` ×1 w lewym dolnym rogu płyty; podgląd celu przy zaznaczonej ofierze: Słój `40 / 45 / 15` (`p_survive`/`p_die`/`p_backfire` z `preview`), Kołowrót `+20%` (`series_bonus_pct`).
- Dymek Maszyny: `SERIES n · SIN · …`, reguła `TextFmt.text(def, "rule_key")`, Słój `LIVE 40% · DIE 45% · BACKFIRE 15%` (D83, F9; trzy liczby ze snapshotu, `p_die` – Q-112; wiersz zawijany w 268 px). Cewka: `TRIAL p%` + reguła z rolami (dwa wyniki – komplet).
- Odbicie Słoja: taśma `backfire`(`_reduced`) + `−0:15` `alarm` (`machine_backfired.removed_s`).
- Żeton `SLOW SAND 0:10` (`chip_slow_sand` 16×16).
- Zakładka MACHINES: `DRAFTING TABLE` (`open_drafting`) + `n READY · m GOAL MET!`.
- Drzewo Blizn: perk z wyborem (Remembered Drawing) – tooltip `CHOICE · FAMILY · VERDICT · CLICK TO CHANGE`, klik w wyryty węzeł = `choose_perk_option` (następna opcja).

## Brakujące API i grafika
API – brak. Grafika: docelowe bryły 2/4 Gniazd (podest roboczy), pergamin płonie (Animator, później).
