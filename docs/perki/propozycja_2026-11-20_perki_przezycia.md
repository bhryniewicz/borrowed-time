# Propozycja 20.11.2026 – perki przeżycia (zastąpienie przedłużania życia w Drzewie Blizn)

Status: **propozycja do pomiaru Analityka, `data/perks` bez zmian** (autor zatwierdza po pomiarze). Wszystkie liczby ROBOCZE.
Źródło: P-101 (A, C), P-102; zlecenie autora 20.11 („grę musi się dać wygrać”, nie ma trwać mega krótko).

## 1. Diagnoza

Dziś przeżycie z Drzewa Blizn: start piasku (+30, +60), +3 s za 100 Krwi, jednorazowa „minuta” przy końcu piasku, +10 s za zbudowaną Maszynę, +5 s za śmierć w Próbie. **Żaden perk nie rusza tempa odpływu** (`sand_rate_mult`) ani silników stylów. Efekt: 8,5 → 14 min przy 31 perkach, górne 20 perków ≈ +1 min.

Słabe/martwe dla przeżycia (do zastąpienia): `borrowed_minute` (jednorazowe +1:00 w ostatniej sekundzie), `deep_reserve` (+60 s = +10%), `clockwork_heart` (+10 s za Maszynę, zużywa limit), `turned_glass` (+5 s za śmierć w Próbie – tylko 50/50), `prayer_bones` (+10 pkt przeżycia Prób – wzmacnia 50/50, które i tak wygrywa), `wax_seal` (flaga `black_first_safe`, prawie nic), `richer_damned` (wycena ×1,2 – ekonomia, nie czas), `ripe_sinners` (`wave_lead_hardened` +1), `open_door` (tempo fal ×0,85 – więcej ofiar bez przeżycia), `mercy_ledger` (tylko +10 pkt Ocalonego), `ash_hourglass` (+50 s przez całe życie).
Zostawione bez zmian: `sand_reserve` (+30), `slow_grains`, cała gałąź Maszyny/Kreślarz/Pomocnicy (poza zbiegami), Pakty (ich `requires` pozostają).

## 2. Zasady projektu

- **Niskie tiery słabe** (konto ≤ 8 perków nie wygrywa): T1–T2 nadal dają ≤ +10% życia; silne efekty dopiero w T3/T4 i zbiegach (tier 0), z łańcuchem `requires` 4–5 perków.
- **Przeżycie powiązane ze stylem:** krwawy żyje z zabójstw (piasek za zabójstwo, limit/min, Passa, Koryto), duszny z Okupu i Chóru. Tempo ogólne (×0,95 i ×0,90 = ×0,855) jest umiarkowane i **ma hamulec dla 50/50**: `deep_reserve` tnie łup z Prób ×0,85, a `prayer_bones`, `turned_glass` przestają dawać przeżycie Prób/piasek za śmierć w Próbie.
- Tylko staty z `stats.json` i efekty `implemented` (`stat_mod`). Limity statów respektowane: `kill_bonus_s` max 3, `kill_bonus_cap_s_per_min` max 30, `ransom_cap` max 0,40, `choir_join_sand_s` max 60 / `_uses` max 20, `sand_rate_mult` min 0,5. `trial_survive_cap` i `survivor_chance_cap` nietknięte.
- Id zostają (układ gałęzi, `requires`, ikony i klucze `PERK_*` się nie zmieniają); zmieniają się nazwy i efekty. Rename id na zgodne z nazwą – opcjonalnie później (Kustosz + Grafik), niepotrzebne do pomiaru.

## 3. Tabela: stary → nowy

Cena = `base_cost` (ROBOCZE; podniesione tam, gdzie perk stał się znacznie mocniejszy). „Teraz” = wariant z istniejącymi statami (plik `.overrides.json`); „po statach” = pełny wariant (plik `.po_statach.overrides.json`, wymaga nowych statów z §5).

