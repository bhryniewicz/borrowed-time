"""Animacje → sekcja „Animacje” systemu designu „Borrowed Time”.

Z animacji (art/anim/<rzecz>/<id>.json) robi wpis do sekcji: animowany podgląd GIF, tabelę
(pliki, klatki, fps, czas, pętla, uderzenie, krew, Godot) i taśmę klatek z numerami i tikami
(klatka uderzenia w ramce alarm) – tak jak wpisy, które już są w systemie. Obrazy idą do
markdownu jako data: URI, bo sekcje systemu pokazują tylko takie obrazy.

Użycie:
  python3 tools/art/anim_ds.py files art/anim/<rzecz>/<id>.json ...
      → art/previews/<id>_ds.gif (podgląd do systemu: pętla, przy akcji pauza 0,9 s na końcu)
        i art/previews/<id>_ds_strip.png (taśma z numerami); do wgrania jako zasoby
  python3 tools/art/anim_ds.py apply <plik sekcji.md> art/anim/<rzecz>/<id>.json ... \
        [--part "Maszyna Wyroku"] [--title "Execute"] [--note "Opis ruchu w jednym zdaniu."] [--group "Kat"]
      <plik sekcji.md> = kopia dowolnej sekcji systemu designu (np. <dir>/project/02-Pulapki.md,
        03-Pomocnicy.md, 04-Koperty-i-karty.md, 01-6-Ekrany-Perki-w-grze.md)
      → podmienia wpis tej animacji (szukany po `<rzecz>/<id>.gif`) w całym pliku albo go dopisuje:
        --part „tekst” → na końcu części, której nagłówek (## lub ###) zawiera ten tekst (brak → błąd);
        bez --part → w części „## … `<rzecz>/`”, a gdy jej nie ma – zakłada „## <group> · `<rzecz>/`”
        przed „## Dodawanie animacji” albo na końcu pliku

<rzecz> = pole "character" w JSON-ie (executioner, machine, …) = folder w grupie zasobów Animations.
"""
from __future__ import annotations

import base64
import io
import json
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import anim  # noqa: E402  (ten sam katalog: paleta, walidacja, klatki)

ROOT = anim.ROOT
SECTION_LIMIT = 180_000  # bajtów; sekcja systemu ma limit ok. 200 KB

# Cyfry 3×5 do numerów klatek na taśmie (pixel font, bez wygładzania).
GLYPHS = {
    "0": ["###", "#.#", "#.#", "#.#", "###"], "1": [".#.", "##.", ".#.", ".#.", "###"],
    "2": ["###", "..#", "###", "#..", "###"], "3": ["###", "..#", ".##", "..#", "###"],
    "4": ["#.#", "#.#", "###", "..#", "..#"], "5": ["###", "#..", "###", "..#", "###"],
    "6": ["###", "#..", "###", "#.#", "###"], "7": ["###", "..#", ".#.", ".#.", ".#."],
    "8": ["###", "#.#", "###", "#.#", "###"], "9": ["###", "#.#", "###", "..#", "###"],
    "·": ["...", "...", ".#.", "...", "..."], "×": ["...", "#.#", ".#.", "#.#", "..."], " ": ["...", "...", "...", "...", "..."],
}


def load(path: str) -> tuple[dict, Path]:
    p = Path(path)
    p = p if p.is_absolute() else ROOT / p
    src = json.loads(p.read_text(encoding="utf-8"))
    errs = anim.validate(src, anim.palette())
    if errs:
        raise SystemExit(f"{p}: błędy:\n  " + "\n  ".join(errs))
    return src, p


def rgb(h: str) -> tuple[int, int, int]:
    h = h.lstrip("#")
    return int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16)


