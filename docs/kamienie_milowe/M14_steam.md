# M14 – Steam: Steamworks, eksport, osiągnięcia, strona sklepu

**Szacunek:** 3 dni pracy + czas Valve (przegląd strony 3–5 dni roboczych, przegląd buildu 1–5 dni) · **Gałąź:** `m14-steam` · **Zależy od:** M13 (gra zbalansowana po pierwszej rundzie Analityka, regresja zielona) · **Test z autorem:** #5 (build eksportowy na „czystej” maszynie Windows, bez Godota)

---

## 1. Cel

Gra trafia na Steam jako **Coming Soon** (strona sklepu z wishlistą) i jako **build do testów** w gałęzi `beta`. Zakres techniczny: GodotSteam w projekcie, osiągnięcia jako dane, chmura zapisów, eksport Windows (Linux/Steam Deck do sprawdzenia), ostrzeżenie o treściach zgodne z wymaganiami Steam (PEGI 18 / „Frequent Violence or Gore”), kapsułki i zrzuty z systemu designu, trailer z nagrań przez promotora. Demo Steam – **poza MVP** (D30, `POZA_MVP.md` P3). **Niczego nie publikujemy bez autora**: każdy krok, który wychodzi poza repo (wysyłka buildu, zmiana strony, ustawienie ceny), robi autor ręcznie po przygotowanej liście.

## 2. Zakres

**Wchodzi:**
- Konto Steamworks (Steam Direct, 100 USD, dane podatkowe) – **robi autor**; agent przygotowuje listę kroków i teksty.
- `addons/godotsteam/` (GodotSteam jako GDExtension, wersja zgodna z Godotem 4.x projektu) + autoload `SteamBridge` z bezpiecznym fallbackiem (gra działa bez Steama: itch/offline/`--headless`).
- Osiągnięcia jako dane `data/achievements/*.tres` (`AchievementDef`: `id`, `steam_api_name`, `name_key`, `desc_key`, `hidden`, `trigger`), nasłuch na `EventBus`, lokalne zapisy postępu w `Meta.achievements`, synchronizacja ze Steam przy połączeniu.
- Chmura zapisów (Steam Auto-Cloud na `user://save.json`, `user://settings.cfg`) – bez kodu, konfiguracja w Steamworks.
- Eksport: preset `Windows Desktop` (x86_64, bez konsoli, ikona, wersja), preset `Linux/X11` (do testu na Steam Deck), `export_presets.cfg` w repo, skrypt `tools/build/export.py` (wersja z `git describe`, kopiuje `steam_appid.txt` tylko do buildu deweloperskiego, **nigdy do depotu**).
- Ekran startowy: ostrzeżenie o treściach (z M12) + informacja o suwaku krwi; w opisie sklepu wymagane pole „Mature Content Description”.
- Strona sklepu: teksty EN+PL (krótki opis, długi opis, „About”), tagi, kategorie, wymagania sprzętowe, kapsułki (header 460×215, small 231×87, main 616×353, vertical 374×448, hero 3840×1240, logo PNG z przezroczystością, library 600×900, library hero 3840×1240 – **grafik**, w palecie i stylu systemu designu), 5–10 zrzutów 1920×1080 (**promotor** z nagrań), trailer 30–60 s (**promotor**).
- Build `beta` (hasło) do testów z 2–3 osobami; lista testowa w `docs/playtest/STEAM_BETA.md`.
- Demo Steam: **poza MVP** (D30) – zakres i decyzja o Next Fest w `POZA_MVP.md` P3; w M14 nie robimy flagi `--demo`, planszy ani osobnego AppID.
- Telemetria **opt-in** (ustawienie wyłączone domyślnie): dziennik zdarzeń `events.jsonl` z sesji gracza zapisywany lokalnie i – jeśli gracz zgodzi się w ustawieniach – wysyłany/zbierany ręcznie do `sim/kalibracja/` dla Analityka (M13 faza 3). Bez serwera w MVP: eksport do pliku, który gracz może przesłać.

**Nie wchodzi:** Steam Workshop, rankingi, multiplayer, karty kolekcjonerskie Steam, mikropłatności (zakaz, F-zasady), macOS, osiągnięcia „ukryte-trollowe”, Steam Input (pad działa przez Godot; mapowanie Steam Input – później), lokalizacja poza PL/EN, wersja mobilna.

