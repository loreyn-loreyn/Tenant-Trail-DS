"""Validate, explore, and chart the frozen HPD aggregate data."""

from collections import Counter
import json
from pathlib import Path

from fetch_data import ROOT, SNAPSHOT, validate_aggregates

OUTPUT = ROOT / "results"
MONTHS = tuple(f"2025-{month:02d}" for month in range(1, 13))
BOROUGHS = ("Bronx", "Brooklyn", "Manhattan", "Queens", "Staten Island")
UNKNOWN = "Unknown"


def label(value):
    return " ".join(str(value or "").split()).upper() or UNKNOWN


def row_count(row):
    count = int(row["problem_rows"])
    if count < 1:
        raise ValueError(f"Invalid aggregate count: {count}")
    return count


def read_snapshot(path=SNAPSHOT):
    snapshot = json.loads(Path(path).read_text(encoding="utf-8"))
    queries = snapshot["queries"]
    validate_aggregates(queries)
    groups = {}
    for row in queries["month_borough_category"]["rows"]:
        month = row["month"][:7]
        borough = label(row.get("borough")).title()
        category = label(row.get("major_category"))
        raw_flag = label(row.get("problem_duplicate_flag"))
        flag = {"Y": "Yes", "YES": "Yes", "N": "No", "NO": "No"}.get(raw_flag, UNKNOWN)
        if month not in MONTHS:
            raise ValueError(f"Out-of-scope month: {month}")
        key = (month, borough if borough in BOROUGHS else UNKNOWN, category, flag)
        groups[key] = groups.get(key, 0) + row_count(row)

    minors = Counter()
    for row in queries["major_minor_category"]["rows"]:
        key = (label(row.get("major_category")), label(row.get("minor_category")))
        minors[key] += row_count(row)

    return snapshot, groups, minors


def explore(groups, minors):
    categories = Counter()
    monthly = Counter()
    boroughs = Counter()
    flags = Counter()
    duplicates = Counter()
    borough_categories = Counter()
    month_categories = Counter()
    for (month, borough, category, flag), n in groups.items():
        categories[category] += n
        monthly[month] += n
        boroughs[borough] += n
        flags[flag] += n
        borough_categories[borough, category] += n
        month_categories[month, category] += n
        if flag == "Yes":
            duplicates[category] += n

    total = sum(categories.values())
    top = categories.most_common()
    leader, leader_n = top[0]
    peak, peak_n = monthly.most_common(1)[0]
    quiet = min(MONTHS, key=monthly.__getitem__)
    without_flagged = categories - duplicates
    return {
        "total": total,
        "category_counts": dict(top),
        "top_category": leader,
        "top_category_share": leader_n / total,
        "top_three_share": sum(n for _, n in top[:3]) / total,
        "month_counts": {month: monthly[month] for month in MONTHS},
        "leader_by_month": {month: month_categories[month, leader] for month in MONTHS},
        "peak_month": peak,
        "peak_to_low_ratio": peak_n / monthly[quiet],
        "lowest_month": quiet,
        "leader_share_in_peak": month_categories[peak, leader] / peak_n,
        "borough_counts": dict(boroughs.most_common()),
        "leader_share_by_borough": {
            borough: borough_categories[borough, leader] / boroughs[borough]
            for borough in BOROUGHS if boroughs[borough]
        },
        "duplicate_flags": dict(flags),
        "flagged_by_category": dict(duplicates),
        "rank_without_flagged": dict(without_flagged.most_common()),
        "top_minor_by_major": {
            category: [
                {"label": minor, "count": n}
                for (major, minor), n in minors.most_common() if major == category
            ][:4]
            for category in categories
        },
        "unknown_category_rows": categories[UNKNOWN],
        "unknown_borough_rows": boroughs[UNKNOWN],
        "aggregate_groups": len(groups),
    }


def main():
    snapshot, groups, minors = read_snapshot()
    result = explore(groups, minors)
    result["retrieved_at_utc"] = snapshot["retrieved_at_utc"]
    OUTPUT.mkdir(exist_ok=True)
    (OUTPUT / "summary.json").write_bytes((json.dumps(result, indent=2) + "\n").encode("utf-8"))
    print(json.dumps({key: value for key, value in result.items() if key != "top_minor_by_major"}, indent=2))


if __name__ == "__main__":
    main()
