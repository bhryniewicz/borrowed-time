# Katalog kontroli

Właściciel: Analityk. Proces dopisywania: skill `symulacja` → „Rozwój silnika razem z grą”.

Statusy: `czeka` (tylko w dokumentach / brak silnika) · `papier` (sprawdzane rachunkiem z danych) · `nie do zmierzenia` (gra nie wysyła potrzebnego zdarzenia – Q do Mechanika) · `aktywne` (silnik mierzy) · `nieaktualne` (zasady elementu się zmieniły – pierwszy pomiar od nowa).

Progi są robocze, do potwierdzenia razem z celami balansu (decyzja 12 planu – otwarta). Wersja startowa z planu (2026-10-28); nazwy „Maszyny/kryształy” odpowiadają obecnym pułapkom i częściom – sprawdzaj w `docs/SLOWNIK.md`.

| Element | Co sprawdzać | Jak (metryka / scenariusz) | Alarm, gdy | Status |
| --- | --- | --- | --- | --- |
| **Klepsydra** | Długość życia, czy życie się kończy | `dlugosc_zycia` na kolejnych życiach; dochód piasku vs odpływ | Poza celami `life_1/5/10_s`; dochód ≥ odpływ > 60 s | papier |
| **Każda pułapka (Maszyna)** | Czy jest kupowana i czy się opłaca | udział w zakupach zestrojonego bota, `przychod_na_gniazdo_min`, `czas_zwrotu` | Udział < 5% (martwa) albo zawsze pierwszy zakup | papier |
| **Rodziny (Wyrok, Próba, Ruletka, Pokuta)** | Czy żadna nie dominuje | macierz bot × postać, udział rodziny w wygranych | > 60% wygranych | czeka |
| **Kryształy (Kwarc, Granat, Onyks, Opal)** | Czy „na schemat albo do Maszyny” jest wyborem | wartość obu opcji u zestrojonego bota | jedna opcja > 80% | czeka |
| **Części** | Czy nie blokują gry | `czas_czekania_na_czesci` | bot czeka > 25% życia | papier |
| **Krew, Dusze, wymiana** | Czy style się różnią, czy wymiana ich nie zastępuje | `krew_dusze_ratio` na styl, udział wymienionych walut | run duszny wygrywa bez ocaleń | papier |
| **Waga Grzechu** | Czy strony mają znaczenie | `waga_grzechu_rozklad` na styl, wpływ na pokoje | wynik nie zależy od strony | czeka |
| **Próba** | Uczciwość i wartość decyzji | szansa w UI vs kod (10 000 rzutów – jest test GUT `test_trial_chance.gd`), „pomóc” vs „przeszkodzić” | różnica szansy > 1%; jedna decyzja zawsze lepsza | papier |
| **Ruletka, Gra z Demonem, Zakłady** | EV i ryzyko | `ev_hazardu`, rozrzut, `zycia_zakonczone_hazardem` | lepsza od bezpiecznej opcji w każdej konfiguracji; hazard kończy > 30% runów hazardzisty | papier |
| **Szczególni Potępieni, pomocnicy (Kat, Spowiednik)** | Zabić czy ocalić | wynik runu po każdej decyzji | jedna decyzja lepsza > 80% | papier |
| **Drzewo Schematów** | Tempo i osiągalność | życie/minuta otwarcia tier II/III, osiągalność legendarnego w kampanii | legendarny nieosiągalny; zawsze ta sama gałąź | papier |
| **Drzewo Blizn (perki)** | Krzywa progresji | koszty vs Blizny na życie, `zycia_bez_zakupu`, `skok_mocy`, życie otwarcia zbiegu gałęzi | > 2 życia bez zakupu; skok > 1,8× | papier |
| **Lata i finał (100 lat)** | Długość całej gry i ryzyko finału | życia do finału, odsetek wejść i wygranych, wpływ debuffów demona | cel 6–10 h gry (PLAN M9, ROBOCZE); reszta do ustalenia | papier |
| **Postacie** | Czy każda ma swój styl | macierz postać × bot | jedna najlepsza we wszystkim; postać bez swojego stylu | czeka |
| **Koperty i Karty Losu** | Rozkład i wartość | rozkład rzadkości vs wagi (jest test GUT `test_envelope_rarity.gd`), wartość Koperty na wydany piasek | rozkład odbiega od wag; jedna Koperta zawsze najlepsza | papier |
| **Pakty, Nastrój demona** | Siła wpływu | A/B z Paktem i bez, różny Nastrój | Pakt bez wpływu albo obowiązkowy | papier |
| **Pokój Ofiary, Klucze** | Czy kara/nagroda ma sens | A/B wejście vs brak wejścia | zawsze opłaca się / nigdy nie opłaca się wejść | papier |
| **Automatyzacja** | Czy nie gra za gracza za wcześnie | życie odblokowania, udział decyzji automatu | automat lepszy od optymalizatora | papier |
| **Poziomy trudności** | Czy trudność rośnie | ten sam bot na każdym poziomie | wyższy poziom nie jest trudniejszy | czeka |

## Historia zmian katalogu

- 2026-10-28 · wersja startowa z planu (faza 0). Dodane względem planu: Pokój Ofiary/Klucze (M8) i Automatyzacja (M6), bo są już w grze.
