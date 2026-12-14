# Ekran: THE MACHINE – drzewko Maszyny (`scenes/screens/upgrade_tree/upgrade_tree.tscn`)

> **Od 21.11.2026 obowiązuje układ v2 (D269 etap 1, Q-330) – sekcja „Drzewko w runie v2” na końcu.** Sekcje „Układ”, „Drzewko” (przesuwany świat 960×700, ×2/×3, minimapa, 70 zębatek, ranga I–V ramką) i lista TOTALS opisują wersję sprzed D269 i są nieaktualne tam, gdzie się różnią.
> **D237 (14.11.2026):** drzewko nie pauzuje piasku – pigułka górnego paska `m:ss` (bez `TIME PAUSED`), w panelu `SAND LEFT` + timer + `LIFE n` (było `PAUSED · LIFE n`); `sand_changed` `flow` odświeża tylko liczniki, planszę – gdy zmieni się stan węzłów lub dostępność `buy_upgrade`. Przesuwanie planszy kończy się też bez zwolnienia LPM nad polem (ruch myszy bez wciśniętego LPM, `picked` zębatki, ukrycie ekranu).
Źródło: kamień M10 §2, §5, §8–9; system designu – sekcja **Ekrany · Perki w grze** (render `Machine/machine-hd-screen.png`, `machine-hd-tree.png`, `machine-hd-icons.png`, stub `views/ScreenUpgradeTree.html`), README „Trzy drzewka – trzy materiały”, `SchemNode`, `GearSpin`; `03_ekrany.md` §8; DECYZJE U1, U2, D3, D132, D145; `perki/02_drzewko_maszyny.md`; `mechaniki/API.md` §2.5, §3 (M10), §4.8; KOLEJKA Q-191, Q-194, Q-196, Q-197.
Piasek: **stoi** – `open_upgrade_tree` → `push_pause(&"upgrade_tree")`, `close_screen` zdejmuje. Piwnica pokazuje scenę po `screen_opened {id: upgrade_tree}` na warstwie `TopLayer` (jak Stół kreślarski), zamyka po `screen_closed`.

## Wejście
- Przycisk **`THE MACHINE · M`** (ikona napędu `icon_cog_hub` ×2 + Silkscreen 16, `ButtonSecondary`, 44 px) na całą szerokość pod siatką zasobów prawego panelu Piwnicy (miejsce przyjęte 07.11) → `decide(open_upgrade_tree)`. Do pierwszego otwarcia (`Meta.tutorial_flags.FIRST_UPGRADE_TREE` – samouczek ustawia ją na `screen_opened {id: upgrade_tree}`) ramka 3 px `bone` miga co 0,5 s (`MACHINE_PULSE_S`, ROBOCZE); „Ogranicz ruch” – ramka stała (kamień §10).
- Klawisz **`M`** w Piwnicy (`cellar.gd`): drzewko na szczycie → `close_screen`, inaczej `open_upgrade_tree`, gdy akcja dostępna (inny ekran otwarty → nic).

## Układ (px ekranu 1920×1080)
- Tło `void`.
- **Górny pasek** 96 px (`void-2`, dolna krawędź 4 `ink`): `THE MACHINE` (`ACTION_OPEN_UPGRADE_TREE`, `LabelPlaque` 32, cień 3 px `scab`) + podtytuł Pixelify 22 `flesh` (`UI_UT_SUB`); pigułka `bone` `TIME PAUSED · m:ss`; po prawej plakietka `icon_cog_hub` ×2 + `n / 70 COGS` (`LabelTitle`).
- **Pole rysunku** (28, 120) 1372×936, ramka 4 px `ink`, wnętrze przycina świat:
  - świat = rysunek 960×700 (`balance.json → upgrade_tree.geometry`, pozycje `MachineNodeDef.pos`) ×3 (domyślnie) albo ×2; tło `void`, siatka `wall-seam` co 16 px rysunku (1 px rysunku grubości);
  - przesuwanie przeciąganiem (próg 8 px), margines 96 px poza rysunkiem; kółko myszy = ×3 / ×2 wokół kursora;
  - przyciski `×2` `×3` `CENTER` w prawym górnym rogu (16 px od krawędzi; aktywna skala – tło `bone`, napis `void`);
  - podpowiedzi `DRAG MOVE · CLICK SELECT · ENTER INSTALL · C CENTER` w lewym dolnym rogu (plakietki `void-2`);
  - **minimapa** 248×204 w prawym dolnym rogu: `MAP · CLICK TO JUMP`, kropki węzłów (napęd 8 px, reszta 4 px: kupione `bone`, dostępne `flesh`, za drogie `flesh-dark`, zablokowane `panel`, wybrany `bone-shade`), ramka widocznego wycinka 2 px `bone`; klik centruje widok.
