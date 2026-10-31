# Grafika

Właściciel: Grafik. Przewodnik stylu: `docs/STYL_GRAFICZNY.md` (źródło prawdy) i skill `pixel-art`. Tutaj: specyfikacje ekranów (`ekrany/<id>.md`), decyzje wizualne czekające na autora i lista do narysowania.

## Do narysowania (z STYL §6 + braki z kamieni)

| Element | Rozmiar (orientacyjnie) | Kamień | Status |
| --- | --- | --- | --- |
| Tło piwnicy: ściana z deskami, podłoga | 480×360 / kafle | M1–M2 | missing (Q-001) |
| Klatka z Piaskiem, Klucz w Szkle, Zegar na Szyi | ~16 px | M2–M3 | missing |
| Trzy Fiolki `assets/sprites/traps/trap_vials{,_used}.png`, Koło Demona `trap_wheel{,_used}.png`, Bęben zużyty `trap_drum_used.png` (idle = `board/drum`) | 17×12, 15×15, 15×15 | M7 | placeholder (krew ograniczona = `sprite_idle`, D-018) |
| Ikony hazardu `assets/sprites/ui/ui_icon_{chamber_empty,chamber_loaded,bullet,wheel_pointer,backfire}.png` | 7×7, 5×9, 7×5, 7×8 | M7 | placeholder |
| Części `clockwork`, `vial` | 12×12, 10×10 | M7 | gotowe w `board/` (`board/clockwork.png`, `board/vial.png`) – bez nowych PNG |
| Okna gier Ruletki, panel PLACE A BET, Czarna Koperta, Gra z Demonem, Ostatnia Szansa | – | M7 | zrobione w kodzie (`scenes/gamble/`, spec `ekrany/gamble.md`): Bęben = komory `ui_icon_chamber_*` na kole, Koło liczone pikselami (`RouletteWheel`), Fiolki = `trap_vials` ×5 + sylwetki wypitych |
| Kość Demona k6 `assets/sprites/ui/ui_icon_die_d6.png` (Q-047) | 16×16 × 6 klatek (ściany 1–6) | M7 | placeholder |
| Pokój Ofiary: ikony części `assets/sprites/sacrifice/sacrifice_{finger,eye,ear,hand}.png` + `*_reduced.png` (bandaż/opatrunek, bez krwi) | 16×16 | M8 | placeholder (wybór wariantu wg `Settings.blood_full`; podpięcie w `data/sacrifice/*.tres` – Mechanik) |
| Pomieszczenia: kłódka `assets/sprites/ui/ui_icon_lock_{closed,open}.png`, ikony `ui_icon_room_{workshop,chapel,trial,archive}.png`; klucz = istniejący `cards/card_icon_key.png` | 16×16 | M8 | placeholder |
| Panele Kaplicy / Sali Prób / Archiwum, zakładka POMIESZCZENIA, plakietki kar w HUD (`docs/grafika/ekrany/rooms.md`); mini ikony kar `sacrifice_*_mini` 8×8, rozbryzg `sacrifice_splash` 32×20 | – | M8 | placeholder – UI zrobione; do dopracowania: ikony etapów automatyzacji, osobne sceny pomieszczeń (po przeróbce mechanik) |
| Duże Koło Demona / Bęben do okna Ruletki (zamiast rysowania w kodzie) | ~31×31 / ~66×66 | M9 | missing – dziś `RouletteWheel` (piksele z kodu, r=15 ×3) i `DrumView` |
| Fiolka pusta / z trucizną (stany do okna Fiolek) | 5×8 | M9 | missing – dziś sylwetki `UiUtil.silhouette` z `trap_vials` |
| Koperty ×4 (Szara, Czerwona, Czarna, Lakowa) `assets/sprites/envelopes/envelope_{grey,red,black,wax}.png` | 24×16 (ekran otwierania ×3) | M4 | placeholder |
| Ikony 7 typów Kart Losu `assets/sprites/cards/card_icon_{time,parts,schematic,victim,curse,pact,key}.png` | 16×16 | M4 | placeholder |
| Rewers Karty Losu `assets/sprites/cards/card_back.png` | 64×96 | M4 | placeholder |
| Awers karty: ramki rzadkości 1–7 | 64×96 | M4 | w kodzie: `scripts/ui/fate_card_view.gd` (ramki `Pal.FATE_FRAME`, holo – nowy ShaderMaterial z `demonic_holo.gdshader`) – bez PNG |
| Okno Paktu w poziome paski SCAB/BLOOD 2 px | 52×32 | M4 | zrobione: `PatternRect.HSTRIPES` (SCAB/BLOOD, krok 2) w `FateCardView` |
| Mechanik (pomocnik) | ~16×15 | M6 | missing |
| Ikony etapów automatyzacji 4–7 `assets/sprites/ui/ui_stage_{4..7}.png` (Mechanik, Warsztat, Konstruktor, Kolejka) | 16×16 | M6 | missing – placeholder: numer etapu w kafelku 20×20 (`AutomationPanel.StageChip`) |
| Ikona zsypu demona | ~12×12 | M6 | missing – placeholder: `board/cog` |
| Mała klepsydra (utrzymanie piaskiem, idle Spowiednika) `assets/sprites/ui/ui_icon_sand_small.png` | 7×8 | M6 | placeholder |
| Ikony perków AUTOMATY `icon_perk_{rusted_mechanic,bone_constructor,chain_queue}` | 16×16 | M6 | missing – placeholder w `PerkCell` |
| Animacje pomocników przy gnieździe (Kat ciągnie dźwignię, Spowiednik prowadzi) | HD 32×48 | M9 | missing – dziś podskok 2 px + błysk ramki (zlecenie dla Animatora) |
| Ikony perków 7 gałęzi × 3 `assets/sprites/icons/icon_perk_<id>.png` (21 id z `data/perks/`) | 16×16 | M5 | 20 missing + 1 placeholder (`icon_perk_zapas_piasku` → `spare_sand` przez alias); dziś placeholder w kodzie (`PerkCell`: kwadrat z kreskami poziomu); plik `icon_perk_<id>.png` podpina się sam |
| Ekran 09: pełne tło / ilustracja demona przy rozliczeniu | 640×360 / ~40 px | M5/M9 | nie potrzeba w M5 – płaskie panele VOID/VOID-2, ikony `board/hourglassAlarm` + `board/demon` ×1 |
| Ostatnia Szansa „UŻYTA” (ramka ALARM, plansza 09) | – | M7 | zrobione w kodzie (`between_lives.gd::_fill_last_chance`) |
| Ogonek dymka demona | ~6×6 | M3 | missing |
| Blueprint Wahadła / Zapadni (ekran 07, podgląd ×8 → źródło ~32 px) | 32×28 / 32×14 | M2 | missing – placeholder: sylwetka `sprite_idle` (ASH-LIGHT/ASH) w kodzie |
| „+” zablokowanego gniazda (plansza 06) | ~9×9 | M2 | missing – placeholder: kreskowanie + napis `+1 GNIAZDO` |
| Ikony części na ekranie 07 poza `chain`/`spring` (drut, mechanizm… – są w `board/`) | 10–12 px | M4 | gotowe w `board/` |
| Klatki śmierci w pułapce (3–6 kl., STYL §9) | jak pułapka | M9 | missing – dziś rozbryzg cząsteczek BLOOD / wyciemnienie |
| Waga zużyta `scaleUsed` (`assets/sprites/traps/trap_scale_used.png`) | 17×11 | M3 | placeholder (krew ograniczona = czyste `board/scale`, wzorzec M2) |
| Ikona Spowiednika z księgą (HELPERS / OUTCOMES) `assets/sprites/helpers/helper_confessor_icon.png` | 16×16 | M3 | placeholder (zastępuje `board/confessor` ze świecą, D-010) |
| Ikona Kata (HELPERS / OUTCOMES, para do ikony Spowiednika) `assets/sprites/helpers/helper_executioner_icon.png` | 16×16 | M3 | placeholder (miniatura `char_executioner_hd`, bez krwi; zastępuje `board/kat` w roli ikony; podpięcie w `data/helpers/executioner.tres` – Mechanik) |
| Tło koła „TRIAL” i tabliczka grzechu (ekran 08) | kółko r=90, tabliczka Silkscreen 8 | M3 | zrobione w kodzie (`PixelDisc`, `UiUtil.sin_plate`) – bez PNG |
| Ofiara i Waga w dużej skali na ekranie 08 (dziś `board/` ×4 / ×5) | ~32×36, ~34×22 | M3/M9 | missing – placeholder: powiększone `board/victim*`, `board/scale` |
| Przechył Wagi przy rzucie (animacja) | jak Waga | M9 | missing – zlecenie dla Animatora |
| Logo gry „Borrowed Time” (menu główne, Q-011) | ~200×40 | M9 | missing – placeholder: tytuł `GAME_TITLE` Silkscreen 16 (`Heading`) + kreska BLOOD 2 px (`main_menu.gd`) |
| Ilustracja menu głównego (piwnica: żarówka, ściana, demon nad klepsydrą) | 288×360 | M9 | missing – placeholder ze sprite'ów planszy: `board/demon` ×4, `board/hourglass` ×6, `board/chain` ×2, `board/stain1–3` ×2 (tylko krew pełna), ściana `PatternRect` HATCH ASH/VOID-2 |
| Ilustracje 4 plansz intro (pakt, klepsydra, piwnica, dług 100 lat) | 560×200 | M9 | missing – placeholder ze sprite'ów planszy w skali ×3–×8 (`intro.gd::_build_art`); krew ograniczona: czyste `board/pendulum`, bez plam |
| Znak wieku „18” na ekranie ostrzeżenia | 30×30 | M9 | zrobione w kodzie (ramka ALARM 2 px + `Heading`) – bez PNG |
| Suwak głośności i przełączniki ustawień | 98×8 / 48–76×16 | M9 | zrobione w kodzie (`PixelSlider`, wariant Theme `Tab`) – bez PNG |
| Tło nakładek menu (pauza, ustawienia, potwierdzenie, dymek samouczka) | 640×360 | M9 | zrobione w kodzie: szachownica 1 px VOID (`MenuUi.backdrop`, dithering zamiast półprzezroczystości) |
