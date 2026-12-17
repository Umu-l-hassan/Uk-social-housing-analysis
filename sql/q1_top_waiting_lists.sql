
USE social_housing;

SELECT d.la_name,
       d.region_name,
       w.households_on_waiting_list,
       CAST(1000.0 * w.households_on_waiting_list / NULLIF(p.population, 0) AS DECIMAL(10,2)) AS waiting_per_1000_pop
FROM fact_waiting_list   AS w
JOIN dim_local_authority AS d ON d.la_code = w.la_code
LEFT JOIN fact_population AS p ON p.la_code = w.la_code AND p.year = w.year
WHERE w.year = 2025
  AND w.households_on_waiting_list IS NOT NULL
ORDER BY w.households_on_waiting_list DESC
LIMIT 20;
