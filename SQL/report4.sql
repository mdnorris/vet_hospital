-- Volunteer Lookup by first or last name.
-- $1 = text to search for. Upper and lower case are treated the same.
SELECT u_f_name, u_l_name, email, phone
FROM users
WHERE is_volunteer
  AND (STRPOS(LOWER(u_l_name), LOWER($1)) > 0 OR STRPOS(LOWER(u_f_name), LOWER($1)) > 0)
ORDER BY u_l_name, u_f_name;
