USE social_housing;
WITH complete_rows_all AS (
    SELECT w.la_code,
           w.year,
           w.households_on_waiting_list,
           h.households_owed_duty,
           h.households_in_temporary_accommodation
    FROM fact_waiting_list  AS w
    JOIN fact_homelessness AS h ON h.la_code = w.la_code AND h.year = w.year
    WHERE w.year BETWEEN 2020 AND 2025
      AND w.households_on_waiting_list IS NOT NULL
      AND h.households_owed_duty IS NOT NULL
      AND h.households_in_temporary_accommodation IS NOT NULL
),
complete_councils AS (
    SELECT la_code
    FROM complete_rows_all
    GROUP BY la_code
    HAVING COUNT(*) = 6            -- present in all six years
),
complete_rows AS (
    SELECT c.*
    FROM complete_rows_all AS c
    WHERE c.la_code IN (SELECT la_code FROM complete_councils)
),
yearly AS (
    SELECT year,
           SUM(households_on_waiting_list)            AS waiting_list,
           SUM(households_owed_duty)                  AS owed_homelessness_duty,
           SUM(households_in_temporary_accommodation) AS in_temporary_accommodation,
           COUNT(*)                                   AS councils_included
    FROM complete_rows
    GROUP BY year
)
SELECT year,
       councils_included,
       waiting_list,
       owed_homelessness_duty,
       in_temporary_accommodation,
       CAST(100.0 * waiting_list / FIRST_VALUE(waiting_list) OVER (ORDER BY year) AS DECIMAL(6,1))                             AS waiting_list_index,
       CAST(100.0 * owed_homelessness_duty / FIRST_VALUE(owed_homelessness_duty) OVER (ORDER BY year) AS DECIMAL(6,1))         AS homelessness_index,
       CAST(100.0 * in_temporary_accommodation / FIRST_VALUE(in_temporary_accommodation) OVER (ORDER BY year) AS DECIMAL(6,1)) AS temp_accommodation_index
FROM yearly
ORDER BY year;


SELECT d.la_name,
       d.region_name,
       w20.households_on_waiting_list            AS waiting_2020,
       w25.households_on_waiting_list            AS waiting_2025,
       h20.households_in_temporary_accommodation AS ta_2020,
       h25.households_in_temporary_accommodation AS ta_2025,
       CAST(100.0 * (w25.households_on_waiting_list - w20.households_on_waiting_list)
            / NULLIF(w20.households_on_waiting_list, 0) AS DECIMAL(8,1)) AS waiting_change_pct,
       h25.households_in_temporary_accommodation - h20.households_in_temporary_accommodation AS ta_change
FROM dim_local_authority AS d
JOIN fact_waiting_list   AS w20 ON w20.la_code = d.la_code AND w20.year = 2020
JOIN fact_waiting_list   AS w25 ON w25.la_code = d.la_code AND w25.year = 2025
JOIN fact_homelessness   AS h20 ON h20.la_code = d.la_code AND h20.year = 2020
JOIN fact_homelessness   AS h25 ON h25.la_code = d.la_code AND h25.year = 2025
WHERE w25.households_on_waiting_list > w20.households_on_waiting_list
  AND h25.households_in_temporary_accommodation > h20.households_in_temporary_accommodation
ORDER BY ta_change DESC;