| id (zostaje) | stary efekt | nowa nazwa EN / PL | gałąź · tier | cena (stara→nowa) | nowy efekt (teraz) | styl | uzasadnienie |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `borrowed_minute` | jednorazowe +1:00 | Slow Tide / Wolny Odpływ | hourglass · III | 16→20 | `sand_rate_mult` ×0,95 | ogólny | pierwsza dźwignia tempa; słaba sama (+5% życia) |
| `deep_reserve` | start +60 s | Deep Glass / Głęboka Klepsydra | hourglass · IV | 24→30 | `start_sand` +90, `sand_rate_mult` ×0,90, `trial_loot_mult` ×0,85 | ogólny + hamulec 50/50 | szczyt gałęzi: razem z Slow Tide ×0,855 odpływu (+17%) i +2:30 startu; −15% łupu z Prób zabiera 50/50 część zysku (F9: liczby widoczne w opisie) |
| `ripe_sinners` | `wave_lead_hardened` +1 | Red Tide / Czerwony Przypływ | victims · II | 14 | `kill_bonus_s` +1 (→2 s) | krwawy | niski tier, słaby (limit 15/min nadal tnie) |
| `richer_damned` | wycena zamaskowanych ×1,2 | The Trough / Koryto | victims · III | 16 | teraz: `blood_to_sand_s` +3; po statach: `trough_enabled` +1 i `blood_to_sand_s` +2 | krwawy | otwiera silnik Koryta (P-100) dopiero w Drzewie – konto nowe go nie ma (P-101 A) |
| `open_door` | tempo fal ×0,85, waga Skruszonych ×2 | Floodgate / Śluza | victims · IV | 24→30 | `kill_bonus_cap_s_per_min` +10 (→25), `streak_window_s` +2 (→10); po statach także `trough_time_stop_mult` ×1,5 | krwawy | podnosi sufit piasku za zabójstwa; dłuższa Passa = Koryto napełnia się szybciej |
| `clockwork_heart` | +10 s za Maszynę | Gore Clock / Krwawy Zegar | junction (Klepsydra+Maszyny) | 28→35 | `kill_bonus_s` +1 (→3, max statu), `kill_bonus_cap_s_per_min` +5 (→30, max statu) | krwawy | zbieg doprowadza kill-sand do sufitu: do 30 s/min zwrotu |
| `ash_hourglass` | +10 s × 5 | Ash Hourglass / Klepsydra z Popiołu | victims · III (bok) | 16→20 | `trophy_burn_bonus_sand_s` +15, `_uses` +8 (do 2:00, poza limitem C3) | krwawy (Trofea) | drugi, niezależny od limitu zabójstw dopływ krwawego |
| `prayer_bones` | +10 pkt przeżycia Próby | Ransom Bell / Dzwon Okupu | junction (Pomocnicy+Hazard) | 28→35 | `ransom_cap` +0,10 (0,15→0,25); po statach także `ransom_price_mult` ×0,8 | duszny | usuwa wzmocnienie 50/50, daje Okup; „tańsze stopnie” wymaga nowego statu |
| `wax_seal` | pierwsza Czarna Koperta bez klątwy | Choir Network / Sieć Chóru | gamble · IV | 24→30 | `ransom_cap` +0,10 (→0,35), `choir_income_mult` ×1,15; po statach także `choir_network_pct` +0,05 | duszny | dochód Chóru rośnie z liczbą głów (P-099 D1 b) |
| `mercy_ledger` | +10 pkt Ocalonego | Mercy Ledger / Księga Łaski | junction (Ofiary+Pomocnicy) | 28→35 | `survivor_chance_add` +10, `choir_join_sand_s` +15, `choir_join_sand_uses` +10 | duszny | każdy Ocalony wchodzący do Chóru = +15 s (10×) |
| `turned_glass` | +5 s za śmierć w Próbie | Last Hymn / Ostatni Hymn | junction (Hazard+Klepsydra) | 28→35 | `choir_join_sand_s` +20, `choir_join_sand_uses` +10 | duszny | razem z Księgą Łaski 35 s × 20 = 11:40 piasku; hamuje 50/50 (traci piasek za śmierć w Próbie) |

Wynik łączny pełnego drzewa (przed sumą z drzewkiem Maszyny, wszystko ≤ maksima statów): start 720 s, odpływ ×0,855; krwawy: `kill_bonus_s` 3, limit 30 s/min, Passa 10 s, 5 wlewów popiołu; duszny: Okup do 0,35 (z drzewkiem do 0,40), Hymn Chóru 35 s × 20.

## 4. Szacunek (hipoteza do sprawdzenia, nie wynik symulacji)

