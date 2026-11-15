# BORROWED TIME – pełna dokumentacja projektu (dla LLM-ów i agentów Claude Code)

> Stan na **31.10.2026** (pivot: ta dokumentacja jest kanonem i żyje w repo jako `docs/`; decyzje autora – `DECYZJE.md` §2.16 i §2.17). Ta paczka zbiera **wszystkie** ustalenia z rozmów i dokumentów o grze (Koncept v2, Maszyny v3, Postacie, Kolejka ofiar i automatyzacja, Krew i Dusze, Koperty, Lata, Schematy, Drzewo Blizn, drzewko Maszyny, Piwnica v4, Analityk, paczka startowa, system designu) w jedną spójną całość. Czytasz ją **przed** jakąkolwiek pracą nad grą.

---

## 0. Trzy zasady, które obowiązują każdego agenta

1. **`DECYZJE.md` jest kanonem.** Gdy dwa pliki (albo plik i stary artefakt/makieta) mówią co innego, obowiązuje `DECYZJE.md`. Nowsze ustalenie wygrywa ze starszym; sekcja 3 tego pliku rozstrzyga wszystkie znane sprzeczności. Otwarte pytania (sekcja 4) rozstrzyga **tylko autor** – agent używa wartości roboczej, oznacza ją `# ROBOCZE` i dopisuje do `docs/KOLEJKA.md`. Rzeczy odłożone są w `POZA_MVP.md` – nie implementujemy ich bez decyzji autora.
2. **Używamy wszystkich agentów, zawsze w tej samej kolejności.** Każde zadanie przechodzi przez: **kustosz** (brief, kontekst, słownik) → **mechanik** (specyfikacja, kod, kontrakty: rejestr statów, katalog efektów, `API.md`) → **projektant perków** (zawartość jako dane) → **grafik** (grafika, UI, system designu) → **animator** (klatki, taśmy, `.tres`) → **recenzent** (harness, granice, kontrakty, zgodność z systemem designu) → **kustosz** (zamknięcie: `STAN.md`, `DECYZJE.md`, `KOLEJKA.md`) → **analityk**. Pomocniczo: badacz (przed mechanikiem, research gier) i promotor (po kamieniach z czymś do pokazania).
   **Analityk jest szczególnie ważny.** Po **każdym** kamieniu milowym, który dodaje lub zmienia mechanikę, Analityk uruchamia regresję i **najpewniej przepisuje albo rozszerza silnik symulacji** (`tools/sim/`, `sim/`): dopisuje kontrole do Katalogu kontroli, metryki z dziennika zdarzeń, zachowanie botów dla nowych akcji, scenariusz regresji i pierwszy pomiar odniesienia. To nie jest krok opcjonalny – kamień nie jest „gotowy”, dopóki Analityk nie potwierdzi, że umie go zmierzyć. Analityk **nigdy** nie zmienia danych ani kodu gry; jego prośby idą do `KOLEJKA.md`. Pliki agentów (`.claude/agents/*.md`, skille) już istnieją w projekcie i **nie są częścią tej paczki**.
3. **Wszystkie arty, assety i dane są do zmiany.** Obecne sprite’y, tła, postacie, demon, makiety i wszystkie liczby (ceny, szanse, czasy) są **robocze**. Nie przywiązuj do nich kodu: liczby żyją w `data/*.tres` i `data/balance.json`, grafiki w `data/assets.json` pod stałymi `id`, a nie pod konkretnym plikiem. Zmiana balansu = edycja danych; zmiana grafiki = podmiana pliku pod tym samym `id`.

---

## 1. Mapa plików

