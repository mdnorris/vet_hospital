-- Volunteer of the Month: the five volunteers with the most hours.
-- $1 = first day of the month
SELECT u.u_f_name, u.u_l_name, u.email, SUM(vh.time_worked)::FLOAT AS hours
FROM users AS u
INNER JOIN volunteer_hours AS vh ON vh.username = u.username
WHERE u.is_volunteer
  AND vh.work_date >= $1::DATE
  AND vh.work_date < $1::DATE + INTERVAL '1 month'
GROUP BY u.username, u.u_f_name, u.u_l_name, u.email
ORDER BY hours DESC, u.u_l_name
LIMIT 5;