- Krwawy: odpływ 60 × 0,855 ≈ 51 s/min − zwrot do 30 s/min ⇒ ~21 s/min netto; start 720 s ⇒ ~30–38 min (+ Koryto po statach).
- Duszny: odpływ ×0,855 × 0,65 (Okup 0,35) ≈ ×0,56; start 720 + Hymn do 700 s ⇒ ~40–50 min (+ sieć Chóru).
- 50/50: dostaje ×0,855 odpływu, ale traci łup z Prób −15%, +10 pkt przeżycia, piasek za śmierć w Próbie; nadal może kupować Okup (ransom_cap jest globalny) – **do zmierzenia**; jeśli wygrywa częściej niż najlepszy styl, hamulec: Okup/Chór tylko przy Pokucie (prośba o `where`) albo `ransom_cap` +0,05 zamiast +0,10.
- **Uwaga o Latach:** wygrana to ~110 Lat; krwawy/duszny dziś 1,4–2,2 Lat/min, czyli ~35–45 min życia to 50–100 Lat. Samo wydłużenie nie wystarczy – Analityk niech sprawdzi Lata/min; rezerwa: perk T4 z `years_time_mult` ×1,15 (stat istnieje, max 2,0) albo zmiana balansu Lat. Nie dodaję go bez pomiaru.
- Konto ≤ 8 perków: najgłębszy łańcuch to 4 hourglass (do `deep_reserve`) lub ripe→richer→open_door (+ `longer_queue`) – efekt ≤ +40% życia, bez silnika Koryta/Okupu; 0 wygranych oczekiwane.

Kolejność do pomiaru Analityka: (1) overrides „teraz”, konta 0 / 8 / 16 / 24 / 31 perków × 3 style; (2) po dodaniu statów – wariant „po statach”; (3) sweep: `ransom_cap` +0,05/+0,10, `kill_bonus_cap` +5/+10, hamulec `trial_loot_mult` 0,85/0,75.

## 5. Prośby do Mechanika (nowe staty; wpis `planned` w `stats.json` + odczyt)

Koryto i sieć Chóru dziś mają tylko klucze `balance.json` (`trough.*`, `survivors.choir_network_pct`) i **nie mają statów**, więc perk ich nie ruszy:

1. `trough_enabled` – flaga 0/1, `balance: trough.enabled` (perk włącza Koryto; konto nowe = wyłączone).
2. `trough_time_stop_mult` – mult 1,0–2,0, mnoży `trough.time_stop_s[poziom]`.
3. `choir_network_pct` – add 0–0,20, `balance: survivors.choir_network_pct`.
4. `ransom_price_mult` – mult 0,5–1,0 na `counter.ransom_prices` (opcjonalnie; bez niego Dzwon Okupu zostaje przy `ransom_cap`).
5. Opcjonalnie: odczyt `kill_bonus_s` z kontekstem `where {family: verdict}`, żeby piasek za zabójstwo nie wzmacniał 50/50 (obecnie `Hourglass` czyta stat bez ctx).
6. Opcjonalnie: `trough_cap_mult` (mult 0,6–1,0) na `trough.levels` – szybsze napełnianie dla wyższych perków.

## 6. Teksty (EN / PL) – do wpisania do `locale/strings.csv` po zatwierdzeniu

Klucze bez zmian (id się nie zmienia). `{…}` wg obecnej konwencji; liczby z danych (F11).

