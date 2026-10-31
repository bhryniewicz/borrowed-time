---
name: materialy-promo
description: "Jak robić materiały promocyjne gry o demonie czasu - wybór momentów z nagrań, klipy pionowe (TikTok, Reels, Shorts) i poziome (YouTube, Steam), okładki i plansze końcowe narzędziem tools/promo/promo.py, zasady haczyka, natywne 1920×1080 i kadrowanie pionu, krew w promo, opisy i hashtagi, jeden folder na klip w promo/clips (pion + poziom + okładki + opis), sprzątanie, bez publikacji. Używaj przy każdej pracy nad filmikami, screenami i opisami do social mediów."
---

# Materiały promocyjne

## Cel

Każdy materiał ma jeden cel: **żeby ktoś zapamiętał grę i wszedł w link** (teraz YouTube, później strona na Steamie i wishlist). Nie pokazujemy całej gry – pokazujemy **jedną chwilę**: haczyk w pierwszej sekundzie, wynik na końcu, 7–20 sekund. Wołany po M2, M5, M8, M12 (ok. 15 s nagrania) i w M14 (trailer 30–60 s, 5–10 zrzutów 1920×1080 na Steam).

## Gdzie co leży

| Ścieżka | Co |
| --- | --- |
| `promo/config.json` | link (`link.url`), nazwa gry, CTA planszy końcowej, hashtagi, krew w promo, czcionka, ścieżka Godota |
| `promo/raw/` | surowe nagrania (+ opcjonalnie `<nazwa>.events.jsonl`) – **usuwane przez `clean`**, gdy klip z nich jest gotowy |
| `promo/moments/`, `promo/shots/<nagranie>/` | pliki robocze (ranking momentów, klatki + `sheet.png`) – **usuwane przez `clean`** |
| `promo/clips/<data>_<slug>/` | **jeden klip = jeden folder**: `<slug>_vertical.mp4`, `<slug>_wide.mp4`, `<slug>_cover_vertical.png`, `<slug>_cover_wide.png`, `opis.md`, `meta.json`. Nic więcej. |
| `promo/POMYSLY.md` | lista pomysłów (Twoja) |
| `promo/DZIENNIK.md` | wyniki po publikacji (wpisuje autor; Ty z nich wyciągasz wnioski) |

## Narzędzie

```
python3 tools/promo/promo.py init                                     # raz: struktura promo/ i config
python3 tools/promo/promo.py capture --scene res://… --seconds 15 --name x   # nagranie z Godota (Movie Maker)
python3 tools/promo/promo.py probe   promo/raw/x.mp4                  # rozdzielczość, czy pixel-perfect
python3 tools/promo/promo.py moments promo/raw/x.mp4 --len 7 --top 6  # najlepsze okna (ruch + zdarzenia gry)
python3 tools/promo/promo.py shots   promo/raw/x.mp4                  # klatki z momentów + sheet.png
python3 tools/promo/promo.py clip    promo/raw/x.mp4 --slug zsyp-0-03 --start 3 --end 10 --cover-at 7.2 --hook "0:03 LEFT" --idea "…"
python3 tools/promo/promo.py list                                     # klipy i ile TODO w opisach
python3 tools/promo/promo.py check                                    # kompletność klipów
python3 tools/promo/promo.py clean [--dry-run]                        # usuwa wszystko poza folderami klipów (też nagranie źródłowe)
```

Napisy (haczyk, plansza końcowa) wymagają ffmpeg z filtrem `drawtext`: na macOS `ffmpeg-full` (`/opt/homebrew/opt/ffmpeg-full/bin`) – narzędzie samo go wybiera, bez obejść.

`clip` zawsze robi 2 wersje: `vertical` 1080×1920 (TikTok, Reels, Shorts; kadr 1080 px szerokości z natywnego nagrania, bez skalowania całości) i `wide` 1920×1080 (YouTube, Steam; cały kadr 1:1), każdą z okładką z klatki `--cover-at` (domyślnie 60% klipu). Ponowne `clip` z tym samym `--slug` nadpisuje filmy i okładki w tym samym folderze, `opis.md` zostaje.
Kadr w pionie: wycinek 1080 px szerokości z nagrania 1920×1080 (1:1, bez interpolacji), `--focus-x 0…1` przesuwa go w poziomie (0 = lewa krawędź, 1 = prawa); przesunięcie wyrównuj do wielokrotności 3 (siatka świata ×3). Rozstaw: wycinek u góry, haczyk nad nim, pod nim `void`.

