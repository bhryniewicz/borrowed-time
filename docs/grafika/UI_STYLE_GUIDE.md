# UI STYLE GUIDE – interfejs jako architektura (SZKIC)

> **Paleta (D272):** wyłącznie 34 kolory z `docs/grafika/PALETA.md` (+ `bulb-glow`) – innych kolorów w projekcie nie ma.

> **Status: SZKIC – wymaga decyzji autora.** D271 przyjął biblię dla ilustracji świata; **UI zostaje na razie bez zmian** (`STYL_GRAFICZNY.md`: pixel art, 21 tokenów, płaskie ramki, bez gradientów, Silkscreen + Pixelify Sans). Ten plik opisuje, jak UI wyglądałoby po pełnym przyjęciu rozdziałów „User interface”, „Icons”, „Empty space” i „Visual hierarchy” z `BIBLIA.md`. Miejsca, gdzie szkic łamie obecny kanon, są oznaczone **⚠ zmiana kanonu**.

## 1. Idea

Interfejs to **architektura świata**, nie oprogramowanie. Gracz nie widzi okienek nad grą – widzi wyryte w kamieniu tablice, żelazne okucia i mechanizmy, które należą do piwnicy demona tak samo jak Maszyny.

- Nie: pływające okna, panele „aplikacji”, fantasy-RPG z ornamentem, błyszczące ramki.
- Tak: tablice w murze, kamienne nisze, żelazne listwy, wyryte litery, mechanizmy (zębatki, dźwignie, klepsydra) jako elementy sterujące.

## 2. Hierarchia (co gracz widzi najpierw)

1. Gra (Maszyny, ofiary, Zsyp)
2. Postacie
3. Ważne interakcje (decyzja przy Maszynie, Koperta, Kajdany)
4. Timer klepsydry
5. Zasoby (Krew, Dusze, Lata)
6. Reszta UI

Kontrast rośnie z ważnością: świat niski, elementy gry średni, krytyczne interakcje najwyższy. UI nie może być jaśniejsze ani bardziej szczegółowe niż to, co obsługuje.

## 3. Materiały UI

| Materiał | Użycie | Wygląd |
| --- | --- | --- |
| Kamień | panele, tablice, tło list, ekrany | duże płaszczyzny, 2–3 wartości `charcoal`/`cold_gray`, brzeg ścięty (fazka), żadnych pęknięć jako dekoracji |
| Żelazo | ramy, przyciski, okucia, paski | matowe, ciemne, wiek przez zmianę koloru (rdza `scab-dark`), nie przez rysy |
| Kość / pergamin | dymek demona, opisy, karty efektów | `bone`/`bone-shade`, brzeg nierówny, bez faktury |
| Ryt (wklęsłe litery) | nagłówki, liczby, etykiety | tekst „wyryty”: ciemny środek + jasna krawędź od dołu (1 px) |

**⚠ zmiana kanonu:** fazki i ryt to 2–3 wartości jednego koloru zamiast płaskiej ramki 1 px `void`. Nadal bez gradientów, bez rozmycia, bez zaokrągleń – głębię dają twarde, pikselowe stopnie wartości.

## 4. Komponenty

| Komponent | Dziś (`STYL_GRAFICZNY.md`) | Szkic |
| --- | --- | --- |
| Panel / okno | płaska ramka 4 px `ink`, twardy cień | kamienna tablica wpuszczona w mur: fazka 2 px jaśniejsza u góry-lewej, ciemniejsza u dołu-prawej; brak cienia „pod oknem” – tablica jest *w* ścianie |
| Przycisk | `PlaqueButton` (żelazna tabliczka, już blisko szkicu) | zostaje; stan wciśnięty = wpuszczenie o 2 px, stan aktywny = żar `candle` w szczelinach, nie podświetlenie całości |
| Pasek (`Meter`) | prostokąt z wypełnieniem | żłobek w kamieniu wypełniany materiałem (krew, piasek, dusza-zieleń) |
| Plakietka / tag | ramka 3 px | wyryty kartusz; rzadkość tylko kolorem materiału, nie blaskiem |
| Timer | Silkscreen 64 | bez zmian w kroju; tło = tarcza z kamienia w ramie klepsydry |
| Dymek demona | `bone` z ramką | pergamin przypięty żelazem; tekst `void` |
| Ikony UI | pikselowe, wielokolorowe; panel v5: ikony HD | **glify** (decyzja autora 08.12.2026 – rama panelu zostaje, zmieniają się ikony): jednokolorowe, mniej detalu, ryt w kamieniu; kolory z tokenów, sylwetka czytelna w 32 px; prompt w `BIBLIA_POSTACIE.md` „Prompt – ikony (glify)” |

