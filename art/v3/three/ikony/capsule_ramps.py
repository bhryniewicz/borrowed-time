"""Rampy złapanego demona (symbol `survivor`, 30.12.2026) – wspólne dla G1 (automat i taśmy) i G3 (wielki bęben)."""
RAMPS = {
    "g1_iron": [(0, "void-2"), (.10, "panel"), (.24, "ash-light"), (.42, "steel-dark"), (.66, "steel"), (.93, "bone")],
    "g1_fluid": [(0, "panel+grace-dark"), (.22, "grace-dark"), (.70, "grace-dark+grace")],
    # tylko taśmy: rozbłysk cieczy, tafla i krople; wnętrze pustego szkła; dym demona
    "g1_fluid_hot": [(0, "grace-dark"), (.22, "grace-dark+grace"), (.52, "grace"), (.93, "grace+bone")],
    "g1_empty": [(0, "void"), (.45, "void-2"), (.80, "panel")],
    "g1_smoke": [(0, "void-2"), (.25, "panel"), (.50, "panel+grace-dark"), (.85, "grace-dark")],
    "g1_beast": [(0, "void")],
    "g1_eye": [(0, "gold+bone")],
    "g1_shine": [(0, "bone")],
}