**Źródło:** nagranie musi mieć **natywne 1920×1080** (gra jest Full HD, nie skalowana z 640×360; świat rysowany na siatce 640×360 ×3, Maszyny/postacie/karty ×2). `probe` sprawdza rozdzielczość; inna (okno, rozciągnięcie, 4K) → poproś autora o nowe nagranie, nie ratuj.

> **Uwaga dla Reżysera:** obecny `tools/promo/promo.py` zakłada 640×360 (`BASE_W/BASE_H`, schodzi do 640×360 i skaluje ×3, `layout()` kadruje 540×360/360×360 w jednostkach bazowych, `probe` ocenia „pixel-perfect” względem 640×360). Dla natywnego 1920×1080 wymaga zmiany: `wide` = bez skalowania, pion = crop 1080×1080 (lub 1080×H) 1:1, `probe` = ma być dokładnie 1920×1080, `shots` bez przeskalowania. Do czasu zmiany (za zgodą autora) obejście: nie używaj trybu pionowego na nagraniach 1920×1080 bez sprawdzenia klatek.

## Proces

1. `promo.py check` i `list` – co jest niedokończone. `promo/POMYSLY.md` i `promo/DZIENNIK.md` – co planowano i co zadziałało.
2. Nowe nagranie w `promo/raw/` → `probe` → `moments` → `shots` → **obejrzyj `sheet.png` narzędziem Read**. Wybierz 1–3 chwile, które da się opisać jednym zdaniem.
3. Dla każdej chwili: `clip --slug … --cover-at <szczyt akcji>`. **Obejrzyj obie okładki i 2–3 klatki klipu** (`ffmpeg -ss <t> -i klip.mp4 -frames:v 1 <scratchpad>/k.png` → Read; klatki do podglądu nigdy w `promo/`): czy haczyk jest czytelny, czy akcja nie wypada poza kadr, czy plansza końcowa ma dobry tekst. Źle → popraw parametry i powtórz `clip` z tym samym `--slug`.
4. Uzupełnij wszystkie `TODO` w `opis.md` (opisy per platforma, tytuł Shorts, „dlaczego zadziała”). Hook przy końcu pracy nie wypuści Cię z klipem pełnym TODO.
5. `clean` – usuwa `moments/`, `shots/`, luźne pliki, `.import` i nagranie źródłowe gotowych klipów. Hook Stop robi to też sam po udanym `check`.
6. Raport dla autora.

## Haczyk i budowa klipu

- **Pierwsza sekunda decyduje.** Klip zaczyna się w środku napięcia, nie od menu. Dobry haczyk to pytanie albo stawka w liczbach: `0:03 LEFT`, `KILL OR SPARE?`, `1 IN 6`, `HE STOLE. 4 SECONDS.`.
- Napis na ekranie: wielkie litery, maks. 5–6 słów, po angielsku (zasięg); polski w opisie lub w wersji PL.
- Rytm: haczyk (0–1 s) → napięcie (1–5 s) → wynik (uderzenie, wygrana, śmierć klepsydry) → 0,5 s przytrzymania → plansza końcowa. Moment z `events` ustaw w ~60% klipu (narzędzie robi to samo w `moments`).
- Pętla: klipy, których koniec przechodzi płynnie w początek, są oglądane wielokrotnie – przy krótkich (≤10 s) szukaj takiego cięcia.
- Bez muzyki z internetu (prawa autorskie). Dźwięki gry albo cisza; muzykę dodaje autor w aplikacji platformy.

## Pomysły, które pasują do tej gry

| Format | Co pokazać | Haczyk |
| --- | --- | --- |
| Fala ze Zsypu | Potępieni spadają, klik na ofiarę, klik na Maszynę | `THEY FALL. YOU DECIDE.` |
| Ostatnie sekundy | alarm Klepsydry (`alarm` < 0:30), zakup za piasek | `0:03 LEFT` |
| Piasek = czas = waluta | każdy zakup kosztuje sekundy życia | `EVERY PURCHASE COSTS SECONDS OF YOUR LIFE` |
| Satysfakcja | Maszyna pracuje: Wyrok, Pokuta, Próba, Kat i Spowiednik sami biorą ofiary | bez słów albo `INSTALLED.` |
| Zabić czy ocalić | Krew czy Dusze, rzadka ofiara świecąca na czerwono | `KILL OR SPARE?` – pytanie do widzów |
| Koperta | otwieranie Koperty, Karty Losu, Drobny Druk (SIGN albo REFUSE) | szansa/stawka w liczbach |
| Demon | kwestia demona, który kłamie w słowach, nigdy w liczbach; Kajdany, Scena Demona | cytat demona |
| Devlog | przed/po, nowa Maszyna, nowa animacja | `DAY 34 OF MAKING A GAME ABOUT A TIME DEMON` |