## 3. Zależności

M12 (menu, ustawienia, ostrzeżenie, lokalizacja), M13 (regresja i cele balansu – build nie może wyjść z czerwonym alarmem Analityka), wszystkie grafiki „widoczne” bez `placeholder` w `assets.json` (albo zaakceptowana przez autora lista wyjątków).

## 4. Mechaniki

Brak nowych mechanik. Osiągnięcia tylko **obserwują** zdarzenia z `EventBus` – nigdy nie zmieniają stanu gry. Odsyłacze: `mechaniki/00_przeglad_petla_gry.md` (lista sygnałów), `mechaniki/11_lata_kajdany_final.md` (koniec gry, Kręgi), `mechaniki/12_postacie.md` (odblokowania).

## 5. Pliki do utworzenia / zmiany

| Ścieżka | Zawartość |
| --- | --- |
| `addons/godotsteam/` | GodotSteam (GDExtension) – wersja i źródło w `docs/SETUP.md` |
| `scripts/autoload/steam_bridge.gd` | `SteamBridge`: `init()` z `try/except`-like guard (`Engine.has_singleton("Steam")`), `is_available()`, `unlock_achievement(api_name)`, `set_stat()`, `store_stats()`, `run_callbacks()` w `_process`, `get_language()` → ustawienie języka przy pierwszym starcie |
| `scripts/systems/achievement_system.gd` | nasłuch `EventBus`, warunki z `AchievementDef.trigger`, zapis do `Meta.achievements{id: unlocked_at}`, kolejka do synchronizacji gdy Steam offline |
| `scripts/resources/achievement_def.gd` | `AchievementDef` |
| `data/achievements/*.tres` | lista startowa (sekcja 6) |
| `export_presets.cfg` | Windows x86_64, Linux x86_64; `application/product_version` z tagu |
| `tools/build/export.py` | eksport obu presetów do `build/<wersja>/`, sprawdzenie, że `steam_appid.txt` nie jest w paczce, zip, suma SHA-256, `BUILD.md` z changelogiem z `STAN.md` |
| `tools/build/steam_upload_checklist.md` | lista kroków dla autora: SteamPipe `app_build.vdf`, `depot_build.vdf`, `steamcmd +login … +run_app_build`, ustawienie gałęzi `beta`, hasło |
| `steam/app_build.vdf`, `steam/depot_build.vdf` | szablony z `[APPID]`/`[DEPOTID]` do uzupełnienia |
| `docs/steam/STRONA_SKLEPU.md` | wszystkie teksty EN+PL, tagi, kategorie, wymagania, „Mature Content Description”, pola PEGI/ESRB (IARC) |
| `docs/steam/KAPSULKI.md` | lista grafik z wymiarami, kto robi, status |
| `docs/playtest/STEAM_BETA.md` | instrukcja dla testerów, co raportować, link do formularza |
| `scripts/autoload/settings.gd` (zmiana) | `telemetry_opt_in: bool` (domyślnie `false`), `export_events_log()` |
| `scenes/ui/settings/` (zmiana) | przełącznik telemetrii z opisem, przycisk „Eksportuj dziennik sesji” |
| `scripts/autoload/meta.gd` (zmiana) | `achievements`, migracja zapisu (wersja +1) |
| `locale/strings.csv` (zmiana) | `ACH_*` nazwy i opisy EN/PL, `SETTINGS_TELEMETRY_*` |

## 6. Dane

`AchievementDef` – pola: `id` (`ach.first_blood`), `steam_api_name` (`FIRST_BLOOD`), `name_key`, `desc_key`, `hidden: bool`, `trigger {event, condition}` gdzie `condition` to prosta reguła na payloadzie lub `Meta` (`count >= N`, `field == x`). Lista startowa (**ROBOCZE**, projektant perków proponuje, autor zatwierdza; ok. 20–30 sztuk):