```
docs/
├── README.md                  ← ten plik: zasady, mapa, jak zacząć
├── STAN.md                    ← stan kamieni M0–M14, zrobione, odzysk ze starego kodu (Kustosz)
├── STAN_ARCHIWUM.md           ← zakończone wpisy „W toku” wycięte ze STAN.md (D236; tylko do wglądu)
├── KOLEJKA.md                 ← prośby między agentami (Kustosz)
├── KOLEJKA_ARCHIWUM.md        ← zamknięte prośby wycięte z KOLEJKA.md (D236; tylko do wglądu)
├── SETUP.md                   ← narzędzia i pierwsze uruchomienie
├── PYTANIA_DO_AUTORA.md       ← wszystkie otwarte decyzje w jednym miejscu, do przejścia po kolei
├── POZA_MVP.md                ← rzeczy świadomie odłożone (nie odrzucone); nie implementujemy ich bez decyzji autora
├── DECYZJE.md                 ← KANON + dziennik + Propozycje (jeden plik; §2.17 = pivot 31.10): wszystkie decyzje, rozstrzygnięcia sprzeczności, otwarte pytania, odrzucone
├── DECYZJE_HISTORIA.md        ← dziennik zmian i rozstrzygnięte propozycje wycięte z DECYZJE.md (D236; tylko do wglądu)
├── KONCEPT.md                 ← cała gra w 15 minut (aktualny Koncept po wszystkich decyzjach)
├── balans.md                  ← Krew / Dusze / 50/50, wszystkie liczby i ceny w tabelach, szanse, alarmy Analityka
├── SLOWNIK.md                 ← PL ↔ EN ↔ id w kodzie, klasy Resource, pola, sygnały EventBus, akcje GameAPI, nazwy zakazane
├── STYL_GRAFICZNY.md          ← ściąga z systemu designu: paleta 21 tokenów (UI), typografia, zasady; ilustracje v3 wg D175
├── mechaniki/                 ← każda mechanika osobno, od góry do dołu (zasady, brzegi, ekran, dane, samouczek, co mierzy Analityk)
│   ├── 00_przeglad_petla_gry.md
│   ├── 01_klepsydra_i_czas.md
│   ├── 02_krew_i_dusze.md
│   ├── 03_maszyny.md
│   ├── 04_czesci_i_krysztaly.md
│   ├── 05_ofiary_i_zsyp.md
│   ├── 06_ocaleni_chor_alembik.md
│   ├── 07_pomocnicy.md
│   ├── 08_trofea_haki_zaplecze_lada.md
│   ├── 09_schematy.md
│   ├── 10_koperty_i_karty.md
│   ├── 11_lata_kajdany_final.md
│   ├── 12_postacie.md
│   ├── 13_piwnica_hud_demon.md
│   ├── 14_samouczki.md
│   ├── 15_hazard_i_ryzyko.md
│   └── 16_wybor_paktu.md          (ekran `ScreenPactChoice` – jeden aktywny Pakt od Kręgu V, D13/D13b)
├── perki/                     ← trzy warstwy ulepszeń + ściąga „wszystko, co zmienia liczby"
│   ├── 00_zasady_projektowania_perkow.md   (rejestr statów, katalog efektów, checklista)
│   ├── 01_drzewo_blizn.md                  (34 perki na zawsze, za Blizny)
│   ├── 02_drzewko_maszyny.md               (70 zębatek na to życie, za piasek – zatwierdzone D3, liczby robocze)
│   └── 03_laski_pakty_i_modyfikatory.md    (Łaski, Pakty, Kajdany, postacie, kary z Lombardu Ciała)
├── grafika/                   ← wyciąg z systemu designu + wszystkie grafiki
│   ├── README.md
│   ├── 00_styl_i_zasady.md
│   ├── 01_przeniesienie_do_godota.md
│   ├── 02_komponenty.md        (50 komponentów)
│   ├── 03_ekrany.md            (wszystkie ekrany ze stanem i zrzutami)
│   ├── 04_assety.md            (231 assetów + lista DO NARYSOWANIA)
│   ├── 05_animacje.md
│   ├── tokens.json
│   ├── copy_assets.py          (skrypt, którym skopiowano assety z systemu designu – narzędzie, nie kod gry)
│   ├── makiety_html/           (15 makiet HTML ekranów – referencja, nie kod gry)
│   └── assets/                 (Resources, Characters, Backgrounds, Gore, Cards, Rooms, Counter, Backroom, Machine, Animations, Ekrany_zrzuty, _archiwum_stare_wersje)
├── kamienie_milowe/           ← plan implementacji: M0 … M14, każdy bardzo szczegółowo
│   ├── 00_przeglad.md          (jak pracujemy, architektura, agenci per kamień, zależności)
│   ├── M0_szkielet_projektu.md
│   ├── M1_klepsydra_i_hud.md
│   ├── M2_posadzka_maszyny_zsyp.md
│   ├── M3_smierc_blizny_drzewo_blizn.md
│   ├── M4_krysztaly_czesci_lada_zaplecze.md
│   ├── M5_schematy_i_12_maszyn.md
│   ├── M6_ocaleni_chor_alembik_pomocnicy.md
│   ├── M7_trofea_haki_rzadcy.md
│   ├── M8_koperty_karty_reka.md
│   ├── M9_lata_kajdany_final_kregi.md
│   ├── M10_drzewko_maszyny.md
│   ├── M11_postacie.md
│   ├── M12_samouczek_menu_szlif.md
│   ├── M13_balans_i_symulator.md
│   └── M14_steam.md
├── zrodla/                    ← oryginalne dokumenty, z których powstała paczka (tylko do wglądu; NIE są źródłem prawdy)
│   ├── 01_koncept_v2.md, 02_maszyny_v3_pulapki.md, 03_postacie.md, 04_kolejka_ofiar_automatyzacja.md
│   ├── Krew_i_Dusze.md, Koperty.md, Lata.md, Schematy.md, Perki_Drzewo_Blizn.md, Piwnica_v4.md, Drzewko_Maszyny_HD.md
│   └── Analityk_plan.md, Agenci.md, Start_i_plan_M.md (stara paczka startowa 23.10)
├── agenci/                    ← ZESPOL.md (role, własność plików, kontrakty), INSTALACJA.md, „Analityk – plan.md”
├── research/                  ← raporty Badacza (INDEKS.md; sprzed 31.10 dotyczą starego konceptu)
├── balans/                    ← LOG.md i raporty Analityka (powstają od M13; poprzednie w archiwum)
├── briefy/                    ← briefy Kustosza na kamienie (powstają w repo)
└── archiwum/stary_koncept_2026-10/   ← stary koncept (pułapki, 640×360, Ruletka, zakłady) + stary STAN/KOLEJKA/DECYZJE/briefy/mechaniki/perki/grafika/balans/`design/`; NIEAKTUALNE
```