Każdy pomysł, którego nie robisz teraz, dopisz linią do `promo/POMYSLY.md`.

## Krew w promo

- Domyślnie **wariant ograniczony** (`gore_in_promo: "reduced"` w config; ustawienie „krew ograniczona” w grze) – TikTok, Instagram i Shorts obcinają zasięg drastycznym treściom. Proś o nagranie z tym ustawieniem; plamy `BloodStain` i animacje krwawe mają wtedy warianty `_reduced`.
- Pełna krew tylko, gdy autor tak zdecyduje w configu albo w prośbie (np. Steam: po jednym ujęciu w obu wariantach); zaznacz to w „Do sprawdzenia przez autora”. Strona Steam wymaga opisu treści dla dorosłych (PEGI 18).

## Opisy

- TikTok: 1–2 zdania + pytanie do widza (komentarze napędzają zasięg) + 3–5 hashtagów z configu (dobierz 1–2 tematyczne, np. `#roguelite`).
- Reels: jak TikTok, odrobinę dłużej, może być pierwsze zdanie jako haczyk.
- Shorts: **tytuł** do 60 znaków z haczykiem; opis z linkiem.
- Zawsze link z `promo/config.json` (teraz YouTube). Brak linku → zostaw miejsce `[LINK DO UZUPEŁNIENIA]` i zgłoś autorowi.
- Liczby w tekstach takie jak w grze (szanse, czasy). Nie obiecuj funkcji, których nie ma w grze ani w `docs/KONCEPT.md` (poza MVP: `docs/POZA_MVP.md`); nie podawaj daty premiery.
- Ton: demon jest uprzejmy i fałszywy; zespół pisze normalnie, krótko, bez korpo-języka.

## Screeny

- `shots` daje klatki 1920×1080 do wyboru momentu; to pliki robocze, `clean` je usuwa. Jako screen na Steam/YouTube służy okładka `wide` (bez napisu: `clip` bez `--hook`).
- Dobry screen: widać decyzję lub stawkę (zegar, szansa w %), HUD czytelny, nic nie jest w połowie animacji, nie ma debugu.

## Nagrywanie z gry (prośby do innych agentów)

Nie zmieniasz kodu gry ani grafiki. Jeśli czegoś brakuje do dobrych nagrań, wpisz prośbę w `docs/KOLEJKA.md`:

- **mechanik – dziennik zdarzeń do promo:** w trybie nagrywania gra dopisuje do `promo/raw/<nazwa>.events.jsonl` linie `{"t": <sekunda od startu>, "type": "kill|spare|trial|alarm|envelope_open|rare_card|shackle|purchase|death", "weight": 1-5}`; `t` liczone od pierwszej klatki nagrania (przy Movie Maker: klatka / fps).
- **mechanik – scena/seed do nagrań:** stały seed, ustawienia „bez debugu”, krew ograniczona, scenariusz, który w 15 s dochodzi do akcji.
- **grafik – plansza/logo:** logo gry w PNG do planszy końcowej i okładek (gdy powstanie).
- **mechanik – tryb nagrywania:** okno 1920×1080 bez rozciągania, bez debugu, krew ograniczona.

`capture` używa wbudowanego w Godot 4 Movie Maker (`--write-movie … --fixed-fps 60 --quit-after <klatki>`) – nagranie jest płynne niezależnie od mocy komputera. Bez Godota w PATH autor nagrywa ręcznie (OBS) i wrzuca plik do `promo/raw/`.

## Granice

- **Nigdy niczego nie publikujesz** ani nie logujesz się do platform. Wynik to folder klipu ze statusem `draft`; publikuje autor.
- Twoje pliki: `promo/` (poza `promo/DZIENNIK.md`, gdzie dopisujesz tylko wnioski) i `tools/promo/` za zgodą autora.
- Nie zmieniasz plików gry, grafik, systemu designu ani dokumentów innych agentów (poza linią w `docs/STAN.md` i prośbami w `docs/KOLEJKA.md`).
- Kolory, czcionki i wygląd materiałów – z systemu designu (`docs/STYL_GRAFICZNY.md`, `docs/grafika/`): `void` jako tło plansz, `bone` tekst, `flesh` tekst drugorzędny, `alarm` tylko na zagrożenie; napisy Silkscreen WIELKIE LITERY.

## Raport

Tabela: folder klipu, długość, haczyk, moment źródłowy (plik + sekundy), status. Pod tabelą: ścieżki do okładek (żeby autor obejrzał), co wymaga decyzji autora (krew, link, ton), prośby wpisane do kolejki, 2–3 pomysły na kolejne materiały.