| id | Wyzwalacz | Ukryte |
| --- | --- | --- |
| `ach.first_blood` | pierwsze `victim_died` | nie |
| `ach.first_mercy` | pierwsze `victim_survived` | nie |
| `ach.first_scar` | pierwsze `perk_carved` | nie |
| `ach.choir_full` | Chór 7/7 | nie |
| `ach.all_twelve` | 12 Maszyn zbudowanych w jednym życiu | nie |
| `ach.streak_20` | `streak_changed` = 20 | nie |
| `ach.ten_minutes` / `ach.thirty_minutes` | życie ≥ 10:00 / 30:00 | nie |
| `ach.marked_saved` | ocalony Naznaczony dał pełne 6 lat | nie |
| `ach.sign_everything` | 5 podpisanych Drobnych Druków w jednym życiu | tak |
| `ach.black_luck` | Klucz z Czarnej Koperty | tak |
| `ach.no_hands` | oddane 4 części ciała w jednym życiu | tak |
| `ach.demon_scene` | pierwsza Scena Demona | nie |
| `ach.borrowed_time` | koniec gry Krąg I | nie |
| `ach.circle_vii` | koniec gry Krąg VII | tak |
| `ach.every_face` | odblokowane 5 postaci | nie |
| `ach.reduced_only` | koniec gry z krwią ograniczoną | tak |
| `ach.pure_blood` / `ach.pure_soul` | koniec gry z profilem ≥ 80% jednego stylu | nie |

Osiągnięcia nie dają niczego w grze (bez nagród, zgodnie z F9 „bez mikropłatności/bez nagród za zewnętrzne”).

## 7. Logika krok po kroku

1. **Start gry:** `SteamBridge.init()` – jeśli singleton `Steam` nie istnieje albo `steamInit()` zwraca błąd, `is_available() = false`, gra działa normalnie, w menu brak ikonki Steam. Nigdy nie zamykamy gry z powodu braku Steama (gracz może uruchamiać poza klientem, itch, headless).
2. **Język:** przy pierwszym uruchomieniu, jeśli Steam dostępny, `get_language()` ∈ {`polish` → PL, inne → EN}; potem rządzi ustawienie gracza.
3. **Osiągnięcia:** `AchievementSystem` podpina się do `EventBus` po `DB` i `Meta`; przy spełnieniu warunku zapisuje `Meta.achievements[id] = unix_time`, emituje `achievement_unlocked(id)` (toast w HUD, komponent `Tag`/`PausedBadge`-podobny, 3 s, nie zatrzymuje piasku), wywołuje `SteamBridge.unlock_achievement(api_name)` + `store_stats()`. Jeśli Steam offline – `Meta.achievements_pending[]`, synchronizacja przy następnym `init()`.
4. **Headless/`--sim`:** `AchievementSystem` wyłączony (flaga), żeby symulacje Analityka nie odblokowywały niczego.
5. **Demo:** poza MVP (D30, `POZA_MVP.md` P3) – nic w kodzie.
6. **Telemetria:** gdy `telemetry_opt_in`, `EventBus` zapisuje `events.jsonl` per sesja do `user://telemetry/`; przycisk w ustawieniach pakuje do zipa i otwiera folder (`OS.shell_show_in_file_manager`). Bez wysyłki sieciowej w MVP.
7. **Eksport:** `tools/build/export.py --version $(git describe)` → `build/<wersja>/windows/`, `linux/`; sprawdza brak `steam_appid.txt`, brak `tests/`, `tools/`, `sim/`, `docs/` w paczce (preset `exclude`), rozmiar < 500 MB; generuje `BUILD.md`.
8. **Upload:** autor według `steam_upload_checklist.md` (SteamPipe). Agent nie ma dostępu do kluczy i nie uruchamia `steamcmd`.

## 8. UI / ekrany

- **Toast osiągnięcia** w prawym górnym rogu pola gry (pod tablicą), styl `Panel permanent` (ramka `scab`), ikona 32×32, nazwa `hd-label`, 3 s, nie zasłania prawego panelu. Steam i tak pokazuje własny overlay – nasz toast tylko gdy Steam niedostępny (**ROBOCZE**: albo zawsze, do decyzji autora).
- **Ustawienia:** sekcja „Prywatność”: przełącznik telemetrii z jednozdaniowym opisem (co zbieramy: zdarzenia gry bez danych osobowych), przycisk eksportu.
- **Menu:** ikonka Steam (status połączenia) tylko informacyjnie.
- Strona sklepu i kapsułki – poza grą; wygląd z systemu designu (paleta, Silkscreen w tytułach, pixel art bez wygładzania; kapsułki eksportowane w całkowitych skalach, potem dopasowanie płótna, nie skalowanie sprite’ów).

