# Tenant Trail Data Science

**Table of Contents**

1. [Project Overview](#project-overview)
2. [Key Features](#key-features)
3. [Data Science Implementation for Housing Maintenance Analysis](#data-science-implementation-for-housing-maintenance-analysis)
   - [1. Research questions and method](#1-research-questions-and-method)
   - [2. Dataset and API](#2-dataset-and-api)
   - [3. Variables and counting unit](#3-variables-and-counting-unit)
   - [4. Cleaning and aggregation](#4-cleaning-and-aggregation)
   - [5. Findings](#5-findings)
   - [6. Application to Tenant Trail](#6-application-to-tenant-trail)
   - [7. Validation](#7-validation)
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

Tenant Trail gives tenants and landlords a shared record of a maintenance issue. This analysis asks what a repair dashboard should count, how the maintenance mix changes over time, and how repeat reports affect the picture. The analysis lives in the ds directory alongside the original application.

[Data Science Explorer notebook](ds/Data%20Science%20Explorer.ipynb) · [Charts and metrics](ds/results/) · [Presentation](presentation.mp4)

## Key Features

The executed notebook pairs four questions with charts and findings. The saved API snapshot supports offline analysis, and its exact queries let another analyst refresh the study or adapt the grouping to a different reporting question.

## Data Science Implementation for Housing Maintenance Analysis

### 1. Research questions and method

Which maintenance categories lead, when does reporting peak, how does the mix vary by borough, and what changes when HPD-flagged duplicates are excluded? Grouped counts and shares answer these descriptive questions.

### 2. Dataset and API

The NYC Department of Housing Preservation and Development (HPD) publishes maintenance complaints through a reusable JSON API. One complaint can contain multiple problems. Our counting unit is a **problem record**. The 2025 snapshot contains 856,280 problem records in twelve months. The queries retrieve aggregate counts without addresses or apartment numbers. [Dataset](https://data.cityofnewyork.us/d/ygpa-z7cr) · [API endpoint](https://data.cityofnewyork.us/resource/ygpa-z7cr.json) · [Snapshot and exact queries](ds/data/hpd_2025.json)

### 3. Variables and counting unit

The analysis groups problem counts by received month, borough, major category and duplicate flag. A second breakdown gives minor categories within each major category. Summing the count field preserves the number of problems represented by each aggregate row.

### 4. Cleaning and aggregation

For each month, the collection script retrieves an independent total, a breakdown by borough, major category and duplicate flag, and a major/minor category breakdown. The analysis normalizes labels, reconciles the breakdowns to the totals and calculates within-borough shares. The notebook traces each question from the underlying counts to its interpretation.

### 5. Findings

**Category mix.** Heat/Hot Water accounted for 318,652 records (37.2%). Together with Unsanitary Condition and Plumbing, it accounted for 62.4%. Reviewing minor categories matters for Tenant Trail because the HPD Unsanitary Condition label includes both pests and garbage storage.

![Largest maintenance categories by problem count](ds/results/top_categories.png)

**Monthly workload.** January recorded 117,276 problems, about 2.50 times August's 46,964. Heat/Hot Water accounted for 57.5% of January's volume. A landlord interpreting a monthly workload chart needs the total alongside the category breakdown.

![Monthly problem counts and heat or hot water counts](ds/results/monthly_trends.png)

**Borough differences.** Manhattan had the largest Heat/Hot Water share (39.8%). Staten Island had the smallest (23.9%). The Bronx recorded the greatest overall volume (298,429). Each share uses the borough's own total.

![Heat or hot water share within each borough](ds/results/borough_mix.png)

**Repeat reports.** HPD marked 149,433 records as duplicates (17.5%). Excluding those records reduced the Heat/Hot Water share to 24.9%, while its rank stayed first. For Tenant Trail, incoming reports and distinct repair issues would answer different questions. A confirmed link between reports would support a distinct-issue count.

![Retained and duplicate-flagged records across categories](ds/results/duplicate_flags.png)

### 6. Application to Tenant Trail

A landlord reviewing demand needs both the number of reports and the mix of repairs. The duplicate analysis also illustrates why a dashboard should label whether it counts submissions or distinct repair issues. These are design implications for the partner team.

### 7. Validation

For every month, the breakdowns must reconcile to the independently queried total. The two grouped views must also agree by month and major category. The cleaned main view contains 1,024 groups across 12 months. [Collection and reconciliation](ds/fetch_data.py) · [Computed metrics](ds/results/summary.json)

## Workflow and Architecture

The collection script queries NYC Open Data and saves a JSON snapshot. Python validates and summarizes the snapshot. The online chart renderer reads the summary, and the notebook embeds the same four PNG files displayed in this README.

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

These findings describe reported conditions in New York City during 2025. Local category choices and workload forecasts require local evidence. The project adds an analysis and reusable API workflow to the repository. The application itself continues to use its existing data sources.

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
