---
name: ekrany-ui
description: Budowa ekranów i UI „Borrowed Time” w Godocie 4 Full HD według docs/grafika/03_ekrany.md – Piwnica v4 (ściana z Zsypem, posadzka, dolny pasek z demonem, prawy panel 372 px), Lada, Zaplecze, Koperty, Drzewo Blizn i reszta; specyfikacja ekranu, UI tylko czyta stan i woła GameAPI.decide(), pauzy, juice, tryb krwi, „Ogranicz ruch”, weryfikacja zrzutem. Używaj przy każdym ekranie, panelu HUD i efekcie wizualnym.
---

# Ekrany i UI

Źródło: `docs/grafika/03_ekrany.md` (strefy w px ekranu 1920×1080, stan, makieta, zrzut, komponenty, **co w makiecie jest nieaktualne**), `02_komponenty.md` (komponenty), `01_przeniesienie_do_godota.md` §5–6 (komponent → scena) i `docs/DECYZJE.md` (mechanika wygrywa z makietą). Makiety HTML w `docs/grafika/makiety_html/` i zrzuty w `docs/grafika/assets/Ekrany_zrzuty/` to obraz – oglądasz zrzut narzędziem Read, HTML nie jest kodem gry. **Wartości z makiet stosujesz 1:1 w px ekranu – nic nie dzielisz.**

## Wspólne dla ekranów

- `Control` 1920×1080, rama 4 px `ink` (4 `ColorRect`; w alarmie `alarm`), kotwiczenie do krawędzi (aspect `expand` daje dodatkowe pole przy innych proporcjach – tło/rama się rozciągają).
- Prawy panel **372 px** (x 1548…1920) na ekranach gry: klepsydra, zasoby, listy. Górny pasek ekranów pełnoekranowych 96 px. Margines ekranu 24 px, siatka UI 4 px.
- Ekran zatrzymujący piasek: `PausedBadge` (`TIME PAUSED · m:ss`) u góry na środku, tło z pasków 45° (`9p_stripes_pause`). Pauza przez `Hourglass.push_pause(&"<reason>")` / `pop_pause` – wywołuje ją akcja `GameAPI`/system, UI tylko pokazuje stan.
- **Demon nie stoi na stałe** (W2): w Piwnicy tylko na dolnym pasku przy dialogu/ofercie; stałe miejsce na Ladzie i ekranach Zaplecza; ekrany postaci i Drzewo Blizn bez demona.
- Szanse i ceny zawsze liczbami przed decyzją (F9); wyjątek: zawartość Kopert. Ikona klepsydry przy każdej cenie w piasku, czas `m:ss`, `×` przy mnożnikach, `·` separator.

## Ekrany (stan wg `03_ekrany.md`)

| Ekran | Scena | Stan makiety | Piasek | Kamień |
| --- | --- | --- | --- | --- |
| Piwnica | `scenes/cellar/cellar.tscn` (+ `wall/`, `floor/`, `bottom_bar/`) | HD v4 | płynie | M0 rama, M1 HUD, M2 świat, dalej przyrostowo |
| Lada Demona (nakładka) | `scenes/screens/counter/` | HD v3 | stoi | M4 |
| Zaplecze – mapa, Kaplica | `scenes/screens/backroom/`, `chapel/` | HD v3 | płynie | M4 |
| Stół kreślarski (Schematy) | `scenes/screens/schematics/` | koncept | stoi | M5 |
| Chór, Alembik | `scenes/screens/choir/`, `alembic/` | HD v3 | płynie | M6 |
| Hakownia i Piec | `scenes/screens/hooks/` | HD v3 | płynie | M7 |
| Otwieranie Koperty + Drobny Druk | `scenes/screens/envelope/` | HD | stoi | M8 |
| Koniec życia, Drzewo Blizn | `scenes/screens/life_summary/`, `scar_tree/` | koncept / koncept v2 | – | M3 |
| Wybór Kajdan, Scena Demona, koniec gry | `scenes/screens/shackle_pick/`, `demon_scene/`, `game_end/` | brak makiet | stoi | M9 |
| Drzewko Maszyny (70 zębatek) | `scenes/screens/upgrade_tree/` | HD v2 (render) | stoi | M10 |
| Wybór postaci, odblokowanie | `scenes/screens/character_select/`, `character_unlock/` | koncept | – | M11 |
| Wybór Paktu (`ScreenPactChoice`, tylko przy ≥ 2 Paktach – D13c) | `scenes/screens/pact_choice/` | koncept HD (§19) | – | M11 |
| Menu, Ustawienia, Intro, Pauza, samouczek | `scenes/screens/menu/`, `settings/`, `intro/`, `pause/` | 640×360 → **do HD** | – | M12 |