## 9. Grafika i animacje potrzebne

| Co | Kto | Uwagi |
| --- | --- | --- |
| Logo gry (PNG alpha, wektor źródłowy w pikselach ×N) | grafik | tytuł roboczy – sprawdzić dostępność nazwy „Borrowed Time” na Steam **przed** stroną (D11: nazwa robocza zostaje do tego czasu) |
| 8 kapsułek w wymiarach Steam | grafik | kompozycja: demon + Klepsydra + Maszyna serii B; krew w wariancie dopuszczalnym w sklepie (bez gore na header/small) |
| Ikona osiągnięcia 64×64 × N + wersja szara `_locked` | grafik | w palecie, obrys `void`, ikony z istniejących sprite’ów (Resources, Rooms, Cards effect_icons) |
| Ikona aplikacji 256×256 (`.ico` Windows, PNG Linux) | grafik | klepsydra na `void` |
| 5–10 zrzutów 1920×1080 | promotor | z buildu, pełna krew i ograniczona po 1 ujęciu |
| Trailer 30–60 s, 1920×1080, 60 fps opcjonalnie | promotor + animator | haczyk: fala z Zsypu → Maszyna → Trofeum → Scena Demona; plansza końcowa `WISHLIST`; muzyka z M12 |

Wszystko tymczasowe – docelowe grafiki (postacie, demon) mogą wymagać nowych kapsułek; `KAPSULKI.md` prowadzi wersje.

## 10. Samouczek

Brak nowych kwestii samouczka (tekst planszy końca demo – razem z demem w `POZA_MVP.md` P3).

## 11. Zadania per agent (kolejność)

1. **kustosz** – brief M14, `docs/steam/` szkielety, lista otwartych decyzji (nazwa, cena, data), wpis w `SLOWNIK` (`achievement`, `ach.*`, `telemetry`).
2. **mechanik** – `SteamBridge` z fallbackiem, `AchievementSystem`, `AchievementDef`, flaga `--sim`, telemetria opt-in, migracja `Meta`, `export_presets.cfg`, `tools/build/export.py`, szablony VDF, testy.
3. **projektant perków** – lista osiągnięć jako dane (`data/achievements/`), teksty EN/PL do `strings.csv`.
4. **grafik** – logo, ikona, kapsułki, ikony osiągnięć; wpis w systemie designu (nowa grupa `Steam` w assetach – tylko grafiki).
5. **animator** – klatki do trailera (jeśli trzeba zbliżeń poza grą), brak nowych animacji w grze.
6. **promotor** – zrzuty, trailer, teksty do strony (na bazie `STRONA_SKLEPU.md`), wersje robocze w `promo/drafts/`, nic nie publikuje.
7. **recenzent** – build eksportowy: brak `steam_appid.txt`, brak plików dev, gra startuje bez Steama, osiągnięcia nie zmieniają stanu, telemetria domyślnie off, teksty przez `tr()`, zgodność kapsułek z paletą, brak HTML w grze.
8. **kustosz** – `STAN.md`, `DECYZJE.md` (decyzje autora o nazwie/cenie), `KOLEJKA.md`.
9. **analityk** – **regresja na buildzie eksportowym** (`godot --headless --sim` na wyeksportowanym pakiecie Linux, nie na projekcie): ten sam seed daje ten sam wynik co w edytorze; dopisuje do `KATALOG.md` wpis „build eksportowy = edytor” i scenariusz regresji `regresja/build_parity.yaml`; przygotowuje format `sim/kalibracja/` pod dzienniki z telemetrii (M13 faza 3) i skrypt `tools/sim/import_telemetry.py`. Gdy pojawią się pierwsze dzienniki z bety, wykonuje kalibrację botów i raport `+ stwórz raport` z porównaniem „gracze vs boty”.

## 12. Testy

