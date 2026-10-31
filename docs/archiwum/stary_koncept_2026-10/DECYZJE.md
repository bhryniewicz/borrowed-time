# Dziennik decyzji

Właściciel: Kustosz. Do sekcji „Decyzje” trafia tylko to, co zatwierdził autor gry. Pomysły agentów idą do „Propozycji”, z datą i autorem (agentem).

Format wpisu:

```
### D-NNN · YYYY-MM-DD · Krótki tytuł
Decyzja: jedno zdanie.
Dlaczego: jedno–dwa zdania.
Skutki: które pliki/systemy to zmienia.
```

## Decyzje

### D-001 · 2026-10-18 · Silnik i platforma
Decyzja: Godot 4 (standard, nie .NET) + GDScript, wyłącznie 2D, gra na Steam (najpierw Windows).
Dlaczego: darmowy, open source, mocny w pixel arcie, eksport na Steam.
Skutki: brak HTML/CSS/JS w projekcie. Używana wersja: 4.7.2 (`docs/SETUP.md`).

### D-002 · 2026-10-21 · Koncept v2 – „Borrowed Time”
Decyzja: gra o demonie czasu, pułapkach i ofiarach; źródło prawdy o mechanikach to `docs/KONCEPT.md`. Stary koncept z kartami kolekcjonerskimi leży w `docs/archiwum/` i nie obowiązuje.
Dlaczego: decyzja autora z 21.10.2026.
Skutki: nowe systemy, nowy słownik.

### D-003 · 2026-10-21 · Paleta 11 kolorów (rozszerzona do 13 przez D-008)
Decyzja: 6 kolorów bazowych autora + 5 odcieni z planszy stylu: VOID `#1b1a1d`, VOID-2 `#24232a`, ASH `#353441`, ASH-LIGHT `#4b4a5a`, BONE `#f3d8d8`, BONE-SHADE `#d8b5b5`, SAND `#b18b8b`, FLESH-DARK `#8a6a6c`, ALARM `#ef1a1a`, BLOOD `#ac1717`, SCAB `#6e1719`. Czysta czerń `#000` tylko na cienie paneli UI.
Dlaczego: plansza stylu zatwierdzona przez autora (`docs/STYL_GRAFICZNY.md` §2). Zastępuje wcześniejszą paletę 6 kolorów z paczki agentów.
Skutki: `scripts/autoload/pal.gd`, `art/palette.json`, zasady w STYL §3 (ALARM tylko zagrożenie, piasek zawsze SAND, kontur 1 px VOID).

### D-004 · 2026-10-21 · Klimat: gore z przełącznikiem krwi
Decyzja: krew i obrażenia pokazane wprost, pikselowo; ustawienie „Krew: pełna / ograniczona” działa w każdym elemencie.
Dlaczego: decyzja autora; przełącznik poszerza grono graczy.
Skutki: `Settings.blood_full`; każdy element gore ma wariant ograniczony; PEGI 18, oznaczenie treści na Steamie.

### D-005 · 2026-10-21 · Dane gry w `.tres`
Decyzja: wszystkie dane gry (pułapki, części, grzechy, ofiary, karty, koperty, perki, pomocnicy, balans) to zasoby `.tres` w `data/` z klasami `Resource` w `scripts/resources/`. Żadnych plików JSON w `data/`.
Dlaczego: wybór autora („.tres wszędzie, jak w planie”) zamiast JSON z paczki agentów.
Skutki: harness sprawdza `.tres` przez Godota headless (`tools/harness/validate_data.gd`); symulator balansu czyta eksport danych z Godota; manifest grafik jako narzędzie w `art/manifest.json`.

### D-006 · 2026-10-21 · Nasze dokumenty wygrywają z paczką agentów
Decyzja: przy łączeniu z zespołem agentów obowiązują `CLAUDE.md`, `docs/KONCEPT.md`, `docs/STYL_GRAFICZNY.md`, `docs/PLAN_IMPLEMENTACJI.md`: architektura (autoloady Rng, Events, Meta, Run, Hourglass, Save, Settings), nazwy, ścieżki, fonty Silkscreen + Pixelify Sans, 640×360, perki 7 gałęzi × 3 tiery.
Dlaczego: polecenie autora („nadpiszmy tym, co jest u nas”).
Skutki: agenci i skille przepisane pod nasz projekt; dane przykładowe z paczki przeniesione do `docs/perki/` jako szkic.

### D-007 · 2026-10-21 · Rytm pracy zespołu
Decyzja: agenci budują kolejne kamienie M1→M10 bez zatrzymywania się, poza punktami testu autora po **M2, M5 i M7**.
Dlaczego: wybór autora; PLAN §0.6.
Skutki: po M2/M5/M7 Reżyser kończy pracę raportem i czeka na wrażenia z gry.

### D-008 · 2026-10-23 · Paleta 13 kolorów (łaska Spowiednika)
Decyzja: obowiązuje paleta z systemu designu, łącznie z kolorami łaski Spowiednika: `grace` `#9ad37f` i `grace-dark` `#4f8a4c`. Paleta gry rośnie z 11 do 13 kolorów (zmiana D-003). Autor: „P-014 – uznajmy tę ze spowiednikiem”.
Dlaczego: nowy Spowiednik (D-010) potrzebuje zielonego światła łaski, którego nie ma w 11 kolorach.
Skutki: `grace` i `grace-dark` tylko jako światło Spowiednika (litery G/g w siatkach pikseli). Nazwy w kodzie (`Pal`, snake_case) zostają; mapowanie nazw gra ↔ system w `docs/SLOWNIK.md`. Tokeny tylko-systemowe (`wall-seam`, `pause-stripe`, `ink`, `bulb-glow`) to tokeny UI/tła systemu, nie kolory sprite'ów (`ink` = czarny twardy cień Theme, już dozwolony). Grafik dopisuje `grace`/`grace_dark` do `art/palette.json` i `scripts/autoload/pal.gd`. Do zmiany przez autora: `CLAUDE.md` („Tylko 11 kolorów”) i `docs/STYL_GRAFICZNY.md` §2.

### D-009 · 2026-10-23 · Kierunek: grafiki HD zastępują planszowe stopniowo
Decyzja: cała gra pójdzie w koncept bardziej dokładnych grafik (HD), zmieniany stopniowo, później. Na razie HD powstają jako nowe pliki obok `assets/sprites/board/`. Sylwetka Wahadła HD (półksiężyc rogami w górę) zaakceptowana jako kierunek. Autor: „P-015 – ogólnie cała gra pójdzie w koncept bardziej dokładnych grafik, co będziemy zmieniać później”.
Dlaczego: decyzja autora; zamyka pytanie, czy Wahadło HD zastąpi `board/pendulum`.
Skutki: `board/` nietknięte do czasu osobnej zmiany; Grafik i Animator rysują HD obok (np. `assets/sprites/traps/`), kadr animacji Wahadła 73×56 obowiązuje. Zasada „nie zmieniaj istniejącej warstwy graficznej” w `CLAUDE.md` wymaga od autora uzupełnienia o stopniową migrację na HD.

### D-010 · 2026-10-23 · Spowiednik z księgą (czarno-czerwona, większa)
Decyzja: obowiązuje nowy Spowiednik z księgą (nie ze świecą); księga ma być większa, czarno-czerwona (VOID/ASH + BLOOD/SCAB). Autor: „P-019 – z książką, oraz proszę, aby była to jakaś większa czarno-czerwona księga”.
Dlaczego: decyzja autora; zamyka rozbieżność system designu ↔ `board/`.
Skutki: Grafik rysuje teraz wersję HD Spowiednika i Kata, Animator potem ich animacje HD. Stary sprite Spowiednika w `board/` zostaje do czasu zastąpienia (D-009). Światło łaski: kolory z D-008.
Doprecyzowanie 2026-10-23: nowy Spowiednik z najnowszej wersji systemu designu obowiązuje w grze wszędzie (sprite HD, ikona 16×14/16×16 do HELPERS/OUTCOMES) zamiast starego `board/confessor.png` (świeca); stary plik zostaje na dysku. Autor: „nowy Spowiednik jest lepszy i powinien być ten z najnowszego designu”. (Przekazał Reżyser.)

### D-011 · 2026-10-23 · Okno gry 1920×1080 (skala ×3)
Decyzja: okno startowe 1920×1080 (skala ×3) zamiast 1280×720. Rozdzielczość bazowa bez zmian 640×360, `scale_mode="integer"`, układ scen bez zmian. Zatwierdzenie przekazał Reżyser (bez dosłownego cytatu autora).
Dlaczego: decyzja autora; 1080p jest standardowym oknem na Steam, skala ×3 nadal całkowita.
Skutki: zmienione `project.godot`, `CLAUDE.md` (Ustawienia), `docs/STYL_GRAFICZNY.md` (Okno startowe), `docs/PLAN_IMPLEMENTACJI.md` (AC M0), skill `zasoby-godot`. Plansze w `design/` zostają ×2 (1280×720), wymiary dalej dziel przez 2.

