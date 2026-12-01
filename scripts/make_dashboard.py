"""Generate the README visuals (images/dashboard.svg, images/funnel.svg)
from the query results stored in results/.

Pure Python standard library: no dependency to install.

    python scripts/make_dashboard.py
"""
import csv
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
RESULTS = ROOT / "results"
IMAGES = ROOT / "images"

FONT = 'font-family="Helvetica,Arial,sans-serif"'
BLUE, ORANGE, GREY, LIGHT, INK = "#2a5db0", "#c2410c", "#6b7280", "#e5e7eb", "#111827"
MONTHS = {"11": "Nov", "12": "Dec", "01": "Jan"}


def read(name):
    with open(RESULTS / name, newline="", encoding="utf-8") as f:
        return list(csv.DictReader(f))


def fr(n, decimals=0):
    """Number format with thousands separator: 360,129 / 1.24."""
    return f"{n:,.{decimals}f}"


def esc(text):
    return text.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")


def dashboard():
    daily = read("02_users_sessions_daily.csv")
    rev = read("04_revenue_by_medium_device.csv")
    total = next(r for r in rev if r["dimension"] == "total")
    media = [r for r in rev if r["dimension"] == "medium"]

    out = [
        f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1000 620" {FONT}>',
        '<rect width="1000" height="620" fill="#fff"/>',
        f'<text x="40" y="44" font-size="22" font-weight="700" fill="{INK}">'
        "Google Merchandise Store — GA4 (Nov 2020 – Jan 2021)</text>",
        f'<text x="40" y="68" font-size="13" fill="{GREY}">Source: '
        "bigquery-public-data.ga4_obfuscated_sample_ecommerce · queries in sql/</text>",
    ]

    # KPI tiles
    kpis = [
        ("Users", fr(int(total["users"]))),
        ("Sessions", fr(int(total["sessions"]))),
        ("Purchases", fr(int(total["transactions"]))),
        ("Revenue", "$" + fr(int(total["revenue_usd"]))),
        ("Conversion rate", fr(float(total["conv_rate_pct"]), 2) + "%"),
    ]
    for i, (label, value) in enumerate(kpis):
        x = 40 + i * 186
        out += [
            f'<rect x="{x}" y="88" width="172" height="72" rx="8" fill="#f9fafb" stroke="{LIGHT}"/>',
            f'<text x="{x + 14}" y="113" font-size="12" fill="{GREY}">{esc(label)}</text>',
            f'<text x="{x + 14}" y="144" font-size="24" font-weight="700" fill="{INK}">{value}</text>',
        ]

    # Daily sessions line chart
    x0, y0, w, h, ymax = 70, 200, 560, 340, 8000
    days = [(r["day"], int(r["sessions"])) for r in daily]
    n = len(days)

    def pt(i, v):
        return x0 + i * w / (n - 1), y0 + h - v / ymax * h

    out.append(f'<text x="40" y="190" font-size="15" font-weight="700" fill="{INK}">Daily sessions</text>')
    for v in range(0, ymax + 1, 2000):
        y = y0 + h - v / ymax * h
        out += [
            f'<line x1="{x0}" x2="{x0 + w}" y1="{y:.1f}" y2="{y:.1f}" stroke="{LIGHT}"/>',
            f'<text x="{x0 - 8}" y="{y + 4:.1f}" font-size="11" fill="{GREY}" text-anchor="end">{fr(v)}</text>',
        ]
    points = " ".join("%.1f,%.1f" % pt(i, v) for i, (_, v) in enumerate(days))
    out.append(f'<polyline points="{points}" fill="none" stroke="{BLUE}" stroke-width="2"/>')
    index = {d: i for i, (d, _) in enumerate(days)}
    for d in ("2020-11-01", "2020-12-01", "2021-01-01", "2021-01-31"):
        x, _ = pt(index[d], 0)
        out.append(f'<text x="{x:.1f}" y="{y0 + h + 18}" font-size="11" fill="{GREY}" '
                   f'text-anchor="middle">{MONTHS[d[5:7]]} {int(d[8:])}</text>')

    peak_day, peak = max(days, key=lambda t: t[1])
    x, y = pt(index[peak_day], peak)
    out += [f'<circle cx="{x:.1f}" cy="{y:.1f}" r="4" fill="{ORANGE}"/>',
            f'<text x="{x:.1f}" y="{y - 10:.1f}" font-size="11" font-weight="700" fill="{ORANGE}" '
            f'text-anchor="middle">Peak: {MONTHS[peak_day[5:7]]} {int(peak_day[8:])} — {fr(peak)}</text>']
    bf = dict(days)["2020-11-27"]
    x, y = pt(index["2020-11-27"], bf)
    out += [f'<line x1="{x:.1f}" x2="{x:.1f}" y1="{y + 5:.1f}" y2="488" stroke="{ORANGE}" stroke-dasharray="3 3"/>',
            f'<circle cx="{x:.1f}" cy="{y:.1f}" r="4" fill="{ORANGE}"/>',
            f'<text x="{x:.1f}" y="500" font-size="11" font-weight="700" fill="{ORANGE}" '
            f'text-anchor="middle">Black Friday (Nov 27) — {fr(bf)}</text>']

    # Revenue by medium
    bx = 670
    best = max(int(r["revenue_usd"]) for r in media)
    out.append(f'<text x="{bx}" y="190" font-size="15" font-weight="700" fill="{INK}">Revenue by medium (conversion rate)</text>')
    for i, r in enumerate(sorted(media, key=lambda r: -int(r["revenue_usd"]))):
        y = 218 + i * 52
        revenue, conv = int(r["revenue_usd"]), float(r["conv_rate_pct"])
        bw = revenue / best * 190
        color = ORANGE if r["value"] == "cpc" else BLUE
        out += [
            f'<text x="{bx}" y="{y - 4}" font-size="12" fill="{INK}">{esc(r["value"])}</text>',
            f'<rect x="{bx}" y="{y + 2}" width="{bw:.1f}" height="18" rx="3" fill="{color}"/>',
            f'<text x="{int(bx + 6 + bw)}" y="{y + 16}" font-size="11" fill="{GREY}">'
            f'${fr(revenue)} · {fr(conv, 2)}%</text>',
        ]
    out.append("</svg>")
    return "\n".join(out)