- **GUT:** `test_steam_bridge_fallback` (bez singletonu: `is_available()==false`, brak błędów), `test_achievement_trigger_first_blood`, `test_achievement_no_duplicate_unlock`, `test_achievement_pending_sync`, `test_achievements_disabled_in_sim`, `test_telemetry_off_by_default`, `test_meta_migration_achievements`.
- **Python (`tools/build/test_export.py`):** paczka nie zawiera `steam_appid.txt`, `tests/`, `tools/`, `sim/`, `docs/`; wersja w `BUILD.md` = `git describe`.
- **Ręcznie (autor, lista w `STEAM_BETA.md`):** start przez klienta Steam, overlay (Shift+Tab), osiągnięcie testowe, chmura (zapis na dwóch maszynach), pełny ekran/okno, pad, krew ograniczona, PL/EN, Steam Deck (jeśli dostępny).
- **Analityk:** parity edytor vs build (sekcja 11.9).

## 13. Kryteria akceptacji

- [ ] Build Windows uruchamia się na czystej maszynie bez Godota i bez Steama; z klientem Steam pokazuje overlay i odblokowuje osiągnięcie testowe.
- [ ] `tools/build/export.py` produkuje oba presety, `BUILD.md`, SHA-256; `test_export.py` zielony.
- [ ] Wszystkie osiągnięcia z `data/achievements/` mają teksty EN+PL, ikonę i `_locked`; żadne nie zmienia stanu gry (test).
- [ ] Telemetria domyślnie wyłączona; eksport dziennika działa; w `--sim` osiągnięcia i telemetria wyłączone.
- [ ] `docs/steam/STRONA_SKLEPU.md` kompletny (EN+PL, tagi, wymagania, Mature Content Description), kapsułki w wymiarach Steam w `KAPSULKI.md` ze statusem „gotowe”.
- [ ] Trailer i ≥ 5 zrzutów w `promo/drafts/`, zaakceptowane przez autora.
- [ ] Analityk: parity edytor = build (ten sam seed, ten sam wynik), wpis w `KATALOG.md`, `import_telemetry.py` działa na próbnym dzienniku.
- [ ] Recenzent potwierdza: brak `steam_appid.txt` w depocie, brak HTML w grze, teksty przez `tr()`.
- [ ] Autor: konto Steamworks, strona „Coming Soon” w przeglądzie Valve, build w gałęzi `beta` z hasłem, lista testerów.

## 14. Ryzyka i pułapki

- **Nazwa gry** – „Borrowed Time” jest zajęte przez inne tytuły na Steam; sprawdzić przed stroną, mieć 2–3 alternatywy (D11: robocza zostaje, ostateczna przy stronie). Zmiana nazwy po publikacji strony kosztuje wishlisty.
- **Przegląd Valve** – gore i „Mature Content” wymagają wypełnienia opisu; brak opisu = odrzucenie strony. Zrzuty na stronę bez najbardziej drastycznych ujęć (lub w wariancie ograniczonej krwi).
- **GodotSteam i wersja Godota** – GDExtension musi pasować do wersji silnika; trzymać wersję w `SETUP.md`, aktualizować razem.
- **`steam_appid.txt` w depocie** – pozwala uruchamiać bez licencji; test eksportu tego pilnuje.
- **Osiągnięcia z headless** – symulacje Analityka nie mogą odblokować osiągnięć ani wysyłać statystyk (flaga `--sim`).
- **Chmura a zapis w toku** – jeśli M12 wprowadził zapis Run w toku, konflikt chmury może cofnąć życie; Auto-Cloud z `user://save.json` jako jeden plik, zapis po każdym `life_settled` i przy wyjściu.
- **Czas Valve** – przegląd strony i buildu to dni; nie planować daty bez buforu 2 tygodni.

## 15. Co zostawiamy na później

**Demo Steam i Next Fest** (D30 – `POZA_MVP.md` P3), Steam Input, Workshop, karty Steam, rankingi, macOS, telemetria z serwerem (zamiast ręcznego eksportu), lokalizacje poza PL/EN, wersja na itch.io (prosta: ten sam eksport bez `SteamBridge`), aktualizacje po premierze (plan `M15+` powstaje po pierwszych tygodniach danych od graczy i raporcie Analityka „gracze vs boty”).
