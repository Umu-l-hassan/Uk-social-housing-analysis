# Data notes: social housing demand and supply, England

Downloaded 13 December 2026 from official GOV.UK (MHCLG) and ONS pages. Covers all 296 local authorities in England, using **2025 council boundaries**. `la_code` (E06/E07/E08/E09) is the join key in every file.

## Folder layout

```
data/raw/      original files, unedited
data/clean/    long-format CSVs, one row per council per year
data/raw_xlsx/  .xlsx copies of the raw files for Power Query (Power BI cannot open .ods).
                homelessness_annual/ and homelessness_march/ hold one sheet per year (A1 and TA1)
Powerbi/data_cleaning.pbix   the manual Power Query cleaning of every table (2020-2025)
```

## Sources (raw files)

| Folder | File | Source page | What it gives |
|---|---|---|---|
| waiting_list | Live_Table_600.ods | [Live tables on rents, lettings and tenancies](https://www.gov.uk/government/statistical-data-sets/live-tables-on-rents-lettings-and-tenancies) | Households on housing registers (waiting lists), from the LAHS returns |
| stock | LiveTable100.ods | [Live tables on dwelling stock](https://www.gov.uk/government/statistical-data-sets/live-tables-on-dwelling-stock-including-vacants) | Dwellings by tenure: council owned, housing association (PRP), total |
| affordable_supply | Live_Table_1011.xlsx, AHS_199192_to_202526_open_data.csv | [Live tables on affordable housing supply](https://www.gov.uk/government/statistical-data-sets/live-tables-on-affordable-housing-supply) | Affordable homes delivered by tenure. The clean file uses the open data CSV, which holds the same numbers as Table 1011 in a tidy format |
| population | mye25tablesew.xlsx (sheet MYE4) | [ONS population estimates for England and Wales](https://www.ons.gov.uk/peoplepopulationandcommunity/populationandmigration/populationestimates/datasets/estimatesofthepopulationforenglandandwales) | Mid-year population, mid-2011 to mid-2025 |
| homelessness | Detailed LA annual files, 2019-20 to 2024-25 (table A1) | [Statutory homelessness live tables](https://www.gov.uk/government/statistical-data-sets/live-tables-on-homelessness) | Households assessed, and households owed a prevention or relief duty |
| homelessness_ta | Detailed LA quarterly files for each January to March quarter, 2020 to 2026 (table TA1) | same page | Households in temporary accommodation at 31 March |

## Clean files

| File | Years | Columns |
|---|---|---|
| dim_local_authority.csv | n/a | la_code, la_name, region_code, region_name, la_type |
| fact_waiting_list.csv | 2019 to 2026 | households_on_waiting_list |
| fact_social_stock.csv | 2019 to 2025 | la_owned_stock, prp_stock, social_stock_total, total_dwellings, social_stock_pct |
| fact_affordable_supply.csv | 2020 to 2026 | financial_year, affordable_completions_total, social_and_affordable_rent_completions, then completions by tenure |
| fact_population.csv | 2019 to 2025 | population |
| fact_homelessness.csv | 2020 to 2026 | financial_year, households_assessed, households_owed_duty, households_in_temporary_accommodation |
| vw_housing_pressure.csv | 2020 to 2025 | Output of the SQL view vw_housing_pressure, exported for Power BI |

Each fact file also carries la_name and region_name, so it can be read on its own.

## How `year` works

`year` is the year the figure is dated to, so the files line up:

- **Waiting list, stock and temporary accommodation:** a snapshot at 31 March of that year. For example, 2025 means 31 March 2025.
- **Affordable supply and homelessness assessments:** the financial year that ends in March of that year. For example, 2025 means 2024-25. The `financial_year` column shows the label.
- **Population:** the mid-year estimate for that year. For example, 2025 means mid-2025, which is the closest estimate to 31 March 2025.

## Cleaning steps (Power Query)

All steps were done manually in the Power Query editor (see `Powerbi/data_cleaning.pbix`, Applied Steps for each query). The clean CSVs were first generated with AI assistance, then rebuilt by hand and checked against the totals below.


- Old council codes were mapped to 2025 councils using the lookup in Live Table 600. Districts that merged into new unitary councils were summed: Cumbria, North Yorkshire and Somerset in 2023, Buckinghamshire in 2020 and Northamptonshire in 2021. Barnsley and Sheffield were recoded in 2023 (E08000016 to E08000038, and E08000019 to E08000039).
- The markers "..", "[x]" and "[c]" became blanks. They were not turned into zeros.
- Header rows, notes, and England, region and county totals were removed.
- Affordable supply counts **completions only**, not starts. London Affordable Rent is grouped with Affordable Rent. Shared Ownership, First Homes and other ownership products are grouped as affordable_ownership. A council with no completions in a year shows 0.

## Checks

England totals from the clean files match the published totals. For example, mid-2025 population is 58,834,812, and council-owned stock in 2024 is 1,574,439. Waiting lists total 1.34 million households in 2025 (1,340,401). Social stock in 2025 is 4,271,132, affordable completions in 2024-25 are 64,758, and in 2024-25 335,111 households were assessed as homeless, with 115,431 in temporary accommodation at 31 March 2025.

## Gaps and caveats (use these in your README Limitations section)

1. **Homelessness:** some councils did not submit returns, or their figures were suppressed. Between 16 and 27 councils are blank each year for assessments, and between 11 and 21 for temporary accommodation. Brent, Camden, Croydon, Lewisham and Southwark are among the councils missing for 2024-25. As a result, England totals summed from councils are below the published England figure. The 2025-26 annual assessment file is not out yet, so 2026 has temporary accommodation only.
2. **Waiting lists:** Canterbury and Telford and Wrekin are blank for 2024. Telford and Wrekin has had no housing register since March 2021, so it shows 0 from 2022. Exclude it from waiting list rankings. Where a council did not report, MHCLG carried forward its last figure. That is why some values repeat, for example Canterbury in 2022 and 2023. The Imputations sheet in Table 600 lists these cases. Each council sets its own rules for who can join the register, so waiting list sizes are not strictly comparable between councils. Epping Forest changed its definition from 2022-23 (see the notes sheet of Table 600).
3. **Affordable supply 2025-26** is the latest release and may be revised.
4. **Stock** figures are estimates, rounded by MHCLG, and should not be read as accurate to the last digit.
5. Councils that merged in 2023 have no stock or waiting list figures of their own before that year. Their earlier figures are the sums of the districts they replaced.
