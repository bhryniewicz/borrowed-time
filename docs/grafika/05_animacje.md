# 05 · Animacje

> Wszystkie animacje gry: istniejące (z plikami w [`assets/Animations/`](assets/Animations/), `assets/Cards/hd/`, `assets/Backroom/`, `assets/Characters/`), opisane w makietach (do odtworzenia w Godocie) i brakujące. Zasady wspólne w §1, format taśm i `.tres` w §12, lista DO ZROBIENIA w §13.

> **v3 (D175/D176, 09.11.2026):** animacje świata to **ilustracje v3** (tusz, filtr liniowy, przezroczystość, AA; bez limitu tokenów palety), budowane przez `tools/art/anim_v3.py` z opisów `art/anim_v3/*.json` (§12). Nazwy animacji, fps, `durations`, `hit_frame`, pary `_reduced` i zasady „Ogranicz ruch” z tego pliku obowiązują dalej. **Kadry, rozmiary pikselowe i skale ×2/×3 w §2–§11 i §13 to stan pixel artu sprzed 09.11** – aktualne rozmiary klatek: `art/v3/manifest_A*.json` (np. Maszyny 192×192 → 96×96 na ekranie, pomocnicy i ofiary 170×256, karty 240×344, efekty odsłonięcia 288×392). Podglądy v3: `~/Downloads/v3-zrzuty/05_animacje/`. Lista DO ZROBIENIA (§13) do przeglądu przez Animatora pod kątem v3. Liczby klatek i fps zweryfikowane z GIF-ów (czas klatki GIF: 160 ms ≈ 6 kl./s, 200 ms = 5, 120 ms ≈ 8, 250 ms = 4, 140 ms ≈ 7, 330 ms = 3).

## 1. Zasady

1. **Ruch = podmiana klatek** (v3: klatki z paczki v3, D176). Bez interpolacji, bez obrotu bitmapy, bez rozmyć ruchu, bez tweenów pozycji sprite'ów świata (dopuszczalne tweeny UI o całkowitych krokach px: wsunięcie panelu w 3 skokach). Skala ekranowa ilustracji v3 wg `display_scale` (ułamki dozwolone, filtr liniowy); w pikselowym UI – tylko całkowite.
2. **Jeden kadr na postać** dla wszystkich jej animacji; stopy (albo dół płyty) zawsze w tym samym miejscu – postać nie skacze przy przejściu `idle → akcja → idle`.
3. **Spoczynek** pętlowy 6 klatek · 6 kl./s · ruch 1 px (oddech). Maszyny w spoczynku **nie ruszają się wcale** (1 klatka).
4. **Akcja** 12 kl./s, bez pętli: przygotowanie dłużej, uderzenie 1 klatka ze smugą `bone-shade`, przytrzymanie, powrót. `hit_frame` = klatka zdarzenia (śmierć / ocalenie) → hit-stop ok. 0,08 s i wstrząs ≤ 1 px ekranu.
5. **Krew** tylko w wariancie pełnym; `_reduced` ma te same klatki, czasy i `hit_frame`.
6. **Zieleń** tylko łaska i substancje (promień Spowiednika, kwas, gaz, prąd).
7. **„Ogranicz ruch”** (`Settings.reduce_motion`): pętle stoją na klatce 0, akcje skaczą do ostatniej klatki i od razu emitują `hit`, tła stoją, typewriter wyłączony, holo stoi, puls wyłączony.
8. Podglądy GIF (system designu, `anim_v3.py preview`) – tylko do oglądania, nie trafiają do gry.
9. Czas w `SpriteFrames` liczymy w **tikach** (tik = 1/fps animacji); `duration` klatki = liczba tików.

## 2. Kat (`executioner_hd/`), kadr 53×74, w grze ×2

![idle](assets/Animations/executioner_hd/executioner_hd_idle.gif) ![execute](assets/Animations/executioner_hd/executioner_hd_execute.gif) ![reduced](assets/Animations/executioner_hd/executioner_hd_execute_reduced.gif)

| Animacja | Taśma | Klatki | fps | Pętla | `hit_frame` | Opis |
| --- | --- | --- | --- | --- | --- | --- |
| `idle` | `executioner_hd_idle.png` 318×74 | 6 | 6 | tak | – | tors opada 1 px, kaptur i pelerynka klatkę później; topór stoi, dłoń zsuwa się po trzonku; oczy `alarm` przygasają raz |
| `execute` | `executioner_hd_execute.png` 530×74 | 10 | 12 | nie | **5** | 1–2 przysiad i chwyt oburącz, 3–4 wzniesienie nad prawy bark, 5 cięcie ze smugą `bone-shade`, 6 uderzenie w podłogę po prawej z rozpryskiem, 7–8 przytrzymanie z opadającymi kroplami, 9–10 powrót |
| `execute_reduced` | `executioner_hd_execute_reduced.png` 530×74 | 10 | 12 | nie | 5 | ten sam ruch bez rozprysku i plamy |

Czasy w GIF podglądu: idle 160/330/500 ms (podgląd zwalnia niektóre klatki), execute 80–1150 ms (przytrzymanie końcowe) – w grze trzymamy stałe fps z tabeli i `duration` 2–4 tiki na klatkach 7–8. Zapas kadru: nad głową i po prawej na zamach.

## 3. Spowiednik (`confessor_hd/`), kadr 26×64, w grze ×2

![idle](assets/Animations/confessor_hd/confessor_hd_idle.gif) ![spare](assets/Animations/confessor_hd/confessor_hd_spare.gif)

| Animacja | Taśma | Klatki | fps | Pętla | `hit_frame` | Opis |
| --- | --- | --- | --- | --- | --- | --- |
| `idle` | `confessor_hd_idle.png` 156×64 | 6 | 6 | tak | – | oddech 1 px (dół szaty stoi), ognik `grace` zmienia kształt co klatkę, róg kartki unosi się z opóźnieniem |
| `spare` | `confessor_hd_spare.png` 260×64 | 10 | 12 | nie | **4** (od 0; w grze `metadata/hit_frame`) | 1–2 pochylenie, przygaszony ognik; 3–4 uniesienie księgi, strony się rozświetlają; 5 promień łaski `grace`/`grace-dark` z grzbietu z iskrami (16 px zapasu nad kapturem); 6–7 przytrzymanie; 8–9 promień gaśnie; 10 powrót |

Bez krwi → bez wariantu `_reduced`.

### 3.1 W grze – pomocnicy przy Maszynie (M6, Animator 04.11.2026, Q-123; podłączone – Grafik, faza B)

Źródła `art/anim/helper_executioner/`, `helper_confessor/` (dawne `executioner_hd/`, `confessor_hd/` – usunięte, Q-124). `SpriteFrames` `assets/anim/helper_<klasa>/helper_<klasa>.tres`, id wpisów: `helper_executioner_idle`, `_execute`, `_execute_reduced`, `_walk`; `helper_confessor_idle`, `_spare`, `_walk`.