def funnel():
    total = next(r for r in read("03_purchase_funnel.csv") if r["device"] == "TOTAL")
    by_device = {r["device"]: r for r in read("03_purchase_funnel.csv")}
    steps = [("Product view", "view_item"), ("Add to cart", "add_to_cart"),
             ("Begin checkout", "begin_checkout"), ("Purchase", "purchase")]
    values = [int(total[k]) for _, k in steps]
    rates = " · ".join(f'{d} {fr(float(by_device[d]["pct_view_to_purchase"]), 2)}%'
                       for d in ("desktop", "mobile", "tablet"))
    out = [
        f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 900 400" {FONT}>',
        '<rect width="900" height="400" fill="#fff"/>',
        f'<text x="40" y="42" font-size="20" font-weight="700" fill="{INK}">Purchase funnel — users per step</text>',
        f'<text x="40" y="64" font-size="13" fill="{GREY}">Product view → purchase: '
        f'{fr(float(total["pct_view_to_purchase"]), 2)}% overall ({rates})</text>',
    ]
    for i, ((label, _), v) in enumerate(zip(steps, values)):
        y = 95 + i * 72
        bw = v / values[0] * 600
        out += [
            f'<text x="40" y="{y + 30}" font-size="13" fill="{INK}">{label}</text>',
            f'<rect x="170" y="{y + 10}" width="{bw:.1f}" height="34" rx="4" fill="{BLUE}"/>',
            f'<text x="{int(176 + bw)}" y="{y + 32}" font-size="13" font-weight="700" fill="{INK}">{fr(v)}</text>',
        ]
        if i < 3:
            pct = values[i + 1] / v * 100
            worst = i == 0
            out.append(f'<text x="180" y="{y + 66}" font-size="12" fill="{ORANGE if worst else GREY}">'
                       f'↓ {fr(pct, 1)}% continue to the next step'
                       f'{" — biggest drop-off" if worst else ""}</text>')
    out.append("</svg>")
    return "\n".join(out)


if __name__ == "__main__":
    IMAGES.mkdir(exist_ok=True)
    (IMAGES / "dashboard.svg").write_text(dashboard(), encoding="utf-8")
    (IMAGES / "funnel.svg").write_text(funnel(), encoding="utf-8")
    print("images/dashboard.svg and images/funnel.svg written")
