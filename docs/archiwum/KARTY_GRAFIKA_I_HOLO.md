# Karty – warstwa graficzna i hologramy (instrukcja dla LLM)

Ten dokument mówi Claude Code **jak wyglądają karty** i **gdzie dodać hologramy**, bez ruszania grafiki, która już jest w projekcie. Logika kart (poziomy, szanse, Unikat) jest w `docs/KARTY_I_RZADKOSC.md`.

**Źródło prawdy o wyglądzie kart:** płótno Claude Design „Klatka Chaosu – system kart”. Jego render jest w `design/system_kart/*.png`, a kod źródłowy w `design/system_kart/zrodlo/`. Zanim zaczniesz, obejrzyj obrazki PNG.

---

## 0. Twarde zasady (nie łam ich)

1. **Nie zmieniaj istniejącej warstwy graficznej.** Nie przerysowuj, nie przekolorowuj, nie skaluj, nie podmieniaj i nie przesuwaj istniejących sprite'ów, tekstur, ramek, scen, motywów (Theme) ani układu kart. Nie zmieniaj plików w `assets/` poza dodaniem nowych.
2. **Hologramy dodajesz wyłącznie jako dodatkową warstwę:** materiał z shaderem (`ShaderMaterial`) na istniejącym węźle albo nowy węzeł-nakładka nad oknem grafiki karty. Bez wypalania efektu w tekstury.
3. **Folia tylko tam, gdzie mówi tabela w sekcji 2.** Karty bez folii (wersje 1–3, błąd druku) zostają dokładnie takie, jak są.
4. Jeśli istniejąca grafika różni się od koncepcji (kolor, rozmiar, układ), **zostaw istniejącą** i wypisz różnicę w podsumowaniu zamiast ją „poprawiać”.
5. Jeśli czegoś nie da się dodać bez zmiany istniejącej grafiki, **zatrzymaj się i zapytaj**.
6. Po pracy `git diff` może pokazywać tylko: nowe shadery, nowe materiały `.tres`, nowe/zmienione skrypty i podpięcie materiałów w scenach. Żadnych zmian w plikach `.png`.

## 1. Budowa karty (z koncepcji)

Kolejność warstw od spodu – używaj jej, żeby wiedzieć, na który węzeł nałożyć efekt, a nie żeby przebudowywać istniejącą kartę:

| Warstwa | Co to | Uwagi |
| --- | --- | --- |
| Ramka | obwódka 4 px w kolorze poziomu | poziom 7: animowana tęcza; Unikat: animowany złoty połysk |
| Narożniki | złote kwadraty w rogach | tylko poziom 5 i 6 |
| Tło karty | `#262435` (Unikat `#0e0d14`) | |
| Nagłówek | `#numer` po lewej, nazwa poziomu po prawej w kolorze poziomu | |
| **Okno grafiki** | tło + promienie/paski + postać + napisy | **tu (i tylko tu) idzie folia** |
| Podpis | nazwa karty, pod nią linia „kategoria · wersja” w kolorze poziomu | |
| Stopka | romb + kwadraciki (liczba = poziom, Unikat 8), po prawej „cena · PK” | |

Paleta koncepcji: tło gry `#14131c`, panele `#1c1b27`, karta `#262435`, kontur/cień `#17151f`, tekst `#f1ead8`, tekst drugorzędny `#8d8aa0`, złoto `#f4c24c` / `#b88a2c` / `#fff1b8`.

## 2. Gdzie są hologramy – mapa dla shadera

Używaj istniejącego `shaders/holo_card.gdshader` (parametr `foil_type`: 0 = HOLO, 1 = CHROME, 2 = GOLD) na **oknie grafiki** karty i `shaders/card_frame_anim.gdshader` na **ramce** tam, gdzie ramka jest animowana.

| Karta | Folia w oknie grafiki | Ustawienia `holo_card` | Ramka |
| --- | --- | --- | --- |
| Wersja 1 – Pospolita | **brak** | – | statyczna `#9aa0a6` |
| Wersja 2 – Niepospolita | **brak** | – | statyczna `#5cc46a` |
| Wersja 3 – Rzadka | **brak** | – | statyczna `#4a8fe7` |
| Wersja 4 – Epicka | HOLO | `foil_type=0`, `strength=0.45`, `band_scale=2.0`, `speed=0.25` | statyczna `#a45ee5` |
| Wersja 5 – Legendarna | GOLD | `foil_type=2`, `strength=0.6`, `band_scale=2.0`, `speed=0.25` | statyczna `#f29e38` + złote narożniki |
| 6 – Mityczna (Moment, Event) | CHROME | `foil_type=1`, `strength=0.55`, `band_scale=2.0`, `speed=0.25` | statyczna `#ff5d8f` + złote narożniki |
| 7 – Ikoniczna (Legenda, Starcie) | HOLO mocne | `foil_type=0`, `strength=0.7`, `band_scale=2.5`, `speed=0.25` | **animowana tęcza**: `card_frame_anim`, `mode=0`, `speed=0.333` |
| Unikat (x/10) | GOLD | `foil_type=2`, `strength=0.6`, `band_scale=2.0`, `speed=0.25` | **animowany złoty połysk**: `card_frame_anim`, `mode=1`, `speed=0.333` |