---

## 2. Gra w jednym akapicie

Inkrementalna gra 2D w pixel arcie Full HD (Godot 4, Steam, PEGI 18, suwak krwi). Żyjesz na Klepsydrze: piasek spada, jest czasem i walutą, stoi przy decyzjach. Przez Zsyp spadają falami Potępieni; kładziesz ich na Maszynach (Wyrok → Krew, Pokuta → Dusze, Próba → los ×2). Krew kupuje „teraz” (Koperty, boosty, czas), Dusze „później” (Chór, pomocnicy, Okup). Ocaleni idą do Chóru, Alembiku albo zostają pomocnikami (Kat / Spowiednik), Trofea wiszą na Hakach albo płoną w Piecu. Schematy kupujesz na Stole kreślarskim za cele albo z oferty demona. W każdym życiu od zera zbierasz Lata – demon zakłada Kajdany przy 25/50/75/90%, przy 100% zabiera 10% i zakłada Ostatnie Kajdany, drugie 100% w tym samym życiu kończy grę. Po śmierci Blizny kupują perki na zawsze na Drzewie Blizn, a kolejne życia grasz innymi postaciami. Pełna wersja: `KONCEPT.md`.

---

## 3. Jak zacząć (dla sesji Claude Code w repo gry)

1. **Kopia paczki do `docs/` jest już zrobiona** (pivot 31.10.2026, gałąź `pivot-dokumentacja`). `STAN.md`, `KOLEJKA.md`, `SETUP.md` i `DECYZJE.md` (z sekcją „Propozycje”) są założone. Stary koncept: `archiwum/stary_koncept_2026-10/`, stary kod: gałąź git `archiwum/stary-koncept`.
2. Przeczytaj w tej kolejności: `README.md` → `DECYZJE.md` → `KONCEPT.md` → `SLOWNIK.md` → `kamienie_milowe/00_przeglad.md` → `STAN.md`.
3. **Następny krok: M0 – szkielet projektu** (`kamienie_milowe/M0_szkielet_projektu.md`). Kod od zera, z odzyskiem pasujących elementów ze starej gałęzi (lista w `STAN.md`). W M0 powstają też pliki żywe, których jeszcze nie ma: `docs/mechaniki/API.md`, `docs/mechaniki/ARCHITEKTURA.md`, `data/stats.json`, `data/effects_catalog.json`, `data/assets.json`.
4. Polecenie startowe: „Przeczytaj docs/README.md, docs/DECYZJE.md i docs/kamienie_milowe/M0_szkielet_projektu.md. Wypisz pliki, które utworzysz, i poczekaj na akceptację.”
5. Po każdym kamieniu: F5 bez błędów, testy, **commit na gałęzi kamienia** (`m00-szkielet`…; merge do `main` po akceptacji autora – D34), `STAN.md`, **analityk** (regresja + rozszerzenie silnika), test z autorem po M2, M5, M8.

---

## 4. Kto za co odpowiada (skrót; definicje agentów są w repo)

