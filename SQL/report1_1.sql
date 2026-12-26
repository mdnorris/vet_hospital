-- Animal Control Report, drill down 1
-- Animals surrendered by animal control in one month.
-- $1 = first day of the month
SELECT pet_id, species_name, group_concathbbreed_name AS breed, sex::TEXT AS sex,
       alt_status, microchip, surrender_date
FROM animals
WHERE local_control
  AND surrender_date >= $1::DATE
  AND surrender_date < $1::DATE + INTERVAL '1 month'
ORDER BY pet_id;
