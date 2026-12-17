USE social_housing;

SELECT d.la_name,
       d.region_name,
       w.households_on_waiting_list                         AS demand_waiting_list,
       s.social_and_affordable_rent_completions             AS supply_new_rented_homes,
       w.households_on_waiting_list
         - s.social_and_affordable_rent_completions         AS demand_supply_gap,
       st.social_stock_total,
       CAST(1000.0 * w.households_on_waiting_list / NULLIF(p.population, 0) AS DECIMAL(10,2)) AS waiting_per_1000_pop,
       CAST(100.0 * w.households_on_waiting_list / NULLIF(st.social_stock_total, 0) AS DECIMAL(10,2)) AS waiting_per_100_social_homes
FROM fact_waiting_list            AS w
JOIN dim_local_authority          AS d  ON d.la_code = w.la_code
JOIN fact_affordable_supply       AS s  ON s.la_code = w.la_code AND s.year = w.year
LEFT JOIN fact_social_stock       AS st ON st.la_code = w.la_code AND st.year = w.year
LEFT JOIN fact_population         AS p  ON p.la_code = w.la_code AND p.year = w.year
WHERE w.year = 2025
  AND w.households_on_waiting_list IS NOT NULL
ORDER BY demand_supply_gap DESC
LIMIT 20;