Wycofane – nie budować: Hazard (Bęben, Fiolki, Koło, Gra z Demonem), Zabić czy ocalić, Cela, stare Między życiami, osobny ekran Budowy (budowa = klik w `MachineListItem`; makieta Budowy tylko jako wzór okna z pauzą). Przepływ: `boot → main` (ekrany jako dzieci `CanvasLayer`) → `Cellar` z nakładkami → `LifeSummary → ScarTree → (PactChoice) → CharacterSelect → Cellar`.

## Piwnica v4 – układ (`03_ekrany.md` §1, W1)

- **Rama**: 4 px `ink`, rura `flesh-dark` i żarówki `bone` z `bulb-glow` wzdłuż górnej i bocznych krawędzi pola gry; alarm → rama i żarówki `alarm`.
- **Tablica stanu** u góry, Silkscreen 32 (`HUNGRY · BLOOD ×1.2` / `LAST GRAINS`) – jedyne stałe „miejsce demona”; nastrój tylko napisem (W3), bez paska.
- **Pole gry** x 4…1548. **Ściana** – górne 180 px: cegły `panel`/`wall-seam` ×3, zacieki `scab`; **Zsyp** na lewym końcu z paskiem `NEXT WAVE 0:06` / `FALLING +n`; **pierścienie** 4 na start co 140 px, ofiara 72×108 pod każdym, wolny `FREE`, puste mocowania z ceną `RING 40 / 80 / 160 / 320` (D28 – makieta `60/120` nieaktualna).
- **Posadzka** od y ≈ 184: kafle 3/4, rynny z krwią; Maszyny 96×96 na siatce kolumny co 160, rzędy co 180 (max 15), nad Maszyną `PULL!`, pasek cyklu `flesh`, łup; pomocnik obok; plamy `BloodStain`; karta SURVIVOR (ramka `grace`) w prawym górnym rogu pola.
- **Dolny pasek** ok. 96 px: `HAND 2/2`, awatar demona 84×84 (ramka `scab`) + dymek ≤ 700 px tylko przy dialogu/ofercie, przycisk oferty (`FINE PRINT` z paskiem 0:20 / oferta schematu). Okno Ręki nad przyciskiem: `HandSlot` 240×344, klik w kartę = zagranie.
- **Prawy panel 372**: klepsydra (timer 64) i tempo, `EffectChip`, pasek `KILLS`, kafle Krew (z Passą) i Dusze (z Chórem), zasoby 3×2, `THE SCALES`, zakładki-ikony `MACHINES · CRYSTALS · HELPERS · ENVELOPES · ROOMS · DEMON` + lista. Do uzupełnienia (M9): `YEARS n / 100` z progami i rząd ikon Kajdan.

## Zasada: UI tylko czyta i prosi

- Czyta stan z `Run`, `Meta`, `Hourglass`, `Settings` i słucha zdarzeń `EventBus` (nazwy i payloady w `docs/mechaniki/API.md`).
- Zmienia stan **wyłącznie** przez `GameAPI.decide({"id": …, "params": {…}})`; przycisk zablokowany/podpisany wg `GameAPI.available_actions()` (`enabled`, `why_disabled`, `cost`). Nie woła systemów bezpośrednio i nie zapisuje pól `Run` (harness `gd` to wyłapuje).
- UI nie liczy reguł (szans, kosztów, wycen, `SIN MATCH`) – wyświetla to, co dał system. Brakuje liczby/zdarzenia → prośba do Mechanika w `docs/KOLEJKA.md`, w skrypcie atrapa z `# TODO(Q-NNN)`.
- Teksty tylko kluczami z `locale/strings.csv` (`UI_*`, `HUD_*`…; `tr("KEY") % [...]`); na ekranie EN. Etykiety ekranów dopisujesz sam.
- Kolory tylko `Pal` / Theme; fonty tylko style `hd-*`.
- Ilustracje świata v3 (Maszyny, postacie, pomieszczenia, karty, demon, tła; D175) bierzesz z `data/assets.json` po `id`: węzeł dostaje `texture_filter = LINEAR`, gdy wpis ma `filter: "linear"`, a rozmiar z `display_scale`. Pixel art (Nearest, 17 tokenów) tylko w UI.

