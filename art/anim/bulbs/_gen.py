"""Generator żarówek ramy Piwnicy (bulbs) – Q-031, M1.

Źródło: art/src/bulb_on.json, bulb_alarm_0.json, bulb_alarm_1.json (6×6, ×3). Poświata `bulb-glow` rysuje scena, nie klatka.
`on` 1 kl.; `alarm_blink` 2 kl. · 2 fps (alarm / scab). Ogranicz ruch = klatka 0 (stale `alarm`).
"""
import json
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]


def base(name):
    return json.loads((ROOT / f"art/src/{name}.json").read_text(encoding="utf-8"))["frames"][0]


def write(anim, frames, fps, loop, title, note):
    src = {"id": f"bulbs_{anim}", "character": "bulbs", "animation": anim,
           "out": f"assets/anim/bulbs/bulbs_{anim}.png", "fps": fps, "loop": loop,
           "durations": [1] * len(frames), "gore": "none", "preview_scale": 10,
           "frames": frames, "title": title, "note": note}
    (HERE / f"bulbs_{anim}.json").write_text(json.dumps(src, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")


write("on", [base("bulb_on")], 1, False, "Żarówka · zapalona", "bulb_on; poświata bulb-glow w scenie.")
write("alarm_blink", [base("bulb_alarm_0"), base("bulb_alarm_1")], 2, True, "Żarówka · alarm",
      "Miganie alarm/scab 2 kl./s (alarm < 30 s). Ogranicz ruch = klatka 0 (stale alarm).")
