---
name: materialy-promo
description: "Jak robić materiały promocyjne gry o demonie czasu - wybór momentów z nagrań, klipy pionowe (TikTok, Reels, Shorts) i poziome (YouTube, Steam), okładki i plansze końcowe narzędziem tools/promo/promo.py, zasady haczyka, pixel-perfect skalowanie, krew w promo, opisy i hashtagi, jeden folder na klip w promo/clips (pion + poziom + okładki + opis), sprzątanie, bez publikacji. Używaj przy każdej pracy nad filmikami, screenami i opisami do social mediów."
---

# Materiały promocyjne

## Cel

Każdy materiał ma jeden cel: **żeby ktoś zapamiętał grę i wszedł w link** (teraz YouTube, później strona na Steamie i wishlist). Nie pokazujemy całej gry – pokazujemy **jedną chwilę**: haczyk w pierwszej sekundzie, wynik na końcu, 7–20 sekund.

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
python3 tools/promo/promo.py clip    promo/raw/x.mp4 --slug ruletka-0-03 --start 3 --end 10 --cover-at 7.2 --hook "0:03 LEFT" --idea "…"
python3 tools/promo/promo.py list                                     # klipy i ile TODO w opisach
python3 tools/promo/promo.py check                                    # kompletność klipów
python3 tools/promo/promo.py clean [--dry-run]                        # usuwa wszystko poza folderami klipów (też nagranie źródłowe)
```

Napisy (haczyk, plansza końcowa) wymagają ffmpeg z filtrem `drawtext`: na macOS `ffmpeg-full` (`/opt/homebrew/opt/ffmpeg-full/bin`) – narzędzie samo go wybiera, bez obejść.

`clip` zawsze robi 2 wersje: `vertical` 1080×1920 (TikTok, Reels, Shorts) i `wide` 1920×1080 (YouTube, Steam), każdą z okładką z klatki `--cover-at` (domyślnie 60% klipu). Ponowne `clip` z tym samym `--slug` nadpisuje filmy i okładki w tym samym folderze, `opis.md` zostaje.
Kadr w pionie: `--mode wide` (540×360 bazowych ×2 – prawie cały ekran) albo `--mode focus` (360×360 ×3 – zbliżenie na akcję), `--focus-x 0…1` przesuwa kadr w poziomie (0 = lewa krawędź, 1 = prawa).

**Pixel-perfect:** nagranie musi mieć 640×360 albo jego całkowitą wielokrotność (1280×720, 1920×1080). Narzędzie schodzi do 640×360 i skaluje o całe wielokrotności – piksele zostają kwadratowe. `probe` mówi, czy nagranie się nadaje; jeśli nie – poproś autora o nagranie w dobrej rozdzielczości, nie ratuj złego.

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
| Dylemat | ofiara z grzechem, ekran „zabić czy oszczędzić” | `KILL OR SPARE?` – w opisie pytanie do widzów |
| Ostatnie sekundy | alarm klepsydry, Ruletka przy 0:0x | `0:03 LEFT` |
| Piasek = czas = pieniądz | zakup za piasek, zegar spada | `EVERY PURCHASE COSTS SECONDS OF YOUR LIFE` |
| Satysfakcja | Maszyna: piasek płynie rurami, zębatki ruszają | bez słów albo `INSTALLED.` |
| Pułapka w akcji | Wyrok/Próba/Ruletka od ustawienia do wyniku | nazwa pułapki + szansa w % |
| Demon | kwestia demona, który kłamie w słowach | cytat demona |
| Devlog | przed/po, nowa pułapka, nowa animacja | `DAY 34 OF MAKING A GAME ABOUT A TIME DEMON` |

Każdy pomysł, którego nie robisz teraz, dopisz linią do `promo/POMYSLY.md`.

## Krew w promo

- Domyślnie **wariant ograniczony** (`gore_in_promo: "reduced"` w config) – TikTok i Instagram obcinają zasięg drastycznym treściom. Prosi o nagranie z ustawieniem krwi „ograniczona”.
- Pełna krew tylko, gdy autor tak zdecyduje w configu albo w prośbie; wtedy zaznacz to w „Do sprawdzenia przez autora”.

## Opisy

- TikTok: 1–2 zdania + pytanie do widza (komentarze napędzają zasięg) + 3–5 hashtagów z configu (dobierz 1–2 tematyczne, np. `#roguelite`).
- Reels: jak TikTok, odrobinę dłużej, może być pierwsze zdanie jako haczyk.
- Shorts: **tytuł** do 60 znaków z haczykiem; opis z linkiem.
- Zawsze link z `promo/config.json` (teraz YouTube). Brak linku → zostaw miejsce `[LINK DO UZUPEŁNIENIA]` i zgłoś autorowi.
- Liczby w tekstach takie jak w grze (szanse, czasy). Nie obiecuj funkcji, których nie ma w grze ani w `docs/KONCEPT.md`; nie podawaj daty premiery.
- Ton: demon jest uprzejmy i fałszywy; zespół pisze normalnie, krótko, bez korpo-języka.

## Screeny

- `shots` daje 1920×1080 (×3) do wyboru momentu; to pliki robocze, `clean` je usuwa. Jako screen na Steam/YouTube służy okładka `wide` (bez napisu: `clip` bez `--hook`).
- Dobry screen: widać decyzję lub stawkę (zegar, szansa w %), HUD czytelny, nic nie jest w połowie animacji, nie ma debugu.

## Nagrywanie z gry (prośby do innych agentów)

Nie zmieniasz kodu gry ani grafiki. Jeśli czegoś brakuje do dobrych nagrań, wpisz prośbę w `docs/KOLEJKA.md`:

- **mechanik – dziennik zdarzeń do promo:** w trybie nagrywania gra dopisuje do `promo/raw/<nazwa>.events.jsonl` linie `{"t": <sekunda od startu>, "type": "hit|alarm|roulette_spin|roulette_win|purchase|death|convert", "weight": 1-5}`; `t` liczone od pierwszej klatki nagrania (przy Movie Maker: klatka / fps).
- **mechanik – scena/seed do nagrań:** stały seed, ustawienia „bez debugu”, krew ograniczona, scenariusz, który w 15 s dochodzi do akcji.
- **grafik – plansza/logo:** logo gry w PNG do planszy końcowej i okładek (gdy powstanie).

`capture` używa wbudowanego w Godot 4 Movie Maker (`--write-movie … --fixed-fps 60 --quit-after <klatki>`) – nagranie jest płynne niezależnie od mocy komputera. Bez Godota w PATH autor nagrywa ręcznie (OBS) i wrzuca plik do `promo/raw/`.

## Granice

- **Nigdy niczego nie publikujesz** ani nie logujesz się do platform. Wynik to folder klipu ze statusem `draft`; publikuje autor.
- Twoje pliki: `promo/` (poza `promo/DZIENNIK.md`, gdzie dopisujesz tylko wnioski) i `tools/promo/` za zgodą autora.
- Nie zmieniasz plików gry, grafik, systemu designu ani dokumentów innych agentów (poza linią w `docs/STAN.md` i prośbami w `docs/KOLEJKA.md`).
- Kolory, czcionki i wygląd materiałów – z systemu designu (`docs/grafika/DESIGN_SYSTEM.md`): `void` jako tło plansz, `bone` tekst, `alarm` tylko na zagrożenie.

## Raport

Tabela: folder klipu, długość, haczyk, moment źródłowy (plik + sekundy), status. Pod tabelą: ścieżki do okładek (żeby autor obejrzał), co wymaga decyzji autora (krew, link, ton), prośby wpisane do kolejki, 2–3 pomysły na kolejne materiały.