| Animacja | Klatki · fps | Do uderzenia | Całość | `hit_frame` (od 0) | Kiedy |
| --- | --- | --- | --- | --- | --- |
| `idle` | 6 · 6 | – | pętla | – | stoi przy Maszynie |
| `execute` / `execute_reduced` (Kat) | 10 · 12 | 12 tików · 1,00 s | 26 tików · 2,17 s | 5 | Wyrok: start po `machine_cycle_started` z opóźnieniem `max(0, work_s − 1,00 s)`; Próba: na `machine_cycle_finished` z wynikiem `died` – od `hit_frame` |
| `spare` (Spowiednik) | 10 · 12 | 9 tików · 0,75 s | 25 tików · 2,08 s | 4 | Pokuta: jw. z `max(0, work_s − 0,75 s)`; Próba: przy `spared` – od `hit_frame` |
| `walk` | 2 · 4 | – | pętla 0,50 s | – | `helper_fetching.fetch_s`: do pierścienia i z powrotem, skok co `ui.walk_step_s`, w lewo `flip_h` |

Kadr: Kat 53×74 (sprite 32×48 w punkcie (0, 26)), Spowiednik 26×64 (sprite w (−3, 16)); w grze kadr ×2 (106×148 / 52×128), dół kadru = dół sprite'a – stopy w tym samym pikselu we wszystkich animacjach (`HelperView`, `scripts/ui/helper_view.gd`; przy `flip_h` położenie sprite'a w kadrze lustrzane). Czas do uderzenia liczy scena z `SpriteFrames` (`duration` klatek przed `hit_frame` / fps). „Ogranicz ruch”: bez akcji i bez drogi, `idle` na klatce 0.

## 4. 12 Maszyn seria B (`machines_hd_b/`), siatka 48×48, w grze ×2

Taśma `<kod>Hd_strip.png`: **klatka 0 = spoczynek**, klatki 1…n = pętla pracy. Spoczynek = Maszyna pusta, nieruchoma. Praca = ofiara w środku. Przejścia: `idle → work` (ofiara wchodzi), `work → idle` po wyniku (animacje wyniku DO ZROBIENIA).

| Kod | Klatki pracy | fps | Czas pętli | Ruch w pracy | Krew |
| --- | --- | --- | --- | --- | --- |
| `sandCageHd` | 8 | 5 | 1,6 s | ofiara wali w szybę z rękami w górze, piasek sypie się z leja i zasypuje ją od dołu | tak |
| `ironMaidenHd` | 8 | 6 | 1,33 s | drzwi z ofiarą powoli się domykają, po zamknięciu spod drzwi wycieka krew | tak |
| `acidVatHd` | 8 | 6 | 1,33 s | klatka z ofiarą opada w kwas (`grace`) i wraca, ofiara szarpie się, kwas bulgocze | – |
| `rackHd` | 6 | 6 | 1,0 s | koło się obraca, ręce i nogi naciągają się o piksel | – |
| `glassPathHd` | 8 | 6 | 1,33 s | ofiara idzie po szkle w głąb, krwawe ślady, szkło błyska, dzwonek się kołysze | tak |
| `needleChairHd` | 8 | 8 | 1,0 s | ofiara drży w pasach, błysk po igłach, zielona kropla z kroplówki do ramienia | – |
| `gibbetHd` | 10 | 7 | 1,43 s | klatka się buja, ofiara szarpie pręty, krew kapie do kałuży | tak |
| `breathChamberHd` | 8 | 6 | 1,33 s | zielony gaz się kłębi, ofiara łapie się za gardło, wskazówka manometru rośnie | – |
| `keyBoxHd` | 8 | 5 | 1,6 s | ofiara klęczy i sięga po klucze, błysk przeskakuje z klucza na klucz | – |
| `clockCollarHd` | 12 | 4 | 3,0 s | wskazówka obiega tarczę, ofiara szarpie obrożę | – |
| `bloodJarHd` | 8 | 5 | 1,6 s | krew płynie rurką z ramienia, poziom w słoju rośnie ku kluczowi | tak |
| `teslaCoilHd` | 6 | 8 | 0,75 s | zielone łuki między wieżami, przy trafieniu ofiara się wygina | – |

Czas pracy Maszyny w mechanice (M11: 5–10 s) jest dłuższy niż pętla – pętla się powtarza; pasek cyklu `flesh` nad Maszyną pokazuje postęp. Kwarc w Wyroku −40 % czasu nie zmienia fps pętli.

### 4.1 W grze – M5 (Animator, 03.11.2026, Q-097; podłączone w scenach – Grafik, faza B)

- **9 Maszyn serii B** zbudowane jak tier I (M2): `assets/anim/machine_<id>/machine_<id>.tres` – animacje `idle`, `idle_reduced`, `work`, `work_reduced` (na każdej taśmie jest krew przynajmniej na płycie, więc `_reduced` dla wszystkich 9), `idle_pulse` (kadr 50×50 z obrysem); `hit_frame` = ostatnia klatka pętli. Id: `iron_maiden`, `acid_vat`, `rack` (Wielki Kołowrót), `needle_chair`, `gibbet` (Klatka Wstydu), `breath_chamber`, `clock_collar`, `blood_jar`, `tesla_coil` (Cewka Losu) – taśmy po `art_id` (Q-102 a). Generator `art/anim/_gen_m5.py`.
- **Słój Krwi – odbicie:** `backfire` / `backfire_reduced` (48×48, 3 kl. · 12 fps, tiki 1/2/2, hit 1; obrys słoja `alarm`, w wariancie ograniczonym `bone`) – `MachineView.show_backfire` przy zdarzeniu `machine_backfired` (+ `−0:15` `alarm` nad Maszyną, liczba z payloadu); „Ogranicz ruch” – bez taśmy, sam napis.
- **Schematy (§13 B):** `schematics_ink_blot` 13×9, 6 kl. · 12 fps, po 2 tiki, ostatnia = `schem_ink_blot`; `schematics_seal_stamp` 13×16, 3 kl. · 12 fps (1/2/4 tiki), hit 1, ostatnia = `schem_seal` – Stół kreślarski gra obie raz przy `schematic_bought` (×3, nad węzłem); „Ogranicz ruch” = od razu stan końcowy (pieczęć statyczna na węźle).
- Pergamin płonie (M7, Q-132 c): `schematics_parchment_burn` – §9.3.

## 5. Karty Losu i Koperty (`Cards/hd/*.png`, podglądy `cards_hd/*.gif`)

