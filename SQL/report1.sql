-- Animal Control Report
-- $1 = first day of the last month to include. Covers six months.
-- Counts animals surrendered by animal control, and animals adopted after
-- 60 or more days at the shelter.
WITH months AS (
    SELECT generate_series($1::DATE - INTERVAL '5 months', $1::DATE, INTERVAL '1 month')::DATE AS month_start
)
SELECT TO_CHAR(m.month_start, 'YYYY-MM') AS month,
       (SELECT COUNT(*)
        FROM animals AS an
        WHERE an.local_control
          AND an.surrender_date >= m.month_start
          AND an.surrender_date < m.month_start + INTERVAL '1 month')::INT AS animal_control_surrenders,
       (SELECT COUNT(*)
        FROM adoption AS ad
        INNER JOIN animals AS an ON an.pet_id = ad.pet_id
        WHERE ad.adoption_date - an.surrender_date >= 60
          AND ad.adoption_date >= m.month_start
          AND ad.adoption_date < m.month_start + INTERVAL '1 month')::INT AS adopted_after_60_days
FROM months AS m
ORDER BY m.month_start DESC;