- **Prawy panel** (1428, 96) 492×984, `void-2`, lewa krawędź 4 `ink`, margines 28/20:
  1. `SAND LEFT` + klepsydra ×4 + timer 64 + `PAUSED · LIFE n` (ramka `panel`);
  2. **`NodeCard`** (niżej);
  3. **`THIS LIFE · TOTALS`** + `n COGS`: dwie kolumny 190 px po statach drzewka (ikona ×1, krótka nazwa `UI_UT_SHORT_<KOD>` ≤ 10 znaków – pełna `STAT_<KOD>_NAME` w podpowiedzi, wartość 52 px do prawej), wartość z `run.upgrades.totals` przeliczona na jednostki tabeli przelicznikiem z definicji węzła (`shown / delta` – bez reguł), `–` = brak;
  4. `BACK TO THE CELLAR` (`ButtonSecondary` 64 px) na dole.

## Drzewko
- **Napęd** (`hub`) w (480, 350) rysunku: `cog_hub` 60×60 – duża zębatka `flesh` ze szprychami i klepsydrą; obrót (taśma `cog_hub_spin`, Animator), gdy kupiono ≥ 1 zębatkę.
- **4 gałęzie**: DRIVE → (prawo), SPRING ← (lewo), HOOK ↑, FLOOR ↓; 3 tory na gałąź, NOTABLE w środku toru 7-węzłowego (k = 3), KEYSTONE za końcem toru środkowego.
- **`GearNode`** (`scenes/ui/components/gear_node.tscn`, `scripts/ui/gear_node.gd`) – kadr 32 / 40 / 48 px rysunku (normal / notable / keystone; dane `gear_size` 24/32/48 = zębatka bez zębów), skala całkowita jak świat:
  - zębatka `cog_gear_<kind>_<tone>` (installed `flesh`→`bone-shade`, available żelazo `panel`→`ash-light`, locked `void-2`/`panel`);
  - ramka rangi malowana pod płytką (pas 2 px; keystone – dwa pasy): ranga I `ash-light`, II `flesh-dark`, III `flesh`, IV `blood`, V `alarm` (README systemu); zablokowana – `panel`, ranga IV–V `scab`;
  - płytka `cog_plate_<kind>` (nity, wnęka okienka 16×16), zablokowana `cog_plate_<kind>_locked` (okienko w paski 45° `void`/`void-2`);
  - ikona `icon_cog_<slug>` 16×16 (z `MachineNodeDef.icon_id`); zablokowana – **monochrom w tokenach żelaza** shaderem `shaders/mono_locked.gdshader` (`void` / `panel` / `ash-light` wg jasności, alfa 0/255 – **bez przezroczystości**);
  - available / poor: obwódka płytki 1 px rysunku `bone`; selected: narożniki 6 px `bone`;
  - kupiona kręci się: taśma `cog_gear_<kind>_spin` (pierścień parzysty) / `_spin_rev` (nieparzysty – sąsiednie zębatki w przeciwne strony) przez `UiAnim`; bez taśmy – klatka statyczna.