### D-012 · 2026-10-23 · Zwrot części przy rozbiórce zaokrąglany w górę
Decyzja: zwrot części przy rozbiórce = `refund_ratio` (0,5) zaokrąglony w górę (`ceili`). Dawna P-020, wariant B. Zatwierdzenie przekazał Reżyser (bez dosłownego cytatu autora).
Dlaczego: Sprężyna (1 szt.) nie wracała nigdy, a Łańcuch 3 dawał 1; `ceili` zgadza się z rekomendacją Q3 z briefu M2.
Skutki: `scripts/systems/trap_system.gd` (`dismantle_refund`: `floori` → `ceili`, zmiana w toku u Mechanika), testy GUT rozbiórki, `docs/mechaniki/trap_verdict.md`.

### D-013 · 2026-10-23 · Sześć autoloadów systemów w `project.godot`
Decyzja: do `project.godot` wchodzi 6 autoloadów: `DB`, `TrapSystem`, `VictimSystem`, `ResolveSystem`, `DemonShop`, `LifeSystem` (ostatni spoza listy Q10). Dawna P-021. Zatwierdzenie przekazał Reżyser (bez dosłownego cytatu autora).
Dlaczego: PLAN §1 używa `DB.trap(...)`, a automatyzacja ma wołać te same funkcje co gracz; `project.godot` wymaga zgody autora (ZESPOL).
Skutki: `project.godot` (edytuje Reżyser), `scripts/systems/*.gd`, `docs/mechaniki/API.md`, `docs/SLOWNIK.md`.

### D-014 · 2026-10-23 · `start_nests` = 2 na test autora #1
Decyzja: na test autora #1 (M2) `Balance.start_nests` = 2 (wartość robocza). Dotyczy Q6 z briefu M2. Zatwierdzenie przekazał Reżyser (bez dosłownego cytatu autora).
Dlaczego: przy jednym gnieździe nie da się porównać Wahadła z Zapadnią.
Skutki: `data/balance.tres` (`start_nests`), `docs/mechaniki/STATY.md` (`# ROBOCZE`); wartość do przeglądu po teście #1.

### D-015 · 2026-10-23 · Waga dostępna od startu (schemat `scale_1` startowy)
Decyzja: schemat `scale_1` (Waga/Próba) jest startowy (`starter = true`), wartość ROBOCZA. Dotyczy Q1 z briefu M3. Autor wybrał opcję rekomendowaną (przekazał Reżyser).
Dlaczego: bez Wagi nie da się zagrać ani sprawdzić AC M3; KONCEPT §8 „zero perków na starcie” dotyczy perków, nie schematów.
Skutki: `data/schematics/scale_1.tres`; w M4 zmiana na Kartę Schematu to jedna flaga.

### D-016 · 2026-10-23 · Tabliczka grzechu widoczna zawsze; perk „widoczny grzech” do przerobienia w M5
Decyzja: tabliczka grzechu jest zawsze widoczna pod ofiarą (zgodnie ze STYL §7 i planszą 03). Perk „widoczny grzech przed wejściem” (gałąź Ofiary) nie wchodzi w tej postaci; do przerobienia w M5 (np. podgląd grzechów całej kolejki). Dotyczy Q2 z briefu M3. Autor wybrał opcję rekomendowaną (przekazał Reżyser).
Dlaczego: SIN MATCH jest sercem taktyki i AC M3.
Skutki: `docs/KONCEPT.md` (tabela perków, gałąź Ofiary); Projektant perków w M5 nie robi perka „widoczny grzech”.

### D-017 · 2026-10-23 · Autoload `ConversionSystem`
Decyzja: do `project.godot` wchodzi nowy autoload `ConversionSystem` (siódmy system obok D-013). Dotyczy briefu M3. Autor zatwierdził (przekazał Reżyser).
Dlaczego: PLAN §1 przewiduje `ConversionSystem`; automatyzacja ma wołać te same funkcje co gracz; `project.godot` wymaga zgody autora.
Skutki: `project.godot` (edytuje Reżyser), `scripts/systems/conversion_system.gd`, `docs/mechaniki/API.md`, `docs/SLOWNIK.md`.

### D-018 · 2026-10-23 · Krew ograniczona: zużyta pułapka (`*Used`) bez wariantu `_reduced`
Decyzja: w trybie „Krew: ograniczona” zużyta pułapka (`*Used`) pokazuje czysty `sprite_idle`. Reguła z M2 obowiązuje też dla Wagi; nie powstają warianty `_reduced` dla `*Used`. Autor: „zostawmy jak w M2”. (Przekazał Reżyser.)
Dlaczego: spójność z M2 (Zapadnia, Wahadło) i mniej grafik do utrzymania.
Skutki: grafiki `*Used` (m.in. `trap_scale_used`) bez wariantów `_reduced`; Grafik nie rysuje ich dla M3; rozstrzyga pytanie o `*Used` z briefu M3.

### D-019 · 2026-10-24 · Liczby Próby, nawrócenia i nastroju ROBOCZE do M5
Decyzja: 10 pól `Balance` z M3 (m.in. `trial_help_bonus`, `trial_help_cost_s`, `trial_hinder_bonus`, `trial_hinder_cost_blood`, granice szansy, `conversion_steps`, `conversion_step_cost_s`, `mood_step`) zostaje ROBOCZE do balansu w M5. Dawna P-028. Autor wybrał opcję rekomendowaną (przekazał Reżyser).
Dlaczego: pierwszy sensowny balans możliwy dopiero po perkach i kartach (M4–M5).
Skutki: `data/balance.tres`, `docs/mechaniki/STATY.md` (`# ROBOCZE`).

### D-020 · 2026-10-24 · Klasy pomocników, `sin_bonus` pułapek i styl nastroju (M3)
Decyzja: (a) pomocnik wg grzechu: wrath, greed, pride -> Kat; sloth, envy, gluttony, lust -> Spowiednik; (b) `sin_bonus`: Wahadło = wrath, Zapadnia = greed, Waga = gluttony; wszystko jako dane ROBOCZE. Styl (pytania do Grafika): pasek nastroju ma ALARM od strony HUNGRY; napis „ZGINĄŁ” w kolorze ALARM; polskie napisy „DOPASOWANIE / POMÓŻ / POGRĄŻ”. Dawna P-029 w całości. Autor wybrał opcje rekomendowane (przekazał Reżyser).
Dlaczego: KONCEPT §6 podaje tylko wrath -> Kat i sloth -> Spowiednik; reszta wymagała uzupełnienia, by SIN MATCH działał dla wszystkich 7 grzechów.
Skutki: `data/sins/*.tres`, `data/traps/*.tres`, ekran Próby (`docs/grafika/ekrany/trial_screen.md`), `strings.csv`.

### D-021 · 2026-10-24 · Pliki `.uid` Godota są commitowane
Decyzja: pliki `.uid` trafiają do repozytorium. Dawna P-030. Autor wybrał opcję rekomendowaną (przekazał Reżyser).
Dlaczego: Godot 4.4+ używa ich do stabilnych referencji do skryptów; 103 pliki `.uid` jest już w repo.
Skutki: Reżyser dodaje `.uid` do commitów (nie dodaje ich do `.gitignore`).

### D-022 · 2026-10-24 · Waga zostaje startowa (M4)
Decyzja: schemat `scale_1` zostaje `starter = true`; Karta Schematu z Koperty nie odbiera ani nie zastępuje Wagi. Q1 z briefu M4, opcja A. Autor wybrał opcję rekomendowaną (przekazał Reżyser).
Dlaczego: KONCEPT §8 „zero perków na starcie” nie dotyczy schematów; zmiana osłabiałaby pierwsze minuty (potwierdza D-015).
Skutki: `data/schematics/scale_1.tres` bez zmian; Projektant nie robi karty „Schemat: Waga”.

### D-023 · 2026-10-24 · Koperty głównym źródłem części, zsyp demona w M6
Decyzja: w M4 głównym nowym źródłem części są Koperty (Karty Części); zsyp demona (KONCEPT §7) wchodzi dopiero w M6. Q2 z briefu M4, opcja A. Autor wybrał opcję rekomendowaną (przekazał Reżyser).
Dlaczego: PLAN M4 nie wymienia zsypu, a Koperty rozwiązują ten sam brak.
Skutki: `docs/KONCEPT.md` §7 „Skąd części” (adnotacja o kolejności); brak zsypu w zakresie M4.

### D-024 · 2026-10-24 · Kronika i schematy tylko w pamięci do M5
Decyzja: do M5 `Meta.chronicle` i `Meta.schematics` żyją tylko w pamięci procesu (przeżywają `start_new_life`), bez pliku; `Meta` wystawia dane gotowe do serializacji (np. `to_dict/from_dict`). `Save` robi M5. Q3 z briefu M4, opcja A. Autor wybrał opcję rekomendowaną (przekazał Reżyser).
Dlaczego: AC M4 („na stałe”) sprawdzamy między życiami w jednym procesie.
Skutki: `scripts/autoload/meta.gd`, testy GUT M4; brak tymczasowego `user://save.json`.

