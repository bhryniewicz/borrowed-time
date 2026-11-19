# grafika/ — dokumentacja graficzna „Borrowed Time”

Dokumentacja wyglądu gry dla agentów **grafik** i **animator** (i każdego LLM-a, który rysuje lub buduje UI). Godot 4, **Full HD 1920×1080**, pixel art: świat w skali ×3 (siatka 640×360), Maszyny / pomocnicy / karty ×2, duże rekwizyty pomieszczeń ×5, UI natywnie.

Źródła: system designu (artefakt `https://claude.ai/artifact/DESBMqaefapz9UQQwYWv1K`, kopia z 28.10.2026 poza repo; wygląd = `tokens.json`, `04_assety.md`, `assets/` w tym folderze) – **wygląd**; `../DECYZJE.md` – **mechaniki i co jest nieaktualne**. Przy sprzeczności: mechanika → `DECYZJE.md`, wygląd → system designu → te pliki.

**Hierarchia (D56, 31.10.2026):** 1) system designu (`https://claude.ai/artifact/DESBMqaefapz9UQQwYWv1K#readme`) – źródło prawdy o wyglądzie; gra i pliki w `grafika/` poprawiamy według niego; 2) `DECYZJE.md` – liczby i zasady mechaniki; makieta z liczbą mechaniki niezgodną z `DECYZJE.md` jest poprawiana **w systemie** (Grafik, potem kopia w `makiety_html/`); 3) pliki w tym folderze – opis systemu dla Godota (wymiary, sceny); przy rozjeździe z systemem wygrywa system, a plik się poprawia.

## Pliki

| Plik | Co zawiera | Kiedy czytać |
| --- | --- | --- |
| [`00_styl_i_zasady.md`](00_styl_i_zasady.md) | Księga stylu: 21 tokenów (hex, rola, wolno / nie wolno), mapowania ról (rodziny, rzadkości, kryształy, gałęzie Blizn, pergamin), typografia HD, odstępy / krawędzie / cienie / bevel, 14 twardych zasad, tabela skal, wzory, rampy materiałów, świat vs UI | **zawsze przed rysowaniem** |
| [`01_przeniesienie_do_godota.md`](01_przeniesienie_do_godota.md) | Ustawienia projektu, `Pal.gd` z tokenów, Theme (StyleBoxy w px HD), NinePatch `9p_*.png`, fonty, tabela 50 komponentów → sceny, widok → scena, taśmy → `SpriteFrames`, shadery holo / piasku / dither, `_reduced`, „Ogranicz ruch”, struktura folderów | przed budową UI/scen w Godocie |
| [`02_komponenty.md`](02_komponenty.md) | Katalog 50 komponentów: grupa, opis, propsy, wymiary HD, ekrany, status (aktualny / do przeróbki / wycofany) + anatomia `FateCard`, `Envelope`, `Button`, `MachineListItem`, `SchemNode`, `HelperStatus`, `Tag` | przy budowie konkretnego elementu |
| [`03_ekrany.md`](03_ekrany.md) | 18 sekcji ekranów: strefy w px, stan, makieta, zrzut, komponenty, scena, **co w makiecie jest nieaktualne** | przy budowie ekranu |
| [`04_assety.md`](04_assety.md) | Katalog 231 assetów + archiwum 93 + 31 zrzutów: ścieżka, wymiary, skala, do czego, klatki; `atlas.json` objaśniony; **lista DO NARYSOWANIA** | przy szukaniu / dorysowywaniu grafik |
| [`05_animacje.md`](05_animacje.md) | Wszystkie animacje: klatki, fps, `hit_frame`, opisy ruchu; format taśm i JSON metadanych; **lista DO ZROBIENIA** | animator |
| [`tokens.json`](tokens.json) | Tokeny systemu designu 1:1 (kolory, fonty, style, odstępy, promień, krawędzie, cienie) – wejście dla `sync_palette.py` | skrypty |
| [`copy_assets.py`](copy_assets.py) | Skrypt, którym skopiowano assety z kopii systemu (`python3 -I copy_assets.py <src_ds> <grafika>`); do powtórzenia po aktualizacji systemu | kustosz |

## Foldery

