# Animal Shelter Management System

A database application for running an animal shelter, with a PostgreSQL database and an R Shiny front end. Staff can track animals from arrival through vaccination and adoption.

This was a team project for a graduate database course (CS 6400, Spring 2020, Team 024).

## What it does

- **Animals:** add animals, view details, and record breed, sex, microchip and vaccinations
- **Adoptions:** submit applications, approve or reject them, and record completed adoptions
- **User types:** volunteers, employees and the owner log in with separate account types
- **Reports:** animal control activity, volunteer of the month, monthly adoptions, volunteer lookup and vaccine reminders

## Database

The final design has nine tables:

| Area | Tables |
| --- | --- |
| People | `Users`, `Volunteer_Hours`, `Adopter` |
| Animals | `Animals`, `Breeds`, `Vaccinations`, `Vaccine_Types` |
| Adoption | `Applications`, `Adoption` |

## Files

| File | Contents |
| --- | --- |
| `shiny_r.r` | The Shiny application |
| `create_tables_final.sql` | Final tables with sample data. Start here. |
| `SQL/` | Dashboard and report queries used by the app |
| `create_tables.sql`, `create_sample_data_tables.sql`, `create_fict_val.sql`, `insert_sample_data.sql` | Earlier drafts, not used by the app |

## Running it

You need R and PostgreSQL.

1. Create the database and load the tables and sample data. The script drops and recreates its tables each time it runs.

   ```bash
   createdb ingeshelter
   psql -d ingeshelter -f create_tables_final.sql
   ```

2. Set the database password. The other settings are optional: `SHELTER_DB_HOST`, `SHELTER_DB_PORT`, `SHELTER_DB_USER` and `SHELTER_DB_NAME`. They default to `localhost`, `5432`, `postgres` and `ingeshelter`.

   ```bash
   export SHELTER_DB_PASSWORD="your-password"
   ```

3. Start the app from this folder. It installs any missing packages.

   ```bash
   Rscript -e 'shiny::runApp("shiny_r.r", launch.browser = TRUE)'
   ```

The sample data includes these logins:

| Type | Username | Password |
| --- | --- | --- |
| Owner | `inge` | `inge` |
| Employee | `user02` | `pass02` |
| Volunteer | `user01` | `pass01` |

The sample data ends in early 2020, so reports open on the latest month that has data.

## Security

Passwords are stored as bcrypt hashes, queries use parameters to prevent SQL injection, and the server checks the user's role before each action. This is still a course project: it has no login attempt limits or audit log, and the sample logins are public, so do not use it with real data as is.

**Stack:** R, Shiny, PostgreSQL