- **Plakietki pod węzłem** (natywne UI, 144 px szer., Silkscreen 16 na `void-2`, krawędź 2 `ink`): wartość (`+3%`, `-2 S`, `+1`, `1/5 ×2` – `shown` + `unit` z danych; zablokowane `flesh`, reszta `bone`); KEYSTONE z nazwą (`IRON HEART -15%`); przy ×3 dla `available`/`poor` druga plakietka z ceną `⧗ 0:10` (`poor` – cena `alarm`). Przy ×2 cena tylko w karcie.
- **Rury** (`PipeLayer._draw`, px rysunku ×skala): tylko poziomo i pionowo, przekrój 5 px (`void`, ściana, wnętrze 2 px, `void`); trasa prosto albo z jednym zagięciem (najpierw wzdłuż osi gałęzi od węzła bliżej napędu: napęd → k = 0 bocznego toru, koniec toru → keystone); na zagięciu złączka 7×7 z nitem `flesh-dark`; kołnierz 3×7 przy każdej zębatce. Stany: **pełna** (oba końce kupione) – ściana `ash-light`, wnętrze = piasek; **otwarta** (jeden koniec) – ściana `ash-light`, wnętrze `void-2`; **zablokowana** – ściana `panel`, wnętrze `void-2` z kreskami `panel` co 4 px.
- **Piasek** – `shaders/sand_flow.gdshader` na `ColorRect` wnętrza każdego odcinka pełnej rury: wzór `flesh` z ziarnami `bone` i cieniem `flesh-dark` przesuwa się skokowo (8 kroków/s) od rodzica do dziecka (`run.upgrades.flow`); kolory z `Pal` (uniformy), `frozen` = „Ogranicz ruch”.
- **Instalacja** (`upgrade_installed`): rura do nowego węzła wypełnia się od rodzica w 5 krokach przez `FILL_S` 0,5 s (ROBOCZE – czas poda Animator), odcinki po kolei; zębatka przechodzi na `installed` i kręci się; błysk płytki `cog_install_flash` (taśma Animatora; bez niej brak błysku). „Ogranicz ruch”: rura od razu pełna, wzór stoi, zębatki na klatce 0.

## NodeCard (`scenes/ui/components/node_card.tscn`, `scripts/ui/node_card.gd`)
- Ramka `void-2` / krawędź 3 `panel`, szer. 436.
- Nagłówek: `DRIVE · RING 3` (keystone: sama gałąź) + kwadracik koloru rangi + `TIER II`; napęd: `n COGS`. Rodzaj (`NOTABLE`/`KEYSTONE`) pod nazwą razem z premią (`NOTABLE · SPEED`, zawijany) – nagłówek krótki także po PL.
- Podgląd `GearNode` ×4 (notable/keystone ×3, napęd ×2) na `void` z ramką `panel`; obok nazwa (`NODE_*_NAME`, `LabelTitle`, wielkie litery), przy NOTABLE/KEYSTONE rodzaj · premia, wartość `LabelPlaque` 32 (`EVERY 5TH WAVE ×2`, `+1 STEP` – długie formy), stan (`AVAILABLE` `bone`, `NOT ENOUGH SAND` `alarm`, `INSTALLED`, `LOCKED · NEEDS A NEIGHBOUR` `flesh`).
- Opis Pixelify 22 `bone-shade`: gdy istnieje `NODE_<ID>_DESC` (dziś `NODE_HOOK_RC_3_DESC` – ŁAŃCUCH OKUPU, oba limity D145) – ten klucz, inaczej `STAT_<KOD>_DESC`; spec `{"v": ["@shown", "num"], "x<i>": ["@extra.<i>.shown", "num"]}` przez `TextFmt.desc` (kontrakt Q-194, Q-197, `perki/02` §4.4 – bez liczb w kodzie); napęd – `UI_UT_HUB_DESC`.
- Wiersz **`TOTAL · SPEED`  `-7% → -15%`** (ramka `void`): `total.shown_from` / `shown_to` z `buy_upgrade.preview.total` albo `Run.upgrades.total_preview(id)` – UI nie liczy (F9); strzałka rysowana pikselami (`NodeCard.Arrow`, Silkscreen nie ma `→`); zainstalowany – sama suma. Węzeł z `extra` (Q-197): w tej samej ramce po wierszu na każdy wpis `total.extra_totals` (`{stat, unit, shown_from, shown_to}`), odstęp 6; wtedy wszystkie etykiety krótkie – główna `UI_UT_SHORT_<KOD>`, dodatkowa `UI_UT_SHORT_STAT_<STAT>` (`TOTAL · RANSOM` / `TOTAL · KILL CAP`, PL `RAZEM · OKUP` / `RAZEM · ZABÓJSTWA`); etykieta zawijana (min. 120 px), więc nic nie poszerza karty 436 px. Kolumna `THIS LIFE · TOTALS` pokazuje tylko staty główne węzłów (limit zabójstw z `extra` – tylko w karcie).
- `SAND · PAID AT ONCE` + klepsydra ×3 + cena `LabelPlaque` (`poor` – `alarm` + `YOU HAVE m:ss` `alarm` – F9: brak piasku liczbą).
- `ButtonLg` 88 px: `INSTALL · 0:20` (enabled z `available_actions`) → `decide(buy_upgrade {node})`; `poor` – disabled `MISSING 0:51` (różnica ceny i piasku do wyświetlenia), tooltip `WHY_NO_SAND`; `INSTALLED · TURNING`, `LOCKED` – disabled. Napis, który w Silkscreen 32 nie mieści się w 436 px (PL `ZAMONTOWANA · KRĘCI SIĘ`), dostaje rozmiar 24 (`hd-title`) – karta się nie poszerza.

