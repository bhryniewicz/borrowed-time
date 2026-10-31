#!/usr/bin/env python3
"""Generator efektów dźwiękowych w stylu sfxr/jsfxr (biblioteka standardowa).

  python3 tools/audio/sfx.py tick alarm        # wybrane id
  python3 tools/audio/sfx.py --all             # wszystko z tools/audio/src/sfx/
  python3 tools/audio/sfx.py --preview         # lista id, opisów i długości
  python3 tools/audio/sfx.py --all --stats     # po wygenerowaniu: długość/szczyt/RMS

Opis: tools/audio/src/sfx/<id>.json -> assets/sfx/<id>.wav (mono, 44.1 kHz, 16 bit).
Format JSON – patrz tools/audio/README.md.
"""
import argparse
import json
import sys
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import synth  # noqa: E402

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "tools" / "audio" / "src" / "sfx"
OUT = ROOT / "assets" / "sfx"


def load_spec(sid, depth=0):
    path = SRC / (sid + ".json")
    spec = json.loads(path.read_text(encoding="utf-8"))
    if "extends" in spec:
        if depth > 5:
            raise ValueError("za głęboki łańcuch 'extends' w " + sid)
        base = load_spec(spec["extends"], depth + 1)
        layers = [dict(l) for l in base.get("layers", [])]
        drop = set(spec.get("drop_layers", []))
        layers = [l for l in layers if l.get("name") not in drop]
        for name, over in (spec.get("layer_overrides") or {}).items():
            for l in layers:
                if l.get("name") == name:
                    l.update(over)
        layers += spec.get("add_layers", [])
        merged = dict(base)
        merged.update({k: v for k, v in spec.items()
                       if k not in ("extends", "drop_layers", "layer_overrides", "add_layers")})
        merged["layers"] = layers
        spec = merged
    spec.setdefault("id", sid)
    return spec


def apply_fx(buf, d, sr):
    """Efekty wspólne dla warstwy i całości: bitcrush, potem filtry (tną aliasy kruszenia)."""
    if d.get("bitcrush"):
        b = d["bitcrush"]
        buf = synth.bitcrush(buf, b.get("bits", 0), b.get("rate", 0), sr)
    if d.get("filter"):
        f = d["filter"]
        buf = synth.svf(buf, f.get("type", "lp"), f["cutoff"], f.get("cutoff_end"), f.get("res", 0.0), sr)
    if d.get("lpf"):
        buf = synth.lowpass1(buf, d["lpf"], sr, passes=int(d.get("lpf_passes", 1)))
    if d.get("hpf"):
        buf = synth.highpass1(buf, d["hpf"], sr)
    return buf


def render(spec, sr=synth.SR):
    seed = int(spec.get("seed", 1))
    parts = []
    for k, layer in enumerate(spec.get("layers", [])):
        freq = synth.note_to_freq(layer.get("note", layer.get("freq", 440.0)))
        t0 = float(layer.get("delay", 0.0))
        rt = layer.get("retrig")
        if not rt:
            v = synth.render_voice(layer, freq, sr=sr, seed=seed * 1000 + k)
            parts.append((int(t0 * sr), apply_fx(v, layer, sr)))
            continue
        # powtórzenia warstwy: count, interval, accel (mnożnik odstępu), gain, jitter (półtony)
        jr = synth.random.Random(seed * 7919 + k)
        t = t0
        step = float(rt.get("interval", 0.05))
        g = 1.0
        for c in range(int(rt.get("count", 4))):
            semi = jr.uniform(-1.0, 1.0) * float(rt.get("jitter", 0.0))
            lp = dict(layer)
            lp["volume"] = float(layer.get("volume", 1.0)) * g
            v = synth.render_voice(lp, freq * 2.0 ** (semi / 12.0), sr=sr, seed=seed * 1000 + k * 97 + c)
            parts.append((int(t * sr), apply_fx(v, layer, sr)))
            t += step
            step *= float(rt.get("accel", 1.0))
            g *= float(rt.get("gain", 1.0))
    n = max((o + len(v) for o, v in parts), default=1)
    mix = [0.0] * n
    for o, v in parts:
        for i, x in enumerate(v):
            mix[o + i] += x
    mix = apply_fx(mix, spec, sr)
    if spec.get("echo"):
        e = spec["echo"]
        mix = synth.echo(mix, e.get("delay", 0.12), e.get("feedback", 0.3), e.get("mix", 0.3), sr,
                         e.get("damp", 0.3))
    if spec.get("reverb"):
        r = spec["reverb"]
        mix = synth.reverb(mix, r.get("size", 0.5), r.get("mix", 0.3), r.get("damp", 0.4), sr,
                           r.get("tail", 1.0))
    if spec.get("loop"):
        # pętla: stała długość, ogon zawinięty na początek, bez przycinania
        ln = int(float(spec.get("length", len(mix) / sr)) * sr)
        out = mix[:ln] + [0.0] * max(0, ln - len(mix))
        for i in range(ln, len(mix)):
            out[i % ln] += mix[i]
        mix = out
    else:
        mix = synth.highpass1(mix, 25.0, sr)  # usuń DC
        mix = synth.trim_tail(mix, -62.0, sr)
        if spec.get("max_length"):
            mix = mix[: int(spec["max_length"] * sr)]
    mix = synth.normalize(mix, float(spec.get("peak_db", -1.0)))
    if not spec.get("loop"):
        mix = synth.fade(mix, 0.0, float(spec.get("fade_out", 0.004)), sr)
    return mix


def all_ids():
    return sorted(p.stem for p in SRC.glob("*.json"))


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("ids", nargs="*", help="id efektów (nazwy plików bez .json)")
    ap.add_argument("--all", action="store_true", help="wygeneruj wszystkie")
    ap.add_argument("--preview", action="store_true", help="pokaż listę id i opisów, nic nie generuj")
    ap.add_argument("--stats", action="store_true", help="wypisz długość, szczyt i RMS wyników")
    ap.add_argument("--out", default=str(OUT), help="katalog wyjściowy (domyślnie assets/sfx)")
    a = ap.parse_args(argv)
    ids = all_ids() if (a.all or a.preview) and not a.ids else a.ids
    if not ids:
        ap.print_help()
        return 1
    if a.preview:
        for sid in ids:
            s = load_spec(sid)
            wav = Path(a.out) / (sid + ".wav")
            ln = "%.2fs" % synth.read_wav_stats(wav)[0] if wav.exists() else "-"
            print("%-20s %7s  %s" % (sid, ln, s.get("desc", "")))
        return 0
    out = Path(a.out)
    out.mkdir(parents=True, exist_ok=True)
    bad = 0
    for sid in ids:
        t0 = time.time()
        buf = render(load_spec(sid))
        if any(x != x for x in buf):
            print("BŁĄD %s: NaN w buforze" % sid)
            bad += 1
            continue
        path = out / (sid + ".wav")
        synth.write_wav(path, [buf])
        msg = "%-20s %.2fs  (%.1fs CPU)" % (sid, len(buf) / synth.SR, time.time() - t0)
        if a.stats:
            ln, pk, rms, _ = synth.read_wav_stats(path)
            msg += "  szczyt %.1f dBFS  RMS %.1f dBFS" % (pk, rms)
            if rms < -50:
                msg += "  UWAGA: prawie cisza"
        print(msg)
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
