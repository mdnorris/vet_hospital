-- Animal Control Report, drill down 2
-- Animals adopted in one month after 60 or more days at the shelter.
-- $1 = first day of the month
SELECT an.pet_id, an.species_name, an.group_concathbbreed_name AS breed, an.sex::TEXT AS sex,
       an.alt_status, an.microchip, an.surrender_date,
       ad.adoption_date - an.surrender_date AS days_at_shelter
FROM animals AS an
INNER JOIN adoption AS ad ON ad.pet_id = an.pet_id
WHERE ad.adoption_date - an.surrender_date >= 60
  AND ad.adoption_date >= $1::DATE
  AND ad.adoption_date < $1::DATE + INTERVAL '1 month'
ORDER BY days_at_shelter DESC, an.pet_id;
