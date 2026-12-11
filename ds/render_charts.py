"""Render the verified aggregate results as README figures through QuickChart."""
import calendar
from concurrent.futures import ThreadPoolExecutor
import json
from pathlib import Path
from urllib.request import Request, urlopen

ROOT = Path(__file__).resolve().parent
TARGET = ROOT / "results"
INK, MUTED = "#173632", "#475E58"
GREEN, LIGHT_GREEN, ORANGE = "#236950", "#A3CBBB", "#A84926"
CALLBACKS = {
    "__COMMAS__": "function (v) { return v.toLocaleString('en-US'); }",
    "__THOUSANDS__": "function (v) { return v ? v / 1000 + 'k' : '0'; }",
    "__PERCENT_TICK__": "function (v) { return v + '%'; }",
    "__PERCENT_LABEL__": "function (v) { return v.toFixed(1) + '%'; }",
    "__PEAK_AND_LOW__": (
        "function (c) { const d = c.dataset.data; const v = d[c.dataIndex]; "
        "return v === Math.max(...d) || v === Math.min(...d); }"
    ),
    "__LARGE_SEGMENT__": "function (c) { return c.dataset.data[c.dataIndex] > 45000; }",
}


def font(size, weight="normal"):
    return {"family": "DejaVu Sans", "size": size, "weight": weight}


def series(label, values, color, **settings):
    return {"label": label, "data": values, "backgroundColor": color, **settings}


def category_axis(stacked=False):
    return {
        "stacked": stacked, "grid": {"display": False}, "border": {"display": False},
        "ticks": {"font": font(17), "color": INK, "padding": 8, "autoSkip": False},
    }


def value_axis(title, maximum, step, callback="__THOUSANDS__", stacked=False):
    return {
        "stacked": stacked, "min": 0, "max": maximum,
        "ticks": {"stepSize": step, "callback": callback, "font": font(15), "color": MUTED},
        "title": {"display": True, "text": title, "color": INK, "font": font(16, "bold")},
        "grid": {"color": "#D9E5E0"}, "border": {"display": False},
    }


def end_labels(formatter):
    return {
        "display": True, "anchor": "end", "align": "end", "offset": 6,
        "color": INK, "font": font(18, "bold"), "formatter": formatter,
    }


def chart(title, subtitle, labels, datasets, scales, *, line=False, key=False, labels_config=None):
    return {
        "type": "line" if line else "bar",
        "data": {"labels": labels, "datasets": datasets},
        "options": {
            "indexAxis": "x" if line else "y",
            "scales": scales,
            "layout": {"padding": {"left": 28, "right": 32, "top": 22, "bottom": 15}},
            "plugins": {
                "title": {
                    "display": True, "align": "start", "text": title, "color": INK,
                    "font": font(29, "bold"), "padding": {"bottom": 10},
                },
                "subtitle": {
                    "display": True, "align": "start", "text": subtitle, "color": MUTED,
                    "font": font(16), "padding": {"bottom": 28},
                },
                "legend": {
                    "display": key, "position": "bottom", "align": "start",
                    "labels": {"font": font(16), "color": INK, "boxWidth": 26, "padding": 22},
                },
                "datalabels": labels_config or {"display": False},
            },
        },
    }


def charts(summary):
    counts = summary["category_counts"]
    leader = summary["top_category"].title()
    names = list(counts)[:7]
    yield "top_categories", chart(
        "Heat and hot water was the largest category",
        "NYC HPD, 2025  |  Top seven categories by problem records",
        [name.title() for name in names],
        [series("Problem records", [counts[n] for n in names],
                [GREEN] + [LIGHT_GREEN] * 6, borderRadius=5, maxBarThickness=42)],
        {"x": value_axis("Problem records", 400000, 100000), "y": category_axis()},
        labels_config=end_labels("__COMMAS__"),
    )

    months = list(summary["month_counts"])
    peak_labels = {"display": "__PEAK_AND_LOW__", "align": "top", "offset": 7,
                   "font": font(18, "bold"), "color": INK, "formatter": "__COMMAS__"}
    yield "monthly_trends", chart(
        "January had the most problem records",
        "NYC HPD, 2025  |  Monthly counts include records flagged as duplicates",
        [calendar.month_abbr[int(m[-2:])] for m in months],
        [series("All categories", [summary["month_counts"][m] for m in months], GREEN,
                borderColor=GREEN, borderWidth=4, pointRadius=4, datalabels=peak_labels),
         series(leader, [summary["leader_by_month"][m] for m in months], ORANGE,
                borderColor=ORANGE, borderWidth=3, borderDash=[9, 5], pointRadius=3)],
        {"x": category_axis(), "y": value_axis("Problem records", 140000, 20000)},
        line=True, key=True,
    )

    shares = summary["leader_share_by_borough"]
    boroughs = sorted(shares, key=shares.__getitem__, reverse=True)
    yield "borough_mix", chart(
        "Heat and hot water share by borough",
        "NYC HPD, 2025  |  The denominator is all recorded problems in each borough",
        boroughs,
        [series(leader, [shares[b] * 100 for b in boroughs], GREEN,
                borderRadius=5, maxBarThickness=48)],
        {"x": value_axis("Share of borough problem records", 50, 10, "__PERCENT_TICK__"),
         "y": category_axis()},
        labels_config=end_labels("__PERCENT_LABEL__"),
    )

    names = names[:5]
    flagged = summary["flagged_by_category"]
    yield "duplicate_flags", chart(
        "Most duplicate flags were for heat and hot water",
        "NYC HPD, 2025  |  Duplicate flags among the five largest categories",
        [name.title() for name in names],
        [series("Retained after exclusion", [counts[n] - flagged.get(n, 0) for n in names],
                GREEN, maxBarThickness=48),
         series("HPD-flagged duplicate", [flagged.get(n, 0) for n in names],
                ORANGE, maxBarThickness=48)],
        {"x": value_axis("Problem records", 400000, 100000, stacked=True),
         "y": category_axis(stacked=True)},
        key=True, labels_config={
            "display": "__LARGE_SEGMENT__", "color": "#FFFFFF",
            "font": font(17, "bold"), "formatter": "__COMMAS__",
        },
    )


def render(item):
    name, config = item
    config_text = json.dumps(config)
    for token, callback in CALLBACKS.items():
        config_text = config_text.replace(json.dumps(token), callback)
    payload = {
        "version": "4", "chart": config_text, "format": "png",
        "width": 1140, "height": 568, "devicePixelRatio": 2, "backgroundColor": "#F8FCFA",
    }
    request = Request(
        "https://quickchart.io/chart", data=json.dumps(payload).encode(),
        headers={"Content-Type": "application/json", "Accept": "image/png"},
    )
    with urlopen(request, timeout=40) as response:
        content = response.read()
        if response.headers.get("X-QuickChart-Error") or not content.startswith(bytes.fromhex("89504e470d0a1a0a")):
            raise RuntimeError(f"QuickChart could not render {name}.")
    (TARGET / f"{name}.png").write_bytes(content)
    print(f"Rendered {name} via QuickChart")


def main():
    summary = json.loads((ROOT / "results" / "summary.json").read_text(encoding="utf-8"))
    TARGET.mkdir(parents=True, exist_ok=True)
    with ThreadPoolExecutor(max_workers=4) as pool:
        list(pool.map(render, charts(summary)))


if __name__ == "__main__":
    main()