### D-025 · 2026-10-24 · M4 bez efektów spoza katalogu
Decyzja: w M4 nie powstają nowe efekty poza katalogiem `docs/mechaniki/EFEKTY.md`. Klątwy: „2× FALL” (`SandSpeedMult`) i piasek ujemny (`AddSand`); Pakty: `NextTrialForceKill`. „Jedna pułapka się psuje” i mnożnik „3× Krwi” nie wchodzą (zostają `planned`/otwarte). Q4 z briefu M4. Autor wybrał opcję rekomendowaną (przekazał Reżyser).
Dlaczego: PLAN §1 nie przewiduje efektu psucia pułapki ani mnożnika Krwi.
Skutki: `docs/KONCEPT.md` §8 (adnotacja przy Przekleństwie i Pakcie), dane kart u Projektanta perków.

### D-026 · 2026-10-24 · Autoload `EnvelopeSystem`
Decyzja: do `project.godot` wchodzi autoload `EnvelopeSystem` (ósmy system obok D-013 i D-017). Q5 z briefu M4. Autor zatwierdził (przekazał Reżyser).
Dlaczego: PLAN §1 przewiduje `EnvelopeSystem`; automatyzacja ma wołać te same funkcje co gracz; `project.godot` wymaga zgody autora.
Skutki: `project.godot` (dopisze Reżyser), `scripts/systems/envelope_system.gd`, `docs/mechaniki/API.md`, `docs/SLOWNIK.md`.

### D-027 · 2026-10-24 · Theme: Pixelify Sans 11 px w całej grze
Decyzja: `default_font_size` Pixelify Sans w Theme rośnie z 10 do 11 px w całej grze. Dawna P-031. Autor zatwierdził (opcja rekomendowana, przekazał Reżyser).
Dlaczego: przy 10 px spacje znikają i cyfra 2 wygląda jak 8; M4 już używa 11 px lokalnie (`assets/fonts/pixelify_body.tres`).
Skutki: Theme i `docs/STYL_GRAFICZNY.md` §4 (pliki autora - do uzupełnienia przez autora); Grafik po zgodzie przełącza Theme.

### D-028 · 2026-10-24 · Pieczęć Czerwonej Koperty w BLOOD
Decyzja: pieczęć Czerwonej Koperty zmienia kolor z ALARM na BLOOD. Dawna P-032. Autor zatwierdził (przekazał Reżyser).
Dlaczego: ALARM tylko dla zagrożenia (STYL §3).
Skutki: grafika `envelope_red` (Grafik), manifest.

### D-029 · 2026-10-24 · Koperta na ekranie otwierania ×3
Decyzja: na ekranie otwierania Koperta jest skalowana ×3 z 24×16; duży sprite dopiero w M9. Dawna P-033. Autor zatwierdził (przekazał Reżyser).
Dlaczego: nie rysować dużego sprite'a przed M9.
Skutki: scena otwierania Koperty (Grafik).

### D-030 · 2026-10-24 · Rewers karty z klepsydrą
Decyzja: rewers Karty Losu przedstawia klepsydrę. Dawna P-034. Autor zatwierdził (przekazał Reżyser).
Dlaczego: spójność z motywem gry.
Skutki: `card_back` (Grafik).

### D-031 · 2026-10-24 · Opis karty jednowierszowy, pełny tekst w pasku szczegółów
Decyzja: opis na karcie 64×96 ma jeden wiersz; pełny tekst pokazuje pasek szczegółów. Dawna P-035. Autor zatwierdził (przekazał Reżyser).
Dlaczego: karta jest za mała na pełny opis.
Skutki: UI kart (Grafik), teksty `CARD_*` skracane przez Projektanta perków.

### D-032 · 2026-10-24 · Pytania Projektanta z `karty_m4.md`
Decyzja: (a) klucze z kart bez działania do M8 (zapisują się tylko w `Meta.keys`); (b) ryzyko Czarnej Koperty (dziś 18% klątwy, 13% +10 min) oceniamy po teście #2; (c) „cenniejsza ofiara" (`blood_mult`/`soul_mult` 1,0) rozstrzyga balans M5. Dawna P-036 w całości. Autor zatwierdził (przekazał Reżyser).
Dlaczego: nie ma jeszcze danych z testów.
Skutki: `docs/perki/karty_m4.md`, balans M5, przegląd po teście #2.

### D-033 · 2026-10-24 · `board/kat.png` usunięty na zlecenie autora
Decyzja: usunięcie `assets/sprites/board/kat.png` (i `.import`) było zleceniem autora; plik zostaje usunięty, Grafik usuwa jego wpis z `art/manifest.json`. Dawna P-037.
Dlaczego: zastąpiony przez `helper_executioner_icon`; nic się nie odwołuje; potwierdza to też wcześniejsze usunięcie starego Kata (STAN, 2026-10-23).
Skutki: `art/manifest.json` (Grafik); `CLAUDE.md` („nie zmieniaj istniejącej warstwy”) wymaga od autora uzupełnienia o migrację HD (D-009).

### D-034 · 2026-10-24 · Wzór Blizn i Lat ROBOCZY (M5)
Decyzja: Blizny = pełne przeżyte minuty × `scars_per_minute` + stałe premie (pierwszy nawrócony, pułapka bez porażki); Lata = 1 za życie + bonus od minut. Wszystkie liczby ROBOCZE w `Balance`, do balansu po teście #2. Q1 z briefu M5, opcja A. Autor wybrał opcję rekomendowaną (przekazał Reżyser).
Dlaczego: KONCEPT §3 podaje wzór tylko jako roboczy; premie są w STYL §8 „09” i AC.
Skutki: `scripts/systems/life_system.gd`, `data/balance.tres`, `docs/mechaniki/STATY.md` i `between_lives.md`, `docs/KONCEPT.md` §3.

### D-035 · 2026-10-24 · Perk „widoczny grzech” zastąpiony podglądem grzechów kolejki
Decyzja: w gałęzi Ofiary w miejsce „widocznego grzechu” wchodzi perk podglądu grzechów całej kolejki (nowy stat ROBOCZY w `Balance`). Doprecyzowuje D-016. Q2 z briefu M5, opcja A. Autor wybrał opcję rekomendowaną (przekazał Reżyser).
Dlaczego: tabliczka grzechu jest już zawsze widoczna (D-016), więc perk zyskuje wartość tylko jako podgląd dalszej kolejki.
Skutki: `docs/KONCEPT.md` §10, `Balance` (stat podglądu kolejki, Mechanik), perk w `data/perks/` (Projektant), UI kolejki (Grafik).

### D-036 · 2026-10-24 · Zapis: po śmierci, przy wyjściu i po zakupie perka
Decyzja: `Save` zapisuje Meta po każdej śmierci, przy wyjściu (`NOTIFICATION_WM_CLOSE_REQUEST`) oraz po zakupie perka. Q3 z briefu M5, opcja A. Autor wybrał opcję rekomendowaną (przekazał Reżyser).
Dlaczego: zakup perka nie ginie przy crashu.
Skutki: `scripts/autoload/save.gd`, `LifeSystem.buy_perk`, test zapisu.

### D-037 · 2026-10-24 · Ostatnia Szansa i Pokój Ofiary na ekranie 09 jako zablokowane
Decyzja: na ekranie 09 Ostatnia Szansa (M7) i Pokój Ofiary (M8) są pokazane jako zablokowane/„wkrótce”, jak na planszy. Q4 z briefu M5, opcja A. Autor wybrał opcję rekomendowaną (przekazał Reżyser).
Dlaczego: zgodność z planszą 09 bez systemów z M7/M8.
Skutki: ekran 09 (Grafik), teksty `strings.csv`; rozstrzyga też część P-010 w zakresie M5 (sam Pokój Ofiary i perk „Okaleczony zysk” nadal czekają na decyzję).

### D-038 · 2026-10-24 · Reset postępu klawiszem debug
Decyzja: do czasu menu (M9) postęp `Meta` zeruje się klawiszem tylko w debug, bez UI. Q5 z briefu M5. Autor wybrał opcję rekomendowaną (przekazał Reżyser).
Dlaczego: test autora #2 wymaga sposobu wyzerowania postępu.
Skutki: `Meta.reset()` + skrót debug (Mechanik/Grafik), kasowanie `user://save.json`.

### D-039 · 2026-10-24 · Mechanik utrzymuje adapter i model w `balance_sim.py` (P-008)
Decyzja: adapter i model symulatora w `tools/harness/balance_sim.py` utrzymuje Mechanik. Dawna P-008 (z 2026-10-21). Q6 z briefu M5. Autor wybrał opcję rekomendowaną (przekazał Reżyser).
Dlaczego: model musi nadążać za kodem mechaniki i perkami.
Skutki: wyjątek dla `balance_sim.py` w tabeli własności `docs/agenci/ZESPOL.md` jest już zapisany ("po zatwierdzeniu P-008") - zmiana tabeli niepotrzebna, najwyżej usunięcie warunku "po zatwierdzeniu" przez Reżysera/autora.

