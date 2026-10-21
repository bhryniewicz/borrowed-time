# Kolejka próśb między agentami

Właściciel: Kustosz. Każdy agent może dopisać prośbę na końcu sekcji „Otwarte”. Wykonawca przenosi ją do „Zamknięte” z linią „Zrobione: …”.

Format:

```
### Q-NNN · od: <agent> → do: <agent> · YYYY-MM-DD
Potrzeba: co ma powstać (stat w Balance, efekt CardEffect, sygnał w Events, grafika).
Po co: który perk/ekran/mechanika na to czeka.
Kontrakt: dokładna nazwa/id i parametry, jakich oczekuję.
Blokuje: tak/nie
```

## Otwarte

### Q-001 · od: reżyser → do: grafik · 2026-10-21
Potrzeba: tło piwnicy – ściana z deskami (ASH/VOID-2) i podłoga, w rozmiarach z planszy 06 (lewa część 480×360).
Po co: `scenes/main/cellar.tscn` ma teraz gładkie prostokąty `Wall`/`Floor`.
Kontrakt: tekstury w `assets/sprites/cellar/`, wpisy w `art/manifest.json`; podmiana bez zmiany układu sceny.
Blokuje: nie.

### Q-002 · od: reżyser → do: grafik · 2026-10-21
Potrzeba: ikona `icon_perk_zapas_piasku` (z paczki agentów) po przemapowaniu na paletę 11 kolorów ma piasek w SAND i ramkę FLESH-DARK – sprawdzić czytelność i zgodność ze stylem planszy 02 (ikony zasobów 8–10 px vs ikona perka 16×16).
Po co: ekran Między życiami (M5).
Kontrakt: `art/src/icon_perk_zapas_piasku.json`.
Blokuje: nie.

## Zamknięte

(brak)