| Animacja | Źródło | Kadr | Klatki | fps | Pętla | Opis |
| --- | --- | --- | --- | --- | --- | --- |
| Ilustracja rz. 5–7 (16 kart) | `cards_art_anim.png`, wiersz `<id>:8` | 108×72 | 8 | 8 | tak | pętla ilustracji (piasek sypie się, oko mruga, płomień); rz. 1–4 statyczne |
| Holo ramki rz. 7 | `cards_frame_holo.png` `frame_r7_holo:8` (tylko podgląd) | 120×172 | 8 | 6 | tak | w grze bez taśmy: shader `shaders/demonic_holo.gdshader` – piksele `bone`/`alarm`/`blood` ramki przesuwane ukośnymi pasami skokowo (`floor(TIME*6)`), `frozen` przy „Ogranicz ruch” |
| Oko Czarnej Koperty | `envelopes_open.png` `env_black_idle:4` | 66×46 | 4 | 4 | tak | oko w pieczęci mruga |
| Rozerwanie Koperty (5 typów) | `envelopes_open.png` `env_<typ>_open:8` | 66×90 | 8 | 10 | nie | pieczęć cała → pęka → rozpada się → klapa w połowie → klapa otwarta → trzy rewersy wysuwają się; tiki 3·2·2·1·2·1·1·5 (1,7 s); hit 1 |
| Odwrócenie karty `card_flip` | taśma Animatora | 120×172 | 4 | 25 | nie | rewers zwęża się skokami (120 → 60 → 6 px) i neutralny awers 60 px – **taki sam dla każdej karty** (D108); kod podmienia na prawdziwy awers po ostatniej klatce (zastępuje skalę X – skale całkowite) |
| Wahanie `card_hesitate` (rz. 5–6) | taśma | 144×196 | 4 | 12 | nie | nad rewersem PRZED obrotem, 0,33 s, `bone-shade`; + drżenie 1 px w kodzie; grane dopiero, gdy wynik jest ustalony (`card_revealed`) |
| Wahanie `card_hesitate_r7` (rz. 7) | taśma | 144×196 | 8 | 12 | nie | 0,67 s, od pierwszej klatki `bone` – 5–6 nigdy nie wygląda jak początek 7 (bez near-miss) |
| `card_reveal_r1`…`r3` | taśma | 144×196 | 3 / 3 / 4 | 12 | nie | skromny błysk po obrocie |
| `card_reveal_r4` | `cards_fx.png` `reveal_r4` | 144×196 | 5 | 12 | nie | ramka `bone` rozchodzi się i gaśnie |
| `card_reveal_r5` (+ `_reduced`) | `reveal_r5` | 144×196 | 10 | 12 | nie | rozbłysk ditherem `alarm`, iskry `alarm`/`blood` od krawędzi opadają; `_reduced` – bez iskier `blood` |
| `card_reveal_r6` | `reveal_r6` | 144×196 | 12 | 12 | nie | rozbłysk `bone`, pulsujące ramki `alarm`/`bone`, iskry; + wstrząs 2 px w kodzie |
| `card_reveal_r7` | `reveal_r7` | 144×196 | 14 | 12 | nie | biały pas holo ukośnie przez kartę, iskry `bone`; potem holo ramki zostaje (shader `demonic_holo`, `frozen` przy „Ogranicz ruch”) |
| `card_reveal_bad` | `reveal_bad` | 144×196 | 10 | 12 | nie | rozbłysk `alarm`, pęknięcia rosną z rogów i ciemnieją do `scab`; nakładka znika po końcu (ramka złej karty zostaje); + drganie 1 px ×4 w kodzie |
| `card_seal_break_1..3` | taśma | 120×172 | 5 | 12 | nie | Drobny Druk po SIGN: pieczęcie `alarm` na rewersie pękają (tiki 2·2·2·2·1, hit 2), ostatnia klatka = `card_back`, potem obrót |
| `card_burn` | `burn:10` | 120×172 | 10 | 12 | nie | płomień `alarm`/`flesh` od dołu, ostatnia klatka (4 tiki) = popiół `void` – zostaje na stole (Popielata – niewybrane), podpis `BURNED`; hit 9 |

Kolejność odsłonięcia w grze (FateCard, M8 faza B): [pieczęć] → [wahanie 5–6 / 7] → `card_flip` → awers → `card_reveal_*` wg PRAWDZIWEJ rzadkości (wybór `UiAssets.blood_variant`). REVEAL ALL: karty po kolei co 0,2 s. „Ogranicz ruch” – od razu stan końcowy (bez obrotu, wahania, wstrząsu, pętli ilustracji; holo statyczne). Rozerwanie gra przy otwarciu stołu (sesja startuje rozerwana – brak akcji `tear_envelope`), klik pomija. `env_black_idle` (66×46, 4 kl., 4 fps) – bez miejsca w grze po D106/Q-151 (stół nie ma stanu „zamknięta Koperta”); zostaje w `env.tres`. Nakładka efektu = karta + 12 px marginesu (144×196 ×2 = 288×392). Pliki: `assets/anim/card/card.tres` (32 animacje), `assets/anim/env/env.tres` (6), źródła `art/anim/_gen_m8.py`.