### D-040 · 2026-10-24 · Sala Prób jako pomieszczenie z M8 (z P-038)
Decyzja: KEYS zostaje z 3 tierami (Warsztat -> Archiwum -> Kaplica); Sala Prób wchodzi jako pomieszczenie w M8, inną drogą niż perk KEYS. Autor: „tak” dla opcji rekomendowanej (przekazał Reżyser).
Dlaczego: KONCEPT §10 ma cztery pomieszczenia, drzewko KEYS trzy tiery.
Skutki: M8 (Sala Prób); `docs/perki/perki_m5.md` bez zmian.

### D-041 · 2026-10-24 · `torturers_ledger` bez zmian na test #2 (z P-039)
Decyzja: perk `torturers_ledger` zostaje, wyjmując z puli Kopert 3 karty schematów II (zwężenie puli rzadkości 2-3), na test autora #2. Autor: „tak” (przekazał Reżyser).
Dlaczego: nie zmieniać zawartości przed wrażeniami z gry.
Skutki: brak zmian w danych.

### D-042 · 2026-10-24 · Ceny perków pod życie 3-4 min (z P-040)
Decyzja: ceny perków ustawia się pod docelowe życie 3-4 min (Q-034), nie pod obecne ok. 12 min. Autor: „tak” (przekazał Reżyser).
Dlaczego: cel balansu PLAN M9 (180-240 s).
Skutki: Projektant perków przelicza ceny razem z decyzją o dźwigni w Q-034 (liczby nadal ROBOCZE).

### D-043 · 2026-10-24 · Napisy rozliczenia śmierci w ALARM (z P-041)
Decyzja: „PIASEK SIĘ SKOŃCZYŁ” i „BLIZNY +n” w ALARM jak na planszy 09. Autor: „tak” (przekazał Reżyser).
Dlaczego: rozliczenie śmierci to zagrożenie/utrata.
Skutki: stan obecny ekranu 09 (Grafik) zatwierdzony.

### D-044 · 2026-10-24 · Ikony zasobów ×1 nad rozliczeniem (z P-042)
Decyzja: ikony zasobów nad rozliczeniem rysowane ×1, bez skalowania. Autor: „tak” (przekazał Reżyser).
Dlaczego: ostrość pikseli.
Skutki: stan obecny ekranu 09 zatwierdzony.

### D-045 · 2026-10-24 · Pieczęć Lakowej Koperty w BLOOD (z P-043)
Decyzja: pieczęć Lakowej Koperty zmienia się z ALARM na BLOOD (jak Czerwonej, D-028; STYL §3: ALARM tylko zagrożenie). Autor: „tak” (przekazał Reżyser).
Dlaczego: spójność z D-028.
Skutki: zmiana sprite'a - Grafik (KOLEJKA Q-036, w toku). `docs/STYL_GRAFICZNY.md` l. ok. 120 (Lakowa pieczęć ALARM) jest plikiem autora; Grafik/Reżyser zaktualizuje po zmianie sprite'a.

### D-046 · 2026-10-24 · Osobny strumień `Rng` dla kosmetyki (z P-044)
Decyzja: plamy krwi i inna kosmetyka (`scripts/ui/cellar.gd`) losują z osobnego strumienia `Rng`, nie z zapisywanego strumienia gry. Autor: „tak” (przekazał Reżyser).
Dlaczego: kosmetyka nie może zmieniać przebiegu gry po seedzie.
Skutki: Mechanik dodaje strumień w `Rng`, Grafik podmienia wywołania (KOLEJKA Q-037, w toku).

### D-047 · 2026-10-24 · Paleta 13 kolorów w CLAUDE.md i STYL §2 (z P-045)
Decyzja: poprawki tekstów autora: „11 kolorów” -> 13 (D-008) w `CLAUDE.md` i `STYL_GRAFICZNY.md` §2; Pixelify 10 -> 11 px w `STYL_GRAFICZNY.md` §4 (D-027, `pixelify_body.tres`). Autor: „tak” (przekazał Reżyser).
Dlaczego: dokumenty mają zgadzać się z D-008 i D-027.
Skutki: WYKONANE przez Reżysera (`CLAUDE.md`, `STYL_GRAFICZNY.md` §2 i §4). Zostaje do sprawdzenia: nazwa „Paleta 11 kolorów” w D-003 (już z adnotacją o D-008) oraz skille/dokumenty wspominające 11 kolorów.

### D-048 · 2026-10-24 · Skille na Pixelify 11 px (z P-046)
Decyzja: skille `.claude/skills/zasoby-godot` i `ekrany-ui` mówią o Pixelify 11 px (D-027). Autor: „tak” (przekazał Reżyser).
Dlaczego: spójność z D-027.
Skutki: WYKONANE przez Reżysera.

### D-049 · 2026-10-24 · Bez commitów do przejścia pierwszego MVP
Decyzja: autor: „nie commitujemy nic aż do przejścia pierwszego MVP, potem będziemy dalej myśleć”. Dotyczy kroku commit/merge w orkiestracji (Reżyser nie commituje i nie merguje, aż MVP zostanie przejście).
Dlaczego: decyzja autora (rozwija wcześniejszy zapis „na razie bez commitów”).
Skutki: wszystkie kamienie (M2-M5 i kolejne) zostają niezacommitowane na gałęzi `m3-sins-trial`; commit `.uid` (D-021) i plików `.import` (Q-015) czeka na koniec MVP. Kolejne decyzje o commitach po MVP.

### D-050 · 2026-10-24 · M6: etapy 4-7 automatyzacji odblokowane perkami (Q1)
Decyzja: autor rozstrzygnął Q1 wg rekomendacji (opcja A): etapy 4-7 (Mechanik, Warsztat, Konstruktor, Kolejka) odblokowane perkami za Blizny; Warsztat (etap 5) tymczasowo też perkiem.
Dlaczego: AC M6 mówi „perkami/kluczami”; Klucze działają dopiero od M8.
Skutki: w M8 klucz do Warsztatu podmienia źródło odblokowania bez zmiany systemu. KONCEPT §7 zaktualizowany.

### D-051 · 2026-10-24 · M6: gdy Spowiednik prowadzi Próbę, piasek leci (Q2, opcja B)
Decyzja: autor wybrał opcję B (NIE rekomendowaną): gdy Próbę prowadzi Spowiednik, piasek leci (brak pauzy decyzyjnej). Gracz nadal decyduje o wyniku Próby (AC M6).
Dlaczego: decyzja autora; pierwszy, częściowy krok w stronę P-047 (czas podczas decyzji).
Skutki: wyjątek od pauzy decyzyjnej tylko dla Próby prowadzonej przez Spowiednika; Próba bez Spowiednika, Budowa, Koperta i wybór klasy nadal pauzują. P-047 zostaje otwarte dla reszty decyzji. KONCEPT §2 zaktualizowany. Zmiana liczy się w Q-034 (długość życia).
Korekta (Kustosz, 2026-10-24, z zamknięcia M6): piasek lecący podczas Próby prowadzonej przez Spowiednika **skraca** życie (pauza by go nie zużywała), nie wydłuża. Wcześniejsze sformułowanie, że to „wydłuża życie”, jest błędne; Spowiednik oszczędza kliknięcia, nie piasek, a rekompensatą jest bonus szansy przeżycia (`confessor_survival_bonus`) oraz utrzymanie w piasku. Wpływ na Q-034 liczyć w kierunku krótszego życia.

### D-052 · 2026-10-24 · M6: zsyp demona wchodzi z roboczym tempem (Q3)
Decyzja: autor rozstrzygnął Q3 wg rekomendacji: zsyp demona wchodzi w M6 z małym tempem ROBOCZYM (D-023).
Skutki: tempo do dostrojenia w M9.

### D-053 · 2026-10-24 · M6: Kat i Spowiednik bez utrzymania przestają działać (Q4)
Decyzja: wg rekomendacji z briefu: bez Krwi/piasku na utrzymanie pomocnicy przestają działać (nie umierają, nie uciekają).

### D-054 · 2026-10-24 · M6: zostawiony pomocnik wraca z pełnym utrzymaniem (Q5)
Decyzja: wg rekomendacji z briefu: pomocnik zostawiony po śmierci (`helpers_kept`, M5) wraca z pełnym utrzymaniem od nowego życia.

### D-055 · 2026-10-24 · M6: liczby automatyzacji ROBOCZE do M9 (Q6)
Decyzja: wg rekomendacji z briefu: utrzymanie, progi nastroju, tempo i zsyp są ROBOCZE do M9; symulator (adapter P-008/D-039) ma je uwzględnić.