## Elementy
| Element | Węzeł / komponent | Wariant Theme | Dane (odczyt / zdarzenie) | Akcja `GameAPI.decide` | Grafika (`id`) |
| --- | --- | --- | --- | --- | --- |
| Przycisk w HUD | `Button` w `right_panel.gd` | `ButtonSecondary` | `available_actions` (`open_upgrade_tree`) | `open_upgrade_tree` | `icon_cog_hub` |
| Zębatka | `GearNode` | – | `run.upgrades.nodes[] {id, state, price}` + definicja (`UpgradeTreeSystem.all_defs()`) | wybór (stan UI) | `cog_gear_*`, `cog_plate_*`, `icon_cog_*`, `cog_hub`; taśmy `cog_gear_*_spin[_rev]`, `cog_hub_spin` |
| Rury | `PipeLayer` + `ColorRect` z `sand_flow` | – | `run.upgrades.flow`, sąsiedzi z definicji | – | shader |
| Karta | `NodeCard` | `ButtonLg` | `buy_upgrade.preview` (`total`, `price`, `state`), `why_disabled` | `buy_upgrade {node}` | j.w. |
| Sumy | `GridContainer` | – | `run.upgrades.totals`, `count` | – | `icon_cog_*` ×1 |
| Skala / CENTER / minimapa | `PanelContainer` + `RoomBits.clickable`, `MiniMap._draw` | – | – (stan UI) | – | – |
| `BACK TO THE CELLAR` / Esc | `ButtonSecondary` / `cellar.gd` | – | – | `close_screen` | – |
| Klawiatura | `_unhandled_key_input` | – | sąsiedzi z definicji | ← → ↑ ↓ wybór sąsiada w kierunku, Enter `buy_upgrade`, C centruje | – |

## Piwnica – nowe szanse (F9) i DOUBLE
- **Dymek Maszyny** (`MachinePopup`): wiersz `TROPHY 34% · SURVIVOR 30% · ×2 2%` z `machines[].trophy_chance`, `survivor_chance`, `double_chance` (0–1 → %, zero pomijane).
- **Podgląd położenia ofiary** (`MachineView.set_target`, preview `place_victim`): `×2 n%` (`scab`) przy DOUBLE > 0, ikona Trofeum ×1 + `n%` (Wyrok/Próba), `SURVIVOR n%` w Pokucie.
- **`cycle_doubled`** → dymek `×2!` nad Maszyną (`PanelPull`, ikona Krwi albo Duszy wg dopłaty) – `cellar.gd._toast`.

## Stany
- domyślny (tylko napęd; k = 0 wszystkich torów `available`);
- brak środków: cena `alarm` pod węzłem i w karcie, `YOU HAVE m:ss`, przycisk `MISSING m:ss` disabled (`void-2`, tekst `flesh-dark` z Theme);
- zablokowany: zębatka `panel`, paski 45°, ikona monochrom, wartość `flesh`, rury kreskowane;
- pauza: piasek stoi (pigułka `TIME PAUSED`), wzór w rurach płynie (to ruch ekranu, nie czas gry);
- krew ograniczona: nie dotyczy (drzewko bez krwi – materiał metal; ikony `icon_cog_iron_heart` i `keenedge` mają kropkę `blood` jako farbę/rdzę, nie rozlaną krew – bez `_reduced`);
- ogranicz ruch: zębatki stoją, piasek w rurach stoi, rura od razu pełna, bez błysku.

