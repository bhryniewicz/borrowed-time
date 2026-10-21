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

### D-003 · 2026-10-21 · Paleta 11 kolorów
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

## Propozycje (czekają na autora)

Otwarte pytania z `docs/KONCEPT.md` §11, z rekomendacjami z dokumentu (w danych oznaczane `# ROBOCZE`):

- P-001 · Klepsydra jako hybryda: piasek leci stale i jest walutą, pauza przy decyzjach (rekomendacja konceptu, wariant C).
- P-002 · Nazwa waluty meta: Blizny.
- P-003 · Ofiary: potępieni ludzie w maskach i workach.
- P-004 · Misja: odzyskać 100 Lat.
- P-005 · Karty Losu z systemem rzadkości 1–7 i hologramami (plansza 05, shader `demonic_holo`).
- P-006 · Imię i wygląd demona – brak propozycji.
- P-007 · Zakończenia zależne od Nastroju Demona – do ustalenia.
- P-008 · 2026-10-21 · Reżyser: Mechanik może sam utrzymywać adapter i model w `tools/harness/balance_sim.py` (plik harnessu), bo model musi nadążać za kodem mechaniki. Do czasu zgody – zmiany modelu tylko przez Reżysera.
- P-009 · 2026-10-21 · Reżyser: zakładki sklepu w Piwnicy jako siatka 2×2 (przy Silkscreen 8 px cztery zakładki nie mieszczą się w 144 px w jednym rzędzie, jak na planszy 06).
- P-010 · 2026-10-21 · Reżyser: Pokój Ofiary i perk „Okaleczony zysk” – czekają na decyzję o Pokoju Ofiary (KONCEPT §10, PLAN M8).

- P-011 · 2026-10-21 · Grafik/Reżyser: wygląd pauzy w HUD – czas przygaszony do SAND, zamiast tempa napis „PAUZA” (wdrożone w M1, `docs/grafika/ekrany/cellar_hud.md`). Alternatywa: „PAUZA · ŻYCIE n”.
- P-012 · 2026-10-21 · Grafik: puls alarmu – ramka HUD miga ALARM ↔ BLOOD co 0,25 s, czas stale ALARM (wdrożone). Alternatywa: ramka widoczna/ukryta.
- P-013 · 2026-10-21 · Mechanik (M1): rozstrzygnięcia klepsydry – piasek przycinany do 0 (bez długu), `life_ended` raz i od razu także w pauzie, źródło prawdy `Hourglass.sand`, F1–F3 tylko w debug, mnożnik czasu 0–3, czasy modyfikatorów liczone w sekundach gry bez pauz (`docs/mechaniki/hourglass.md`).

Agenci mogą pracować na rekomendacjach, ale muszą oznaczyć to w raporcie („zakładam P-001”).
