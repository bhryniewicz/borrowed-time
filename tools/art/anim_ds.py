"""Animacje v3 → wpisy animacji w sekcjach systemu designu „Borrowed Time”.

Z animacji opisanej w art/anim_v3/<rzecz>.json (taśma assets/anim/<rzecz>/…, zbudowana przez
tools/art/anim_v3.py build) robi wpis do sekcji: animowany podgląd GIF, tabelę (pliki, klatki, fps, czas,
pętla, uderzenie, krew, Godot) i taśmę klatek z numerami i tikami (klatka uderzenia w ramce alarm).
Obrazy idą do markdownu jako data: URI, bo sekcje systemu pokazują tylko takie obrazy.
Ilustracje v3 są pomniejszane do podglądu (LANCZOS), małe kadry powiększane całkowicie.

Użycie (<anim> = <rzecz>:<animacja>, np. machine_rack:work; samo <rzecz> = wszystkie jej animacje):
  python3 -I tools/art/anim_ds.py files <anim> ...
      → art/previews/<id>_ds.gif (pętla, przy akcji pauza 0,9 s na końcu) i art/previews/<id>_ds_strip.png
        (taśma z numerami); <id> = <rzecz>_<animacja>; do wgrania jako zasoby grupy Animations
  python3 -I tools/art/anim_ds.py apply <plik sekcji.md> <anim> ... \
        [--part "Maszyna Wyroku"] [--title "Execute"] [--note "Opis ruchu w jednym zdaniu."] [--group "Kat"]
      <plik sekcji.md> = kopia dowolnej sekcji systemu designu (np. <dir>/project/02-Pulapki.md,
        03-Pomocnicy.md, 04-Koperty-i-karty.md, 01-6-Ekrany-Perki-w-grze.md)
      → podmienia wpis tej animacji (szukany po `<rzecz>/<id>.gif`) w całym pliku albo go dopisuje:
        --part „tekst” → na końcu części, której nagłówek (## lub ###) zawiera ten tekst (brak → błąd);
        bez --part → w części „## … `<rzecz>/`”, a gdy jej nie ma – zakłada „## <group> · `<rzecz>/`”
        przed „## Dodawanie animacji” albo na końcu pliku
"""
from __future__ import annotations

import base64
import io
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import anim_v3 as T  # noqa: E402  (ten sam katalog: opisy, taśmy, podglądy)

ROOT = T.ROOT
SECTION_LIMIT = 180_000  # bajtów; sekcja systemu ma limit ok. 200 KB
DS_TARGET = 120  # px – dłuższy bok klatki w podglądzie systemu (limit rozmiaru sekcji)


def load(arg: str) -> list[dict]:
    thing, _, name = arg.partition(":")
    spec = T.load(thing)
    out = []
    for a in spec["animations"]:
        if name and a["name"] != name:
            continue
        st = next(s for s in spec["strips"] if s["id"] == a["strip"])
        out.append({"id": f"{thing}_{a['name']}", "character": thing, "animation": a["name"],
                    "images": T.anim_frames(spec, a), "fps": a["fps"], "loop": a["loop"],
                    "durations": a["durations"], "hit_frame": a.get("hit_frame"),
                    "gore": st.get("gore"), "out": f"assets/anim/{thing}/{a['strip']}.png",
                    "title": a.get("title"), "note": a.get("note")})
    if not out:
        raise SystemExit(f"{arg}: brak animacji {name!r} w art/anim_v3/{thing}.json")
    return out


def gif_bytes(src: dict) -> bytes:
    return T.gif_bytes(src["images"], src["durations"], src["fps"], src["loop"], target=DS_TARGET, colors=96)


def strip_bytes(src: dict) -> bytes:
    img = T.sheet_image(src["images"], src["durations"], src.get("hit_frame"), target=DS_TARGET)
    buf = io.BytesIO()
    img.quantize(colors=128, method=T.Image.Quantize.MEDIANCUT, dither=T.Image.Dither.NONE).save(buf, "PNG", optimize=True)
    return buf.getvalue()


def uri(data: bytes, mime: str) -> str:
    return f"data:{mime};base64," + base64.b64encode(data).decode()


def secs(t: float) -> str:
    return f"{t:.2f} s".replace(".", ",")


def entry(src: dict, title: str, note: str) -> str:
    rz, fid = src.get("character", "misc"), src["id"]
    n = len(src["images"])
    w, h = src["images"][0].size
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
        files([s for p in a[1:] for s in load(p)])
        return 0
    if len(a) >= 3 and a[0] == "apply":
        apply(Path(a[1]), [s for p in a[2:] for s in load(p)], title, note, group, part)
        return 0
    print(__doc__)
    return 2


if __name__ == "__main__":
    sys.exit(main())
