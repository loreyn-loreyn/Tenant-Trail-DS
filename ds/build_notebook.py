"""Build and execute the submission notebook using the frozen snapshot."""

from pathlib import Path

import nbformat as nbf
from nbclient import NotebookClient

ROOT = Path(__file__).resolve().parent
OUTPUT = ROOT / "Data Science Explorer.ipynb"
md = nbf.v4.new_markdown_cell
code = nbf.v4.new_code_cell


def main():
    notebook = nbf.v4.new_notebook(
        metadata={
            "kernelspec": {"name": "python3", "display_name": "Python 3", "language": "python"},
            "language_info": {"name": "python", "file_extension": ".py", "mimetype": "text/x-python"},
        },
        cells=[
            md("""# Data Science Explorer — Housing maintenance complaints

**Tenant Trail · Data Science Final Project · Calendar year 2025**

Tenant Trail lets tenants and landlords log maintenance problems, select categories and urgency, and follow repair updates. This exploratory analysis looks at public housing maintenance records to identify patterns worth researching in the app's own setting.

### Research questions

1. Which maintenance categories account for the most recorded problems?
2. How did monthly volume change, and how much of the peak came from the leading category?
3. How does the leading category's share differ across boroughs?
4. How does excluding provider-flagged duplicate records change the category ranking?

Partner application: [Tenant Trail](https://github.com/chapsuy/Tenant-Trail/tree/1c4e519848b0521c491a0d0e55459872d57e9188)."""),
            md("""## 1. Dataset and API

The [NYC HPD Housing Maintenance Code Complaints and Problems dataset](https://data.cityofnewyork.us/d/ygpa-z7cr) is available through a JSON API. One complaint can include several problems, so each observation counted below is a **problem record**. The query includes all twelve months of 2025 by the source's received date.

The collection script makes three aggregate requests per month: an independent count, a breakdown by borough, major category and duplicate flag, and a breakdown by major and minor categories. It saves the exact query URLs with the snapshot. The saved counts allow the analysis to run offline. The API requests contain no address, complaint ID, or apartment fields."""),
            code("""from collections import Counter
from IPython.display import Image, Markdown, display
from analysis import OUTPUT, explore, read_snapshot

snapshot, groups, minors = read_snapshot()
print("Retrieved:", snapshot["retrieved_at_utc"])
print("Source:", snapshot["dataset"])
print("First verification query:", snapshot["queries"]["total"]["requests"][0]["url"])
print("Aggregate rows before cleaning:", len(snapshot["queries"]["month_borough_category"]["rows"]))"""),
            md("""## 2. Clean and validate

We trim and standardize category and borough labels, convert API counts to integers, and keep blank or unexpected labels in an Unknown bucket. We preserve the provider's duplicate flag so it can be evaluated later. Each month must reconcile to its independent API count, and category totals must agree between the two grouped views. The analysis sums the numeric counts in each group because an API group can represent many problems."""),
            code("""result = explore(groups, minors)
print(f"Validated problem records: {result['total']:,}")
print(f"Clean aggregate groups: {result['aggregate_groups']:,}")
print(f"Unknown category: {result['unknown_category_rows']:,}")
print(f"Unknown borough: {result['unknown_borough_rows']:,}")
print("Duplicate flag distribution:", result["duplicate_flags"])"""),
            md("""## 3. Explore the category mix

The bar chart compares the seven highest-volume HPD major categories. Each count includes rows the source flagged as duplicate. HPD categories are kept as published because their definitions differ from Tenant Trail's dropdown choices."""),
            code("""leader = result["top_category"]
top_count = result["category_counts"][leader]
display(Image(filename=str(OUTPUT / "top_categories.png"), width=820))
display(Markdown(
    f"**{leader.title()}** led with **{top_count:,} records ({result['top_category_share']:.1%})**. "
    f"The three largest categories together accounted for **{result['top_three_share']:.1%}**."
))"""),
            md("""## 4. Explore monthly volume

We plot all problem rows and the leading category on the same count axis. This shows how much of the busiest month comes from the leading category. A single calendar year describes the observed pattern and leaves year-to-year seasonality for further study."""),
            code("""display(Image(filename=str(OUTPUT / "monthly_trends.png"), width=820))
peak = result["peak_month"]
low = result["lowest_month"]
display(Markdown(
    f"The peak was **{peak}** with **{result['month_counts'][peak]:,}** records, "
    f"about **{result['peak_to_low_ratio']:.2f}×** {low}, the lowest month. "
    f"The leading category accounted for **{result['leader_share_in_peak']:.1%}** of peak-month records."
))"""),
            md("""## 5. Compare borough reporting mix

The denominator for each bar is all recorded problems in that borough. This is the composition of records received by HPD. Comparing health or housing conditions across boroughs would require denominators such as occupied rental units and information on differences in reporting access."""),
            code("""display(Image(filename=str(OUTPUT / "borough_mix.png"), width=820))
shares = result["leader_share_by_borough"]
for borough, share in sorted(shares.items(), key=lambda item: -item[1]):
    print(f"{borough:14} {share:6.1%}  ({result['borough_counts'][borough]:,} total records)")"""),
            md("""## 6. Check the influence of duplicate flags

We repeat the category totals after excluding the rows HPD flags as duplicates. Rows with an unknown flag, if present, stay in the retained counts. HPD defines duplicates for its own records. Tenant Trail would need its own criteria for deciding when reports refer to the same repair."""),
            code("""display(Image(filename=str(OUTPUT / "duplicate_flags.png"), width=820))
flagged = result["duplicate_flags"].get("Yes", 0)
print(f"Flagged duplicate: {flagged:,} ({flagged / result['total']:.1%})")
print("Original top three:", list(result["category_counts"])[:3])
print("Top three excluding flagged rows:", list(result["rank_without_flagged"])[:3])
print("Leading category flagged:", f"{result['flagged_by_category'].get(leader, 0):,}")
retained = result["rank_without_flagged"]
print(f"Leading category share after exclusion: {retained[leader] / sum(retained.values()):.1%}")"""),
            md("""## 7. Findings and application to Tenant Trail

- **Category design.** Use the city results to propose which labels and examples to test with the Tenant Trail team. Inspect the minor categories before mapping an HPD major category to the app. For Heat/Hot Water, HPD distinguishes building-wide problems from those affecting a single apartment.
- **Reporting workload.** Compare monthly counts to plan what a dashboard should display. A pilot in Tenant Trail's actual service area is needed before forecasting workload.
- **Duplicate reporting.** Display counts at a clearly labeled grain, such as submitted reports and separately tracked repair problems. Use a possible-duplicate prompt to link reports when users confirm the match.
- **Interpretation.** The source reflects completed reporting actions to HPD and may miss problems residents never report. Observed counts depend on factors such as housing stock, access, reporting practices, and provider definitions. This analysis contains no repair-duration or confirmed-resolution measurement.

The minor-category breakdown illustrates why an app taxonomy review matters."""),
            code("""for channel in ("UNSANITARY CONDITION", "WATER LEAK", "DOOR/WINDOW", "HEAT/HOT WATER"):
    print(channel.title())
    for item in result["top_minor_by_major"][channel]:
        print(f"  {item['label'].title()}: {item['count']:,}")"""),
            md("""### Follow-up with the Tenant Trail team

Review the category examples and the meaning of a duplicate. Ask whether the team can share aggregate counts by local month and category, and compare those with the external patterns before changing the app's taxonomy."""),
            md("""## References

1. NYC Department of Housing Preservation and Development. [Housing Maintenance Code Complaints and Problems](https://data.cityofnewyork.us/d/ygpa-z7cr). Snapshot URLs and retrieval timestamp are in data/hpd_2025.json.
2. NYC Department of Housing Preservation and Development. [Metrics & Open Data — Complaints File](https://www.nyc.gov/site/hpd/about/open-data.page). Explains the complaint-to-problem relationship.
3. City of New York. [Housing Preservation and Development, FY 2026 Mayor's Management Report](https://www.nyc.gov/assets/operations/downloads/pdf/mmr2026/hpd.pdf). Discusses agency reporting metrics and duplicate problems.
4. Tyler Technologies. [Socrata Open Data API reference](https://dev.socrata.com/docs/queries/). Query syntax for selection, filters, and aggregation.
5. Tenant Trail. [Partner application (main, commit 1c4e5198)](https://github.com/chapsuy/Tenant-Trail/tree/1c4e519848b0521c491a0d0e55459872d57e9188)."""),
        ],
    )
    NotebookClient(
        notebook, timeout=90, kernel_name="python3",
        resources={"metadata": {"path": str(ROOT)}},
    ).execute()
    nbf.validate(notebook)
    with OUTPUT.open("w", encoding="utf-8", newline="\n") as stream:
        nbf.write(notebook, stream)
    print(f"Executed {sum(cell.cell_type == 'code' for cell in notebook.cells)} cells.")


if __name__ == "__main__":
    main()