### D-056 · 2026-10-24 · M6: ósma gałąź perków AUTOMATION
Decyzja: autor zatwierdził (2026-10-24, przekazał Reżyser) ósmą gałąź drzewka `AUTOMATION` (`PerkDef.Branch.AUTOMATION` = 7): Rdzawy Mechanik (etap 4), Kościany Murarz (etap 6), Szereg Skutych (etap 7), po 3 tiery; drzewko ma 8 x 3 perków.
Dlaczego: etapy 4-7 (D-050) potrzebowały źródła odblokowania; żadna z siedmiu gałęzi nie pasowała.
Skutki: `data/perks/`, ekran 09 z 8 kolumnami, `docs/perki/perki_m6.md`. KONCEPT §10 zaktualizowany. Brak 3 ikon perków (Grafik).

### D-057 · 2026-10-24 · M6: `workshop_key` odblokowuje Warsztat za 25 Blizn
Decyzja: autor zatwierdził: perk `workshop_key` (KEYS, tier 1, 25 Blizn) odblokowuje Warsztat (etap 5) - cena bez zmian.
Dlaczego: kompromis widoczny w opisie (Warsztat konkuruje z Kopertami o Krew); w M8 klucz przejmie odblokowanie (D-050).
Skutki: `coming_soon` zdjęte z `workshop_key`; `AutomationSystem.is_stage_unlocked`.

### D-058 · 2026-10-24 · M6: `shared_cell` daje też +1 tolerancji nierównowagi
Decyzja: autor zatwierdził: perk `shared_cell` (HELPERS T2, +1 miejsce) dodatkowo podnosi `imbalance_threshold` o 1 (2 -> 3, ROBOCZE).
Dlaczego: więcej pomocników bez natychmiastowej nierównowagi.
Skutki: `data/perks/shared_cell.tres`, `PERK_SHARED_CELL_DESC`.

### D-059 · 2026-10-24 · M6: sprzedaż Dusz zostaje decyzją gracza
Decyzja: autor zatwierdził: sprzedaż Dusz demonowi (`DemonShop.sell_soul`) nie jest automatyzowana w M6; to decyzja gracza.
Dlaczego: automatyzacja zdejmuje rutynę, ale nie decyzje o zasobach (AC M6: gracz decyduje o Próbach, hazardzie i kopertach).
Skutki: żaden etap nie sprzedaje Dusz.

### D-060 · 2026-10-24 · M6: przełącznik Warsztatu w Meta
Decyzja: autor zatwierdził: Warsztat ma przełącznik wł./wył. (domyślnie wł.), zapisany w `Meta.workshop_enabled`, żeby nie zjadał Krwi zbieranej na Koperty.
Dlaczego: Warsztat i Koperty konkurują o Krew.
Skutki: `AutomationSystem.set_workshop_enabled`, `Events.workshop_toggled`, przycisk WŁ./WYŁ. w panelu AUTOMATYZACJA (Q-043).

### D-061 · 2026-10-24 · M6: bez złomu (może M9)
Decyzja: autor zatwierdził: w M6 nie ma złomu jako zasobu (KONCEPT §7 mówił o częściach „z Krwi i złomu”); Warsztat używa samej Krwi. Złom ewentualnie w M9.
Dlaczego: nowy zasób to osobna decyzja projektowa i balansowa.
Skutki: KONCEPT §7 (etap 5) uzupełniony; `PartDef.craft_blood`.

### D-062 · 2026-10-24 · M6: nierównowaga bez zmiany nastroju
Decyzja: autor zatwierdził: nierównowaga Katów i Spowiedników (znudzony: Dusze -25%; zły: Przekleństwa x1,5) jest osobnym stanem i **nie zmienia** `demon_mood`; nastrój nadal przesuwają tylko zabicia i ocalenia.
Dlaczego: brief M6 mówił o obniżeniu nastroju; Mechanik zaproponował osobny stan, autor to zaakceptował.
Skutki: `HelperSystem`, `Events.imbalance_changed`, kwestie `DEMON_BORED_n` / `DEMON_ANGRY_n`. KONCEPT §6 zaktualizowany.

### D-063 · 2026-10-24 · M6: utrzymanie w panelu POMOCNICY, kafelek 54 x 56, `board/cog` jako tymczasowa ikona
Decyzja: autor zatwierdził: utrzymanie pomocników pokazuje panel POMOCNICY (nie osobny element HUD); kafelek perka na ekranie 09 ma 54 x 56 px (8 kolumn); `board/cog` jest tymczasowo ikoną zsypu i AUTOMATY.
Dlaczego: układ 640 x 360 i brak dedykowanych ikon.
Skutki: Grafik narysuje ikonę zsypu i AUTOMATY później (Q-046); `docs/grafika/ekrany/cellar_helpers.md`, `cellar_automation.md`, `between_lives.md`.

### D-064 · 2026-10-27 · M7: wszystkie trzy gry Ruletki, zasady przez akceptację autora
Decyzja: autor zatwierdził (Q1, rekomendacja A): w M7 powstają Bęben, Trzy Fiolki i Koło Demona. Zasady z liczbami i EV (w tym Q2: komory/naboje, Q3: co mnożą mnożniki i czym jest odbicie) proponuje Mechanik w planie plików; autor akceptuje je przed kodem.
Dlaczego: PLAN §2 M7 wymienia wszystkie trzy; KONCEPT §5 nie podaje zasad Fiolek i Koła.
Skutki: Q2 i Q3 z briefu zostają rozstrzygnięte dopiero po akceptacji propozycji Mechanika (stan wyjściowy: rekomendacje briefu). `docs/mechaniki/gamble.md`.

### D-065 · 2026-10-27 · M7: stawka może zabić gracza, demon ma lekką marżę
Decyzja: autor zatwierdził (Q4, Q5): stawka może sięgać całego piasku, więc przegrana może zabić gracza (piasek do 0). Wartość oczekiwana gier jest lekko poniżej 1 (marża demona w `Balance`); perki „lepsze kursy” zbliżają EV do 1, nigdy powyżej. Szanse i wypłata są zawsze widoczne przed potwierdzeniem.
Dlaczego: ryzyko jest sensem hazardu; KONCEPT §9: „ulepszenia nigdy nie robią pewniaka”.
Skutki: pola marży i limitów stawek w `Balance` (`STATY.md`); testy GUT EV ±1% względem danych; pułapki uczciwości z briefu (HELP/HINDER po zakładzie, Pakt `forced_trial_kills`) do przetestowania.

### D-066 · 2026-10-27 · M7: okna hazardu pauzują piasek (powód `&"gamble"`)
Decyzja: autor zatwierdził (Q6, A): wszystkie okna hazardu pauzują piasek przez `Hourglass.push_pause(&"gamble")`, także Ostatnia Szansa. P-047 (czas płynący podczas decyzji) zostaje otwarte na przyszłość.
Dlaczego: zgodność z KONCEPT §2; osobny powód pozwala zmienić zachowanie w jednym miejscu.
Skutki: `GambleSystem` używa jednego powodu pauzy; zmiana P-047 dotknie tylko tego miejsca.

### D-067 · 2026-10-27 · M7: Ostatnia Szansa wg KONCEPT §9
Decyzja: autor zatwierdził (Q7): Ostatnia Szansa przy alarmie działa wg KONCEPT §9: wygrana = podwójne Blizny z tego życia albo +5 min życia; przegrana = utrata połowy Blizn z tego życia. Szansa jest uczciwa i widoczna (wartości z `Balance`).
Dlaczego: rozstrzyga sprzeczność PLAN („wszystko albo nic”) vs KONCEPT na korzyść KONCEPT (kolejność ważności: mechanika → KONCEPT).
Skutki: KONCEPT §9 uzupełniony. Szczegóły wyboru nagrody (×2 / +5 min), limitu „raz na życie” i dokładnej szansy ustala Mechanik w propozycji (rekomendacja briefu: raz na życie). Wariant „UŻYTA” na ekranie 09.

### D-068 · 2026-10-27 · M7: Czarna Koperta skalowana, Gra z Demonem minimalna, Lakowa z Legendarną, Q11–Q12
Decyzja: autor zatwierdził (Q8–Q12, rekomendacje briefu): (1) wartości Czarnej Koperty skalowane do długości życia (proporcjonalnie do `start_sand`), nie dosłowne +30/−10 min; (2) Gra z Demonem w M7 jako minimalne zdarzenie (tylko za piasek), pełny `DemonSystem` i stawka „część ciała” w M8 (P-010); (3) Lakowa z gwarantowaną Legendarną, Projektant dorobi karty rzadkości 6–7 (powiązane z Q-039); (4) Zakład o Próbę zamyka HELP/HINDER, kurs z końcowego `trial_chance`, zablokowany przy aktywnym Pakcie; (5) nowe części `clockwork` i `vial` oraz schematy Ruletki w M7.
Dlaczego: życie trwa ok. 3-4 min, więc dosłowne wartości KONCEPT §9 byłyby nieproporcjonalne.
Skutki: KONCEPT §9 (skalowanie); nowe efekty kar (psucie pułapek) zamawia Mechanik tylko jeśli autor je potwierdzi osobno (Q8, część otwarta); perk `second_draw` zdejmuje `coming_soon`.

