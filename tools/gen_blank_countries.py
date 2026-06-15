#!/usr/bin/env python3
"""Generate a colour list for the still-blank real countries to add in mapchart.

Convention: COLD colour = the country supports the Turks; WARM = it does not.
Stances are editable defaults (Muslim-majority / plausibly pan-Turkic-friendly
guessed as supporters). Colours avoid clashing with the existing nation palette
and never land on gray/near-white (which mean unclaimed land / ocean).

Outputs data/blank_countries.json and data/blank_countries.md.
Run from the project root:  python3 tools/gen_blank_countries.py
"""
import json, colorsys, math, os

BASE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DATA = os.path.join(BASE, "data")

existing = [n["color"] for n in json.load(open(os.path.join(DATA, "bad_beginning.json")))["nations"]]


def hx2rgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


existing_rgb = [hx2rgb(c) for c in existing]
chosen = []


def dist(a, b):
    return math.sqrt(sum((x - y) ** 2 for x, y in zip(a, b)))


def is_reserved(rgb):
    """Gray/near-white are reserved for unclaimed land / ocean."""
    mx, mn = max(rgb), min(rgb)
    return (mx > 240 and (mx - mn) < 20) or (mx - mn) < 30


def min_dist(rgb):
    return min((dist(rgb, e) for e in existing_rgb + chosen), default=999)


def gen(hue_ranges, seed, attempts=1500):
    """Pick the best-separated colour in the given hue bands within a bounded
    number of tries (no infinite loop when the colour space gets crowded)."""
    best = None
    best_d = -1.0
    i = seed
    for _ in range(attempts):
        t = (i * 0.61803398875) % 1.0
        lo, hi = hue_ranges[i % len(hue_ranges)]
        h = (lo + (hi - lo) * t) % 1.0
        s = 0.55 + 0.40 * (((i * 7) % 6) / 5.0)
        v = 0.55 + 0.42 * (((i * 3) % 6) / 5.0)
        rgb = tuple(int(round(c * 255)) for c in colorsys.hsv_to_rgb(h, s, v))
        i += 1
        if is_reserved(rgb):
            continue
        d = min_dist(rgb)
        if d > best_d:
            best_d, best = d, rgb
        if d >= 38:           # comfortably distinct — take it immediately
            break
    chosen.append(best)
    return "#%02x%02x%02x" % best, i


WARM = [(0.0, 0.045), (0.045, 0.11), (0.11, 0.13), (0.95, 1.0)]   # reds/oranges/gold
COLD = [(0.50, 0.60), (0.55, 0.70), (0.33, 0.45), (0.72, 0.82)]   # cyan/blue/green/purple

# Default supporters (cold). Everything else defaults to non-supporter (warm).
supporters = {"Algeria", "Egypt", "Libya", "Tunisia", "Sudan", "Somalia", "Mauritania",
              "Mali", "Niger", "Chad", "Senegal", "Gambia", "Guinea", "Djibouti", "Comoros",
              "Bangladesh", "Malaysia", "Indonesia", "Brunei", "Albania"}

regions = {
    "Africa": ["Algeria", "Angola", "Benin", "Botswana", "Burkina Faso", "Burundi", "Cabo Verde",
               "Cameroon", "Central African Republic", "Chad", "Comoros", "Republic of the Congo",
               "DR Congo", "Cote d'Ivoire", "Djibouti", "Egypt", "Equatorial Guinea", "Eritrea",
               "Eswatini", "Ethiopia", "Gabon", "Gambia", "Ghana", "Guinea", "Guinea-Bissau",
               "Kenya", "Lesotho", "Liberia", "Libya", "Madagascar", "Malawi", "Mali", "Mauritania",
               "Mozambique", "Namibia", "Niger", "Nigeria", "Rwanda", "Senegal", "Sierra Leone",
               "Somalia", "South Africa", "South Sudan", "Sudan", "Tanzania", "Togo", "Tunisia",
               "Uganda", "Zambia", "Zimbabwe"],
    "South America": ["Argentina", "Bolivia", "Brazil", "Chile", "Colombia", "Ecuador", "Guyana",
                      "Paraguay", "Peru", "Suriname", "Uruguay", "Venezuela"],
    "Central America & Caribbean": ["Guatemala", "Belize", "Honduras", "El Salvador", "Nicaragua",
                                    "Costa Rica", "Panama", "Haiti", "Dominican Republic", "Jamaica",
                                    "Bahamas", "Trinidad and Tobago"],
    "South & Southeast Asia": ["India", "Bangladesh", "Sri Lanka", "Nepal", "Bhutan", "Myanmar",
                               "Thailand", "Laos", "Cambodia", "Vietnam", "Malaysia", "Indonesia",
                               "Brunei", "Philippines", "Timor-Leste"],
    "Oceania": ["Australia", "New Zealand", "Papua New Guinea", "Fiji", "Solomon Islands", "Vanuatu"],
    "Europe stragglers (only if still gray)": ["Norway", "Sweden", "Finland", "Denmark", "Iceland",
                                               "Ireland", "Netherlands", "Belgium", "Luxembourg",
                                               "Austria", "Czechia", "Bulgaria", "Albania"],
}

out = {"_note": "Apply in mapchart ONLY to countries still gray. COLD = supports the Turks, "
                "WARM = does not. Stances are editable defaults; ask to flip any and the colour "
                "swaps pools. Re-export and the game auto-extracts these.",
       "countries": []}
ws = cs = 1
for region, countries in regions.items():
    for c in countries:
        stance = "support" if c in supporters else "oppose"
        if stance == "support":
            col, cs = gen(COLD, cs)
        else:
            col, ws = gen(WARM, ws)
        out["countries"].append({"name": c, "color": col, "region": region, "stance": stance})

json.dump(out, open(os.path.join(DATA, "blank_countries.json"), "w"), indent=2)

sup = [c for c in out["countries"] if c["stance"] == "support"]
opp = [c for c in out["countries"] if c["stance"] == "oppose"]
md = ["# Blank countries to add in mapchart.net\n",
      "Colour ONLY the countries still **gray**; skip any already coloured.",
      "Convention: **cold = supports the Turks, warm = does not.** Defaults below are guesses you "
      "can change — tell me to flip any and I'll re-colour.\n",
      f"\n## Supporters — COLD colours ({len(sup)})\n"]
for c in sup:
    md.append(f"- `{c['color']}`  {c['name']}  _({c['region'].split(' (')[0]})_")
md.append(f"\n## Non-supporters — WARM colours ({len(opp)})\n")
for c in opp:
    md.append(f"- `{c['color']}`  {c['name']}  _({c['region'].split(' (')[0]})_")
open(os.path.join(DATA, "blank_countries.md"), "w").write("\n".join(md) + "\n")

print(f"{len(out['countries'])} countries: {len(sup)} supporters (cold), {len(opp)} non-supporters (warm)")