## 6. Ofiary rzadkie – poświata
`victim-<typ>-glow-1.png` / `-glow-2.png` (36×52, **×2** = 72×104 – jak makiety ScreenCellar/ScreenHooks, Q1 M7): 2 klatki, **2 kl./s**, pętla; poświata `blood`/`alarm` wokół obrysu. Klatka z poświatą **zastępuje** zwykły sprite 24×36 (pełna postać, nie podkład pod sprite'em); rzadcy nie mają taśm `fall`/`walk` – stoją od razu na klatce 0. Taśmy: `victim_<typ>_glow` → `assets/anim/victim_<typ>/victim_<typ>.tres` → `glow` (§9.3). Dotyczy: Niewinny, Zegarmistrz, Kowal, Lichwiarz, Hazardzista, Kapłan.

## 7. Demon za ladą
4 klatki-stany 74×80 ×3: `left` / `centre` / `right` wg położenia klikniętego towaru (natychmiastowa podmiana), `pleased` po zakupie na ok. 1,5 s, potem powrót do `centre`. Bez pętli oddechu (DO ZROBIENIA: oddech 2 klatki 2 kl./s, opcjonalnie).

## 8. Drzewko Maszyny (`machine/`)

| Animacja | Taśma | Klatki | fps | Uwagi |
| --- | --- | --- | --- | --- |
| `gear_16_flesh` | 64×16 | 4 | 6 | zębatka 16 px pracująca (`flesh`); zęby przesuwają się o ćwierć zęba na klatkę |
| `gear_16_ash` | 64×16 | 4 | 6 | zębatka 16 `ash-light`; w parze z sąsiednią kręci się **wstecz** (`dir = -1`) |
| `gear_24_ash` | 96×24 | 4 | 6 | – |
| `gear_32_panel` | 256×32 | 8 | 4 | tło/dekoracja, otwory |
| `gear_48_panel` | 576×48 | 12 | 3 | tło, duża |
| `node_owned` | 96×24 | 4 | 6 | węzeł kupiony: zębatka `flesh` kręci się |
| `node_next` | 48×24 | 2 | 2 | węzeł dostępny: ramka miga `bone` |
| `hub` | 480×40 | 12 | 4 | napęd z klepsydrą; kręci się, gdy kupiony ≥ 1 węzeł |

### 8.1 W grze – M10 (`assets/anim/cog/cog.tres`, Animator; podłączone w `GearNode` i `upgrade_tree_screen.gd` – Grafik, Q-195)

| Animacja | Kadr | Klatki | fps | Uwagi |
| --- | --- | --- | --- | --- |
| `cog_gear_normal_spin` / `_spin_rev` | 32×32 | 4 | 6 | zębatka kupionego węzła, pętla; `_rev` = klatki 0·3·2·1 (pierścień nieparzysty – sąsiednie zębatki w przeciwne strony) |
| `cog_gear_notable_spin` / `_spin_rev` | 40×40 | 4 | 6 | j.w., NOTABLE |
| `cog_gear_keystone_spin` / `_spin_rev` | 48×48 | 4 | 6 | j.w., KEYSTONE |
| `cog_hub_spin` | 60×60 | 8 | 6 | napęd; kręci się, gdy kupiono ≥ 1 zębatkę |
| `cog_install_flash` | 32×32 | 3 | 12 (tiki 1·2·2, hit 0) | błysk płytki przy montażu – zwykły węzeł |
| `cog_install_flash_notable` / `_keystone` | 40×40 / 48×48 | 3 | 12 | j.w. wg rodzaju węzła (kadr = kadr `GearNode`) |

Liczby: `art/anim/_gen_m10.py`, sekcja systemu „Ruch drzewka Maszyny”. Skala jak świat drzewka (×3, ×2 przy oddaleniu). Metal – bez krwi, bez `_reduced`.

Rury kupione: ziarna piasku `flesh`/`bone` (cień `flesh-dark`) płyną od napędu – shader `shaders/sand_flow.gdshader`, krok 1 px rysunku co 1/8 s (8 kroków/s). Kręci się tylko to, za co zapłacono. **Montaż (Q-195, przyczyna → skutek):** `upgrade_installed` → rura od rodzica wypełnia się piaskiem w **5 krokach × 1/8 s = 0,625 s** (`FILL_S`, uniform `progress` skokowo; przy trasie z zagięciem odcinki po kolei), zębatka stoi na klatce 0 taśmy `_spin`; gdy piasek dojdzie do węzła – błysk `cog_install_flash*` wg rodzaju i start obrotu. „Ogranicz ruch”: od razu stan końcowy (rura pełna, wzór i zębatki na klatce 0, bez błysku).

## 9. Zaplecze

| Obiekt | Pliki | Klatki | fps | Uwagi |
| --- | --- | --- | --- | --- |
| Alembik (ekran, ×5) | `alembic-work-0..5.png` | 6 | **4** (w grze, M6 – §9.2) | bulgotanie, opary `grace-dark`; `alembic-idle` 1 kl.; `alembic-locked` 1 kl. |
| Alembik (mapa, ×3) | `map-alembic-0..5.png` | 6 | 6 | kapie z chłodnicy |
| Piec (ekran, ×5) | `furnace-burn-0..3.png` → `furnace_burn` (§9.3) | 4 | 6 | ogień; `furnace-cold` 1 kl.; spalenie – `furnace_flare` |
| Piec (mapa) | `map-furnace-0..3.png` | 4 | 6 | – |
| Kaplica otwarta (mapa) | `map-chapel-open-0..1.png` | 2 | 2 | świece migoczą |
| Chór (mapa) | `map-choir-0..5.png` | stany 0–5 | – | liczba śpiewających; nuta nad ławą na ekranie Chóru – `choir_sing` (M6, §9.2) |
| Haki (mapa) | `map-hooks-0..2.png` | stany | – | – |
| Spalanie Trofeum | `furnace_flare` (§9.3) | 4 | 12 | płomień wybucha w palenisku (hit = Trofeum spłonęło); lot `+0:20` – kod |

### 9.1 W grze – M4 (Animator, 02.11.2026, Q-083; podłączone w scenach – Grafik, faza B 03.11.2026)

Kadr 48×48, w grze ×3 (mapa Zaplecza `scenes/screens/backroom/backroom_screen.tscn`); kryształ 13×17 ×2 na bryle Maszyny (`MachineView`); demon za Ladą 74×81 ×3 (`scenes/screens/counter/counter_screen.tscn`). Czas klatki = tiki / fps.

| Taśma (`id` w `data/assets.json`) | `SpriteFrames` → animacja | Klatki | fps | Tiki | Pętla | `hit_frame` | Gdzie w grze |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `map_alembic_work` | `assets/anim/map/map.tres` → `alembic_work` | 6 | 6 | 1 | tak | – | mapa (Alembik M6 – na M4 obiekt `NOT YET` stoi na klatce statycznej) |
| `map_furnace_burn` | `map.tres` → `furnace_burn` | 4 | **4** (§9 wyżej: 6 – nieaktualne) | 1 | tak | – | mapa (Piec M7 – jak wyżej) |
| `map_chapel_candles` | `map.tres` → `chapel_candles` | 2 | 2 | 1 | tak | – | Kaplica otwarta (`art_work`; do Q-088 dane wskazują statyczne `map_chapel_work` = `map_chapel_open`) |
| `map_scrapyard_work` | `map.tres` → `scrapyard_work` | 2 | 2 | 1 | tak | – | Złomowisko zbudowane (`art_work`) + okno Złomowiska |
| `map_workshop_unlock` | `map.tres` → `workshop_unlock` | 3 | 6 | 3, 2, 2 | nie | 2 | raz po `room_opened` (klucz), potem stan otwarty |
| `map_chapel_unlock` | `map.tres` → `chapel_unlock` | 3 | 6 | 3, 2, 2 | nie | 2 | jak wyżej |
| `crystal_glint_<quartz/garnet/onyx/opal>` | `assets/anim/crystal/crystal.tres` → `glint_<id>` | 2 | 2 | 3, 1 | tak | – | kryształ w gnieździe na bryle Maszyny |
| `demon_counter_idle` | `assets/anim/demon_counter/demon_counter.tres` → `idle` | 5 (mrugnięcie) | 4 | 4, 4, 3, 1, 4 | tak | – | Lada – nic nie wybrane / towar z lady (Lata) |
| `demon_counter_look_left` / `_look_right` | `demon_counter.tres` → `look_left` / `look_right` | 2 | 4 | – | tak | – | wybrany towar z lewej ściany (Krew) / prawej (Dusze) |
| `demon_counter_pleased` | `demon_counter.tres` → `pleased` | 2 | 4 | – | – | – | 1,5 s po `counter_bought`, potem powrót do spojrzenia |

### 9.2 W grze – M6 Chór i Alembik (Animator 04.11.2026, Q-123; podłączone – Grafik, faza B)

| Taśma (`id`) | Klatki | fps | Pętla | Kadr / skala | Gdzie w grze |
| --- | --- | --- | --- | --- | --- |
| `alembic_work_anim` / `_reduced` | 6 | 4 | tak | 48×48 ×5 | kocioł `working` (`alembic_screen.gd`, `UiAssets.blood_variant`) |
| `alembic_ready` / `_reduced` | 2 | 2 | tak | 48×48 ×5 | kocioł `ready` (klatka 0 = wygaszony z pełną kolbą); nad kopułą wynik ×4, `READY · <wynik>` i `COLLECT` |
| `choir_sing` | 2 | 2 | tak | 11×14 ×3 | nuta nad każdą zajętą niszą Chóru (`choir_screen.gd`) |

Ekrany odświeżają liczniki co 1/4 s bez przebudowy kotłów i nisz – taśmy nie startują od klatki 0 przy każdym odczycie. „Ogranicz ruch”: klatka 0.

Kołysanie demona: 1 px w dół w taśmie (kadr 81 px = sprite 80 + 1 px pod spodem). „Ogranicz ruch”: pętle na klatce 0 (`UiAnim`), `*_unlock` pomijane – od razu stan otwarty. Ścieżki różnią się od kamienia M4 §5 (`backroom/map_rooms.tres`, `counter/demon_counter.tres`, `machines/crystal_glint.tres`) – obowiązują powyższe; `map_chapel_candles` zamiast `map_chapel_open` (id zajęte przez sprite statyczny).

### 9.3 W grze – M7 Hakownia, Piec, rzadcy, Naznaczony (Animator 04.11.2026; podłączenie – Grafik, faza B)

Generator `art/anim/_gen_m7.py`; system designu v151, sekcja **Ekrany · Zaplecze: Hakownia · ruch** (pergamin – **Ekrany · Schematy**). Czas klatki = tiki / fps; `hit_frame` od 0.

| Taśma (`id` w `data/assets.json`) | `SpriteFrames` → animacja | Kadr / skala | Klatki · fps · tiki | Pętla | `hit_frame` | Krew | Gdzie w grze |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `victim_<typ>_glow` (6: innocent, clockmaker, smith, usurer, gambler, priest) | `assets/anim/victim_<typ>/victim_<typ>.tres` → `glow` | 36×52 ×2 | 2 · 2 · 1,1 | tak | – | – | rzadki przy pierścieniu, w Maszynie, nisze (`Damned`: `<art>_glow`) |
| `furnace_burn` | `assets/anim/furnace/furnace.tres` → `burn` | 48×48 ×5 | 4 · 6 · 1×4 | tak | – | – | Piec gotów (wybrane Trofeum); klatka 0 = `furnace_burn_0` |
| `furnace_flare` | `furnace.tres` → `flare` | 48×48 ×5 | 4 · 12 · 1,2,3,2 | nie | 2 | – | raz po `trophy_burn` / `trophy_unhang_burn`, potem `burn`; na hit plakietka `+0:20` / efekt |
| `trophy_pop` / `trophy_pop_special` | `assets/anim/trophy/trophy.tres` → `pop` / `pop_special` | 25×25 ×3 (środek = środek Trofeum) | 4 · 12 · 2,2,2,3 | nie | – | – | nakładka-iskry przy `+1 TROPHY` (zwykłe / specjalne – czubki `alarm`) |
| `hooks_sway_<rodzaj>` (8: tooth, mask, hair, clock, hammer, purse, deck, rosary) | `assets/anim/hooks/hooks.tres` → `sway_<rodzaj>` | sprite + 1 kolumna z prawej, ×5 (lewy górny róg = sprite statyczny) | 2 · 1 · 1,1 | tak | – | `tooth/mask/hair/clock` pełna | powieszone Trofeum; haki startują od różnych klatek; Klepsydra nie wisi |
| `hooks_sway_<tooth/mask/hair/clock>_reduced` | `hooks.tres` → `sway_<rodzaj>_reduced` | jw. | 2 · 1 | tak | – | ograniczona | krew ograniczona (sprite'y `trophy_*_reduced`) |
| `marked_hourglass_badge` | `assets/anim/marked/marked.tres` → `hourglass_badge` | 16×16 ×2 | 2 · 2 · 1,1 | tak | – | – | klepsydra Naznaczonego przy wycenie; klatka 0 = `icon_marked` |
| `schematics_parchment_burn` | `assets/anim/schematics/schematics.tres` → `parchment_burn` | 445×323 ×3 (nakładka na pergamin **i** węzły; lewy górny róg = `schem_parchment`) | 8 · 8 · 2,1,1,1,1,1,1,4 | nie | 7 | – | koniec życia (`09_schematy` §2.8 – miejsce ROBOCZE: Stół przed `ScreenLifeSummary`); ostatnia klatka = popiół |

„Ogranicz ruch”: pętle na klatce 0 (poświata, Piec `furnace_burn_0`, haki bez kołysania, klepsydra); `furnace_flare`, `trophy_pop*` pominięte (od razu hit / stan końcowy); `parchment_burn` – od razu ostatnia klatka. Krew ograniczona: `hooks_sway_*_reduced`; poświata, Piec, iskry, klepsydra i pergamin bez krwi (pod pergaminem `schem_parchment_reduced`).

## 10. Drzewo Blizn i Koniec życia (makiety `ScreenScarTree`, `ScreenLifeSummary`) – w grze M3

Taśmy Animatora (Q-055, system v129, `assets/anim/{hourglass_rain,scar_tree}/`); liczby = kanon (jak w `data/assets.json`, kategoria Animacje). Podłączenie: Grafik, M3 faza B (Q-057).

| Animacja (`id`) | Kadr | Klatki · fps · tiki | Pętla / hit | Opis | Podłączenie w scenie |
| --- | --- | --- | --- | --- | --- |
| `hourglass_rain_tumble_{big,small}_{far,mid,near}` (6) | 18×18 / 10×10 | 4 · 12 · far 4,4,4,4 / mid 3,3,3,3 / near 2,2,2,2 | pętla | obrót klepsydry skokami 90° (podmiana siatki) | `HourglassRain` (`scripts/ui/hourglass_rain.gd`): far = małe ×3 (14 szt.), mid = duże ×3 (9), near = duże ×6 (5); start z losowej klatki 0–3; lot w górę 5/10/18 px siatki/s skokami co 1/12 s, wahanie sin 3/3/6 px; 40 ziaren `flesh`/`bone-shade` |
| `scar_tree_carve` | 11×11 (ostrze, środek = czubek) | 10 · 40 · 4,3,2,2,2,2,1,1,1,2 (0,5 s) | hit 9 | klatka i = `ScarLine.progress` (i+1)/10 – rana dorasta skokami, ostrze na końcu rany | `ScarTreeScreen._carve_step()` na `perk_carved`: rany wchodzące do węzła (wszystkie, np. 2 przy zbiegu), ostrze na końcu pierwszej; węzeł w stanie `open` do końca taśmy |
| `scar_tree_carve_flash_<kształt><r>` (6: disc12, disc14, oct14, oct16, oct19, diamond17) | 56×56 (komórka `node_shapes`, środek 27,27) | 3 · 12 · 4,3,2 | hit 0, bez pętli | błysk obwódką `bone` r+2 → r+3 → dither | na hit `carve` (po ostatniej klatce): nakładka na komórce węzła, `<kształt><r>` z `node_shapes.json`; po końcu ukryta |
| `scar_tree_scar_pop` | 10×12 | 4 · 12 · 2,1,3,2 | – | `+1` Blizny: skok 2–3 px, zanik podmianą na mniejszą ikonę | `ScarPop` (Piwnica, `scar_found`): nad Maszyną z payloadu albo przy klepsydrze, z liczbą `+n`; znika po max(taśma, `ui.loot_pop_s`) |
| `scar_tree_seam_burst` / `_reduced` | 15×15 | 6 · 12 · 3,1,2,2,2,1 | hit 1 | reset: szew pęka (pełna: kropla krwi; `_reduced` bez `blood`/`alarm`) | `tree_reset`: co 24 punkty każdej rany wyrytej przed resetem; wariant wg `Settings.blood_mode` |

„Ogranicz ruch”: deszcz klepsydr stoi (klatka 0, bez lotu), wyrycie od razu w stanie końcowym (bez ostrza i błysku), reset bez pęknięć, `scar_pop` na klatce 0. Krew ograniczona: rany bez rdzenia `blood` i bliku `alarm` (`ScarLine`), `seam_burst_reduced`. Najechanie węzła: `bulb-glow` (koło ×3) + narożniki `bone`, tooltip od razu.

| Animacja | Czas / fps | Opis | Stan |
| --- | --- | --- | --- |
| Plansza odblokowania – wjazd postaci | 7 klatek | sylwetka → kolor (pasy ditheru odsłaniają kolor od dołu?) – do ustalenia | makieta (M11) |

## 11. Piwnica (v4) – animacje opisane w makiecie, do zrobienia w Godocie

| Animacja | Klatki / czas | Opis | Pliki |
| --- | --- | --- | --- |
| Spadanie ofiary z Zsypu | 3–4 kl. + kreski ruchu nad głową | ofiara zjeżdża po listwach i staje pod pierścieniem; pasek `FALLING +n` | klatka 0: `victim_*`, Zsyp `cellar_chute`; nogi w rynnie `cellar_chute_legs` (M2, statyczne); taśma `fall` – Animator |
| `PULL!` | dymek, 2 klatki co 0,5 s | gdy Maszyna stoi, a ofiary czekają przy pierścieniach | statycznie: `9p_pull` + `icon_pull_tail` (M2); ruch – kod (skok 3 px) |
| Pulsowanie bezczynnej Maszyny | 2 klatki obwódki `bone`/brak, 1 kl./s | po 15 s bez ofiary (M12) | kod (obwódka), bez pliku |
| Awatar demona wsuwa się | 3 klatki (3 skoki po 28 px) | od dołu paska; znika odwrotnie | kod |
| Dymek demona | typewriter 1 znak / 30 ms | – | kod |
| Przycisk oferty | pasek `flesh` maleje 0:20 skokami co 1 s | – | kod |
| Pasek fali `NEXT WAVE` | skoki co 1 s | – | kod |
| Zagranie karty | okno zamyka się, toast `NAZWA · PLAYED` 1,5 s; przyzwanie → ofiara spada Zsypem z plakietką `alarm`; Pakt → `+2:00` przy klepsydrze | – | kod |
| Alarm < 30 s | rama i żarówki `alarm` + timer; `LastChanceButton` puls `alarm`↔`blood` co 0,25 s | – | kod |
| `+1 TROPHY` nad Maszyną | plakietka unosi się 3 skoki po 4 px, znika po 1,5 s | – | kod |
| Pomocnik przy akcji | `execute`/`spare` + podskok 2 px (tylko bez „ogranicz ruch”) i błysk ramki `bone` | – | taśmy §2–3 |
| Kryształ w Maszynie | statyczny; przy włożeniu 2 klatki błysku `bone` | – | DO NARYSOWANIA (ikona 16×16) |
| Śmierć (0 piasku) | ekran ciemnieje ditherem w 4 krokach, przejście do Końca życia | – | kod + shader `dither_dark` |

### 11.1 W grze – HUD Piwnicy (M1, Animator, 31.10.2026)

| Rzecz | Taśma / `SpriteFrames` | Animacje | Klatki / fps | Uwagi |
| --- | --- | --- | --- | --- |
| Klepsydra HUD | `assets/anim/hourglass/hourglass_flow.png`, `hourglass_alarm_flow.png`, `hourglass_empty.png` → `hourglass.tres` | `flow`, `alarm_flow`, `empty` | 4 kl. 4 fps (pętla), 4 kl. 4 fps, 1 kl. | 14×21 ×5; `ui_hourglass` / `ui_hourglass_alarm` zostają jako klatka 0 i zapas |
| Żarówki ramy | `assets/anim/bulbs/` (nie `frame/`) → `bulbs.tres` | `on`, `alarm_blink` | 1 kl.; 2 kl. 2 fps | 6×6 ×3; `bulb_on` / `bulb_alarm_0/1` jako klatki statyczne; `reduce_motion` – klatka 0 |
| Awatar demona | `assets/anim/demon_avatar/` → `demon_avatar.tres` | `talk` | 2 kl. 4 fps | 20×20 ×3; `demon_portrait` = klatka 0; wsuwanie – kod (3 skoki) |

### 11.2 M2 – klatki 0 od Grafika, ruch Animatora (zrobione 02.11.2026, Q-045; podłączone w scenach – Grafik, faza B)

| id (klatka 0) | Animacja | Klatki / fps | `hit_frame` | Krew |
| --- | --- | --- | --- | --- |
| `machine_key_box` | `work` z `keyBoxHd_strip.png` (kl. 1–8) | 8 / 5 | ostatnia klatka (wynik losu) | brak krwi w pracy; spoczynek ma plamę na płycie → `idle_reduced` = `machine_key_box_reduced` |
| `machine_sand_cage` | `work` z `sandCageHd_strip.png` + **`work_reduced`** (piasek zasypuje, bez rozbryzgu) | 8 / 5 | klatka zgonu (Animator ustala) | `_reduced` wymagany |
| `machine_glass_path` | `work` z `glassPathHd_strip.png` + **`work_reduced`** (szkło bez śladów krwi) | 8 / 6 | ostatnia (wyjście ofiary) | `_reduced` wymagany |
| `machine_*_outline` | `idle_pulse` – obrys `bone` / brak | 2 / 1 | – | – |
| ~~`victim_*` taśmy~~ | **usunięte 14.11 (ofiary v4)** – ofiary są statycznymi sprite'ami ruszanymi tweenami (niżej) | – | – | – |
| `victim_<rzadki>_glow_1/2` | poświata pod sprite'em, puls 1 → 2 → 1 (`ui.victim_glow_fps` 2) – rysuje `Damned`, bez SpriteFrames | 2 / 2 | – | – |
| `gore_splash` | `splash` 3 kl. 12 fps, jednorazowo przy `hit_frame` | 3 / 12 | – | tylko `full`; w trybie ograniczonym brak |
| ~~`cellar_chute_legs`~~ | **usunięte 14.11** (nogi starych ofiar w Zsypie) | – | – | – |

**Ofiary v4 (14.11, do czasu nowych animacji):** `damned.gd` – spadek z otworu Zsypu na pierścień tweenem `ui.victim_fall_s` 0,35 s (ease-in) + squash Y 1 → `ui.victim_squash_y` 0,92 → 1 (`ui.victim_squash_s` 0,12 s); stanie – statyczny sprite z oddechem (skala Y 1 ↔ 1 + `ui.victim_breath_y` 0,015, `ui.victim_breath_s` 2,4 s, sinus); `floor_view.gd` → `Damned.play_walk` – droga do Maszyny `ui.victim_walk_s` 0,4 s (ease-in-out) z kołysaniem ±`ui.victim_sway_deg` 2°, potem fade `ui.victim_fade_s` 0,2 s; śmierć – bez zmian (`gore_splash`). „Ogranicz ruch”: bez spadku, oddechu, drogi i pulsu (poświata na klatce 1). Poniższy akapit o taśmach ofiar i `legs` jest nieaktualny.

Podłączenie w scenach (Grafik, M2 faza B): `machine_view.gd` gra `idle`/`work` (+ `_reduced` przy `blood_mode = reduced`) z `SpriteFrames` wpisu `<art>_work`, na `machine_cycle_finished` pokazuje `hit_frame` z metadanej `.tres` i trzyma ją `ui.hit_stop_s` (hit-stop tylko wizualny), puls `idle_pulse` jako osobny węzeł (−2, −2) przy `idle_long`; `damned.gd` – `fall` przy pojawieniu się przy pierścieniu (raz, potem `idle`), `walk` w drodze do Maszyny (`machines.place_walk_s`, skok co 0,25 s); `floor_view.gd` – `splash` na klatce wyniku zgonu (tylko krew pełna, bez „Ogranicz ruch”); `wall_view.gd` – `legs` przy niepustej rynnie. „Ogranicz ruch”: pętle na klatce 0, `fall`/`splash`/`walk` pominięte (od razu stan końcowy), bez wstrząsu i hit-stopu.

### 11.3 W grze – M9 Lata, Kajdany, Scena Demona, koniec gry (Animator 07.11.2026, Q-171; podłączone – Grafik, faza B, Q-172)

Generator `art/anim/_gen_m9.py`; system designu v162, sekcja **Ekrany · Lata, Kajdany i Scena Demona · ruch**. Wszystkie bez krwi (brak `_reduced`). Jednorazowe grają przez `ShackleBits.oneshot()` (TextureRect + `UiAnim` nad statyczną ikoną, po ostatniej klatce znika).

| Taśma (`id` w `data/assets.json`) | `SpriteFrames` → animacja | Kadr / skala | Klatki · fps | Pętla | `hit_frame` | Gdzie w grze |
| --- | --- | --- | --- | --- | --- | --- |
| `shackle_lock_<klucz>` (12 zwykłych) / `shackle_lock_final_<klucz>` (6 Ostatnich); klucz = id ikony bez `icon_shackle_` / `icon_` | `assets/anim/shackle_lock/shackle_lock.tres` → `<klucz>` | ikona + 2 px: 20×20 / 28×28 ×2 (ostatnia klatka = ikona w (2, 2)) | 3 · 12 (tiki 3,1,4) | nie | 1 | `ShackleIcon.play_lock()` – nowe Kajdany w rzędzie `YearsBar` (po `shackle_picked`, Ostatnie po kroku 3 Sceny) |
| `years_tick` | `assets/anim/years/years.tres` → `tick` | 16×24 ×2 (ikona Lat 8×12 w (4, 12) kadru) | 6 · 12 | nie | 1 | `YearsBar.play_tick()` – każdy pełny rok w górę (`years_changed`, `delta > 0`) |
| `years_bloody_hour` | `years.tres` → `bloody_hour` | 14×18 ×2 | 6 · 12 | nie | 3 | toast `+1 YEAR · BLOODY HOUR` pod tablicą stanu (`bloody_hour`) |
| `years_sand_to_demon` | `years.tres` → `sand_to_demon` | 32×16 ×4 | 8 · 12 | nie | 7 | Scena Demona, krok 2: „kometa” w `SandFx`, pozycja klatki i = lerp(licznik Lat w HUD, paszcza (764, 324), i/7) zaokrąglona do 4 px (skoki, bez tweena); na `hit` plakietka `YEARS 100` → `YEARS 100 > 90` (licznik w HUD zmienia się od razu – stan) |
| `unrest_to_1` … `unrest_to_4` | `assets/anim/unrest/unrest.tres` → `to_<n>` | 16×16 ×2 (ostatnia = `icon_unrest_<n>`) | 4 / 3 · 8 | nie | 3 / 2 | `YearsBar.play_unrest(n)` przy `unrest_stage` |
| `demon_counter_talk` | `assets/anim/demon_counter/demon_counter.tres` → `talk` | 74×81 ×4 | 2 · 4 | tak | – | Scena Demona – tylko w czasie pisania dymku (typewriter 30 ms/znak) |
| `demon_counter_angry_talk` | `demon_counter.tres` → `angry_talk` | 74×81 ×4 | 2 · 4 | tak | – | koniec gry (`THE DEMON IS FURIOUS`) – w czasie pisania kwestii `DEMON_END_n` |
| `demon_avatar_angry_talk` | `assets/anim/demon_avatar/demon_avatar.tres` → `angry_talk` | 20×20 ×3 | 2 · 4 | tak | – | Wybór Kajdan – portret w ramce `scab` w czasie pisania `SHACKLE_SAY_<etap>`; potem `demon_portrait_angry` |

„Ogranicz ruch”: zatrzask, świeca, oko i toast Krwawej Godziny pominięte (od razu statyczna ikona końcowa); kometa ukryta (`SandFx`), plakietka od razu `YEARS 100 > 90`; dymki od razu pełnym tekstem, demon na klatce statycznej (bez ust); puls `LAST CHANCE` wyłączony.

### 11.4 Demon v7 „Zawoalowany” – czasy i tryb krwi (10.11.2026, Q-252)

Obowiązuje zamiast czasów demona z tabel wyżej (stare kadry 74×81 / 20×20 ×3 – nieaktualne; v7: kadr 237×256 za Ladą, 199×199 awatar, filtr liniowy).

| Taśma (`id`) | Animacje w `.tres` | Klatki · fps | Czas | Fazy | `_reduced` |
| --- | --- | --- | --- | --- | --- |
| `demon_counter_idle` | `idle`, `idle_p2`, `idle_p3` | 6 · 5 | 200 ms / klatka | 1–3 | `idle_p2_reduced` |
| `demon_counter_look_left` / `_look_right` / `_pleased` | `<anim>`, `<anim>_p2`, `<anim>_p3` | 4 · 4 (tiki 4, 1, 1, 4) | bez zmian | 1–3 | `<anim>_p2_reduced` |
| `demon_counter_talk` / `_angry_talk` | `<anim>`, `<anim>_p2`, `<anim>_p3` | 4 · 50 × 7 tików | 140 ms / klatka | 1–3 | `<anim>_p2_reduced` |
| `demon_avatar_talk` / `_angry_talk` | `<anim>`, `<anim>_p2`, `<anim>_p3` | 2 · 4 | 250 ms / klatka | 1–3 | `<anim>_p2_reduced` |

Wybór w grze: nazwa animacji = bazowa + sufiks fazy (`""`, `_p2`, `_p3`), przy `Settings.blood_mode == reduced` dodatkowo `_reduced`, gdy taka animacja jest (`UiAssets.blood_anim(id, anim)`; ścieżki przez id – `UiAssets.blood_variant(id)`, np. `ShackleBits.demon_anim`). Faza 1 (D203): `talk`/`angry_talk` = czarna pustka pod kapturem z podskokiem, bez paszczy i bez `_reduced`. Faza 3 nie ma `_reduced` w taśmach (zielone światło, bez krwi na dziąsłach w ruchu); statyczne popiersia i miniatury faz 2–3 mają `_reduced` (Grafik, `art/v3/gen_demon_v7.py`).

## 12. Format taśm i `.tres` – pipeline v3 (D176, 09.11.2026)

Pipeline: **`tools/art/anim_v3.py`** – opis rzeczy w `art/anim_v3/<rzecz>.json` (dane, nie kod) → taśmy PNG `assets/anim/<rzecz>/<id>.png` (+ `.png.import`) → jeden `SpriteFrames` `assets/anim/<rzecz>/<rzecz>.tres`. Klatki pochodzą z paczki v3 (`~/Downloads/borrowed-time-v3-game`, ścieżki `v3:<rel>`; zmienna `BT_V3_ROOT`) albo z `art/anim_v3/src/`. To ilustracje v3: filtr liniowy, przezroczystość, AA; **paleta 17 tokenów nie jest sprawdzana** (D175). Stary pipeline pixel artu (`tools/art/anim.py`, źródła w literach tokenów `art/anim/*.json`) – **archiwum** (`tools/archiwum/anim_pixel.py`); jego opis jest w historii gita tego pliku.

Szczegóły formatu (segmenty klatek, `remap`, `deblood`, `crop`/`resize`) – docstring `anim_v3.py` i skill `animacja-pixel` (aktualizuje Animator). Tu tylko zasady ogólne.

### 12.1 Opis rzeczy `art/anim_v3/<rzecz>.json`

- `thing` = folder w `assets/anim/` = nazwa `.tres`; `filter_clip` (AtlasTexture nie łapie sąsiedniej klatki przy filtrze liniowym).
- `strips` – taśmy rzeczy: `id` (= plik PNG), `frames` (segmenty: podział taśmy v3, pojedyncze klatki, spoczynek bez krwi z mapy kolorów, `_reduced` przemalowaniem czerwieni), opcjonalnie `display_scale`, `gore` (`full`/`reduced`), `source`.
- `animations` – animacje `SpriteFrames` w kolejności: `name`, `strip`, `frames` (indeksy klatek taśmy), `durations` (**tiki**, tik = 1/fps), `fps`, `loop`, `hit_frame` (**od 0, indeks w animacji**, D40).
- Krew: każda animacja `gore: full` ma parę `<anim>_reduced` o tych samych klatkach, czasach i `hit_frame` (F4).

### 12.2 Wyniki

- **Taśma**: PNG RGBA, skala 1, klatki w poziomie bez odstępów; alfa dowolna (v3); import z `fix_alpha_border`.
- **`<rzecz>.tres`**: nazwy animacji z opisu, `speed` = `fps`, `duration` = tiki, `loop`, klatki jako `AtlasTexture` z `filter_clip`; **`metadata/hit_frame`** = `{"<animacja>": indeks}` – skrypt rzeczy czyta `sprite_frames.get_meta("hit_frame", {})` i emituje zdarzenie na `frame_changed`.
- Węzeł w grze: `texture_filter = LINEAR`; rozmiar na ekranie = klatka × `display_scale` (wpis animacji w `data/assets.json`, pakiety `art/v3/manifest_A*.json`).
- **Podglądy** `art/previews/<rzecz>_<anim>_sheet.png` + `.gif` (`preview`) – tylko do oglądania, nie trafiają do gry.

### 12.3 Polecenia (zawsze `python3 -I`)

```
python3 -I tools/art/anim_v3.py build [rzecz…] [--force]   # taśmy + .png.import + .tres (zapis tylko przy zmianie)
python3 -I tools/art/anim_v3.py check [rzecz…] [--deep]    # opis ↔ .tres ↔ taśma ↔ manifest, pary _reduced
python3 -I tools/art/anim_v3.py preview <rzecz> [anim…]    # podglądy w art/previews/
python3 -I tools/art/anim_v3.py manifest <rzecz>…          # wpisy animacji do manifestu (JSON na stdout)
```

Wpisy animacji w `data/assets.json` należą do Animatora (`category: "Animacje"`).

### 12.4 Gra

- Krew: `play(anim if Settings.gore_full else anim + "_reduced")`.
- „Ogranicz ruch”: pętle `stop()` + `frame = 0`; akcje – ostatnia klatka i natychmiastowy `hit`.
- Zębatka `dir = -1` (np. `gear_16_ash` w parze): `play_backwards()`; taśma ta sama.
- Napęd `hub` stoi na klatce 0, dopóki nie kupiono węzła.

M0 (test pipeline'u): `assets/anim/machine/machine.tres` – 8 animacji z §8 (`gear_16_flesh`, `gear_16_ash`, `gear_24_ash`, `gear_32_panel`, `gear_48_panel`, `node_owned`, `node_next`, `hub`), taśmy zaimportowane 1:1 z systemu designu (`Animations/machine/`), `durations` po 1 tiku; scena `scenes/game/anim_probe.tscn` (×3).

## 13. DO ZROBIENIA (animacje)

| P | Animacja | Kadr | Klatki / fps |
| --- | --- | --- | --- |
| A | Maszyny: animacje wyniku – zgon (Wyrok), wyjście żywej ofiary (Pokuta), los (Próba: błysk + wynik) jako krótkie sekwencje 4–6 kl. 8 fps + `_reduced` | 48×48 | 4–6 / 8 |
| A | Maszyna: wejście ofiary (2–3 kl.) | 48×48 | 3 / 8 |
| A | Zsyp: spadanie ofiary, pełny Zsyp (nogi), kreski ruchu | ×3 | 4 / 8 |
| A | Ofiara idzie od pierścienia do Maszyny? **Nie** – w MVP ofiara „przeskakuje” (klik, klik); ewentualnie 2 klatki znikania/pojawiania | – | – |
| A | `PULL!` dymek | 16 px | 2 / 2 |
| A | Kryształ: błysk przy włożeniu | 16×16 | 2 / 6 |
| A | Trofeum: wylot `+1 TROPHY`, lądowanie na tacy | – | kod |
| B | Zaplecze: ~~spalanie Trofeum w piecu (M7 `furnace_flare`), nuta nad Chórem (M6)~~, Złomowisko pracujące, drzwi Warsztatu/Kaplicy otwierane kluczem (3 kl.); Warsztat **bez** animacji pracy (nic nie produkuje – D14b), tylko stan otwarty | 48×48 | 2–4 / 2–6 |
| C | `ScreenPactChoice`: wybrana karta `PactCard` unosi się o 12 px (2 klatki), blik `bone` na pieczęci przy `SEAL THE PACT` (3 kl.); „ogranicz ruch” – tylko zmiana ramki | 480×680 | 2 / 3 |
| ~~B~~ | ~~Haki `_reduced` (bez kropel)~~ – zrobione M7 (`hooks_sway_*_reduced`, §9.3) | – | – |
| B | Drzewo Blizn: reset (szwy pękają), ostrze wyrycia | – | – |
| ~~B~~ | ~~Schematy: pergamin płonie od krawędzi przy końcu życia~~ – zrobione M7 (`schematics_parchment_burn`, §9.3) | ×3 | 8 / 8 |
| B | Koniec życia: latające klepsydry jako sprite'y (3 warstwy, obrót 4 kl.) | 14×21 ×3/×6 | 4 / 12 |
| B | Demon za ladą: oddech 2 kl. | 74×80 | 2 / 2 |
| B | Plansza odblokowania: wjazd postaci sylwetka → kolor | 128×200 | 7 / 12 |
| B | Intro HD: 4 plansze + wariant `_reduced` planszy 3; dymki typewriter | 1680×600 | – |
| C | ~~Scena Demona (kometa, mówienie)~~ – zrobione M9 (§11.3); wybór Kajdan: odsłonięcie 3 kart jak w Kopercie | – | – |
| C | Ekran menu HD: żarówka migocze (2 kl., losowo), łańcuchy kołyszą się (4 kl. / 4 fps) | – | – |

Istnieje już (nie robić ponownie): Kat idle/execute/execute_reduced/walk, Spowiednik idle/spare/walk (M6), Alembik work/ready (+ `_reduced`), nuta Chóru `choir_sing`, 12 Maszyn idle+work (+ `_reduced`, `idle_pulse`; Słój `backfire` – M5), tusz i pieczęć Schematów (M5), pergamin płonie, Piec `burn`/`flare`, `+1 TROPHY` iskry, kołysanie Trofeów (+ `_reduced`), klepsydra Naznaczonego, poświata 6 rzadkich (M7), zębatki i węzły drzewka, 5 rozerwań Kopert, oko Czarnej, 16 pętli ilustracji, holo rz. 7, 5 efektów odsłonięcia + palenie, poświata rzadkich, alembik/piec/kaplica na mapie i ekranach, 4 stany demona za ladą.
