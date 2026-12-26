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
| `report1.sql.sql` to `report3.sql.sql`, `adoption_surrender.sql` | Report queries |
| `create_tables.sql`, `create_sample_data_tables.sql`, `create_fict_val.sql`, `insert_sample_data.sql` | Earlier drafts and sample data |

## Running it

1. Create a PostgreSQL database and run `create_tables_final.sql`.
2. Point the app at your own database, set the `SHELTER_DB_PASSWORD` environment variable, and set your working directory.
3. Put the report queries in a folder named `SQL`, using the file names the app expects.
4. Run `shiny_r.r` in R. It installs any missing packages.

Two queries the app reads, `view_animalDash.sql` and `report_5.sql`, are not included, so the animal dashboard and vaccine reminder report will not work without them.

## Limitations

This is a course project and is not ready for real use. It stores passwords as plain text and builds SQL from user input, which leaves it open to SQL injection.

**Stack:** R, Shiny, PostgreSQL