## Rozjazdy z makietą (D56 – wygląd wg systemu, mechanika wg DECYZJE)
- Render v2 pokazuje stare staty (COOLDOWN, QUEUE, STAINS, PICKUP, TO SAND, BLOOD CAP, CISTERN) – w grze od D269 (21.11.2026) 4 gałęzie × 3 tory po 5 pierścieni + KEYSTONE (64 węzły; tory `drive_bs/hp/tm`, `hook_dr/sz/wv`, `spring_bl/pr/so`, `floor_ch/hk/sc` – nazwy torów `UI_UT_LANE_<KOD>`, staty wg `perki/02` i propozycji D269 §2). Stare tory D3 / D145 / D150 (`hook_rc_3`, `spring_kc_6`/`spring_bc_6`) usunięte.
- Bez demona ×3 w górnym pasku i bez plakietki `PENDULUM II` (stara Maszyna serii A; W2 – demon nie stoi na stałe poza Ladą/Zapleczem). Pasek ma pigułkę czasu i licznik zębatek.
- Prawy panel 492 px (makieta 484) – wspólna szerokość z Drafting/Envelope; panel nie ma `×1.0` (piasek stoi).
- Nazwa wybranej premii w makiecie jest `alarm` – w grze `bone` (`alarm` tylko zagrożenie, zasada 8).
- Ikony 16×16 wycięte 1:1 z `machine-hd-icons.png` (14) + 7 nowych placeholderów (`aureola`, `aureola_moneta`, `kociol`, `crucible`, `hub`, `tally`, `ransom`).

