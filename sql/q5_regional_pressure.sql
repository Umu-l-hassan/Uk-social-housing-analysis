USE social_housing;

SELECT d.region_name,
       SUM(w.households_on_waiting_list)                AS waiting_list,
       SUM(p.population)                                AS population,
       SUM(st.social_stock_total)                       AS social_stock,
       SUM(s.social_and_affordable_rent_completions)    AS rent_homes_delivered,
       SUM(h.households_in_temporary_accommodation)     AS households_in_ta,
       CAST(1000.0 * SUM(w.households_on_waiting_list) / SUM(p.population) AS DECIMAL(10,2))                 AS waiting_per_1000_pop,
       CAST(1000.0 * SUM(h.households_in_temporary_accommodation) / SUM(p.population) AS DECIMAL(10,2))      AS ta_per_1000_pop,
       CAST(100.0 * SUM(s.social_and_affordable_rent_completions) / SUM(w.households_on_waiting_list) AS DECIMAL(10,2)) AS rent_homes_per_100_waiting
FROM dim_local_authority        AS d
LEFT JOIN fact_waiting_list      AS w  ON w.la_code  = d.la_code AND w.year  = 2025
LEFT JOIN fact_population        AS p  ON p.la_code  = d.la_code AND p.year  = 2025
LEFT JOIN fact_social_stock      AS st ON st.la_code = d.la_code AND st.year = 2025
LEFT JOIN fact_affordable_supply AS s  ON s.la_code  = d.la_code AND s.year  = 2025
LEFT JOIN fact_homelessness      AS h  ON h.la_code  = d.la_code AND h.year  = 2025
GROUP BY d.region_name
ORDER BY waiting_per_1000_pop DESC;