def scale_for(w: int, h: int) -> int:
    return max(2, min(6, 150 // max(w, h)))


def gif_bytes(src: dict) -> bytes:
    from PIL import Image
    pal = anim.palette()
    frames = [anim.frame_img(f, pal) for f in src["frames"]]
    w, h = frames[0].size
    k = scale_for(w, h)
    pad = 4 * k
    bg = pal["A"][:3]
    dur = src.get("durations") or [1] * len(frames)
    ms = [max(20, round(1000 * d / src["fps"])) for d in dur]
    if not src.get("loop"):
        ms[-1] += 900  # akcja: chwila przytrzymania przed powtórką podglądu
    out = []
    for f in frames:
        c = Image.new("RGBA", (w * k + 2 * pad, h * k + 2 * pad), bg + (255,))
        c.alpha_composite(f.resize((w * k, h * k), Image.NEAREST), (pad, pad))
        out.append(c.convert("RGB").quantize(colors=32, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE))
    buf = io.BytesIO()
    out[0].save(buf, "GIF", save_all=True, append_images=out[1:], duration=ms, loop=0, disposal=1)
    return buf.getvalue()


def text(img, x: int, y: int, s: str, color, k: int = 2) -> None:
    px = img.load()
    for ch in s:
        g = GLYPHS.get(ch, GLYPHS[" "])
        for gy, row in enumerate(g):
            for gx, c in enumerate(row):
                if c == "#":
                    for dy in range(k):
                        for dx in range(k):
                            tx, ty = x + gx * k + dx, y + gy * k + dy
                            if 0 <= tx < img.width and 0 <= ty < img.height:  # poza obrazem → pomiń
                                px[tx, ty] = color
        x += 4 * k


def strip_bytes(src: dict) -> bytes:
    """Taśma jak AnimationStrip w systemie: komórki void-2 z ramką, numer · ×tiki, uderzenie w ramce alarm."""
    from PIL import Image, ImageDraw
    pal = anim.palette()
    frames = [anim.frame_img(f, pal) for f in src["frames"]]
    w, h = frames[0].size
    k = 3 if max(w, h) <= 32 else 2
    dur = src.get("durations") or [1] * len(frames)
    hit = src.get("hit_frame")
    labels = [f"{i + 1} · ×{dur[i]:g}" for i in range(len(frames))]
    # komórka co najmniej tak szeroka jak najdłuższa etykieta (wąskie kadry: etykiety nie nachodzą)
    cw, ch = max(w * k + 12, max(len(t) * 8 - 2 for t in labels) + 8), h * k + 12 + 14
    gap, edge = 6, 8
    img = Image.new("RGB", (edge * 2 + len(frames) * cw + (len(frames) - 1) * gap, edge * 2 + ch), pal["V"][:3])
    d = ImageDraw.Draw(img)
    for i, f in enumerate(frames):
        x0 = edge + i * (cw + gap)
        d.rectangle([x0, edge, x0 + cw - 1, edge + ch - 1], fill=pal["V"][:3], outline=(0, 0, 0), width=2)
        ring = pal["R"][:3] if i == hit else pal["A"][:3]
        d.rectangle([x0 + 2, edge + 2, x0 + cw - 3, edge + ch - 3], outline=ring, width=2)
        big = f.resize((w * k, h * k), Image.NEAREST)
        img.paste(big, (x0 + (cw - w * k) // 2, edge + 6), big)
        label = labels[i]
        tw = len(label) * 8 - 2
        text(img, x0 + (cw - tw) // 2, edge + ch - 15, label, pal["R"][:3] if i == hit else pal["F"][:3])
    buf = io.BytesIO()
    img.quantize(colors=48, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).save(buf, "PNG", optimize=True)
    return buf.getvalue()


def uri(data: bytes, mime: str) -> str:
    return f"data:{mime};base64," + base64.b64encode(data).decode()


def secs(t: float) -> str:
    return f"{t:.2f} s".replace(".", ",")


def entry(src: dict, title: str, note: str) -> str:
    rz, fid = src.get("character", "misc"), src["id"]
    n = len(src["frames"])
    w, h = len(src["frames"][0][0]), len(src["frames"][0])
    dur = src.get("durations") or [1] * n
    ticks = sum(dur)
    hit = src.get("hit_frame")
    hit_s = "–" if hit is None else f"klatka {hit + 1} (`hit_frame: {hit}`) · {secs(sum(dur[:hit]) / src['fps'])}"
    gore = {"full": "pełna", "reduced": "ograniczona"}.get(src.get("gore"), "–")
    rows = [("Pliki", f"`{rz}/{fid}.gif` · `{rz}/{fid}.png`"), ("Klatki", f"{n} · {w}×{h} px"), ("fps", str(src["fps"])),
            ("Czas", f"{ticks:g} tików · {secs(ticks / src['fps'])}"), ("Pętla", "tak" if src.get("loop") else "nie"),
            ("Uderzenie", hit_s), ("Krew", gore), ("Godot", f"`{src.get('animation', fid)}`")]
    cap = f"Taśma: {n} klatek, czas w tikach przy {src['fps']} fps" + ("; klatka uderzenia w ramce alarm." if hit is not None else ".")
    out = [f"### {title}", "", f"![{title} – animacja]({uri(gif_bytes(src), 'image/gif')})", "", "| | |", "| --- | --- |"]
    out += [f"| {a} | {b} |" for a, b in rows]
    out += ["", f"![{title} – klatki]({uri(strip_bytes(src), 'image/png')})", "", f"_{cap}_", ""]
    if note:
        out += [f"- {note}", ""]
    return "\n".join(out)


def apply(md_path: Path, srcs: list[dict], title: str, note: str, group: str, part: str = "") -> None:
    if not md_path.is_file():
        raise SystemExit(f"brak pliku sekcji: {md_path}")
    md = md_path.read_text(encoding="utf-8")
    for src in srcs:
        rz, fid = src.get("character", "misc"), src["id"]
        t = title or src.get("title") or src.get("animation", fid).replace("_", " ").capitalize()
        block = entry(src, t, note or src.get("note", ""))
        lines = md.split("\n")
        # istniejący wpis tej animacji: ### … aż do następnego ###/##
        marker = f"`{rz}/{fid}.gif`"
        starts = [i for i, l in enumerate(lines) if l.startswith("### ")]
        done = False
        for s in starts:
            e = next((j for j in range(s + 1, len(lines)) if lines[j].startswith(("### ", "## "))), len(lines))
            if marker in "\n".join(lines[s:e]):
                lines[s:e] = block.split("\n")
                done = True
                break
        if not done and part:
            head = next((i for i, l in enumerate(lines) if l.startswith(("## ", "### ")) and part in l), None)
            if head is None:
                raise SystemExit(f"{md_path}: brak nagłówka ##/### z tekstem „{part}” (--part)")
            lvl = lines[head].split(" ")[0]
            stop = ("## ",) if lvl == "##" else ("## ", "### ")
            e = next((j for j in range(head + 1, len(lines)) if lines[j].startswith(stop)), len(lines))
            lines[e:e] = block.split("\n")
        elif not done:
            head = next((i for i, l in enumerate(lines) if l.startswith("## ") and f"`{rz}/`" in l), None)
            if head is None:
                tail = next((i for i, l in enumerate(lines) if l.startswith("## Dodawanie animacji")), len(lines))
                lines[tail:tail] = [f"## {group or rz.capitalize()} · `{rz}/`", ""] + block.split("\n")
            else:
                e = next((j for j in range(head + 1, len(lines)) if lines[j].startswith("## ")), len(lines))
                lines[e:e] = block.split("\n")
        md = "\n".join(lines)
        print(f"{'podmieniono' if done else 'dopisano'}: {rz}/{fid}")
    md_path.write_text(md, encoding="utf-8")
    size = len(md.encode("utf-8"))
    print(f"{md_path}: {size} bajtów")
    if size > SECTION_LIMIT:
        print(f"UWAGA: sekcja ma ponad {SECTION_LIMIT} bajtów – przenieś część rzeczy do osobnej sekcji "
              f"`Animacje-<rzecz>.md` (pierwsza linia `# Animacje · <Rzecz>`) i zostaw w Animacje.md odnośnik.")


def files(srcs: list[dict]) -> None:
    prev = ROOT / "art/previews"
    prev.mkdir(parents=True, exist_ok=True)
    for src in srcs:
        g, s = prev / f"{src['id']}_ds.gif", prev / f"{src['id']}_ds_strip.png"
        g.write_bytes(gif_bytes(src))
        s.write_bytes(strip_bytes(src))
        print(f"{src['id']}: {g.relative_to(ROOT)} · {s.relative_to(ROOT)} · taśma gry: {src['out']}")


def main() -> int:
    for st in (sys.stdout, sys.stderr):
        try:
            st.reconfigure(encoding="utf-8")
        except Exception:
            pass
    a = sys.argv[1:]

    def opt(name: str) -> str:
        if name in a:
            i = a.index(name)
            v = a[i + 1]
            del a[i:i + 2]
            return v
        return ""

    title, note, group, part = opt("--title"), opt("--note"), opt("--group"), opt("--part")
    if len(a) >= 2 and a[0] == "files":
        files([load(p)[0] for p in a[1:]])
        return 0
    if len(a) >= 3 and a[0] == "apply":
        apply(Path(a[1]), [load(p)[0] for p in a[2:]], title, note, group, part)
        return 0
    print(__doc__)
    return 2


if __name__ == "__main__":
    sys.exit(main())
