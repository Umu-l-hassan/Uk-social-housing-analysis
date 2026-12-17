
USE social_housing;
WITH yearly AS (
    SELECT year, SUM(households_on_waiting_list) AS total_waiting
    FROM fact_waiting_list
    WHERE year BETWEEN 2020 AND 2025
    GROUP BY year
)
SELECT year,
       total_waiting,
       LAG(total_waiting) OVER (ORDER BY year) AS previous_year,
       CAST(100.0 * (total_waiting - LAG(total_waiting) OVER (ORDER BY year))
            / NULLIF(LAG(total_waiting) OVER (ORDER BY year), 0) AS DECIMAL(6,2)) AS yoy_change_pct
FROM yearly
ORDER BY year;

SELECT d.la_name,
       d.region_name,
       w20.households_on_waiting_list AS waiting_2020,
       w25.households_on_waiting_list AS waiting_2025,
       w25.households_on_waiting_list - w20.households_on_waiting_list AS change_2020_2025,
       CAST(100.0 * (w25.households_on_waiting_list - w20.households_on_waiting_list)
            / w20.households_on_waiting_list AS DECIMAL(8,2)) AS change_pct
FROM fact_waiting_list AS w20
JOIN fact_waiting_list AS w25 ON w25.la_code = w20.la_code AND w25.year = 2025
JOIN dim_local_authority AS d ON d.la_code = w20.la_code
WHERE w20.year = 2020
  AND w20.households_on_waiting_list >= 500
  AND w25.households_on_waiting_list IS NOT NULL
ORDER BY change_pct DESC
LIMIT 20;