| Folder | Zawartość | Liczba |
| --- | --- | --- |
| `assets/Resources/` | ikony zasobów SVG (klepsydra, dusza, krew, blizna, lata) | 7 |
| `assets/Characters/` | demon (portret + 4 klatki za ladą), Kat i Spowiednik HD + ikony, ofiary v3 (9 + 12 klatek poświaty), 5 postaci grywalnych + 5 sylwetek | 40 |
| `assets/Backgrounds/` | tła postaci 640×360 | 6 |
| `assets/Gore/` | plamy krwi | 3 |
| `assets/Cards/hd/` | atlasy kart i Kopert HD + `atlas.json` | 8 + 1 |
| `assets/Rooms/` | ikony pomieszczeń, kłódki, części ciała Kaplicy (pełne / reduced / mini), rozbryzg | 19 |
| `assets/Counter/` | Lada Demona: lada, ręce, strzałka, 8 towarów | 11 |
| `assets/Backroom/` | Zaplecze v3: posadzka, obiekty mapy ze stanami, tła pomieszczeń, ławy, kotły, piec, belka, haki, Trofea | 58 |
| `assets/Machine/` | rendery drzewka Maszyny HD v2 | 3 |
| `assets/Animations/` | `machine/` 16, `machines_hd_b/` 36 (`executioner_hd/`, `confessor_hd/` usunięte 19.11 – pomocnicy v5), `cards_hd/` 14 (GIF podgląd + taśmy PNG) | 76 |
| `assets/Ekrany_zrzuty/` | zrzuty ekranów z sekcji systemu (19 webp HD, 12 png 640×360) | 31 |
| `assets/_archiwum_stare_wersje/` | 93 osierocone bloby (Maszyny HD serii A, stare GIF-y, stare SVG) pod oryginalnym id – nie używać w grze | 93 |
| `makiety_html/` | 15 źródeł makiet HD (`Screen*.html`) – referencja, nie kod gry; działają tylko w runtime systemu designu (potrzebują `bundle.js`) | 15 |

Razem w `assets/`: **356 plików** (231 z indeksu + 93 archiwum + 31 zrzutów + `atlas.json`).

## Jak używać

1. Grafik: czytaj `00`, potem `04` (co już jest, co dorysować), rysuj w palecie z `tokens.json`, zapisuj w skali 1 pod nazwą z systemu, aktualizuj system designu i `04`.
2. Animator: `00` §5–6, `05` (tabele klatek, JSON metadanych), oddawaj taśmę PNG + GIF podgląd + wpis w `05`.
3. Budujący UI w Godocie: `01` (ustawienia, Theme, mapowania) → `02` (komponent) → `03` (ekran). Nie czytaj HTML makiet jako kodu – tylko jako obraz.
4. Nic z `_archiwum_stare_wersje/` ani z ekranów wycofanych (Hazard, Zabić czy ocalić, stare Między życiami, Cela) nie trafia do gry.

## Najważniejsze zmiany względem starszych dokumentów

- 640×360 i „dziel przez 2” – **nieaktualne**; wartości tokenów stosujemy 1:1 w px ekranu.
- Pułapki → **Maszyny**, 12 w serii B, rodziny Wyrok / Pokuta / Próba, bez wytrzymałości, 1 część (Złom – D14, Mechanizm usunięty), 4 kryształy.
- Kolejka przy drzwiach → **Zsyp i pierścienie**; Cela → **Chór**; pasek nawrócenia → rekrutacja natychmiastowa; demon tylko na dolnym pasku; klik w kartę = zagranie.
- Ekrany Hazard i Zabić czy ocalić – wycofane; Menu / Ustawienia / Intro / Pauza / samouczek – do przeróbki na HD; **Wybór Paktu (`ScreenPactChoice`, od Kręgu V, przed postacią – D13, D13b) – układ opisany w `03_ekrany.md` §19, komponent `PactCard` w `02_komponenty.md`, makieta `makiety_html/ScreenPactChoice.html` gotowa (zrzuty w `assets/Ekrany_zrzuty/`)**; drzewko Maszyny – render do odświeżenia (D3); `RING 40/80` i `SEAL 5` na makietach poprawione 31.10 (Q-002, D28, D24).