## Szablon specyfikacji ekranu – `docs/grafika/ekrany/<id>.md`

```markdown
# Ekran: <nazwa> (`<scena>`)
Źródło: 03_ekrany §n, makieta <Screen*.html>, zrzut <plik>, DECYZJE <#>, mechaniki/<plik>
Piasek: płynie / stoi (`push_pause(&"<reason>")` wywołuje akcja <id>)

## Układ (px ekranu 1920×1080)
Strefy: x, y, szer., wys. – z makiety; nieaktualne elementy makiety wypisane osobno.

## Elementy
| Element | Węzeł / komponent | Wariant Theme | Dane (odczyt / zdarzenie) | Akcja `GameAPI.decide` | Grafika (`id` z assets.json) |
| --- | --- | --- | --- | --- | --- |

## Stany
domyślny / brak środków (cena `alarm`, przycisk `void-2`) / alarm / pauza / krew ograniczona / ogranicz ruch

## Juice
## Brakujące API (Q-…) i brakująca grafika
```

## Komponenty

Sceny w `scenes/ui/components/` i `scenes/ui/hud/` wg tabeli `01_…` §5 (`HourglassHud`, `ResourceCounter`, `ResourceTile`, `ShopTabs`, `MachineListItem`, `Tag` 8 wariantów, `Meter` sand/odds/years/grace, `DemonSpeech`, `PausedBadge`, `Damned`, `MachineSprite`, `HelperStatus`, `BloodStain`, `FateCard`, `HandSlot`, `Envelope`, `EffectChip`, `LastChanceButton`, `PactCard`, `KeyChoicePopup`…). Parametry jako `@export`, tekstury po `id` z `data/assets.json`. Wycofane bez scen: `BetOption`, `StakeStepper`, `OddsTable`, `DemonOffer`, `TrapCard`, `Nest`, `SchematicRow`, `AutomationPanel`, `SchematicTree`, `MoodMeter` (pasek), `PerkBranch` (kolumna).

## Juice – dawki

| Moment | Efekt |
| --- | --- |
| Uderzenie Maszyny / egzekucja (`hit_frame`) | hit-stop ok. 0,08 s, wstrząs max 1–2 px, plama `BloodStain` (tylko `blood_mode == full`) |
| Ocalenie | promień/rozbłysk `grace`, bez wstrząsu |
| Alarm < 30 s | rama, żarówki, timer i piasek `alarm` + puls; kolor nigdy jedynym nośnikiem |
| Zmiana piasku | „+0:40” `bone` / „−0:30” `alarm`, w górę całymi pikselami |
| Odsłonięcie karty rz. 4–7 | `reveal` z `cards_fx.png`; rz. 7 holo (shader skokowy `floor(TIME*6)`); wstrząs przy rz. 6 |
| Ostatnia Szansa | puls `alarm`↔`blood` co 0,25 s (Timer) |
| Typewriter demona | +1 znak co 30 ms |

`Settings.reduce_motion`: bez wstrząsu i hit-stopu, pętle na klatce 0, akcje od razu w stanie końcowym, typewriter pełny tekst, odwracanie kart i wsuwanie demona bez animacji. `Settings.blood_mode == reduced`: bez plam i rozprysków, animacje `_reduced`, ikony Kaplicy z opatrunkiem.

## Czytelność

- Tekst tylko w rozmiarach stylów (16/24/32/64, Pixelify 22) – bez skalowania ułamkowego; sprawdź na zrzucie, czy etykieta mieści się w panelu.
- `flesh` jako tekst na `panel` tylko ≥ 24 px; `blood` i `grace` nigdy jako kolor liter; `ash-light` nie jako nowy tekst.
- Stan pokazuj kształtem/ramką/tekstem, nie tylko kolorem (zablokowane = paski 45°, brak środków = cena `alarm` + przycisk `void-2`).

## Weryfikacja

`godot --path . --write-movie <scratchpad>/shot.png --fixed-fps 5 --quit-after 3` → klatka 1920×1080 → Read obok zrzutu makiety z `Ekrany_zrzuty/`. Konkretny stan ekranu: scena w `tests/scenes/` ustawiająca stan (przez `GameAPI`), uruchamiana `godot --path . res://tests/scenes/<scena>.tscn --write-movie …`. Sprawdź też 2560×1440 i 3840×2160 (rama bez pasów, piksele UI ostre, ilustracje v3 gładkie).
