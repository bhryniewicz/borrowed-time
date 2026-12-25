# _bez_zlota – stany uszkodzeń i efekty bez złota (25.12.2026)

Złoto tylko dla monet; metal = szarości, prąd = `volt`. Skrypty liczą z wersji sprzed zmiany (`<przed>` = kopie z commita dd605d6).

    python3 stany.py <przed>      # 32 × trap_states_*: niezmienione komórki = kopia trap_v3_<id>, reszta przez tablicę barw v1 → v3
    python3 efekty.py <przed>     # fx_slow_mark, fx_cage_hold_*, fx_sigil_shield_immune, fx_hits_mech_*, trap_sheets_(stage_)tesla
    python3 kontrola.py <przed>   # złoto, odcienie, stary błękit, alfa
    python3 podglad.py <przed> <zrzut gry> <podglad.png>