## Brakujące API i grafika
- API: brak (kontrakt Q-191 kompletny; `extra_totals` – Q-196).
- `icon_cog_tally` (BUTCHER'S TALLY) i `icon_cog_ransom` – od D269 bez węzła; zostają w `assets.json` jako zapas.
- Ikony torów/KEYSTONE D269 (`icon_cog_bowl`, `bell`, `night_shift`, `jam`, `scrap`, `hand`) – kafle 128×128 w stylu v3 z `art/upgrade_tree/gen_d269_icons.py` (22.11, `placeholder` do akceptacji autora).
- Grafika DO NARYSOWANIA (docelowo): ikony premii robione skryptem (`aureola`, `aureola_moneta`, `kociol`, `hub`, `tally`, `ransom` + 6 ikon D269) – docelowo ręcznie w stylu paczki v3; animacje Animatora: `cog_gear_{normal,notable,keystone}_spin` / `_spin_rev`, `cog_hub_spin`, `cog_install_flash` (wpisy `missing` w `assets.json`) i czas wypełniania rury (`FILL_S`).

## Feedback 14.11 – zablokowany węzeł środkowy (D241, Q-292)
- Węzeł z `requires_all` (środek gałęzi na pierścieniach 2/4/6, NOTABLE środka) w stanie `locked` z niespełnionymi wymaganiami: obok plakietki wartości rząd kwadracików 12 px (×2: 8 px) – `ink`, zamontowany `blood` z blikiem `bone-shade`, brakujący `void-2` z obwódką `flesh-dark` (wzór Drzewa Blizn).
- Podpowiedź zębatki (`GearNode._make_custom_tooltip`) i karta węzła: `REQUIRES · n / m` + wiersz na wymaganie (kwadracik 20 px + nazwa i wartość węzła); stan w karcie `LOCKED · NEEDS BOTH SIDE COGS`. Dane: `buy_upgrade.preview.requirements`, bez akcji – `requires_all` + stany węzłów.
- Rury jednokierunkowe (`one_way_to`, bok → środek, koniec toru → KEYSTONE): grot schodkami `bone` z obrysem `void` na środku najdłuższego odcinka rury, w kierunku dozwolonego wejścia.

## Waluty 15.11 – ceny w Krwi / Duszach (D255, Q-317)
- Dane: `cost` {blood, souls, sand_s} i `currency` z `run.upgrades.nodes[]` / `preview` akcji `buy_upgrade`; `price` to już **tylko dopłata piasku** (NOTABLE 0:15, KEYSTONE 0:45, zwykłe 0). Brak środków: `why_disabled` `need_blood` / `need_souls` / `need_sand` (teksty `WHY_NEED_*`).
- Chip ceny (`CogBits.cost_chip` / `cost_row`): tło `void-2`, ramka 3 px w kolorze waluty – Krew `blood`, Dusze `bone`, dopłata piasku `flesh`; ikona kropli (`icon_blood`), płomyka Duszy (`icon_soul`) albo klepsydry (`ui_hourglass_small`) + kwota Silkscreen (dopłata `+0:15`). Brak środków = ta liczba `alarm` (jak na Ladzie). Tryb A/B `formula` – jeden chip piasku `m:ss`.
- Plakietka pod węzłem (×3, `available`/`poor`): chip waluty gałęzi + osobny mały chip piasku tylko na NOTABLE/KEYSTONE.
- NodeCard: `PRICE · PAID AT ONCE` + chipy (hd-title, ikony ×1,5); przy dwóch chipach napis nad nimi; brak środków – stan `NOT ENOUGH SOULS` (z `why`) i `YOU HAVE 20 SOULS`; przycisk `INSTALL · 145 +0:15` z ikoną waluty z prawej, `MISSING 125` z ikoną brakującej waluty.
- Górny pasek: legenda walut gałęzi – chip na walutę (ramka `blood` = RED = BLOOD, `bone` = WHITE = SOULS), ikona, ilość teraz (odświeżana `currency_changed`), nazwy gałęzi z tej waluty (`DRIVE · FLOOR` / `HOOK · SPRING`, z `currency` węzłów); podpowiedź `UI_UT_LEGEND_TIP_*`.
- Zrzuty: `~/Downloads/v3-zrzuty/16_waluty/q317_tree_blood.png`, `q317_tree_souls.png`; sonda `tests/scenes/z317_screens_probe.gd`.
- Otwarte: prawy panel przy 30+ statach – `THIS LIFE · TOTALS` wypycha `BACK TO THE CELLAR` poza 1080 px (było przed Q-317; Esc działa).

## Drzewko w runie v2 – D269 etap 1 (Q-330, 21.11.2026)

Źródło: `docs/perki/propozycja_2026-11-21_drzewko_w_runie.md` §2, §6.2 pkt 1–7; `docs/research/tematy/drzewko-w-runie.md` U3–U8; `API.md` §2.5, §4.8. Kod: `scripts/ui/upgrade_tree_screen.gd`, `gear_node.gd`, `node_card.gd`, `cog_bits.gd`, shader `shaders/cog_plate_mask.gdshader`. Zrzuty: `~/Downloads/v3-zrzuty/drzewko-v2/`, sonda `tests/scenes/m10_screens_probe.gd --state=tab_drive|tab_hook|tab_spring|tab_floor`.

**Układ (px ekranu):** górny pasek 96 (demon, tytuł, piasek, chipy Krwi i Dusz – bez listy gałęzi, waluta jest per węzeł, licznik `n / 64 COGS`); zakładki (28,104) 1372×80 – 4 równe: `DRIVE · MACHINES & HANDS`, `HOOK · THE CHUTE`, `SPRING · THE HARVEST`, `FLOOR · THE BACKROOM` + `n / 16`; wybrana: tło `void-2`, ramka `bone-shade`, pasek `blood` 4 px u góry, tekst `bone`; pozostałe `void` / `panel` / `flesh`. Pole (28,192) 1372×864 (wnętrze 1364×856), **jedna gałąź bez przewijania i bez minimapy**; tło v3 `upgrade_tree_field_bg` + siatka `void-2` co 32 px (czysty token, bez alfy – 22.11).

**Gałąź:** 3 tory = kolumny x 228 / 682 / 1136 (wnętrze pola), etykieta toru (`UI_UT_LANE_<KOD>`, ramka `flesh-dark`) u góry; pierścienie 0–4 od dołu (y 700 / 586 / 472 / 350 / 228), KEYSTONE u góry (y 100), napęd na dole w środku (y 812, ×1). Rury ×2 (rysunek 682×428): wzdłuż toru pionowo, poprzeczne na pierścieniach 0/2/4 (strzałki bok → środek, D241), końce torów → KEYSTONE (zagięcie przy KEYSTONE), napęd → tory boczne szyną pod wierszem nazw pierścienia 0 (y rysunku 386). Piasek w rurach jak dotąd (`flow`, Q-195).

**Płytka (`GearNode`, ×3):** kształt = `style` – koło (`flat`), sześciokąt płaski u góry (`cond`), kwadrat z pęknięciem (zygzak `ink` od prawego górnego rogu; `flaw`); NOTABLE (30 px rysunku) i KEYSTONE (34) – większy kwadrat z bolcami i drugą ramką `bone-shade`. Kolor ramki = `currency`: Krew `blood`, Dusze `bone`. Stany: zamontowany – ramka 2 px; dostępny / za mało – 1 px + szczelina `void`; zablokowany – ramka `scab` / `flesh-dark`, ikona monochrom; **planowany** (`state: planned` albo `planned: true`) – ramka `panel`, ikona monochrom, paski 45° `void` na wnętrzu. Ikona v3 przycięta do kształtu shaderem `cog_plate_mask` (schodki, te same wzory co `GearNode.inside()`). Warunkowy zamontowany: żar 6×6 px rysunku w prawym górnym rogu płytki (`active` – `blood` z iskrą `bone`, nieaktywny – `panel` z `ash-light`); `counter ≥ 0` – liczba przy wartości (`+25% · 4`) i w karcie. Wybór – narożniki `bone` wokół płytki.

**Wiersz pod płytką:** nazwa własna (`NODE_*_NAME`, Silkscreen 16; `bone` – zamontowany/dostępny, `flesh` – zablokowany, `flesh-dark` – planowany) + zamontowany: wartość (plakietka), planowany: `NOT YET FORGED` (`UI_UT_LEG_PLANNED`), reszta: chip ceny w walucie węzła (`CogBits.cost_row`, brak środków – liczba `alarm`), zablokowany środek – kwadraciki wymagań (wymaganie planowane i osiągalne = kwadracik `panel`, spełnione). Wiersz przycięty do pola (długie PL).

**Legenda (dolne rogi pola):** lewy – koło `FLAT`, sześciokąt `CONDITIONAL`, kwadrat z pęknięciem `WITH A FLAW`; prawy – ramka `blood` `BLOOD`, `bone` `SOULS`, `panel` `NOT YET FORGED`.

**Prawy panel 492:** piasek (`SAND LEFT` + `LIFE n` w jednym wierszu, timer 64), `NodeCard` (nagłówek `GAŁĄŹ · RING k` + charakter `FLAT / CONDITIONAL / WITH A FLAW / NOTABLE / KEYSTONE` zamiast rangi; podgląd ×3; stan planowany `NOT YET FORGED` w karcie i na przycisku; warunkowy zamontowany `ACTIVE · BURNING` / `COLD · CONDITION NOT MET` + licznik; wiersz `NEXT · <nazwa następnego pierścienia toru>`; przycisk nieaktywny 64 px; za szeroki napis – bez dopłaty piasku / sam stan), obszary `THIS LIFE · AREAS` (8 wierszy A–H: nazwa `UI_UT_AREA_*`, kwadracik na węzeł – zamontowany `bone`, do kupienia `flesh-dark`, zablokowany `panel`, planowany `void`, `n / m`; podpowiedź wiersza – zamontowane węzły z wartością) + `SPENT` (chipy Krwi i Dusz z `spent_blood` / `spent_souls`), `BACK` 64 px – mieści się w 1080 przy karcie z listą wymagań.

**Sterowanie:** klik – wybór; strzałki – sąsiad po rurach w tej gałęzi; Enter – INSTALL; `TAB` / `Shift+TAB` / `1–4` – gałąź. Przeciąganie, zoom ×2/×3, `C` CENTER i minimapa usunięte.

**Grupowanie A–H:** stała `AREAS` w `upgrade_tree_screen.gd` (id węzłów z propozycji §3; tylko widok). Docelowo pole `area` w `MachineNodeDef` (prośba do Mechanika/Projektanta, gdy tabela w `perki/02` się ustali).

**Otwarte (etap 1 → dalej):** widok całości po `TAB` jako mapa ×1 (dziś `TAB` przełącza gałęzie); żetony stanu w Piwnicy przy Maszynie / Zsypie / Chórze – po N2 (`node_condition_changed`), dziś `active` = zamontowany, `counter` = −1; wartości sum na kafel obszaru (`HELPERS · −25% upkeep`) wymagają krótkich nazw statów – dziś w podpowiedzi lista węzłów; ikony `icon_cog_bowl`, `bell`, `night_shift`, `jam`, `scrap`, `hand` – narysowane 22.11 (`placeholder`, do akceptacji autora). Płytka, karta i ikony nie mają animacji (ruch tylko w rurach i błysku instalacji – oba respektują „Ogranicz ruch”).
