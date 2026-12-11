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
11. [References](#references)

## Project Overview

### The original application

Tenant Trail is a Flutter application for documenting maintenance issues in rental properties. Its role-based workflow gives tenants and landlords a shared repair record. The original application supports a local demo backend and a Supabase cloud configuration. [Original Tenant Trail repository](https://github.com/chapsuy/Tenant-Trail/tree/main)

1. A landlord sets up a rental unit and can invite a tenant to join it.
2. A tenant or landlord creates a maintenance report for a unit, chooses a category and urgency, and can attach photos.
3. The landlord can propose a repair visit and update the issue's status. The tenant can follow the timeline and respond to scheduling proposals.
4. Issue Details keeps the status, schedule, notes, and photo evidence together.

The primary users are **tenants** who need to report problems and follow progress and **landlords** who review requests and coordinate repairs.

### What the Data Science project adds

This project uses public New York City housing maintenance records to study how problem counts vary by category, month, and borough. It also measures how the agency's duplicate flag changes the category mix. The analysis lives in `ds/` and runs independently of the Flutter application.

| Original repository | Data Science project contribution |
| --- | --- |
| The app records and displays maintenance issues for its tenants and landlords. | A separate Python workflow collects aggregate counts from the NYC Open Data API and saves a reproducible snapshot. |
| The app has its own categories for routing maintenance reports. | The Explorer notebook compares HPD's major and minor categories to identify distinctions worth reviewing for Tenant Trail, such as pests and garbage storage. |
| The timeline tracks issues and progress for each account. | Charts show citywide reporting volume, borough category shares, and the effect of excluding HPD-flagged duplicates. These findings inform proposed reporting measures for Tenant Trail. |

[Explorer notebook](ds/Data%20Science%20Explorer.ipynb) · [Charts and metrics](ds/results/) · [Presentation](presentation.mp4)

## Key Features

The Explorer notebook compares categories, months and boroughs and recalculates category shares after excluding duplicate-flagged records. The saved snapshot and request URLs let readers reproduce the calculations or reuse the queries.

## Housing Maintenance Analysis

### Data source and counting method

The New York City Department of Housing Preservation and Development (HPD) recorded **856,280 maintenance problem records** received in 2025. HPD associates each complaint with one or more maintenance problems.

The API queries return aggregate counts by month, borough, category and duplicate flag. The collection script makes three requests per month and checks that both grouped breakdowns sum to the separately queried monthly total. It then reconciles the two views by month and major category. [HPD data documentation](https://www.nyc.gov/site/hpd/about/open-data.page) · [Dataset](https://data.cityofnewyork.us/d/ygpa-z7cr) · [API endpoint](https://data.cityofnewyork.us/resource/ygpa-z7cr.json) · [Saved queries and counts](ds/data/hpd_2025.json)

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

The collection script reconciles the API responses before saving the snapshot. The analysis then validates the saved counts, normalizes labels, and computes distributions and duplicate-adjusted shares. The notebook executes the analysis against the saved snapshot and embeds the same PNG files shown below the findings in this README. [Collection script](ds/fetch_data.py) · [Analysis script](ds/analysis.py) · [Computed metrics](ds/results/summary.json)

```mermaid
flowchart TD
    source["NYC Open Data HPD API"] --> fetch["Collect three aggregate views per month"]
    fetch --> validate["Reconcile monthly totals and major-category counts"]
    validate --> snapshot["Save JSON snapshot with counts and query URLs"]
    snapshot --> analyze["Calculate category, month, borough, and duplicate metrics"]
    analyze --> summary["Save metrics as summary.json"]
    summary --> chart["Render four PNG charts with QuickChart"]
    snapshot --> notebook["Execute the Data Science Explorer notebook"]
    chart --> notebook
    chart --> readme["Display the same charts in the README"]
    notebook --> findings["Interpret findings for Tenant Trail"]
```

The workflow uses Socrata query filters and grouping to collect counts. The saved data supports notebook reproduction with the existing charts. A fresh API pull and chart render require internet access. [Socrata query documentation](https://dev.socrata.com/docs/queries/) · [QuickChart documentation](https://quickchart.io/documentation/)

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

The analysis covers problem records received by NYC HPD from January through December 2025. It describes report volume, category composition, and the effect of excluding the source's duplicate flags. Its implications for Tenant Trail concern reporting design.

- **Reporting coverage.** The counts reflect problems reported to HPD. Boxer et al. (2025) studied underreporting of inadequate heat and hot water in NYC 311 data. Differences in residents' likelihood of reporting can affect the relationship between complaint volume and underlying housing conditions. [Boxer et al. (2025)](https://cs.nyu.edu/~neill/papers/AOAS2003.pdf)
- **Counting unit.** A complaint can contain multiple problems, and a recorded problem can be closed after an attempted inspection. The aggregate data supports comparisons of reported problems. Counts of unique households, verified violations, or completed repairs would require other fields or data sources. HPD's *Mayor's Management Report* separately tracks all reported problems and unique problems requiring a response, using fiscal-year reporting periods. [HPD data documentation](https://www.nyc.gov/site/hpd/about/open-data.page) · [Mayor's Management Report, FY 2026](https://www.nyc.gov/assets/operations/downloads/pdf/mmr2026/hpd.pdf)
- **Comparisons.** Borough shares use all reported problems in each borough as their denominator. A rate per renter or rental unit would require a population or housing denominator. One calendar year shows the observed monthly pattern. Evidence of recurring seasonality or its causes would require more years and additional variables.
- **Transfer to Tenant Trail.** The API snapshot uses NYC categories and HPD's duplicate definition. Applying findings to Tenant Trail would require local records, a category mapping, and a way to confirm when multiple submissions concern the same repair.

## Future Enhancements

Compare multiple years to test whether the January peak recurs. If comparable local aggregates become available, map local categories to HPD definitions and repeat the duplicate sensitivity analysis before drawing conclusions for Tenant Trail.

## Developers and Acknowledgements

The Tenant Trail team developed the partner application. The DS project team prepared the API workflow, notebook and charts. NYC HPD publishes the underlying maintenance data through NYC Open Data. [Tenant Trail](https://github.com/chapsuy/Tenant-Trail/tree/main) · [Repository contributors](https://github.com/loreyn-loreyn/Tenant-Trail-DS/graphs/contributors)

## References

- New York City Department of Housing Preservation and Development. [Housing Maintenance Code Complaints and Problems dataset](https://data.cityofnewyork.us/d/ygpa-z7cr) · [Complaints file and open data documentation](https://www.nyc.gov/site/hpd/about/open-data.page)
- City of New York. (2026). *Mayor's Management Report*, Housing Preservation and Development. [Agency report](https://www.nyc.gov/assets/operations/downloads/pdf/mmr2026/hpd.pdf)
- Boxer, K. S., Hong, B., Kontokosta, C. E., and Neill, D. B. (2025). *Estimating Reporting Bias in 311 Complaint Data*. The Annals of Applied Statistics, 19(2), 1691–1713. [Paper](https://cs.nyu.edu/~neill/papers/AOAS2003.pdf)
- Tyler Technologies. [Socrata query reference](https://dev.socrata.com/docs/queries/)
- QuickChart. [Chart rendering documentation](https://quickchart.io/documentation/)