| Agent | Odpowiada za | Nie robi | Pliki |
| --- | --- | --- | --- |
| kustosz | kontekst, `STAN`, `DECYZJE`, `KOLEJKA`, `SLOWNIK`, briefy, spójność dokumentów | kod, dane, grafika, decyzje za autora | `docs/` |
| mechanik | specyfikacje, GDScript, testy, rejestr statów, katalog efektów, `API.md`, `balance.json`, gotowość do symulacji | perki, wygląd | `scripts/` (bez `ui/`), `scenes/game/`, `tests/`, `data/stats.json`, `data/effects_catalog.json`, `data/balance.json` |
| projektant perków | perki, karty, Łaski, Pakty, węzły drzewka Maszyny, modyfikatory postaci, Kajdany – jako dane + teksty EN/PL | kod, zasady | `data/perks/`, `data/fate_cards/`, `data/pacts/`, `data/shackles/`, `data/machine_nodes/`, `docs/perki/` |
| grafik | ilustracje v3 (D175), UI pikselowe, Theme, ekrany, system designu, `assets.json` | logika | `art/`, `assets/`, `scenes/ui/`, `scripts/ui/`, `themes/`, `shaders/`, `data/assets.json`, `docs/grafika/` |
| animator | klatki, taśmy PNG, `SpriteFrames .tres`, sekcja Animacje w systemie designu | statyczne sprite’y (grafik) | `assets/anim/`, `art/anim_v3/`, `tools/art/anim_v3.py` (z Reżyserem) |
| recenzent | harness, granice domen, kontrakty, składnia Godota 4, brak liczb w kodzie, zgodność z systemem designu | edycje | – |
| analityk | symulacje całej gry na logice Godota bez ekranu, scenariusze, boty, regresja, raporty, rozwój silnika z każdym elementem | zmiany danych/kodu | `tools/sim/`, `sim/`, `docs/balans/` |
| badacz | research gier (roguelike + incremental + hazard) | – | `docs/research/` |
| promotor | screeny, klipy, okładki z nagrań | publikacja | `promo/` |

Kontrakty między domenami: `data/stats.json` (rejestr statów), `data/effects_catalog.json` (typy efektów `implemented`/`planned`), `docs/mechaniki/API.md` (sygnały, metody), `data/assets.json` (manifest grafik), `art/palette.json` = tokeny, system designu (wygląd), `SLOWNIK.md` (nazwy).

---

## 5. Co jest, a czego nie ma w tej paczce

**Jest:** kanon decyzji, koncept, balans, słownik, styl, 17 plików mechanik, 4 pliki perków, 7 plików grafiki + wszystkie grafiki z systemu designu, 16 plików kamieni milowych, źródła.

**Nie ma (powstaje w repo, od M0):** kodu gry (stary jest w gałęzi `archiwum/stary-koncept`), `API.md` / `ARCHITEKTURA.md`, rejestrów `stats.json` / `effects_catalog.json` / `assets.json`, docelowych grafik, dźwięków, strony Steam.

**Archiwum:** `archiwum/stary_koncept_2026-10/` (dokumenty starego konceptu) i gałąź git `archiwum/stary-koncept` (stary kod, commit `0437c18`) – nie implementować, odzysk tylko wg listy w `STAN.md`.

**Co jest nieaktualne i nie obowiązuje** (zostawione w `zrodla/` tylko do wglądu): Koncept v2 w częściach zastąpionych (patrz `DECYZJE.md` §3), paczka startowa z 23.10 (640×360, plan M0–M10 z pułapkami i zakładami), stary koncept z kartami kolekcjonerskimi (GDD, „Klatka Chaosu”), makiety Hazard i Zabić czy ocalić.

---

## 6. Linki

| Co | Link |
| --- | --- |
| System designu „Borrowed Time” (**źródło prawdy o wyglądzie, D56**; gdy gra/docs wyglądają inaczej – poprawiamy według systemu; liczby mechaniki w makietach muszą zgadzać się z `DECYZJE.md`) | https://claude.ai/artifact/DESBMqaefapz9UQQwYWv1K#readme |
| Koncept v2 (dokument, częściowo nieaktualny) | https://claude.ai/artifact/DNVMWWgxFbJ4tJsKes4DJv |
| Maszyny v3 | https://claude.ai/artifact/UaZuimU7FKqjU5Vk8GEX8N |
| Postacie | https://claude.ai/artifact/KLBuQTwvptT1JAwFNME8YF |
| Kolejka ofiar i automatyzacja (najnowszy) | https://claude.ai/artifact/QSAcntVGa7CDuAb4AiyjXh |
| Zaplecze i Lada Demona (makieta klikalna) | https://claude.ai/artifact/KkHNUmvTGGxDQAyhmDANSD |
| Maszyna HD – drzewko perków w grze (kanwa) | https://claude.ai/artifact/ArDYBmBNaBRB7pdiwVvFg1 |
| Ekrany postaci (makieta) | https://claude.ai/artifact/2BAN6n1XNSoTPf5viNX1g8 |
