"""Freeze a count-only 2025 slice of NYC Open Data dataset ygpa-z7cr."""

from collections import Counter
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime, timedelta, timezone
from hashlib import sha256
import json
from pathlib import Path
from tempfile import NamedTemporaryFile
import time
from urllib.error import HTTPError, URLError
from urllib.parse import urlencode
from urllib.request import Request, urlopen

ROOT = Path(__file__).resolve().parent
SNAPSHOT = ROOT / "data" / "hpd_2025.json"
ENDPOINT = "https://data.cityofnewyork.us/resource/ygpa-z7cr.json"
DATASET = "https://data.cityofnewyork.us/d/ygpa-z7cr"
START = "2025-01-01"
END = "2026-01-01"
LIMIT = 5000
QUERIES = {
    "total": {"$select": "count(*) as problem_rows"},
    "month_borough_category": {
        "$select": "borough, major_category, problem_duplicate_flag, count(*) as problem_rows",
        "$group": "borough, major_category, problem_duplicate_flag",
        "$order": "borough, major_category, problem_duplicate_flag",
    },
    "major_minor_category": {
        "$select": "major_category, minor_category, count(*) as problem_rows",
        "$group": "major_category, minor_category",
        "$order": "major_category, minor_category",
    },
}


def query(name, month):
    start = datetime(2025, month, 1)
    end = datetime(2025 + (month == 12), month % 12 + 1, 1)
    last = end - timedelta(milliseconds=1)
    window = (
        f"received_date between '{start.isoformat(timespec='milliseconds')}' "
        f"and '{last.isoformat(timespec='milliseconds')}'"
    )
    url = ENDPOINT + "?" + urlencode({"$where": window, "$limit": LIMIT, **QUERIES[name]})
    request = Request(url, headers={"Accept": "application/json", "User-Agent": "TenantTrailDS/1.0"})
    for attempt in range(3):
        try:
            with urlopen(request, timeout=35) as response:
                rows = json.load(response)
            break
        except (TimeoutError, URLError) as error:
            if attempt == 2 or (
                isinstance(error, HTTPError) and error.code not in {429, 500, 502, 503, 504}
            ):
                raise
            time.sleep(2 ** attempt)
    if not isinstance(rows, list) or not rows or len(rows) >= LIMIT:
        raise ValueError(f"Empty or potentially truncated API response: {url}")
    month_key = start.strftime("%Y-%m")
    print(f"{month_key} {name}: {len(rows)} grouped rows", flush=True)
    return {"month": month_key, "url": url, "rows": rows}


def validate_aggregates(queries):
    months = {f"2025-{n:02d}" for n in range(1, 13)}
    total_rows = queries["total"]["rows"]
    monthly = {row["month"]: int(row["problem_rows"]) for row in total_rows}
    if len(total_rows) != 12 or monthly.keys() != months or min(monthly.values()) <= 0:
        raise ValueError("Expected one positive independent total for each month of 2025.")
    categories = []
    for name in ("month_borough_category", "major_minor_category"):
        by_month = Counter()
        by_category = Counter()
        for row in queries[name]["rows"]:
            count = int(row["problem_rows"])
            if count <= 0:
                raise ValueError(f"Invalid aggregate count in {name}: {count}")
            month = row["month"]
            category = " ".join(str(row.get("major_category") or "").upper().split())
            by_month[month] += count
            by_category[month, category] += count
        if by_month != monthly:
            raise ValueError(f"Monthly counts disagree with the independent totals in {name}.")
        categories.append(by_category)
    if categories[0] != categories[1]:
        raise ValueError("Monthly category counts disagree across the two breakdowns.")
    return sum(monthly.values())


def main():
    with ThreadPoolExecutor(max_workers=5) as pool:
        queue = {(month, kind): pool.submit(query, kind, month)
                 for month in range(1, 13) for kind in QUERIES}
        results = {}
        for kind in QUERIES:
            batches = [queue[month, kind].result() for month in range(1, 13)]
            results[kind] = {
                "requests": [{"month": item["month"], "url": item["url"]} for item in batches],
                "rows": [{"month": item["month"], **row} for item in batches for row in item["rows"]],
            }
    total = validate_aggregates(results)
    payload = {
        "dataset": DATASET,
        "endpoint": ENDPOINT,
        "period": {"start_inclusive": START, "end_exclusive": END},
        "retrieved_at_utc": datetime.now(timezone.utc).isoformat(timespec="seconds"),
        "queries": results,
    }
    SNAPSHOT.parent.mkdir(parents=True, exist_ok=True)
    data = (json.dumps(payload, ensure_ascii=False, indent=2) + "\n").encode()
    with NamedTemporaryFile(dir=SNAPSHOT.parent, delete=False) as temporary:
        pending = Path(temporary.name)
    try:
        pending.write_bytes(data)
        pending.replace(SNAPSHOT)
    finally:
        pending.unlink(missing_ok=True)
    print(f"{total:,} problem rows across each view")
    print(f"{SNAPSHOT.name} SHA-256 {sha256(data).hexdigest()}")


if __name__ == "__main__":
    main()
