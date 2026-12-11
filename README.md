# Tenant Trail Data Science

Tenant Trail gives tenants and landlords a shared record of a maintenance issue. This analysis asks what a repair dashboard should count, how the maintenance mix changes over time, and how repeat reports affect the picture. The analysis lives in the ds directory alongside the original application. [Partner application](https://github.com/chapsuy/Tenant-Trail/tree/main)

[Data Science Explorer notebook](ds/Data%20Science%20Explorer.ipynb) ? [Charts and metrics](ds/results/) ? [Presentation](presentation.mp4)

## Dataset and method

The NYC Department of Housing Preservation and Development (HPD) publishes maintenance complaints through a reusable JSON API. One complaint can contain multiple problems. Our counting unit is a **problem record**. The 2025 snapshot contains 856,280 problem records in twelve months. The queries retrieve aggregate counts without addresses or apartment numbers. [Dataset](https://data.cityofnewyork.us/d/ygpa-z7cr) ? [API endpoint](https://data.cityofnewyork.us/resource/ygpa-z7cr.json) ? [Snapshot and exact queries](ds/data/hpd_2025.json)

For each month, the collection script retrieves an independent total, a breakdown by borough, major category and duplicate flag, and a major/minor category breakdown. The analysis normalizes labels, reconciles the breakdowns to the totals and calculates within-borough shares. The notebook traces each question from the underlying counts to its interpretation.

## Findings

**Category mix.** Heat/Hot Water accounted for 318,652 records (37.2%). Together with Unsanitary Condition and Plumbing, it accounted for 62.4%. Reviewing minor categories matters for Tenant Trail because the HPD Unsanitary Condition label includes both pests and garbage storage.

![Largest maintenance categories by problem count](ds/results/top_categories.png)

**Monthly workload.** January recorded 117,276 problems, about 2.50 times August's 46,964. Heat/Hot Water accounted for 57.5% of January's volume. A landlord interpreting a monthly workload chart needs the total alongside the category breakdown.

![Monthly problem counts and heat or hot water counts](ds/results/monthly_trends.png)

**Borough differences.** Manhattan had the largest Heat/Hot Water share (39.8%). Staten Island had the smallest (23.9%). The Bronx recorded the greatest overall volume (298,429). Each share uses the borough's own total.

![Heat or hot water share within each borough](ds/results/borough_mix.png)

**Repeat reports.** HPD marked 149,433 records as duplicates (17.5%). Excluding those records reduced the Heat/Hot Water share to 24.9%, while its rank stayed first. For Tenant Trail, incoming reports and distinct repair issues would answer different questions. A confirmed link between reports would support a distinct-issue count.

![Retained and duplicate-flagged records across categories](ds/results/duplicate_flags.png)

These findings describe reported conditions in New York City during 2025. Local category choices and workload forecasts require local evidence. The project adds an analysis and reusable API workflow to the repository. The application itself continues to use its existing data sources.

## Reproduce the analysis

From the repository root, run the following commands. The saved snapshot and figures support offline notebook execution after dependency installation.

```sh
cd ds
python -m pip install -r requirements.txt
python analysis.py
python build_notebook.py
```

To refresh the results, run `python fetch_data.py`, then `python analysis.py`, `python render_charts.py` and `python build_notebook.py` in order. The chart renderer uses QuickChart online. Later corrections to HPD records can change the findings.

## References

- NYC HPD. [Complaints file and open data documentation](https://www.nyc.gov/site/hpd/about/open-data.page).
- City of New York. [HPD Mayor's Management Report](https://www.nyc.gov/assets/operations/downloads/pdf/mmr2026/hpd.pdf).
- Tyler Technologies. [Socrata query reference](https://dev.socrata.com/docs/queries/).
- QuickChart. [Chart rendering documentation](https://quickchart.io/documentation/).
