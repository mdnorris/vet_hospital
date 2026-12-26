-- Monthly Adoption Report
-- Surrenders and adoptions by month, species and breed.
-- $1 = first day of the last month to include. Covers twelve months.
WITH events AS (
    SELECT surrender_date AS event_date, species_name, group_concathbbreed_name AS breed,
           1 AS surrendered, 0 AS adopted
    FROM animals
    UNION ALL
    SELECT ad.adoption_date, an.species_name, an.group_concathbbreed_name, 0, 1
    FROM adoption AS ad
    INNER JOIN animals AS an ON an.pet_id = ad.pet_id
)
SELECT TO_CHAR(event_date, 'YYYY-MM') AS month, species_name, breed,
       SUM(surrendered)::INT AS surrendered, SUM(adopted)::INT AS adopted
FROM events
WHERE event_date >= $1::DATE - INTERVAL '11 months'
  AND event_date < $1::DATE + INTERVAL '1 month'
GROUP BY 1, 2, 3
ORDER BY 1 DESC, 2, 3;