### D-069 · 2026-10-27 · M7: sektor śmierci na Kole Demona w SCAB także w czystej wersji
Decyzja: autor zatwierdził (odpowiedź na pytanie Grafika): sektor śmierci na Kole Demona jest w SCAB również przy opcji „Krew: ograniczona”, bo to element projektu, nie krew.
Dlaczego: sektor niesie informację o szansie, a nie efekt krwi.
Skutki: Grafik nie ukrywa ani nie zmienia koloru sektora w trybie czystym.

### D-070 · 2026-10-27 · M7: Odbicie (zabiera piasek gracza) w ALARM
Decyzja: autor zatwierdził: Odbicie, które zabiera piasek gracza, jest w ALARM.
Dlaczego: zgodne ze STYL §3 (ALARM tylko dla zagrożenia).
Skutki: brak zmian w STYL; Grafik stosuje ALARM dla Odbicia.

### D-071 · 2026-10-27 · Pułapki w grze zostają frontalne; „Maszyny v3” (rzut 3/4) po MVP
Decyzja: autor: „na razie frontalne, dopiszmy aktualną logikę i potem pozmieniamy wszystko od kolejnych kamieni milowych”. Pułapki zostają FRONTALNE (spójne z `board/`). Wersja „Maszyny v3” (rzut 3/4) z systemu designu: przejście dopiero po MVP / w kolejnych kamieniach (do zaplanowania). `TrapCard` oznaczony w systemie designu jako WYCOFANY nie zmienia gry.
Dlaczego: najpierw aktualna logika, potem zmiana warstwy graficznej.
Skutki: STAN.md → „do zrobienia po MVP”: migracja pułapek na „Maszyny v3” (3/4). Brak zmian w KONCEPT.

### D-072 · 2026-10-27 · Komponent `BetOption` wzorem panelu ZAKŁAD
Decyzja: autor zatwierdził: komponent `BetOption` z systemu designu jest aktualnym wzorem panelu ZAKŁAD (PLACE A BET).
Dlaczego: odpowiedź na pytanie Grafika z M7.
Skutki: Grafik buduje panel ZAKŁAD wg `BetOption`.

### D-073 · 2026-10-27 · M7: zasady gier wg `gamble.md`, Bęben 3 naboje ×1,90
Decyzja: autor zatwierdził zasady gier Ruletki, Zakładu, Czarnej, Gry z Demonem i Ostatniej Szansy wg `docs/mechaniki/gamble.md` (przekazał Reżyser). Bęben w trybie 3 naboi płaci ×1,90 (uczciwie ×2,0 minus marża 5%) zamiast ×2,5 z PLAN/STYL; tryby 1 i 5 naboi: ×1,14 i ×5,70.
Dlaczego: ×2,5 przy p = 50% daje EV 1,25, czyli sprzeczność z D-065 (EV < 1).
Skutki: odstępstwo od PLAN M7 i STYL (×2,5) zapisane tu i w `gamble.md`; dopisek w KONCEPT §9; STYL/PLAN należą do autora (bez zmian przez agentów).

### D-074 · 2026-10-27 · M7: ofiara po Ruletce odchodzi wolna
Decyzja: autor zatwierdził: ofiara, która przeżyje Ruletkę, odchodzi wolna (`victim_released`), nie zostaje Ocalałym i nie wchodzi w nawrócenie.
Dlaczego: ochrona pętli Próby (ocalenie tylko przez Próbę).
Skutki: `gamble.md` reguła 11; dopisek w KONCEPT §9.

### D-075 · 2026-10-27 · M7: bez efektu BreakTraps
Decyzja: autor zatwierdził: w M7 nie powstaje efekt psucia pułapek (`BreakTraps`); kary Czarnej Koperty i Gry z Demonem działają na piasek i Przekleństwa.
Dlaczego: spójne z D-025; mniej zakresu przed testem #3.
Skutki: efekt zostaje poza katalogiem (do ewentualnej decyzji po MVP).

### D-076 · 2026-10-27 · M7: `drum_1` startowy, Fiolki i Koło z Kart Schematu
Decyzja: autor zatwierdził: schemat `drum_1` jest startowy (jak Waga); `vials_1` i `wheel_1` odkrywa się Kartami Schematu (`schem_vials_1` rz. 3, `schem_wheel_1` rz. 4).
Dlaczego: gracz zaczyna z Bębnem, reszta jest nagrodą z Kopert.
Skutki: dane u Projektanta perków (Q-048 zamknięte).

### D-077 · 2026-10-27 · M7: perk lepszego kursu = `both_scales` (−0,02 `trial_bet_edge`)
Decyzja: autor zatwierdził: perk „lepszego kursu” w M7 to `both_scales`, który zmniejsza `trial_bet_edge` o 0,02 (marża nigdy poniżej 0,01). Kandydaci do drzewka po MVP: Znaczone Kości, Pakt z Krupierem, Ostatni Oddech.
Dlaczego: drzewko GAMBLE jest pełne; „ulepszenia nigdy nie robią pewniaka” (KONCEPT §9).
Skutki: `data/perks/`, `docs/perki/hazard_m7.md`; pozostałe perki kursów to tylko kandydaci.

### D-078 · 2026-10-27 · M7: Warsztat wyrabia tylko części znanych schematów
Decyzja: autor zatwierdził: Warsztat (etap 5) wyrabia wyłącznie części potrzebne do schematów, które gracz zna.
Dlaczego: nowe części `clockwork`/`vial` nie mogą wypaść graczowi, który nie zna Fiolek ani Koła.
Skutki: `docs/mechaniki/automation.md`; dopisek w KONCEPT §9.

### D-079 · 2026-10-27 · `data/gamble/` należy do Mechanika
Decyzja: autor zatwierdził: tabele reguł hazardu (`data/gamble/wheel.tres`, `demon_game.tres`) to dane reguł w domenie Mechanika; ZESPOL zaktualizował Reżyser.
Dlaczego: to reguły gry, nie zawartość.
Skutki: `docs/agenci/ZESPOL.md` (tabela własności).

### D-080 · 2026-10-27 · Test autora #3 zaliczony, M7 zamknięty
Decyzja: autor po teście #3: „jest ok, idziemy do M8 i tak zaraz będziemy przerabiać wszystkie mechaniki gry”. M7 uznany za zaliczony (bez szczegółowych wrażeń), przechodzimy do M8. Autor zapowiada przeróbkę wszystkich mechanik po M8 (zakres nieznany).
Dlaczego: autor chce szybko domknąć kamienie przed przeróbką.
Skutki: `STAN.md` (M7 Zrobione, M8 w toku); M8 robimy sprawnie, w wersji minimalnej (D-083, D-084); zakres przeróbki do briefu po M8/M9.

### D-081 · 2026-10-27 · Przelosowanie Czarnej: zmienny koszt zamiast stałego ~3,8×
Decyzja: autor przyjął rekomendację: koszt przelosowania Czarnej Koperty jest zmienny: max(1,5× ceny, podłoga uczciwości liczona z `black_redraw_edge`) (pola `black_redraw_cost_ratio`, `black_redraw_edge`), zamiast stałego ok. 3,8× ceny. Rozwija D-065.
Dlaczego: rekomendacja Recenzenta/Mechanika (D-065: EV poniżej 1, nigdy pewniak); koszt zależny od rozkładu Koperty.
Skutki: stan kodu M7 jest zgodny; `docs/mechaniki/gamble.md`, `STATY.md` bez zmian wartości.

### D-082 · 2026-10-27 · Perk `second_draw`: 2 przelosowania na życie za 45 Blizn
Decyzja: autor przyjął rekomendację: `second_draw` daje 2 przelosowania Czarnej Koperty na życie (`black_redraws` +2) za 45 Blizn (dziś +1). Wykona Projektant w M8 lub przy przeróbce.
Dlaczego: rekomendacja przyjęta przez autora; przelosowanie jest płatne piaskiem (D-081), więc 2 na życie za 45 Blizn.
Skutki: KONCEPT §10 (wiersz Hazard); prośba Q-059 do Projektanta (tekst opisu PL/EN i `docs/perki/hazard_m7.md`).

### D-083 · 2026-10-27 · Propozycje M7 P-048..P-052 rozstrzygnięte
Decyzja: autor: P-048, P-049, P-050, P-051 – tak (rekomendacje). P-052 (portret demona w ofercie Gry z Demonem a „Piła”): bez uwag, „jest ok”; P-017 (maska demona w HUD) nadal odłożone.
Dlaczego: autor zaakceptował wynik testu #3.
Skutki: P-048 (przycisk Ostatniej Szansy na podłodze Piwnicy) – zmiana układu po MVP; P-049..P-051 obowiązują w M7 jak wdrożone.

