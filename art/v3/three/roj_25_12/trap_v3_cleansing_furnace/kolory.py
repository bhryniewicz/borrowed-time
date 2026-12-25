"""Rampy v3 (decyzja autora 25.12.2026) – jedyna różnica względem pierwszej wersji. Złota brak: mosiądz → cyna,
żelazo i kamień w chłodnych szarościach, proporzec bordo, najgorętszy żar czerwień → kość."""


def rampy(C, mix):
    g = lambda t: mix("ash-light", "bone", t)
    dark = [C["void-deep"], C["iron-shadow"], C["void"], C["void-2"], C["wall-seam"], C["panel"]]
    return dict(
        STONE=dark + [mix("panel", "ash-light"), C["ash-light"], g(.1), g(.2)],
        IRON=dark + [C["ash-light"], g(.14), g(.26), g(.42)],
        BRASS=[C["void-deep"], C["void"], C["panel"], C["ash-light"], g(.12), g(.22), g(.32), g(.42), g(.54), g(.7)],
        CLOTH=[C["iron-shadow"], C["scab-deep"], C["scab-deep"], C["scab-dark"], C["scab-dark"], mix("scab-dark", "scab", .4), mix("scab-dark", "scab", .7), C["scab"], C["scab"], mix("scab", "blood", .25)],
        FIRE=[C["scab-deep"], C["scab-dark"], C["scab"], mix("scab", "blood"), C["blood"], mix("blood", "alarm"), C["alarm"], C["alarm"], mix("alarm", "bone", .22), mix("alarm", "bone", .78)],
        GLOW=[C["scab-deep"], C["scab-dark"], C["scab"], C["blood"], C["alarm"], mix("alarm", "bone", .15)],
    )