## 5. Kolor i światło

- Paleta UI = 21 tokenów (`tokens.json`) – szkic jej **nie rozszerza**; fazki i ryty składa się z istniejących odcieni (`void-deep`, `iron-shadow`, `void`, `panel`, `ash-*`, `bone-shade`, `bone`).
- Akcent kolorem tylko z rolą w grze: `alarm` zagrożenie, `grace` łaska, `blood` Krew, `bulb-glow`/`candle` – aktywny element.
- Światło z góry-lewej, miękkie; żadnych blików na ramkach.

## 6. Typografia

Bez zmian (Silkscreen + Pixelify Sans, style `hd-*`). Zmiana tylko w traktowaniu: nagłówki i liczby jako **ryt** (ciemne litery z jasną krawędzią dolną 1 px) zamiast `bone` z twardym cieniem – **⚠ zmiana kanonu**, opcjonalna.

## 7. Pusta przestrzeń i układ

- Nie wypełniać każdego rogu; ciemność między panelami to część kompozycji.
- Jeden punkt skupienia na ekran – reszta UI cichsza.
- Panele przyklejone do architektury (krawędzie ekranu, filary, nisze), nie zawieszone na środku.
- Inspiracja Slotbound **tylko** w filozofii: czytelność, hierarchia, spokój, funkcjonalny układ. Żadnych kształtów, ozdób ani kompozycji stamtąd.

## 8. Czego nie robimy

Gradientów, rozmytych cieni, przezroczystych paneli, zaokrągleń, błysków, ornamentu gotyckiego dla ozdoby, ikon-ilustracji, nowych kolorów spoza tokenów bez decyzji autora.

## 7a. UI na malowanym tle (decyzja autora 08.12.2026)

UI musi dać się położyć na każde malowane tło – zasady w `BIBLIA_TLA.md` „Tło + pikselowe UI – zasada Slotbound”. Dla UI oznacza to: panele mają własne, nieprzezroczyste tło (kamień/żelazo w tokenach) i obrys `ink`; tekst i liczby są najjaśniejszymi pikselami ekranu; skala pikseli UI stała (2 px). Inspiracja Slotbound wyłącznie w zasadzie łączenia, nie w wyglądzie.

## 8a. Generowanie elementów UI (ComfyUI)

Autor (08.12.2026): pipeline ma generować także UI gry. Elementy UI (ramy paneli, tablice, przyciski, kartusze, żłobki pasków, okucia) maluje układ **`BT - UI`** w ComfyUI; kolory **wyłącznie z 21 tokenów** (opisane w prompcie, UI podlega limitowi tokenów), piksel 2, czarne tło. Potem element trafia do NinePatch/Theme u Grafika (rogi i krawędzie nie mogą się rozciągać – fazki stałej szerokości).

Prompt – UI:

```
pixel art game interface element, front orthographic view, flat, carved dark stone plaque set into a wall, heavy matte
iron frame with simple rivets, bevelled edges lit from top-left, two or three values per material, no ornament,
no gradients, no glow, no text, empty center, symmetrical, isolated on plain pure black background
```

Czego unikać – UI:

```
perspective, 3d render, glossy, shiny metal, gradient, glow, rounded corners, fantasy rpg ui, gold, gems, ornament,
filigree, text, letters, icons, modern software ui, floating window, drop shadow, blur
```

## 9. Co trzeba zdecydować, żeby szkic wszedł w życie

1. Fazki / ryt (2–3 wartości) zamiast płaskiej ramki 1 px `void` – **tak / nie**.
2. Ikony UI jako monochromatyczne symbole – **tak / nie / tylko ikony świata**.
3. Panele „w murze” bez cienia pod oknem – **tak / nie**.
4. Kolejność wdrożenia (proponowana): przyciski i panele Piwnicy → pasek boczny → okna modalne → pozostałe ekrany.