### D-084 · 2026-10-27 · M8: Pokój Ofiary w wersji minimalnej (rozstrzyga P-010)
Decyzja: autor zatwierdził: Pokój Ofiary w M8 w wersji minimalnej: 3-4 części ciała (palec, oko, ucho, dłoń); każda daje piasek teraz i jedną karę statu do końca życia z widocznymi skutkami (pokazanymi przed decyzją); otwiera go Klucz do Kaplicy; tryb „krew ograniczona” działa (bez rozbryzgu, opatrunek/napis zamiast); do tego perk „Okaleczony zysk”. Pomieszczenia (Warsztat, Kaplica, Sala Prób, Archiwum) jako zakładki/panele z jedną realną funkcją każde, bez osobnych pełnych scen.
Dlaczego: autor chce domknąć M8 sprawnie przed przeróbką mechanik (D-080).
Skutki: KONCEPT §10 (Pokój Ofiary); brief `docs/briefy/2026-10-27-m8.md`; P-010 zamknięta. Stawka „część ciała” w Grze z Demonem (D-068) – patrz pytania w briefie.

### D-085 · 2026-10-27 · M8: Pokój Ofiary zawsze dostępny po Kluczu, kary wg `rooms.md`
Decyzja: autor zatwierdził (zgoda 2026-10-27, przekazał Reżyser): Pokój Ofiary jest dostępny zawsze, gdy gracz ma Klucz do Kaplicy (nie tylko w alarmie); cztery części (palec, ucho, oko, dłoń) z karami z tabeli w `docs/mechaniki/rooms.md` (liczby ROBOCZE), każda najwyżej raz na życie.
Dlaczego: sprawnie domknąć M8 przed przeróbką mechanik (D-080); kara oka nie łamie zasady widocznych szans (Dusze ×0,8).
Skutki: `docs/mechaniki/rooms.md`, `data/sacrifice/` ×4, KONCEPT §10.

### D-086 · 2026-10-27 · M8: `PerkDef.requires_perk` (odnoga) i stan `KEY_OWNED`
Decyzja: autor zatwierdził: perk spoza siatki 8×3 (`maimed_profit`) wisi jako odnoga pod rodzicem przez `PerkDef.requires_perk`; `PerkDef.grants_keys` przyznaje klucze; nowy stan kafelka `LifeSystem.PerkState.KEY_OWNED` („MASZ KLUCZ”), gdy klucz jest z karty.
Dlaczego: `test_data_perks_tree_complete` wymaga siatki 8×3; podwójne źródło kluczy (perk i karta) bez podwójnego skutku.
Skutki: `LifeSystem.perk_extras(parent_id)`, ekran 09 (`perk_cell.gd`), `API.md`.

### D-087 · 2026-10-27 · M8: bez nowych autoloadów
Decyzja: autor zatwierdził: M8 nie dodaje autoloadów; `Rooms` i `SacrificeSystem` to klasy statyczne (`scripts/systems/`).
Dlaczego: D-013/D-017/D-026 - autoloady tylko tam, gdzie trzeba stanu w tle; tu stan siedzi w `Run`/`Meta`.
Skutki: `project.godot` bez zmian.

### D-088 · 2026-10-27 · M8: bez stawki „część ciała” w Grze z Demonem
Decyzja: autor zatwierdził (Q1 briefu, opcja A): stawka „część ciała” w Grze z Demonem nie wchodzi w M8; Pokój Ofiary wystarcza, reszta w przeróbce mechanik. Zawęża D-068 pkt 2.
Dlaczego: D-084 minimalny, autor chce sprawnie.
Skutki: KONCEPT §10 (poza M8), Lakowa bez nowych źródeł.

### D-089 · 2026-10-27 · M8: Sala Prób = panel wiedzy
Decyzja: autor zatwierdził (Q2 briefu): Sala Prób (klucz `trial_room`, tylko z karty `key_trial_room`, D-040) to panel wiedzy - tablica grzech × Próba i szanse dla kolejki, bez bonusu mechanicznego; szansa wyłącznie z `trial_chance`.
Dlaczego: D-040 nie określał funkcji; zasada widocznych szans.
Skutki: `Rooms.trial_room_rows()`, `queue_trial_preview()`, KONCEPT §10.

### D-090 · 2026-10-27 · M8: symbole pomieszczeń i bandaż w krwi ograniczonej
Decyzja: autor zatwierdził: symbole (ikony) pomieszczeń na zakładce POMIESZCZENIA oraz bandaż/opatrunek zamiast rozbryzgu w trybie „krew ograniczona” w Pokoju Ofiary.
Dlaczego: AC M8 (krew ograniczona respektowana).
Skutki: ikony `ui_icon_room_*` i `SacrificeDef.icon_for(blood_full)` (placeholdery do akceptacji, Q-046).

### D-091 · 2026-10-27 · M9 okrojone: dźwięk, muzyka, menu, intro, samouczki; M10 odłożone
Decyzja: autor (Barti, 2026-10-27): „dodaj dźwięki i muzykę, taką bardziej w mrocznych klimatach, ale muzyka do gier typu pixel art; menu i ustawienia; w menu musi być nowa gra, kontynuuj grę, ustawienia, drzewko globalnych perków; możesz zrobić jakieś intro z ekranem; samouczki też, tylko podłączyć je trzeba w odpowiednich momentach; bez lokalizacji i balansu”. Zakres M9 = dźwięk i muzyka (mroczny chiptune), menu główne (NOWA GRA, KONTYNUUJ, USTAWIENIA, DRZEWKO PERKÓW z kupowaniem z menu, WYJŚCIE), ustawienia (głośności, krew, ogranicz ruch, pełny ekran), intro (ostrzeżenie o treściach + plansze w głosie demona), samouczki w głosie demona. Poza M9: lokalizacja (nowe teksty nadal przez `tr()` + `strings.csv` PL+EN), balans, animacje z §9 (opcjonalne). M10 (Steam) na razie odłożone; gra będzie potem totalnie refaktorowana („mamy już jakiś szkielet”). Autor zgodził się na nowe narzędzia `tools/audio/` (Reżyser) oraz na pliki audio w `assets/sfx/` i `assets/music/` poza domeną Grafika (wyjątek od własności).
Dlaczego: szybkie domknięcie warstwy „produktu” na istniejącym szkielecie przed refaktorem.
Skutki: brief `docs/briefy/2026-10-27-m9.md`; STAN: M9 w toku, M10 odłożone; P-053..P-056 bez odpowiedzi wprost, zostają w Propozycjach.

### D-092 · 2026-10-28 · M9: wyjście do menu w trakcie życia = życie przepada bez Blizn (P-057)
Decyzja: autor zatwierdził (przekazał Reżyser, 2026-10-27/28): wyjście do menu w trakcie życia porzuca życie bez Blizn, Lat i zwiększenia `Meta.lives`; zapis `Meta` zostaje.
Dlaczego: brak furtki do omijania śmierci i rozliczenia; prosty przepływ menu.
Skutki: `LifeSystem.abandon_life()`, `Hourglass.stop_life()`, `Events.life_abandoned`, `GameFlow.quit_to_menu()`; `docs/mechaniki/game_flow.md`, menu pauzy (Esc).

### D-093 · 2026-10-28 · M9: NOWA GRA kasuje obejrzane samouczki, ustawienia zostają
Decyzja: autor zatwierdził (przekazał Reżyser): NOWA GRA (z potwierdzeniem) zeruje `Meta.tutorials_seen`; ustawienia (głośności, krew, ogranicz ruch, pełny ekran, „pomiń samouczki”) zostają.
Dlaczego: nowa gra to nowy gracz, ale preferencje nie powinny przepadać.
Skutki: `GameFlow.new_game()`, `Meta`, `docs/mechaniki/tutorial.md`.

### D-094 · 2026-10-28 · M9: drzewko perków w menu z kupowaniem
Decyzja: autor zatwierdził (przekazał Reżyser): DRZEWKO PERKÓW w menu głównym pozwala nie tylko oglądać, ale i kupować perki (reużycie ekranu 09).
Dlaczego: zgodne z D-091 („kupowanie z menu”).
Skutki: `LifeSystem.can_buy_perk` działa poza `is_settled`; test `test_menu_perk_buy`.

### D-095 · 2026-10-28 · M9: intro = ostrzeżenie o treściach + plansze w głosie demona
Decyzja: autor zatwierdził (przekazał Reżyser): intro to ekran ostrzeżenia (gore, PEGI 18, wybór krwi) oraz kilka plansz w głosie demona; pomijalne.
Dlaczego: D-091 pkt intro; wybór krwi przed pierwszym gore.
Skutki: `scenes/menu/intro`, `scripts/ui/intro.gd`; ilustracje plansz to na razie tekst (Q-069).