| klucz | EN | PL |
| --- | --- | --- |
| `PERK_BORROWED_MINUTE_NAME` | SLOW TIDE | WOLNY ODPŁYW |
| `PERK_BORROWED_MINUTE_DESC` | Sand runs out {pct}% slower. | Piasek ucieka o {pct}% wolniej. |
| `PERK_DEEP_RESERVE_NAME` | DEEP GLASS | GŁĘBOKA KLEPSYDRA |
| `PERK_DEEP_RESERVE_DESC` | Start with +{s} sand, sand runs out {pct}% slower, but Trial loot is {loot}% smaller. | Start z +{s} piasku, piasek ucieka o {pct}% wolniej, ale łup z Prób jest o {loot}% mniejszy. |
| `PERK_RIPE_SINNERS_NAME` | RED TIDE | CZERWONY PRZYPŁYW |
| `PERK_RIPE_SINNERS_DESC` | Every kill gives +{s} s more sand (within the kill limit). | Każde zabójstwo daje o {s} s więcej piasku (w limicie zabójstw). |
| `PERK_RICHER_DAMNED_NAME` | THE TROUGH | KORYTO |
| `PERK_RICHER_DAMNED_DESC` | Unlocks the Trough: kills fill it and a full Trough stops the sand; every 100 Blood adds {s} s more. | Odblokowuje Koryto: zabójstwa je napełniają, pełne zatrzymuje piasek; co 100 Krwi dokłada o {s} s więcej. |
| `PERK_OPEN_DOOR_NAME` | FLOODGATE | ŚLUZA |
| `PERK_OPEN_DOOR_DESC` | Kill sand limit +{cap} s per minute, Streak window +{w} s, the Trough stops sand {pct}% longer. | Limit piasku za zabójstwa +{cap} s na minutę, okno Passy +{w} s, Koryto zatrzymuje piasek o {pct}% dłużej. |
| `PERK_CLOCKWORK_HEART_NAME` | GORE CLOCK | KRWAWY ZEGAR |
| `PERK_CLOCKWORK_HEART_DESC` | Every kill gives +{s} s more sand and the kill limit rises by {cap} s per minute. | Każde zabójstwo daje o {s} s więcej piasku, a limit zabójstw rośnie o {cap} s na minutę. |
| `PERK_ASH_HOURGLASS_DESC` | Each Trophy burned in the Furnace pours {s} of sand back into the glass, up to {n} times per life. | (bez zmian – zmienia się tylko liczba) |
| `PERK_PRAYER_BONES_NAME` | RANSOM BELL | DZWON OKUPU |
| `PERK_PRAYER_BONES_DESC` | Ransom can slow the sand by {pts} more points; Ransom steps cost {pct}% less. | Okup może spowolnić piasek o {pts} pkt więcej; stopnie Okupu są o {pct}% tańsze. |
| `PERK_WAX_SEAL_NAME` | CHOIR NETWORK | SIEĆ CHÓRU |
| `PERK_WAX_SEAL_DESC` | Ransom limit +{pts} points, Choir income +{inc}%, and every Choir member adds {net}% more. | Limit Okupu +{pts} pkt, dochód Chóru +{inc}%, a każda głowa w Chórze dodaje {net}% więcej. |
| `PERK_MERCY_LEDGER_DESC` | +{pts} pts chance for a Survivor; each Survivor joining the Choir gives {s} s of sand, {n} times per life. | +{pts} pkt szansy na Ocalonego; każdy Ocalony wchodzący do Chóru daje {s} s piasku, {n} razy na życie. |
| `PERK_TURNED_GLASS_NAME` | LAST HYMN | OSTATNI HYMN |
| `PERK_TURNED_GLASS_DESC` | Each Survivor joining the Choir gives {s} s more sand, {n} more times per life. | Każdy Ocalony wchodzący do Chóru daje o {s} s więcej piasku, jeszcze {n} razy na życie. |

Ikony: bez zmian (`icon_perk_<id>`); ikony starych nazw nie pasują do nowych tematów (np. `clockwork_heart`) – do rozważenia później, nie blokuje.
Kustosz: `docs/perki/01_drzewo_blizn.md` (§2–§3, §8) i opisy w `SLOWNIK.md` zaktualizować dopiero po zatwierdzeniu.

## 7. Otwarte pytania

1. Czy autor akceptuje pozbawienie 50/50 wzmocnień (`prayer_bones`, `turned_glass`) – zmniejsza jego dominację, ale zmienia jego styl?
2. Czy zmiana nazw przy zachowanych id jest ok (kosztem: id nie odpowiada nazwie), czy zrobić prawdziwe nowe id przy wdrożeniu?
3. Czy Okup i Chór mogą być globalne (też dla 50/50), czy wymagać hamulca (Pokuta-tylko)?
4. Lata: czy wygrana ma wymagać więcej Lat/min dla krwawego (inaczej 30–45 min życia nie wystarczy na ~110 Lat)?
5. Ceny: podniesione z 24–28 do 30–35 – całe drzewo ~2 700 → ok. +85 Blizn; Analityk przeliczy tempo kupowania.

## 8. Co dalej

Analityk: pomiar wg §4; Mechanik: staty z §5; po zatwierdzeniu autora – wpis do `data/perks/*.tres`, `strings.csv`, harness `dane`.