Warianty egzemplarza (nakładają się na powyższe):

| Wariant | Folia |
| --- | --- |
| Refraktor kolorowy (wersje 1–3) | CHROME w oknie grafiki: `foil_type=1`, `strength=0.55` (wyjątek od „wersje 1–3 bez folii”) |
| Autograf (tylko wersja 5) | bez dodatkowej folii – zostaje GOLD wersji 5; podpis to osobna warstwa nad postacią |
| Błąd druku (karty 1–7) | **żadnej dodatkowej folii** – karta zachowuje folię swojego poziomu (np. błąd druku wersji 2 nie ma folii, wersji 4 ma HOLO); błąd widać po przesuniętej grafice i pasku, nie po połysku |

Zasady wspólne:

- Folia obejmuje **tylko okno grafiki** (tło, promienie, postać, duże napisy, tabliczkę Unikatu). Nie obejmuje nagłówka, podpisu ani stopki. Najprościej: materiał na węźle okna grafiki albo `foil_mask` przycięta do okna.
- Ramki statyczne (poziomy 1–6) **nie dostają shadera**.
- Pochylenie od myszy (`scripts/holo_card.gd`) włączaj na kartach z folią; na kartach bez folii skrypt ustawia `foil = NONE` albo nie jest podpięty.
- Każda karta musi mieć własną kopię materiału (skrypt robi to w `_ready()`); nie edytuj materiału współdzielonego.
- Animacje wyłącza globalne ustawienie „ogranicz ruch” (opcja dostępności): wtedy `speed = 0`, folia reaguje tylko na mysz.

## 3. Grafika okna dla wersji i kart specjalnych (z koncepcji)

Tylko jako odniesienie – jeśli taka grafika już istnieje w projekcie, nie zmieniaj jej.

| Karta | Tło okna | Postać | Dodatki |
| --- | --- | --- | --- |
| Wersja 1 | gładkie `#3a3850` | poza spoczynkowa | – |
| Wersja 2 | kolor zawodnika | spoczynkowa | dolny pasek `#17151f` z ksywką w kolorze poziomu |
| Wersja 3 | kolor zawodnika + pionowe paski prędkości | cios | – |
| Wersja 4 | tęczowy gradient | cios | folia HOLO |
| Wersja 5 | `#a85e1a` + promienie `#f29e38` | poza zwycięzcy z pasem | folia GOLD; 10% autograf |
| 061 Nokaut Roku | `#2a2838` | zwyciężczyni + leżący rywal | napis „K.O.” |
| 062 Debiut Roku | pomarańczowe promienie | spoczynkowa | napis „DEBIUT” |
| 063–064 Gala | kolor miasta | spoczynkowa | napis z nazwą miasta |
| 065 Legenda | brązowe promienie, postać w sepii | zwycięzca | – |
| 066–067 Starcie | ciemne promienie | dwie postacie twarzą w twarz | napis „VS” |
| 000 Unikat | `#0e0d14` + ciemnozłote promienie | pas mistrzowski | tabliczka „07/10” w prawym dolnym rogu |

Mapy pikseli postaci i pasa (siatki znaków + palety 12 zawodników) są w `design/system_kart/zrodlo/strona_systemu_kart.html` w stałych `BASE`, `WIN_L`, `BELT` i `F`. Jeśli trzeba wygenerować brakujące sprite'y, użyj dokładnie tych danych – nie projektuj nowych postaci.

## 4. Kryteria akceptacji

- [ ] Karty wersji 1–3 bez wariantu wyglądają identycznie jak przed zmianą (porównaj zrzut ekranu przed i po).
- [ ] Wersja 4 ma tęczową folię, wersja 5 i Unikat złotą, poziom 6 i Refraktor chromową, poziom 7 mocną tęczową – tylko w oknie grafiki.
- [ ] Ramka poziomu 7 przelewa się tęczą w pętli ok. 3 s; ramka Unikatu ma przesuwający się złoty pas; pozostałe ramki są statyczne.
- [ ] Folia przesuwa się, gdy mysz rusza się nad kartą; dwie karty obok siebie nie dzielą pochylenia.
- [ ] `git diff --stat` nie zawiera zmian w plikach `.png` ani w istniejących teksturach.
- [ ] Wygląd zgadza się z `design/system_kart/02_wersje_zawodnika.png`, `04_karty_specjalne.png` i `05_unikat.png`.

## 5. Polecenie dla Claude Code (przykład)

> Przeczytaj CLAUDE.md, docs/KARTY_GRAFIKA_I_HOLO.md i obejrzyj obrazy w design/system_kart/. Dodaj hologramy do kart zgodnie z sekcją 2, używając shaders/holo_card.gdshader i shaders/card_frame_anim.gdshader. Nie zmieniaj istniejących grafik, scen ani układu kart – tylko dodaj materiały i podepnij skrypt. Najpierw pokaż mi listę węzłów, na które nałożysz materiały, i poczekaj na akceptację.
