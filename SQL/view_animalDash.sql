-- Animals still at the shelter, and whether each one can be adopted.
-- An animal is adoptable when it is altered and has had every vaccine
-- required for its species.
SELECT an.pet_id,
       an.animal_name,
       an.species_name,
       an.group_concathbbreed_name AS breed,
       an.sex::TEXT AS sex,
       an.alt_status,
       an.age_months,
       an.alt_status AND NOT EXISTS (
           SELECT 1
           FROM vaccine_types AS vt
           WHERE vt.species = an.species_name
             AND vt.required_adopt
             AND NOT EXISTS (
                 SELECT 1
                 FROM vaccinations AS v
                 WHERE v.pet_id = an.pet_id
                   AND v.vaccine_name = vt.vaccine
             )
       ) AS adoptable
FROM animals AS an
WHERE NOT EXISTS (SELECT 1 FROM adoption AS ad WHERE ad.pet_id = an.pet_id)
ORDER BY an.pet_id;
