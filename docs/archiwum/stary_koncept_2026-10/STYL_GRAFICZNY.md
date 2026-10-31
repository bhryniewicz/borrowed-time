# Styl graficzny – „Borrowed Time” (Godot 4)

**Źródło prawdy o wyglądzie gry.** Plansza stylu z Claude Design: https://claude.ai/artifact/CKiZToX9ct7hXaTB7vgb43
Rendery: `design/styl/plansza/*.png` (obejrzyj je przed każdą pracą nad grafiką lub UI). Kod źródłowy planszy: `design/styl/zrodlo/plansza_stylu.html` – **tylko referencja, nie przenosimy HTML/CSS do gry.**

Gra jest robiona wyłącznie w **Godocie 4** (`.tscn`, `.gd`, `.tres`, `.gdshader`). Wszystko, co w planszy jest zrobione CSS-em (ramki, cienie, paski), w Godocie robimy przez `StyleBoxFlat`, `NinePatchRect`, sprite'y PNG albo shader.

---

## 1. Ustawienia projektu (pixel-perfect)

| Ustawienie | Wartość |
| --- | --- |
| Rozdzielczość bazowa | **640×360** (`display/window/size/viewport_width/height`) |
| Okno startowe | 1920×1080, skala ×3 (`window_width_override/height_override`) |
| Stretch | `display/window/stretch/mode = "viewport"`, `aspect = "keep"`, `scale_mode = "integer"` |
| Filtr tekstur | `rendering/textures/canvas_textures/default_texture_filter = Nearest` |
| Snap | `rendering/2d/snap/snap_2d_transforms_to_pixel = true`, `snap_2d_vertices_to_pixel = true` |
| Import PNG | preset 2D Pixel, bez mipmap, bez kompresji stratnej |
| Fonty | `antialiasing = None`, `hinting = None`, `subpixel_positioning = Disabled`, `multichannel_signed_distance_field = false` |

Plansze ekranów (`06–09`) mają 1280×720, czyli **1 piksel gry = 2 piksele planszy**. Wymiary z planszy dziel przez 2.

## 2. Paleta (13 kolorów, innych nie używamy – 11 bazowych + `grace`, `grace_dark` wg D-008)

6 kolorów bazowych od autora + 5 odcieni z planszy. Pliki: `assets/palette/borrowed_time.gpl` (Aseprite/GIMP/Pixelorama), `.hex` (Lospec), `scripts/autoload/pal.gd` (stałe w kodzie: `Pal.ALARM` itd.).

| Nazwa | Hex | Rola |
| --- | --- | --- |
| VOID | `#1b1a1d` | tło, **kontur 1 px każdego sprite'a**, twardy cień |
| VOID-2 | `#24232a` | wnętrza paneli, aktywna zakładka, sloty |
| ASH | `#353441` | panele, ściany piwnicy |
| ASH-LIGHT | `#4b4a5a` | metal pułapek, ramka Common, tekst nieaktywny |
| BONE | `#f3d8d8` | tekst główny, światło żarówki, maski ofiar |
| BONE-SHADE | `#d8b5b5` | cień kości/skóry, ramka Epic (karty) |
| SAND | `#b18b8b` | **piasek = czas**, tekst drugorzędny, rdza, kurz |
| FLESH-DARK | `#8a6a6c` | ramka Uncommon, etykiety, wyłączone przyciski |
| ALARM | `#ef1a1a` | **tylko zagrożenie**: alarm < 30 s, śmiertelne szanse, klątwy, Legendary |
| BLOOD | `#ac1717` | rozlana krew, przyciski kosztu, ciemny akcent |
| SCAB | `#6e1719` | zakrzepła krew, tło okien Klątwy/Paktu i części Legendary |

Czysta czerń `#000` pojawia się w planszy tylko jako obrys paneli i twardy cień 4 px – w grze używaj VOID albo `#000`, ale konsekwentnie (zalecenie: `#000` wyłącznie na cienie paneli UI).

## 3. Zasady rysowania (twarde)

