USE social_housing;
WITH supply_5yr AS (
    SELECT la_code,
           SUM(social_and_affordable_rent_completions) AS rent_completions_5yr,
           SUM(affordable_completions_total)           AS all_affordable_completions_5yr
    FROM fact_affordable_supply
    WHERE year BETWEEN 2021 AND 2025
    GROUP BY la_code
)
SELECT d.la_name,
       d.region_name,
       w.households_on_waiting_list AS waiting_2025,
       s.rent_completions_5yr,
       s.all_affordable_completions_5yr,
       CAST(1000.0 * w.households_on_waiting_list / NULLIF(p.population, 0) AS DECIMAL(10,2))  AS waiting_per_1000_pop,
       CAST(100.0 * s.rent_completions_5yr / w.households_on_waiting_list AS DECIMAL(10,2))   AS rent_homes_per_100_waiting,
       CASE
           WHEN 100.0 * s.rent_completions_5yr / w.households_on_waiting_list < 5  THEN 'Low delivery (<5 per 100 waiting)'
           WHEN 100.0 * s.rent_completions_5yr / w.households_on_waiting_list < 15 THEN 'Medium delivery (5-15)'
           ELSE 'High delivery (15+)'
       END AS delivery_band
FROM fact_waiting_list    AS w
JOIN dim_local_authority  AS d ON d.la_code = w.la_code
JOIN supply_5yr               AS s ON s.la_code = w.la_code
LEFT JOIN fact_population AS p ON p.la_code = w.la_code AND p.year = w.year
WHERE w.year = 2025
  AND w.households_on_waiting_list > 0
ORDER BY rent_homes_per_100_waiting ASC;
