<p align="center">
  <img src="tenant_trail/assets/branding/logo.png" alt="Tenant Trail logo" width="110">
</p>

<h1 align="center">Tenant Trail · Data Science</h1>
<h3 align="center">What do 856,280 public housing-maintenance records say about how a repair-reporting app should count and categorize reports?</h3>

<div align="center">

![Python](https://img.shields.io/badge/Python-3-3776AB?style=flat-square&logo=python&logoColor=white)
![Jupyter](https://img.shields.io/badge/Jupyter-Notebook-F37626?style=flat-square&logo=jupyter&logoColor=white)
![NYC Open Data](https://img.shields.io/badge/Data-NYC%20Open%20Data%20(Socrata%20API)-0A5CA8?style=flat-square)
![Flutter](https://img.shields.io/badge/Partner%20app-Flutter-02569B?style=flat-square&logo=flutter&logoColor=white)
![Supabase](https://img.shields.io/badge/Partner%20backend-Supabase-3FCF8E?style=flat-square&logo=supabase&logoColor=white)

</div>

**Tenant Trail** is a Flutter app where tenants and landlords keep a shared record of rental repairs. This repository is the **Data Science final project** built on top of it. A reproducible Python pipeline pulls aggregate counts from the **NYC Housing Preservation and Development (HPD)** maintenance-complaint API, checks that the counts reconcile, and analyses them by category, month, borough and duplicate flag. The results feed concrete reporting and category recommendations for the Tenant Trail team.

> [!NOTE]
> The analysis uses **public, aggregate NYC data**, not Tenant Trail user data. The API requests return counts only: no addresses, complaint IDs or apartment numbers. Findings describe reports received by HPD in 2025; applying them to Tenant Trail needs local data (see [Limitations](#12-limitations)).

| | |
|---|---|
| **Course** | CS 412 – Fundamentals of Data Science (CS-4101) |
| **Bundled partner app** | [Tenant Trail at `9cec75d5`](https://github.com/chapsuy/Tenant-Trail/tree/9cec75d512c8157de3f85738c91881614bb8871b) (Flutter and Supabase) |
| **Newer partner revision** | [Tenant Trail at `2dc1ad7a`](https://github.com/chapsuy/Tenant-Trail/tree/2dc1ad7abe713a53b480abb2383ad2a8aac37062) |
| **Notebook** | [`ds/Data Science Explorer.ipynb`](ds/Data%20Science%20Explorer.ipynb) |
| **Video presentation** | [Presentation with notebook walkthrough](presentation.mp4) (9:26) |
| **Data snapshot** | HPD problems received 1 Jan – 31 Dec 2025, retrieved 11 Dec 2026 |

---

## Contents

1. [Summary](#1-summary)
2. [Background: the Tenant Trail app](#2-background-the-tenant-trail-app)
3. [Problem statement and research questions](#3-problem-statement-and-research-questions)
4. [Dataset](#4-dataset)
5. [Methodology](#5-methodology)
6. [Findings](#6-findings)
7. [Recommendations for Tenant Trail](#7-recommendations-for-tenant-trail)
8. [Reusing the API](#8-reusing-the-api)
9. [How to run](#9-how-to-run)
10. [Output files and data dictionary](#10-output-files-and-data-dictionary)
11. [Validation and reproducibility](#11-validation-and-reproducibility)
12. [Limitations](#12-limitations)
13. [Future enhancements](#13-future-enhancements)
14. [Project structure](#14-project-structure)
15. [Team and acknowledgements](#15-team-and-acknowledgements)
16. [References](#16-references)

---

## 1. Summary

HPD recorded **856,280 maintenance problem records** received in 2025. We pulled them as aggregate counts through the NYC Open Data API, reconciled three independent views of the same records, and asked four questions that matter for a repair-reporting app.

**Key findings (NYC HPD, calendar year 2025):**

1. **One category dominates.** Heat/Hot Water accounted for **318,652 records (37.2%)**. With Unsanitary Condition and Plumbing, the top three made up **62.4%**.
2. **Volume varied substantially over the year.** January had **117,276** records, about **2.50×** August's **46,964**. Heat/Hot Water was **57.5%** of January's volume and under 8% of each month from July to September.
3. **Borough volume and borough mix tell different stories.** The Bronx had the most records (**298,429**), but Manhattan had the largest Heat/Hot Water share (**39.8%**). Staten Island had the smallest (**23.9%**).
4. **Duplicate flags change the picture.** HPD flagged **149,433 records (17.5%)** as duplicates, and **95.6%** of them were Heat/Hot Water. Excluding them drops that category's share from 37.2% to **24.9%**, though the top three keep their order.

**Recommendation:** Tenant Trail should report **submitted reports** and **distinct repair issues** as separate dashboard numbers, and review its seven reporting categories against HPD's finer minor categories (for example, HPD's Unsanitary Condition mixes pests, mold and garbage storage).

---

## 2. Background: the Tenant Trail app

Tenant Trail is a Flutter application for documenting maintenance issues in rental properties. Its role-based workflow gives tenants and landlords one shared repair record. It runs against an in-memory demo backend or a Supabase cloud backend. The app bundled with this Data Science project matches partner commit `9cec75d5`. See [Run the Tenant Trail app](#94-run-the-tenant-trail-app) for the demo setup.

1. A **landlord** uses the Add New Unit screen to register a rental unit and invites a tenant with a six-digit code.
2. A **tenant or landlord** logs a maintenance report for a unit, chooses a category and an urgency, and can attach photos.
3. The landlord updates the status (Reported → Acknowledged → Scheduled → In Progress → Resolved, or Declined). After acknowledging a report, the landlord proposes a repair visit. The tenant follows the timeline and confirms or asks to reschedule.
4. **Issue Details** keeps the status trail, schedule, notes and photo evidence together. A resolved record can be exported as a PDF.

The newer partner revision prompts the landlord to select who covers the repair cost when acknowledging a report. The choices are landlord, tenant or both. [Repair-cost workflow](https://github.com/chapsuy/Tenant-Trail/blob/2dc1ad7abe713a53b480abb2383ad2a8aac37062/tenant_trail/lib/features/issue_details/issue_details_screen.dart)

The app includes email sign-in and a Google sign-in flow. In cloud mode, password recovery uses the `tenanttrail://reset-password` deep link. Users can read the Terms of Service and Privacy Policy and pick a profile photo from their tenant or landlord profile. [Authentication](tenant_trail/lib/features/auth/auth_screen.dart) · [Password recovery](tenant_trail/lib/backend/repositories/auth_repository.dart) · [Tenant profile](tenant_trail/lib/features/profile/tenant/tenant_profile_screen.dart)

The app's report form offers seven categories: Plumbing, Electrical, Structural Damage, Appliances, Water Leakage, Pest Control, and Cleaning and Sanitation ([`issue_form_fields.dart`](tenant_trail/lib/features/log_issue/widgets/issue_form_fields.dart)).

**Primary users:** tenants who need to report problems and follow progress, and landlords who review requests and coordinate repairs.

### What this project adds

**Key features**

- A frozen snapshot with the exact API request URLs for each month.
- Three reconciled views per month: an independent total and two category breakdowns.
- Analysis of category mix, monthly volume, borough differences and the effect of excluding flagged duplicates.
- Four charts and an executed Explorer notebook that can be rebuilt offline using the saved snapshot and PNGs.

| Tenant Trail today | What the Data Science project contributes |
|---|---|
| Records and displays maintenance issues for its own tenants and landlords. | A separate Python workflow that collects aggregate counts from the NYC Open Data API and saves a reproducible snapshot. |
| Uses its own seven categories to route reports. | A comparison of HPD's major and minor categories that shows which app categories may need examples or splitting (for example, pests vs. garbage storage). |
| Tracks issues and progress per account. | Charts of citywide volume, borough mix and the effect of HPD's duplicate flag, turned into proposed reporting measures for the app. |

---

## 3. Problem statement and research questions

**Problem.** A repair dashboard needs clear definitions for incoming volume and the type of work reported. Several tenants can report the same problem, and a broad category can group repairs that require different work. This project examines those issues using an external public dataset with problem categories, received dates, and a source-defined duplicate flag.

**Research questions** (the same four the notebook answers):

1. Which maintenance categories account for the most recorded problems?
2. How did monthly volume change, and how much of the peak came from the leading category?
3. How does the leading category's share differ across boroughs?
4. How does excluding provider-flagged duplicate records change the category ranking?

**Objectives**

- Find a public, reusable **API** dataset that matches Tenant Trail's domain.
- Build a pipeline that pulls, validates and analyses it, and that reruns offline from a saved snapshot.
- Turn the findings into reporting and category recommendations the Tenant Trail team can act on.

---

## 4. Dataset

### 4.1 Source

| | |
|---|---|
| **Dataset** | [Housing Maintenance Code Complaints and Problems](https://data.cityofnewyork.us/d/ygpa-z7cr) (`ygpa-z7cr`) |
| **Publisher** | NYC Department of Housing Preservation and Development, through NYC Open Data |
| **API** | Socrata SODA endpoint [`https://data.cityofnewyork.us/resource/ygpa-z7cr.json`](https://data.cityofnewyork.us/resource/ygpa-z7cr.json). The collection script uses this public endpoint without an application token. |
| **Period** | Problems with `received_date` from 1 January 2025 up to, but not including, 1 January 2026 |
| **Retrieved** | 2026-12-11 03:55 UTC ([`ds/data/hpd_2025.json`](ds/data/hpd_2025.json)) |

**Counting unit.** HPD links each complaint to one or more maintenance *problems*, so every count in this project is a **problem record**, not a complaint, household or verified violation ([HPD open data documentation](https://www.nyc.gov/site/hpd/about/open-data.page)).

**Why this dataset fits the brief**

- **Relevant to the app:** it records reported problems, categories, and dates that are relevant to Tenant Trail. HPD additionally supplies a duplicate flag for this analysis.
- **A reusable API:** the same query works for any date range by changing the `received_date` filter, and Socrata grouping returns counts instead of raw rows.
- **Official and documented:** it is the city agency's own complaint data.

### 4.2 Fields used

| Field | Meaning | Used for |
|---|---|---|
| `received_date` | When HPD received the problem | Month filter (one request per month) |
| `borough` | NYC borough | Borough mix (Finding 3) |
| `major_category` | Broad problem type, e.g. `HEAT/HOT WATER` | Category mix (Findings 1, 4) |
| `minor_category` | Finer type within a major category, e.g. `PESTS` | Category review (section 7) |
| `problem_duplicate_flag` | HPD's `Y`/`N` duplicate marker | Duplicate sensitivity (Finding 4) |

### 4.3 Snapshot views

The collection script makes **three requests per month** and saves the results as three views of the same 856,280 records:

| Snapshot view | Grouping | Rows | Sum of `problem_rows` |
|---|---|---:|---:|
| `total` | Received month | 12 | 856,280 |
| `month_borough_category` | Month, borough, major category, duplicate flag | 1,024 | 856,280 |
| `major_minor_category` | Month, major category, minor category | 715 | 856,280 |

Each view totals 856,280 on its own. Adding totals across views would count the same records three times. For example, the January row for Bronx appliance problems with duplicate flag `N` represents 905 records inside January's total of 117,276.

---

## 5. Methodology

### 5.1 Pipeline

```mermaid
flowchart TD
    source["NYC Open Data HPD API"] --> fetch["fetch_data.py<br/>3 aggregate requests per month"]
    fetch --> validate["Reconcile monthly totals and<br/>month × major-category counts"]
    validate --> snapshot["data/hpd_2025.json<br/>counts + exact query URLs"]
    snapshot --> analyze["analysis.py<br/>clean labels, compute metrics"]
    analyze --> summary["results/summary.json"]
    summary --> chart["render_charts.py<br/>4 PNG charts via QuickChart"]
    snapshot --> notebook["build_notebook.py<br/>execute the Explorer notebook"]
    chart --> notebook
    chart --> readme["Charts in this README"]
    notebook --> findings["Findings and recommendations"]
```

1. **Collect** ([`fetch_data.py`](ds/fetch_data.py)). For each month of 2025, request an independent total, a borough × major category × duplicate flag breakdown, and a major × minor category breakdown (36 requests in all). Requests retry on timeouts and HTTP 429, 500, 502, 503, or 504, and any empty response or one that reaches the 5,000-row limit is rejected as possibly truncated.
2. **Validate.** Both grouped views must sum to the independent total for every month, and their month × major-category counts must agree with each other. The snapshot is written atomically (temporary file, then replace), with a SHA-256 printed for the record.
3. **Clean** ([`analysis.py`](ds/analysis.py)). Trim and upper-case labels, map `Y`/`N` flags to Yes/No, group blank category labels, blank or unrecognized boroughs, and unrecognized duplicate flags under `Unknown` where applicable, and reject non-positive counts. The 2025 snapshot has **0** unknown categories and **0** unknown boroughs.
4. **Analyse.** Compute the metrics in 5.2 and save them to [`results/summary.json`](ds/results/summary.json).
5. **Visualise** ([`render_charts.py`](ds/render_charts.py)). Render four PNG charts from `summary.json` through the QuickChart API.
6. **Report** ([`build_notebook.py`](ds/build_notebook.py)). Generate and execute the Explorer notebook against the saved snapshot and embed the saved charts. Regenerate the charts after refreshing the source data.

### 5.2 Metrics

| Metric | Definition | Answers |
|---|---|---|
| Category share | category records ÷ all records | RQ1 |
| Top-three share | sum of the three largest categories ÷ all records | RQ1 |
| Peak-to-low ratio | records in the busiest month ÷ records in the quietest month | RQ2 |
| Leader share in peak month | Heat/Hot Water records in the peak month ÷ all records that month | RQ2 |
| Borough leader share | borough's Heat/Hot Water records ÷ all records in that borough | RQ3 |
| Duplicate-flag rate | records with flag `Y` ÷ all records | RQ4 |
| Retained share | category records with flag ≠ `Y` ÷ all records with flag ≠ `Y` | RQ4 |

All counts are summed from the API's `problem_rows` values, since one API row can stand for thousands of records.

---

## 6. Findings

All figures are for NYC HPD problem records received in 2025. Every number below can be traced to [`ds/results/summary.json`](ds/results/summary.json).

### Finding 1: Heat/Hot Water accounts for over a third of all records

![Largest maintenance categories by problem count](ds/results/top_categories.png)

| Major category | Records | Share |
|---|---:|---:|
| Heat/Hot Water | **318,652** | **37.2%** |
| Unsanitary Condition | 134,642 | 15.7% |
| Plumbing | 81,236 | 9.5% |
| Paint/Plaster | 70,320 | 8.2% |
| Door/Window | 55,272 | 6.5% |
| Water Leak | 41,619 | 4.9% |
| General | 37,636 | 4.4% |
| Other seven categories | 116,903 | 13.7% |

- The top three categories made up **62.4%** of all records.
- Broad labels hide different repairs. **Unsanitary Condition** is mostly Pests (72,598), Mold (38,477) and Garbage/Recycling Storage (20,061). **Heat/Hot Water** splits into Entire Building (209,791, 65.8%) and Apartment Only (108,861, 34.2%). Both shares use Heat/Hot Water records as the denominator.

### Finding 2: January's volume is two and a half times August's

![Monthly problem counts and heat or hot water counts](ds/results/monthly_trends.png)

| Month | All records | Heat/Hot Water | Heat/Hot Water share |
|---|---:|---:|---:|
| **January** | **117,276** | 67,456 | **57.5%** |
| April | 58,817 | 17,011 | 28.9% |
| **August** | **46,964** | 3,269 | 7.0% |
| October | 81,378 | 32,005 | 39.3% |
| December | 111,906 | 64,113 | 57.3% |

- The peak-to-low ratio is **2.50** (January ÷ August). June recorded 46,989, only 25 more than August (46,964), making the two months effectively tied at the low point.
- Records outside Heat/Hot Water stayed between 39,406 (February) and 49,820 (January) in every month of the year, so most of the swing comes from the leading category. All 12 months are in `month_counts` and `leader_by_month` in `summary.json`.
- This is one calendar year. It shows the 2025 pattern, not proof of a recurring season.

### Finding 3: The Bronx has the most records; Manhattan has the largest Heat/Hot Water share

![Heat or hot water share within each borough](ds/results/borough_mix.png)

| Borough | All records | Heat/Hot Water share |
|---|---:|---:|
| Bronx | **298,429** | 38.0% |
| Brooklyn | 242,904 | 34.1% |
| Manhattan | 194,018 | **39.8%** |
| Queens | 107,497 | 38.8% |
| Staten Island | 13,432 | **23.9%** |

Each share divides a borough's Heat/Hot Water records by **all records in that borough**. It describes the mix of what was reported, not a rate per household; a rate would need a renter or housing-unit denominator.

### Finding 4: Duplicate flags shrink the leading category but keep the ranking

![Retained and duplicate-flagged records across categories](ds/results/duplicate_flags.png)

| Major category | Records | Flagged duplicates | Retained | Retained share |
|---|---:|---:|---:|---:|
| Heat/Hot Water | 318,652 | **142,804** | 175,848 | **24.9%** (was 37.2%) |
| Unsanitary Condition | 134,642 | 0 | 134,642 | 19.0% |
| Plumbing | 81,236 | 3,794 | 77,442 | 11.0% |
| General | 37,636 | 2,401 | 35,235 | 5.0% |
| Electric | 34,406 | 434 | 33,972 | 4.8% |
| **All categories** | **856,280** | **149,433 (17.5%)** | **706,847** | |

- **95.6%** of flagged records are Heat/Hot Water, and the flag occurs in only four major categories: Heat/Hot Water (142,804), Plumbing (3,794), General (2,401) and Electric (434).
- After exclusion, Heat/Hot Water still ranks first, but its share falls by **12.3 percentage points**. The top three keep the same order.
- Heat/Hot Water has a large building-wide subcategory. One possible explanation is that several tenants report the same outage. The snapshot aggregates minor categories and duplicate flags in separate views, so testing that explanation would require linked records.

### 6.5 Full category table

| Major category | Records | Share | Flagged | Retained | Retained share |
|---|---:|---:|---:|---:|---:|
| Heat/Hot Water | 318,652 | 37.2% | 142,804 | 175,848 | 24.9% |
| Unsanitary Condition | 134,642 | 15.7% | 0 | 134,642 | 19.0% |
| Plumbing | 81,236 | 9.5% | 3,794 | 77,442 | 11.0% |
| Paint/Plaster | 70,320 | 8.2% | 0 | 70,320 | 9.9% |
| Door/Window | 55,272 | 6.5% | 0 | 55,272 | 7.8% |
| Water Leak | 41,619 | 4.9% | 0 | 41,619 | 5.9% |
| General | 37,636 | 4.4% | 2,401 | 35,235 | 5.0% |
| Electric | 34,406 | 4.0% | 434 | 33,972 | 4.8% |
| Flooring/Stairs | 31,312 | 3.7% | 0 | 31,312 | 4.4% |
| Appliance | 25,030 | 2.9% | 0 | 25,030 | 3.5% |
| Safety | 20,051 | 2.3% | 0 | 20,051 | 2.8% |
| Line of Travel | 2,503 | 0.3% | 0 | 2,503 | 0.4% |
| Outside Building | 1,829 | 0.2% | 0 | 1,829 | 0.3% |
| Elevator | 1,772 | 0.2% | 0 | 1,772 | 0.3% |
| **Total** | **856,280** | **100%** | **149,433** | **706,847** | **100%** |

---

## 7. Recommendations for Tenant Trail

| # | Recommendation | Based on | What it means in the app |
|---|---|---|---|
| 1 | **Show two counts on the dashboard** | Finding 4 | "Reports submitted" measures intake. "Repair issues" counts distinct problems once linked reports are merged. The gap between them is itself useful information. |
| 2 | **Define what a duplicate is before counting it** | Finding 4 | HPD's flag comes from HPD's own process. Tenant Trail would need its own rule, for example same unit, overlapping description and an open issue, confirmed by the user rather than merged silently. |
| 3 | **Review the seven categories against minor categories** | Finding 1 | Broad labels mix different repairs. Add examples or sub-types where one label covers different trades (see the crosswalk below). |
| 4 | **Plan for uneven monthly volume** | Finding 2 | A monthly dashboard should show volume next to its main driver, so a spike from one category is not read as a general backlog. |
| 5 | **Compare composition, not raw totals, across properties** | Finding 3 | Building size can affect raw totals. Show category shares for the reporting mix and rates per rental unit when a comparable denominator is available. |

**Proposed category crosswalk (for team review).** HPD categories do not map one-to-one to the app's dropdown. This table is a starting point for that conversation, not a validated mapping:

| HPD major category | Largest HPD minor categories | Closest Tenant Trail category |
|---|---|---|
| Heat/Hot Water | Entire Building, Apartment Only | **No direct match.** Whether one is needed depends on the app's service area. |
| Unsanitary Condition | Pests, Mold, Garbage/Recycling Storage | Pests → Pest Control; Garbage → Cleaning and Sanitation; **Mold needs a decision** |
| Plumbing | Water Supply, Basin/Sink, Bathtub/Shower, Toilet | Plumbing |
| Water Leak | Heavy Flow, Slow Leak, Damp Spot | Water Leakage |
| Door/Window, Flooring/Stairs, Paint/Plaster | Door and Window Frame under Door/Window, Floor under Flooring/Stairs, Wall and Ceiling under Paint/Plaster | Structural Damage for relevant physical defects |
| Electric | Outlet/Switch, Power Outage | Electrical |
| Appliance | Electric/Gas Range, Refrigerator | Appliances |

The minor-category breakdown for every major category is in `top_minor_by_major` in `summary.json`.

---

## 8. Reusing the API

The whole contract is a GET request with Socrata query parameters. [`ds/fetch_data.py`](ds/fetch_data.py) is the reference implementation.

**Request** (January 2025, grouped by borough, major category and duplicate flag):

```text
GET https://data.cityofnewyork.us/resource/ygpa-z7cr.json
    ?$where=received_date between '2025-01-01T00:00:00.000' and '2025-01-31T23:59:59.999'
    &$select=borough, major_category, problem_duplicate_flag, count(*) as problem_rows
    &$group=borough, major_category, problem_duplicate_flag
    &$order=borough, major_category, problem_duplicate_flag
    &$limit=5000
```

**Response** (one row shown):

```json
[
  {"borough": "BRONX", "major_category": "APPLIANCE", "problem_duplicate_flag": "N", "problem_rows": "905"}
]
```

Counts come back as strings. Change the date range to query another period; change `$select` and `$group` to break the data down another way. Every exact URL used for the 2025 snapshot is stored under `queries.<view>.requests` in [`hpd_2025.json`](ds/data/hpd_2025.json). Here is the [January total query](https://data.cityofnewyork.us/resource/ygpa-z7cr.json?%24where=received_date+between+%272025-01-01T00%3A00%3A00.000%27+and+%272025-01-31T23%3A59%3A59.999%27&%24limit=5000&%24select=count%28%2A%29+as+problem_rows), ready to open in a browser.

Query syntax: [Socrata query documentation](https://dev.socrata.com/docs/queries/).

---

## 9. How to run

**Requirements.** Python 3. The analysis was tested with Python 3.13.14 and 3.14.7. The notebook was executed with Python 3.14.7. [`ds/requirements.txt`](ds/requirements.txt) lists `nbformat`, `nbclient` and `ipykernel`, which are only needed to rebuild the notebook. The collection and analysis scripts use the standard library.

### 9.1 Reproduce the results offline (default)

The snapshot and charts are committed. The analysis and notebook rebuild can run offline after the Python dependencies are installed.

```bash
cd ds
python -m pip install -r requirements.txt
python analysis.py          # validates the snapshot, rewrites results/summary.json
python build_notebook.py    # regenerates and executes "Data Science Explorer.ipynb"
```

`analysis.py` prints the metrics to the console. On the committed snapshot it reproduces `summary.json` byte for byte.

### 9.2 Refresh from the live API

`fetch_data.py` needs internet access to query HPD, and `render_charts.py` needs it to request images from QuickChart. HPD can revise records after collection, so a fresh snapshot can differ.

```bash
cd ds
python fetch_data.py        # 36 API requests → data/hpd_2025.json
python analysis.py
python render_charts.py     # QuickChart API → results/*.png
python build_notebook.py
```

### 9.3 Open the notebook

The notebook opens directly on GitHub or in VS Code. For Jupyter in a browser:

```bash
cd ds
python -m pip install notebook
jupyter notebook "Data Science Explorer.ipynb"
```

### 9.4 Run the Tenant Trail app

From the repository root, with Flutter installed, run:

```bash
cd tenant_trail
flutter pub get
flutter run
```

The default backend uses in-memory demo data. Sign in with `tenant@tenanttrail.demo` or `landlord@tenanttrail.demo`. Both accounts use `password123`. [Demo account definitions](tenant_trail/lib/backend/data/mock/mock_store.dart)

### 9.5 Troubleshooting

| Message | Cause and fix |
|---|---|
| `Empty or potentially truncated API response` | A grouped request returned nothing or hit the 5,000-row limit. Check the network, or narrow the grouping. |
| `Monthly counts disagree with the independent totals` | The grouped counts disagree. A source update between requests is one possible cause. Retry the collection and inspect the query results if the disagreement persists. |
| `No such kernel named python3` when building the notebook | Run `python -m ipykernel install --user`, then retry. |
| `render_charts.py` fails offline | Chart rendering calls quickchart.io. The committed PNGs still work for the notebook and README. |

---

## 10. Output files and data dictionary

### `ds/data/hpd_2025.json`: frozen API snapshot

| Key | Description |
|---|---|
| `dataset`, `endpoint` | Dataset page and API endpoint |
| `period` | `start_inclusive` (2025-01-01) and `end_exclusive` (2026-01-01) |
| `retrieved_at_utc` | Retrieval timestamp |
| `queries.<view>.requests` | One `{month, url}` entry per month: the exact request |
| `queries.<view>.rows` | Grouped rows. Each has `month`, the grouping fields, and `problem_rows` (count, as a string) |

Views: `total`, `month_borough_category`, `major_minor_category` (section 4.3).

### `ds/results/summary.json`: computed metrics

| Key | Description |
|---|---|
| `total` | All problem records (856,280) |
| `category_counts` | Records per major category, largest first |
| `top_category`, `top_category_share`, `top_three_share` | Leading category and shares (RQ1) |
| `month_counts`, `leader_by_month` | Records per month, all and Heat/Hot Water (RQ2) |
| `peak_month`, `lowest_month`, `peak_to_low_ratio`, `leader_share_in_peak` | Peak analysis (RQ2) |
| `borough_counts`, `leader_share_by_borough` | Borough totals and Heat/Hot Water share (RQ3) |
| `duplicate_flags`, `flagged_by_category`, `rank_without_flagged` | Duplicate-flag counts and retained ranking (RQ4) |
| `top_minor_by_major` | Up to four largest minor categories per major category |
| `unknown_category_rows`, `unknown_borough_rows` | Problem counts for blank category labels and blank or unrecognized boroughs (both 0) |
| `aggregate_groups` | Cleaned month × borough × category × flag groups (1,024) |
| `retrieved_at_utc` | Copied from the snapshot |

### `ds/results/*.png`: charts

| File | Shows |
|---|---|
| `top_categories.png` | Seven largest major categories (Finding 1) |
| `monthly_trends.png` | Monthly totals and Heat/Hot Water (Finding 2) |
| `borough_mix.png` | Heat/Hot Water share per borough (Finding 3) |
| `duplicate_flags.png` | Retained vs. flagged records by category (Finding 4) |

---

## 11. Validation and reproducibility

| Check | Where | Result |
|---|---|---|
| Each month's grouped counts equal the independent monthly total | `fetch_data.py` (`validate_aggregates`), rerun by `analysis.py` | Pass for all 12 months, both views |
| Month × major-category counts agree across the two grouped views | Same | Pass |
| No zero or negative counts; no out-of-scope months | `analysis.py` | Pass |
| Unknown borough or category labels | `analysis.py` | 0 and 0 |
| Every view sums to the same total | Snapshot | 856,280 in each |
| Offline rerun reproduces the committed metrics | `python analysis.py` | `summary.json` identical |
| Notebook executes against the snapshot | `python build_notebook.py` | 7 code cells executed |

The executed notebook embeds the same PNG files shown with the findings above. The notebook is generated from `build_notebook.py`, so to change its text, edit that script and rebuild rather than editing the `.ipynb` by hand.

---

## 12. Limitations

The analysis covers problem records received by NYC HPD from January to December 2025. It describes report volume, category mix and the effect of HPD's duplicate flag.

- **Reporting coverage.** The counts reflect problems that someone reported. Boxer et al. (2025) estimated underreporting of heat and hot water problems in NYC 311 data, so complaint volume is not the same as housing conditions. ([Boxer et al., 2025](https://cs.nyu.edu/~neill/papers/AOAS2003.pdf))
- **Counting unit.** One complaint can contain several problems, and a problem can be closed after an attempted inspection. Counting unique households, verified violations or completed repairs needs other fields or datasets. HPD's *Mayor's Management Report* tracks all reported problems and unique problems separately, by fiscal year. ([MMR FY 2026](https://www.nyc.gov/assets/operations/downloads/pdf/mmr2026/hpd.pdf))
- **Comparisons.** Borough shares use all records in the borough as the denominator. A rate per renter or rental unit needs population or housing data.
- **One year.** A single calendar year shows the 2025 pattern. Showing a recurring season, or its causes, needs more years and more variables.
- **Aggregate data only.** Counts are grouped, so the analysis cannot follow individual complaints or check why a record was flagged.
- **Transfer to Tenant Trail.** HPD categories and duplicate rules are New York's. Applying the findings needs Tenant Trail's own records, a reviewed category mapping, and a way to confirm when several reports concern the same repair.

---

## 13. Future enhancements

- **Add more years.** Extend date handling in the collector, validator, and analysis to test whether the January peak recurs.
- **Add a rate denominator** (rental units per borough) to compare boroughs fairly.
- **Repeat the analysis on Tenant Trail data** once aggregate counts by month and category are available, using the same scripts with a new snapshot.
- **Prototype the two-count dashboard** (reports vs. repair issues) in the app and test it with landlords.
- **Validate the category crosswalk** in section 7 with the Tenant Trail team.

---

## 14. Project structure

```text
Tenant-Trail-DS/
├── README.md                         ← this documentation (Data Science final project)
├── presentation.mp4                  ← video presentation
├── ds/                               ← Data Science project
│   ├── Data Science Explorer.ipynb   ← executed notebook (generated by build_notebook.py)
│   ├── fetch_data.py                 ← API collection, validation, snapshot writer
│   ├── analysis.py                   ← cleaning and metrics → results/summary.json
│   ├── render_charts.py              ← chart specs → results/*.png (QuickChart)
│   ├── build_notebook.py             ← builds and executes the notebook
│   ├── requirements.txt              ← nbformat, nbclient, ipykernel
│   ├── data/
│   │   └── hpd_2025.json             ← frozen API snapshot + query URLs
│   └── results/
│       ├── summary.json              ← all computed metrics
│       └── top_categories.png · monthly_trends.png · borough_mix.png · duplicate_flags.png
└── tenant_trail/                     ← partner Flutter app at the pinned main commit
    ├── lib/                          ← app source (backend/, features/, core/)
    ├── supabase/migrations/          ← database schema, 0000–0005
    ├── test/                         ← Flutter tests
    └── assets/                       ← images, branding, fonts
```

---

## 15. Team and acknowledgements

### Group members

| Name | GitHub |
|---|---|
| Sophia Loureine M. Bulanadi | [@loreyn-loreyn](https://github.com/loreyn-loreyn) |
| Kriztel C. Garcia | [@AintKiel](https://github.com/AintKiel) |
| Richard Crue Torres | [@RichardCrue](https://github.com/RichardCrue) |
| Michaella P. Balagtas | [@CIMALLEAH](https://github.com/CIMALLEAH) |

### Acknowledgements

The **Tenant Trail team** developed the partner application ([chapsuy/Tenant-Trail](https://github.com/chapsuy/Tenant-Trail/tree/9cec75d512c8157de3f85738c91881614bb8871b)). **NYC HPD** publishes the underlying maintenance data through NYC Open Data. See also the [repository contributors](https://github.com/loreyn-loreyn/Tenant-Trail-DS/graphs/contributors).

---

## 16. References

1. New York City Department of Housing Preservation and Development. *Housing Maintenance Code Complaints and Problems* [dataset]. NYC Open Data. https://data.cityofnewyork.us/d/ygpa-z7cr
2. New York City Department of Housing Preservation and Development. *Metrics & Open Data: Complaints file documentation*. https://www.nyc.gov/site/hpd/about/open-data.page
3. City of New York. (2026). *Mayor's Management Report, FY 2026: Department of Housing Preservation and Development*. https://www.nyc.gov/assets/operations/downloads/pdf/mmr2026/hpd.pdf
4. Boxer, K. S., Hong, B., Kontokosta, C. E., & Neill, D. B. (2025). Estimating reporting bias in 311 complaint data. *The Annals of Applied Statistics, 19*(2), 1691–1713. https://cs.nyu.edu/~neill/papers/AOAS2003.pdf
5. Tyler Technologies. *Socrata Open Data API: Queries*. https://dev.socrata.com/docs/queries/
6. QuickChart. *Chart rendering documentation*. https://quickchart.io/documentation/
7. Tenant Trail partner application, bundled revision. https://github.com/chapsuy/Tenant-Trail/tree/9cec75d512c8157de3f85738c91881614bb8871b