### D-096 · 2026-10-28 · M9: dymek samouczka pauzuje piasek
Decyzja: autor zatwierdził (przekazał Reżyser): otwarty dymek samouczka zatrzymuje piasek (`Hourglass.push_pause(&"tutorial")`).
Dlaczego: gracz nie traci czasu na czytanie; zgodne z zasadą pauz przy oknach.
Skutki: `TutorialSystem`, `docs/mechaniki/tutorial.md`; dotyka P-047 tylko w obrębie samouczków (nie rozstrzyga go).

### D-097 · 2026-10-28 · M9: szyny audio budowane w kodzie
Decyzja: autor zatwierdził (przekazał Reżyser): szyny Master/Music/SFX tworzy kod (`AudioBuses.ensure()`), bez pliku `default_bus_layout.tres`.
Dlaczego: mniej plików binarnych, testowalne w headless.
Skutki: `scripts/systems/audio_buses.gd`, `Settings.apply()`, `docs/mechaniki/audio.md`.

## Propozycje (czekają na autora)

Otwarte pytania z `docs/KONCEPT.md` §11, z rekomendacjami z dokumentu (w danych oznaczane `# ROBOCZE`):

- P-001 · Klepsydra jako hybryda: piasek leci stale i jest walutą, pauza przy decyzjach (rekomendacja konceptu, wariant C).
- P-002 · Nazwa waluty meta: Blizny.
- P-003 · Ofiary: potępieni ludzie w maskach i workach.
- P-004 · Misja: odzyskać 100 Lat.
- P-005 · Karty Losu z systemem rzadkości 1–7 i hologramami (plansza 05, shader `demonic_holo`).
- P-006 · Imię i wygląd demona – brak propozycji.
- P-007 · Zakończenia zależne od Nastroju Demona – do ustalenia.
- P-009 · 2026-10-21 · Reżyser: zakładki sklepu w Piwnicy jako siatka 2×2 (przy Silkscreen 8 px cztery zakładki nie mieszczą się w 144 px w jednym rzędzie, jak na planszy 06).

- P-011 · 2026-10-21 · Grafik/Reżyser: wygląd pauzy w HUD – czas przygaszony do SAND, zamiast tempa napis „PAUZA” (wdrożone w M1, `docs/grafika/ekrany/cellar_hud.md`). Alternatywa: „PAUZA · ŻYCIE n”.
- P-012 · 2026-10-21 · Grafik: puls alarmu – ramka HUD miga ALARM ↔ BLOOD co 0,25 s, czas stale ALARM (wdrożone). Alternatywa: ramka widoczna/ukryta.
- P-013 · 2026-10-21 · Mechanik (M1): rozstrzygnięcia klepsydry – piasek przycinany do 0 (bez długu), `life_ended` raz i od razu także w pauzie, źródło prawdy `Hourglass.sand`, F1–F3 tylko w debug, mnożnik czasu 0–3, czasy modyfikatorów liczone w sekundach gry bez pauz (`docs/mechaniki/hourglass.md`).

- P-016 · 2026-10-23 · Animator: plama krwi w animacji `strike` czy osobno przez `BloodStain` (warstwa `Decals`)? Rekomendacja: osobno przez `BloodStain` (znika z nią tryb krwi ograniczonej, plama zostaje do końca życia).
- P-017 · 2026-10-23 · Promotor: maska demona w HUD (biała twarz, czerwone policzki) może kojarzyć się z „Piłą” (CLAUDE.md: nie kopiować znaków Piły). Do oceny autora. **Odłożone przez autora 2026-10-23** (zostaje w Propozycjach, bez działania).
- P-018 · 2026-10-23 · Promotor: CTA „WISHLIST SOON” i hasła promo; link w `promo/config.json`. Treści zatwierdza autor przed jakąkolwiek publikacją. **Odłożone przez autora 2026-10-23** (zostaje w Propozycjach, bez działania).
- P-022 · 2026-10-23 · Animator/Grafik (runda HD): kat HD tnie w prawo, ofiara po prawej w odległości 15–20 px od środka kata. Rekomendacja: tak, zgodne z układem gniazd.
- P-023 · 2026-10-23 · Animator: kadr kata HD 53×74 dla wszystkich animacji (idle z dużym zapasem) czy osobny, ciaśniejszy kadr dla idle. Rekomendacja: jeden kadr 53×74 (prostszy SpriteFrames, brak przeskoków pozycji).
- P-024 · 2026-10-23 · Grafik: oczy kata HD w ALARM (kolor tylko dla zagrożenia) czy w BLOOD. Rekomendacja: BLOOD, żeby ALARM zostawał sygnałem zagrożenia.
- P-025 · 2026-10-23 · Grafik: twarz Spowiednika HD widoczna czy w cieniu kaptura. Pytanie wizualne dla autora, brak rekomendacji w dokumentach.
- P-026 · 2026-10-23 · Grafik: skala wyświetlania postaci HD w grze (×1: 32×48 w bazie 640×360 czy inna). Rekomendacja: ×1 (okno ×3 z D-011 daje ostrość).
- P-027 · 2026-10-23 · Grafik/Animator: akceptacja 5 animacji HD (`executioner_hd_idle`, `_execute`, `_execute_reduced`, `confessor_hd_idle`, `_spare`) i 3 animacji Wahadła; po zgodzie status w manifeście placeholder → final.

- P-053 · 2026-10-27 · Mechanik/Grafik (M8): Sala Prób pokazuje też Próby, dla których gracz nie zna jeszcze schematu (wiedza z góry). Rekomendacja: tak (panel wiedzy ma pokazywać pełną tablicę, motywuje do szukania schematów).
- P-054 · 2026-10-27 · Projektant (M8): drugie źródło Klucza do Kaplicy - karta `key_chapel` rzadkości 7 (obok perku `chapel_key`, 60 Blizn). Rekomendacja: tak (spójne z podwójnym źródłem pozostałych kluczy, Q-039).
- P-055 · 2026-10-27 · Projektant (M8): `maimed_profit` +0,2 piasku z Pokoju za oddaną część, 35 Blizn; wartości do przeróbki mechanik. Rekomendacja: tak.
- P-056 · 2026-10-27 · Grafik (M8): plakietki kar na dole HUD i zakładka POMIESZCZENIA jako 5. przycisk sklepu (P-009 zakładał 2×2). Rekomendacja: tak, do przemyślenia przy przeróbce układu Piwnicy.

- P-047 · 2026-10-24 · Autor (po teście #2): **Czas podczas decyzji (do przemyślenia w przyszłości).** Cytat: „będziemy musieli się zastanowić, czy czas nie powinien lecieć [podczas decyzji], bo tak może za wolno to lecieć, a tak gracz będzie musiał się postresować”. Dziś (P-001/D) piasek stoi przy decyzjach (Budowa, Koperta, Próba, wybór klasy). Opcje do rozważenia, **bez rekomendacji** (decyzja autora później):
  - A: pauza jak dziś.
  - B: piasek leci także podczas decyzji.
  - C: piasek leci wolniej podczas decyzji (np. ×0,25-0,5).
  - D: pauza tylko w Budowie i Kopercie; Próba i wybór klasy z czasem (presja).
  - E: perk lub karta zmienia to zachowanie (np. „czas płynie w decyzjach” jako ryzyko za nagrodę).
  Skutki: wszystkie pauzy idą przez `Hourglass.push_pause(reason)`, więc zmiana jest technicznie prosta (mnożnik tempa per powód pauzy zamiast zera). Wpływ na Q-034 (długość życia: dziś symulator 760 s vs cel 180-240 s) i ceny perków. Częściowo rozstrzygnięte przez D-051 (M6 Q2): gdy Spowiednik prowadzi Próbę, piasek leci; P-047 zostaje otwarte dla reszty decyzji (Budowa, Koperta, Próba bez Spowiednika, wybór klasy). KONCEPT mówi „piasek zatrzymuje się przy decyzjach” - zmiana wymagałaby aktualizacji KONCEPT §2 po decyzji.



Agenci mogą pracować na rekomendacjach, ale muszą oznaczyć to w raporcie („zakładam P-001”).

- P-058 · 2026-10-28 · Recenzent/Kustosz (M9): cień paneli w Theme może dawać kolory spoza palety (półprzezroczystość). Rekomendacja: tak, poprawić w Theme, jeśli zrzut z liczeniem kolorów to potwierdzi (do sprawdzenia przez Grafika, Q-067). Wymaga zgody, bo CLAUDE.md zakazuje zmian Theme.
- P-059 · 2026-10-28 · Grafik (M9): kierunek HD 1920×1080 w systemie designu. Rekomendacja: wrócić przy przeróbce mechanik (D-071), bez zmian teraz.
- P-060 · 2026-10-28 · Grafik (M9): ściemnianie tła szachownicą (dithering, bez półprzezroczystości) i suwaki głośności w BONE-SHADE. Rekomendacja: tak.
- P-017 (uzupełnienie 2026-10-28): sprite demona w ofercie Gry z Demonem / menu a „Piła” (P-052, D-083 „jest ok”) – ponownie do oceny autora razem z P-017.
