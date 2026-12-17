
USE social_housing;

CREATE OR REPLACE VIEW vw_housing_pressure AS
WITH years AS (
    SELECT DISTINCT year FROM fact_waiting_list WHERE year BETWEEN 2020 AND 2025
),
base AS (
    SELECT d.la_code, d.la_name, d.region_name, d.la_type, y.year,
           w.households_on_waiting_list,
           st.social_stock_total, st.la_owned_stock, st.prp_stock, st.total_dwellings,
           s.affordable_completions_total, s.social_and_affordable_rent_completions, s.social_rent_completions,
           p.population,
           h.households_assessed, h.households_owed_duty, h.households_in_temporary_accommodation
    FROM dim_local_authority         AS d
    CROSS JOIN years                     AS y
    LEFT JOIN fact_waiting_list      AS w  ON w.la_code  = d.la_code AND w.year  = y.year
    LEFT JOIN fact_social_stock      AS st ON st.la_code = d.la_code AND st.year = y.year
    LEFT JOIN fact_affordable_supply AS s  ON s.la_code  = d.la_code AND s.year  = y.year
    LEFT JOIN fact_population        AS p  ON p.la_code  = d.la_code AND p.year  = y.year
    LEFT JOIN fact_homelessness      AS h  ON h.la_code  = d.la_code AND h.year  = y.year
)
SELECT b.*,
       b.households_on_waiting_list - b.social_and_affordable_rent_completions                                    AS demand_supply_gap,
       CAST(1000.0 * b.households_on_waiting_list / NULLIF(b.population, 0) AS DECIMAL(10,2))                     AS waiting_per_1000_pop,
       CAST(1000.0 * b.households_in_temporary_accommodation / NULLIF(b.population, 0) AS DECIMAL(10,2))          AS ta_per_1000_pop,
       CAST(100.0 * b.social_and_affordable_rent_completions / NULLIF(b.households_on_waiting_list, 0) AS DECIMAL(10,2)) AS rent_homes_per_100_waiting,
       CAST(100.0 * b.households_on_waiting_list / NULLIF(b.social_stock_total, 0) AS DECIMAL(10,2))              AS waiting_per_100_social_homes,
       CAST(100.0 * (b.households_on_waiting_list
                     - LAG(b.households_on_waiting_list) OVER (PARTITION BY b.la_code ORDER BY b.year))
            / NULLIF(LAG(b.households_on_waiting_list) OVER (PARTITION BY b.la_code ORDER BY b.year), 0) AS DECIMAL(8,2)) AS waiting_yoy_change_pct
FROM base AS b;


SELECT COUNT(*) AS row_count FROM vw_housing_pressure;
