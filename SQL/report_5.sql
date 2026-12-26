-- Vaccine Reminder Report
-- Vaccines that expire in the three months from the chosen month, for animals
-- still at the shelter. Only the latest dose of each vaccine counts.
-- $1 = first day of the first month
WITH latest AS (
    SELECT DISTINCT ON (pet_id, vaccine_name)
           pet_id, vaccine_name, date_adm, date_exp, username
    FROM vaccinations
    ORDER BY pet_id, vaccine_name, date_exp DESC
)
SELECT l.date_exp AS due_date, l.vaccine_name, l.date_adm AS last_given,
       an.pet_id, an.animal_name, an.species_name, an.group_concathbbreed_name AS breed,
       an.sex::TEXT AS sex, an.alt_status, an.microchip,
       u.u_f_name || ' ' || u.u_l_name AS given_by
FROM latest AS l
INNER JOIN animals AS an ON an.pet_id = l.pet_id
INNER JOIN users AS u ON u.username = l.username
WHERE l.date_exp >= $1::DATE
  AND l.date_exp < $1::DATE + INTERVAL '3 months'
  AND NOT EXISTS (SELECT 1 FROM adoption AS ad WHERE ad.pet_id = an.pet_id)
ORDER BY l.date_exp, an.pet_id;