1. **Czerwień ALARM tylko dla zagrożenia.** Krew rozlana = BLOOD i SCAB, nigdy ALARM.
2. **Piasek zawsze SAND.** W alarmie (< 30 s) piasek w klepsydrze zmienia się na ALARM (sprite `hourglassAlarm`), ramka HUD też.
3. **Kontur 1 px VOID** na każdym sprite'cie.
4. **Bez gradientów, bez zaokrągleń, bez antyaliasingu.** Wzory (paski, kratka) robimy pikselowo – teksturą albo shaderem z kwantyzacją do pikseli.
5. **Twardy cień 4 px w prawo-dół** pod panelami i kartami (w grze: 2 px przy skali 1:1 względem 640×360). `StyleBoxFlat.shadow_size = 0` + osobny prostokąt albo `shadow_offset = (2,2)`, `shadow_size = 1`, kolor `#000`.
6. **Plamy krwi zostają na podłodze** do końca życia (warstwa „Decals” w scenie piwnicy, sprite'y `stain1–3`, losowy obrót o 0/90/180/270° i odbicie).
7. **Gore:** krew, rany i mechanizmy pokazane wprost, ale w pikselach. Ustawienie „Krew: pełna / ograniczona” – w trybie ograniczonym nie rysujemy plam i rozprysków, animacje śmierci kończą się wyciemnieniem (plansza 06, przełącznik *Blood*).
8. **Nie kopiujemy znaków „Piły”** (lalka na rowerze, maska świni, „I want to play a game”).

## 4. Typografia

| Rola | Font | Plik | Rozmiar w grze (640×360) |
| --- | --- | --- | --- |
| Nagłówki, etykiety, liczby, przyciski | **Silkscreen** | `assets/fonts/Silkscreen-Regular.ttf` (+ `-Bold`) | 8 px (etykiety), 16 px (licznik czasu, nagłówki) |
| Tekst ciągły, opisy, dialog demona | **Pixelify Sans** | `assets/fonts/PixelifySans-Variable.ttf` | 11 px (D-027; 10 px gubi spacje i zlewa cyfry) |

- Licencja obu: SIL OFL 1.1 (pliki `OFL_*.txt` w folderze fontów) – można dołączyć do gry na Steam.
- **Uwaga: Silkscreen nie ma polskich znaków** (ą ć ę ł ń ś ź ż). Rozwiązanie: w zasobie `FontFile` Silkscreen ustaw `fallbacks = [PixelifySans]`, albo nagłówki PL pisz Pixelify Sans Bold. Strzałki `→` nie ma w żadnym – używaj `>` albo ikonki.
- Etykiety Silkscreen pisane WIELKIMI LITERAMI, z odstępem (plansza: `letter-spacing` ok. 1 px).
- Kolory tekstu: BONE (główny), SAND (drugorzędny), FLESH-DARK (etykieta nieaktywna), ALARM (zagrożenie, tytuł klątwy), BLOOD (etykieta rzadkości Mythic).

## 5. Theme Godota (`assets/theme/main_theme.tres`)

Jeden globalny Theme ustawiony w `gui/theme/custom`. Minimalny zestaw:

| Typ | Ustawienia |
| --- | --- |
| Domyślny font | Pixelify Sans (`assets/fonts/pixelify_body.tres`, spacja +2), rozmiar 11 (D-027), kolor BONE |
| `Panel` / `PanelContainer` | `StyleBoxFlat`: bg ASH, border 2 px `#000`, bez zaokrągleń, cień `#000` offset (2,2) |
| Panel wewnętrzny (wariant `InnerPanel`) | bg VOID-2, border 1 px `#000` |
| `Button` (koszt) | bg BLOOD, tekst BONE, font Silkscreen 8; hover: border BONE 1 px; disabled: bg ASH-LIGHT, tekst FLESH-DARK |
| `Button` wariant `DangerButton` | bg ALARM (np. PULL THE LEVER) |
| Zakładka aktywna / nieaktywna | bg VOID-2, tekst ALARM / bg VOID, tekst FLESH-DARK |
| `ProgressBar` (trwałość, szansa) | tło VOID, wypełnienie SAND; wariant `DeathBar`: wypełnienie ALARM, tło SAND |
| `Label` wariant `Caption` | Silkscreen 8, SAND, wielkie litery |
| Dymek demona | bg BONE, tekst VOID (imię „THE DEMON” w BLOOD), border `#000` 2 px, ogonek jako sprite |

## 6. Sprite'y z planszy (gotowe)

`tools/gen_board_sprites.py` generuje je z map pikseli planszy do `assets/sprites/board/` (1 px = 1 piksel gry). Podgląd: `assets/sprites/board/_podglad_x4.png`. To są **placeholdery w docelowym stylu** – na nich budujemy grę; później artysta może je podmienić w tych samych rozmiarach.

| Plik | Rozmiar | Użycie |
| --- | --- | --- |
| `demon` | 20×20 | portret demona (lewy górny róg, skala ×2) |
| `hourglass`, `hourglassAlarm` | 14×21 | HUD czasu (normalny / alarm) |
| `soul`, `blood`, `scar`, `years` | 8–10 px | ikony zasobów: Dusze, Krew, Blizny, Lata |
| `spring`, `chain`, `wire`, `clockwork`, `vial`, `heart`, `cog` | 10–12 px | części (rzadkość wg ramki) |
| `victim`, `victimMask`, `victimBag` | 16×18 | potępieni (twarz / maska / worek) |
| `kat`, `confessor` | 17×15, 16×14 | pomocnicy: Kat, Spowiednik |
| `pendulum`, `pendulumUsed` | 16×14, 16×16 | Wahadło (Wyrok) – czyste / użyte (krew) |
| `trapdoor`, `trapdoorUsed` | 16×7 | Zapadnia (Wyrok) |
| `scale` | 17×11 | Waga (Próba) |
| `drum` | 15×15 | Bęben (Ruletka) |
| `stain1–3` | 8–10 px | plamy krwi na podłodze |

Brakujące (do narysowania w tym samym stylu i palecie, wymiary podobne): Klatka z Piaskiem, Klucz w Szkle, Zegar na Szyi, Trzy Fiolki, Koło Demona, koperty (4), Mechanik, ikony perków, tła piwnicy (ściana z deskami ASH/VOID-2, podłoga). Na planszy 04 są ich koncepty.

## 7. Elementy – specyfikacja z planszy

### Zasoby (plansza 02)
SAND (piasek/czas, bieżące życie), SOULS (Dusze), BLOOD (Krew), SCARS (Blizny – stałe, perki), YEARS (Lata – misja 0/100). W HUD: ikona + liczba Silkscreen, w osobnych małych panelach VOID-2.

### Części (plansza 02)
Ikona w kwadratowym slocie VOID, ramka 2 px w kolorze rzadkości (`Pal.PART_FRAME`): Common ASH-LIGHT, Uncommon FLESH-DARK, Rare SAND, Epic BLOOD, Legendary ALARM na tle SCAB.

### Postacie (plansza 03)
- **Demon:** porcelanowa twarz (BONE) z czerwonymi oczami, szczęka-respirator (ASH), siedzi w lewym górnym rogu w ramce BLOOD. Pod nim pasek **Nastrój: HUNGRY ↔ INTRIGUED** (BLOOD → ALARM, znacznik BONE).
- **Kat:** zabija, obsługuje Wyroki, „je” Krew. **Spowiednik:** ocala, prowadzi Próby, „je” Piasek.
- **Potępieni:** maska albo worek, tabliczka grzechu Silkscreen: GREED, WRATH, SLOTH, PRIDE, ENVY, GLUTTONY, LUST. **Gdy grzech pasuje do pułapki – tabliczka dostaje obrys ALARM** i napis „SIN MATCH +50% BLOOD”.

### Pułapki (plansza 04)
Każda w stanie *idle* i *used* (z krwią). Wyrok: Wahadło, Zapadnia, Klatka z Piaskiem. Próba: Waga, Klucz w Szkle, Zegar na Szyi – z paskiem przeżycia. Ruletka: Bęben (rundy 1 ×1.2, 3 ×2.5, 5 ×6), Trzy Fiolki, Koło Demona. Kolor ramki gniazda wg typu: Wyrok ASH-LIGHT, Próba SAND, Ruletka BLOOD, zablokowane VOID-2 z ukośnym kreskowaniem i „+”.

### Koperty i Karty Losu (plansza 05)
- **Koperty:** SZARA (8 Krwi, 3 karty, małe ryzyko, bg ASH-LIGHT), CZERWONA (30 Krwi, 3 karty, bg BLOOD), CZARNA (3:00 piasku, 1 karta, ogromne ryzyko, bg VOID z ramką ASH-LIGHT), LAKOWA (tylko eventy, 5 kart, 1 Legendarna, bg BONE-SHADE, pieczęć BLOOD z wnętrzem SCAB – D-045).
- **Karta Losu:** 64×96 px w grze (128×192 na planszy). Ramka `#000` 2 px + wewnętrzna 2 px w kolorze rzadkości (`Pal.FATE_FRAME`), tło VOID-2 (1–4) lub VOID (5–7). Układ: etykieta „TYP · CZAS DZIAŁANIA” (Silkscreen 8) → okno ilustracji 32 px wysokości → tytuł (Silkscreen) → opis (Pixelify, SAND).
  - 1 Common – Czas („+45 S”), 2 Uncommon – Części („2× CHAIN”), 3 Rare – Schemat (okno w kratkę jak blueprint), 4 Epic – Ofiara, 5 Mythic – Klątwa (okno SCAB, tytuł ALARM), 6 Legendary – Pakt (podwójna ramka ALARM+BLOOD, okno w poziome paski SCAB/BLOOD), 7 Demonic – Klucz (potrójna ramka BONE/ALARM/BLOOD, tło w ukośne paski VOID/VOID-2/SCAB **przesuwające się** – shader `demonic_holo.gdshader`).
- Ręka: 3 sloty (kart „HAND”), puste sloty – przerywana ramka FLESH-DARK.

## 8. Ekrany (plansze 06–09)

### 06 – Piwnica (ekran główny)
Siatka 640×360: **lewa część 480 px** (scena), **prawy panel 160 px** (HUD + sklep).
- Lewy górny róg: portret demona (≈ 64×64) + dymek BONE z tekstem pisanym literka po literce + pasek nastroju.
- Środek: **4 gniazda** (≈ 112×128 każde): nagłówek „TYP  x / 5” (trwałość), okno pułapki z ofiarą, nazwa, pasek trwałości. Zablokowane: „LOCKED / +1 NEST”.
- Dół: trzy panele – **DOOR QUEUE x/3** (kolejka ofiar), **HELPERS x/2**, **HAND x/3**. Na podłodze plamy krwi.
- Prawy panel: **SAND LEFT 02:40** (Silkscreen duży, BONE; w alarmie ALARM i czerwona ramka), pod spodem „1 S/S · LIFE 4”. Trzy liczniki: Dusze, Krew, Blizny. Zakładki **TRAPS / ENVELOPES / DEMON / HELPERS**, a pod nimi lista ofert: ikona, nazwa, opis, przycisk kosztu (BLOOD).

### 07 – Budowa pułapki
Nagłówek „TIME PAUSED · 02:40” (czas stoi). Lewa kolumna: lista schematów gniazda (np. Pendulum II, Trapdoor I, The Scale I, The Drum I, „???” nieodkryte). Środek: podgląd schematu (blueprint) + tagi „+50% vs WRATH”, „LV 2/3”. Prawa: wymagane części z licznikiem posiadane/potrzebne (brak = ALARM), koszt piasku, trwałość, wydajność („1 soul · 4 blood”). Przycisk BUILD albo nieaktywny „MISSING 1 PART”.

### 08 – Zabić czy ocalić (Próba)
Nagłówek „TRIAL · THE SCALE”, ofiara z tabliczką grzechu i „SIN MATCH”. Opis zadania kursywą demona („He must shed his own weight…”). **Pasek szans: DIES 60% (ALARM) / SURVIVES 40% (SAND).** Przyciski: HELP +15% (koszt piasek), HINDER −15% (koszt Krew). Zakład: „bet survives ×2.5 / dies ×1.6”, stawka piasku −/+. Podsumowanie możliwych wyników, cytat demona, duży przycisk **PULL THE LEVER** (ALARM).

### 09 – Między życiami
„THE SAND RAN OUT”. Rozliczenie: przeżyty czas, minuty × mnożnik, premie (pierwszy nawrócony, pułapka bez porażki) → **+Blizny**. Pasek **YEARS RECLAIMED 23/100**. Informacja o użytej Ostatniej Szansie. Siatka perków w 7 gałęziach (HOURGLASS, TRAPS, VICTIMS, HELPERS, ENVELOPES, GAMBLE, KEYS) po 3 węzły: kupione (bg BLOOD, ramka ALARM, „OWNED”), następny (VOID-2, ramka SAND, koszt), zablokowane (VOID, ramka ASH). Pokój Ofiary zablokowany (Palec +1:00, Oko +3:00). Przycisk **BEGIN LIFE N**.

## 9. Animacje i efekty

| Efekt | Jak w Godocie |
| --- | --- |
| Przesypywanie piasku | `AnimatedSprite2D` 4–6 klatek albo shader przesuwający piksele SAND; w alarmie kolor ALARM |
| Alarm < 30 s | ramka HUD i piasek ALARM, lekkie drganie HUD 1 px (wyłączane opcją „ogranicz ruch”), tykanie |
| Pisanie tekstu demona | `Label.visible_characters` += 2 co 0.12 s |
| Śmierć w pułapce | 3–6 klatek, rozprysk cząsteczek `CPUParticles2D` z kwadratowych pikseli BLOOD, potem sprite `*Used` i plama na podłodze |
| Odkrywanie Karty Losu | obrót w osi X (skalowanie `scale.x` 1→0→1), zapowiedź rzadkiej: błysk ramki |
| Demonic holo | `shaders/demonic_holo.gdshader` – ukośne paski przesuwające się, kwantyzowane do pikseli |
| Wstrząs ekranu | `Camera2D.offset` o całe piksele, max 2 px |

Wszystkie efekty dodajemy jako **nowe materiały/nakładki** – nie przerysowujemy istniejących sprite'ów.
