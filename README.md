# Tenant Trail Data Science

**Table of Contents**

1. [Project Overview](#project-overview)
2. [Key Features](#key-features)
3. [Housing Maintenance Analysis](#housing-maintenance-analysis)
4. [Workflow and Architecture](#workflow-and-architecture)
5. [Technology Stack](#technology-stack)
6. [Repository Structure](#repository-structure)
7. [Installation and Setup](#installation-and-setup)
8. [Project Scope and Limitations](#project-scope-and-limitations)
9. [Future Enhancements](#future-enhancements)
10. [Developers and Acknowledgements](#developers-and-acknowledgements)
11. [License](#license)
12. [References](#references)

## Project Overview

Tenant Trail helps tenants report maintenance issues and landlords track repairs. This study uses public housing maintenance data to examine which problems were reported, how reporting volume varied, and how duplicate flags affected category shares.

[Explorer notebook](ds/Data%20Science%20Explorer.ipynb) · [Charts and metrics](ds/results/) · [Presentation](presentation.mp4)

## Key Features

The Explorer notebook compares categories, months and boroughs and recalculates category shares after excluding duplicate-flagged records. The saved snapshot and request URLs let readers reproduce the calculations or reuse the queries.

## Housing Maintenance Analysis

### Data source and counting method

The New York City Department of Housing Preservation and Development (HPD) recorded **856,280 maintenance problem records** received in 2025. A complaint can include several problems. The API queries return aggregate counts by month, borough, category and duplicate flag. The collection script makes three requests per month and checks that both grouped breakdowns sum to the separately queried monthly total. It then reconciles the two views by month and major category. [Dataset](https://data.cityofnewyork.us/d/ygpa-z7cr) · [API endpoint](https://data.cityofnewyork.us/resource/ygpa-z7cr.json) · [Saved queries and counts](ds/data/hpd_2025.json)

The snapshot, retrieved on 11 December 2026, contains three views of the same 856,280 problem records.

| Snapshot view | Grouping | Rows |
| --- | --- | ---: |
| `total` | Received month | 12 |
| `month_borough_category` | Month, borough, major category and duplicate flag | 1,024 |
| `major_minor_category` | Month, major category and minor category | 715 |

Each view independently totals 856,280 when its `problem_rows` values are summed. Adding totals across views would count the same records three times. For example, the January row for Bronx appliance problems with duplicate flag `N` represents 905 records within the January total of 117,276. The saved query can be reused by changing its received-date range. [January count query](https://data.cityofnewyork.us/resource/ygpa-z7cr.json?%24where=received_date+between+%272025-01-01T00%3A00%3A00.000%27+and+%272025-01-31T23%3A59%3A59.999%27&%24limit=5000&%24select=count%28%2A%29+as+problem_rows)

### Findings

**Category mix.** Heat/Hot Water accounted for 318,652 records (37.2%). Together with Unsanitary Condition and Plumbing, it accounted for 62.4%. The minor categories explain why a direct mapping to Tenant Trail would need review. For example, HPD groups both Pests (72,598) and Garbage/Recycling Storage (20,061) under Unsanitary Condition. [Category breakdown](ds/results/summary.json)

![Largest maintenance categories by problem count](ds/results/top_categories.png)

**Monthly workload.** January recorded 117,276 problems, about 2.50 times August's 46,964. Heat/Hot Water accounted for 57.5% of January's volume.

![Monthly problem counts and heat or hot water counts](ds/results/monthly_trends.png)

**Borough differences.** Manhattan had the largest Heat/Hot Water share (39.8%). Staten Island had the smallest (23.9%). The Bronx recorded the greatest overall volume (298,429). Each share divides the borough's Heat/Hot Water records by all problem records in that borough. The Bronx leads in overall volume, while Manhattan leads in the share of records attributed to this category.

![Heat or hot water share within each borough](ds/results/borough_mix.png)

**Repeat reports.** HPD marked 149,433 records as duplicates (17.5%). Of the 318,652 Heat/Hot Water records, 142,804 carried the flag. Heat/Hot Water accounted for 95.6% of all flagged records. After exclusion, it still ranked first with 175,848 of 706,847 retained problem records (24.9%). The top three categories kept the same ranking, while the leading category's share fell by 12.3 percentage points.

![Retained and duplicate-flagged records across categories](ds/results/duplicate_flags.png)

### How the findings inform Tenant Trail

The findings suggest two separate dashboard measures for Tenant Trail. A count of submitted reports shows how much intake the team handles. A count of linked repair issues would show how many cases those reports concern, if the app records and validates those links. The HPD flag comes from the source dataset. Tenant Trail would need its own criteria for linking reports about the same repair.

The public category breakdown can also guide a review of the app's categories. Splitting a broad HPD label such as Unsanitary Condition into pest and sanitation examples would give the team more specific cases to check against Tenant Trail's reporting categories. [Explorer notebook](ds/Data%20Science%20Explorer.ipynb)

## Workflow and Architecture

The collection script saves aggregate API responses as JSON. The analysis script normalizes label formatting, converts counts to integers, and groups records with missing labels or unrecognized flags under `Unknown` where applicable. The duplicate sensitivity analysis subtracts only records with a positive HPD duplicate flag. The chart renderer reads the metrics, and the notebook embeds the four resulting figures. [Collection script](ds/fetch_data.py) · [Computed metrics](ds/results/summary.json)

## Technology Stack

Python processes the JSON aggregates. The Socrata API supplies the source counts, QuickChart renders the PNGs, and nbformat, nbclient and IPython execute and save the Jupyter notebook.

## Repository Structure

| Path | Contents |
| --- | --- |
| [ds/data](ds/data/) | Frozen API snapshot, request URLs and retrieval metadata |
| [ds/analysis.py](ds/analysis.py) | Cleaning, grouping and share calculations |
| [ds/render_charts.py](ds/render_charts.py) | Chart definitions and PNG export |
| [ds/build_notebook.py](ds/build_notebook.py) | Explorer notebook generation and execution |
| [tenant_trail](tenant_trail/) | Partner Flutter application |

## Installation and Setup

From the repository root, run the following commands. The saved snapshot and figures support offline notebook execution after dependency installation.

```sh
cd ds
python -m pip install -r requirements.txt
python analysis.py
python build_notebook.py
```

To refresh the results, run `python fetch_data.py`, then `python analysis.py`, `python render_charts.py` and `python build_notebook.py` in order. The chart renderer uses QuickChart online. Later corrections to HPD records can change the findings.

## Project Scope and Limitations

The snapshot describes problems reported to HPD in New York City during one calendar year. A problem count does not measure completed repairs or local Tenant Trail demand. The analysis runs separately from the application.

## Future Enhancements

Compare multiple years to test whether the January peak recurs. If comparable local aggregates become available, map local categories to HPD definitions and repeat the duplicate sensitivity analysis before drawing conclusions for Tenant Trail.

## Developers and Acknowledgements

The Tenant Trail team developed the partner application. The DS project team prepared the API workflow, notebook and charts. NYC HPD publishes the underlying maintenance data through NYC Open Data. [Tenant Trail](https://github.com/chapsuy/Tenant-Trail/tree/main) · [Repository contributors](https://github.com/loreyn-loreyn/Tenant-Trail-DS/graphs/contributors)

## License

This repository does not specify a project-wide software license.

## References

- NYC HPD. [Complaints file and open data documentation](https://www.nyc.gov/site/hpd/about/open-data.page).
- City of New York. [HPD Mayor's Management Report](https://www.nyc.gov/assets/operations/downloads/pdf/mmr2026/hpd.pdf).
- Tyler Technologies. [Socrata query reference](https://dev.socrata.com/docs/queries/).
- QuickChart. [Chart rendering documentation](https://quickchart.io/documentation/).
