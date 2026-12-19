# Social Housing Demand and Supply Across councils in England

Analysis of social housing waiting lists, housing supply, population and homelessness across all 296 local authorities in England (2020–2025), using **MySQL** and **Power BI**.

![Housing Overview](images/page1_overview.png)

## Business problem

Local councils must house households in need, but demand for social housing often exceeds the homes available. Councils need to know where demand is highest, whether supply is keeping pace, which areas face the most pressure, and what to prioritise.

## Objective

Use public data to find the gaps between social housing demand and supply across English local authorities, and give evidence-based recommendations to support council housing decisions.

## Analytical questions

| # | Question | Visual | SQL |
|---|---|---|---|
| 1 | Which councils have the highest waiting lists? | Bar chart | [q1](sql/q1_top_waiting_lists.sql) |
| 2 | How has demand changed over five years? | Line chart | [q2](sql/q2_demand_change_5_years.sql) |
| 3 | Which councils have the largest demand–supply gap? | Comparison chart | [q3](sql/q3_demand_supply_gap.sql) |
| 4 | Are councils delivering enough affordable homes relative to demand? | Scatter plot | [q4](sql/q4_supply_relative_to_demand.sql) |
| 5 | Which regions face the greatest housing pressure? | Map | [q5](sql/q5_regional_pressure.sql) |
| 6 | Is homelessness rising alongside demand? | Trend comparison | [q6](sql/q6_homelessness_vs_demand.sql) |

## Data sources

| Dataset | Source | Used for |
|---|---|---|
| Live Table 600 (LAHS) | [MHCLG – rents, lettings and tenancies](https://www.gov.uk/government/statistical-data-sets/live-tables-on-rents-lettings-and-tenancies) | Households on waiting lists |
| Live Table 100 | [MHCLG – dwelling stock](https://www.gov.uk/government/statistical-data-sets/live-tables-on-dwelling-stock-including-vacants) | Council and housing association stock |
| Live Table 1011 / open data | [MHCLG – affordable housing supply](https://www.gov.uk/government/statistical-data-sets/live-tables-on-affordable-housing-supply) | Affordable homes completed |
| Mid-year population estimates | [ONS](https://www.ons.gov.uk/peoplepopulationandcommunity/populationandmigration/populationestimates/datasets/estimatesofthepopulationforenglandandwales) | Population |
| Statutory homelessness detailed LA tables | [MHCLG – homelessness](https://www.gov.uk/government/statistical-data-sets/live-tables-on-homelessness) | Homelessness assessments and temporary accommodation |

See [DATA_NOTES.md](DATA_NOTES.md) for full details of files, cleaning and gaps.

## Tools

- **Power Query (Power BI)**: cleaned every raw GOV.UK/ONS spreadsheet by hand in the Power Query editor ([Powerbi/data_cleaning.pbix](Powerbi/data_cleaning.pbix)), with totals checked against published figures
- **MySQL**: star schema, data import, analytical queries (joins, CTEs, window functions `LAG` / `FIRST_VALUE`, aggregation) and a reporting view
- **Power BI**: data model, DAX measures and a 5-page interactive dashboard

## Method

1. **Clean (Power Query)**: removed headers, notes and totals; converted suppressed markers (`..`, `[x]`) to blanks; mapped old council codes to 2025 boundaries (e.g. Cumbria, North Yorkshire, Somerset mergers); reshaped to one row per council per year, joined on ONS `la_code`. The clean CSVs were first produced with AI assistance. I then rebuilt every table manually in Power Query (2020–2025) and confirmed that the England totals match (e.g. 2025 waiting list 1,340,401; temporary accommodation 115,431).
2. **SQL**: created a star schema (`dim_local_authority` + 5 fact tables), loaded the data, wrote one query per question, and built `vw_housing_pressure`, which joins everything and calculates rates (waiting per 1,000 people, homes delivered per 100 waiting, year-on-year change).
3. **Power BI**: loaded the view output, added a year dimension, relationships and DAX measures (totals, rates, YoY %), and built five pages: Overview, Demand, Supply, Pressure, and Key findings, with year, region and council type filters.

## Dashboard

| Housing Overview | Housing Demand |
|---|---|
| ![Housing Overview](images/page1_overview.png) | ![Housing Demand](images/page2_demand.png) |
| **Housing Supply** | **Housing Pressure** |
| ![Housing Supply](images/page3_supply.png) | ![Housing Pressure](images/page4_pressure.png) |

**Key findings and recommendations page**

![Key findings](images/page5_findings.png)

## Key findings

1. **Demand is rising.** Households on waiting lists grew from **1.14M (2020) to 1.34M (2025), up 18%**. Lists grew in 200 of 296 councils.
2. **Supply is not keeping pace.** In 2024-25 councils delivered about **3 new social or affordable rented homes for every 100 households waiting**. 133 of 285 councils (lists over 500) delivered fewer than 3.
3. **London has the most pressure.** It has 37 households waiting per 1,000 people, three times the South East (12), and **6.4 per 1,000 in temporary accommodation**, against under 1.7 in every other region. Newham (41,223 waiting) and Brent have the largest demand–supply gaps.
4. **Homelessness is rising faster than waiting lists.** Across 188 councils with complete data, temporary accommodation rose **69% from 2020 to 2025**, while waiting lists rose 13%. The sharpest rise came after 2023.
5. **Yorkshire and the Humber and the North West deliver the least relative to demand** (1.7 and 2.3 homes per 100 waiting). The East of England delivers the most (5.5).

## Recommendations

1. Councils whose waiting lists have grown for several years in a row should investigate what is driving demand: affordability, evictions, or changes to who qualifies.
2. Councils that deliver fewer than 3 rented homes per 100 households waiting should review their development pipelines and Section 106 affordable housing requirements.
3. Councils with both high temporary accommodation and low supply, especially London boroughs, should align their homelessness prevention and housing supply strategies. Moving households out of temporary accommodation into settled homes also reduces costs.

## Limitations

- Each council sets its own rules for who can join its housing register, so waiting list sizes are not strictly comparable between councils.
- Sudden drops (e.g. Walsall in 2024) often reflect register reviews rather than reduced need.
- Some councils did not submit homelessness returns in some years, so totals (especially London's temporary accommodation) are understated.
- Telford and Wrekin has had no housing register since 2021, so it shows 0.
- Stock figures are MHCLG estimates and are rounded.

## Repository structure

```
data/raw/        original downloads (unedited)
data/clean/      cleaned CSVs used in SQL
data/raw_xlsx/   .xlsx copies used by Power Query (Power BI cannot read .ods; homelessness tables one file per year)
sql/             MySQL scripts (00–03 setup, q1–q6 analysis)
Powerbi/         housing_dashboard.pbix (dashboard), data_cleaning.pbix (Power Query cleaning)
images/          dashboard screenshots
```

## How to reproduce

1. Run `sql/00_create_database.sql` and `sql/01_create_tables.sql` in MySQL Workbench.
2. Run `sql/02_import_data_no_files.sql` to load the data.
3. Run `sql/03_vw_housing_pressure.sql`, then the `q1`–`q6` queries.
4. Open `Powerbi/housing_dashboard.pbix` in Power BI Desktop.
