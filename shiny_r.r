# Animal shelter application
# Originally PP3, Team024 (CS 6400, Spring 2020)

# Install any missing packages, then load them
packageList <- c("DBI", "RPostgres", "shiny", "shinydashboard", "DT")
newPackages <- packageList[!(packageList %in% installed.packages()[, "Package"])]
if (length(newPackages)) install.packages(newPackages)
invisible(lapply(packageList, library, character.only = TRUE, warn.conflicts = FALSE))

options(stringsAsFactors = FALSE)

# ------------------------------------------------------------------------------
# DATABASE
# ------------------------------------------------------------------------------
# Connection settings come from environment variables. See README.md.
cn <- dbConnect(RPostgres::Postgres(),
                host = Sys.getenv("SHELTER_DB_HOST", "localhost"),
                port = as.integer(Sys.getenv("SHELTER_DB_PORT", "5432")),
                user = Sys.getenv("SHELTER_DB_USER", "postgres"),
                password = Sys.getenv("SHELTER_DB_PASSWORD"),
                dbname = Sys.getenv("SHELTER_DB_NAME", "ingeshelter"))

# User input is always passed through params, never pasted into the SQL text
runQuery <- function(sql, ...) {
  params <- unname(list(...))
  if (length(params)) dbGetQuery(cn, sql, params = params) else dbGetQuery(cn, sql)
}

runFile <- function(file, ...) {
  runQuery(paste(readLines(file.path("SQL", file)), collapse = "\n"), ...)
}

# Returns the number of rows changed
runChange <- function(sql, ...) dbExecute(cn, sql, params = unname(list(...)))

# Trims text and turns blanks into NA, which the database stores as NULL
clean <- function(x) {
  x <- trimws(as.character(x))
  if (length(x) == 0 || is.na(x[1]) || x[1] == "") NA_character_ else x[1]
}

# Species limits
speciesLimit <- data.frame(species = c("Cat", "Dog"), capacity = c(50L, 50L))

# Choices for the forms
breeds <- runQuery("SELECT * FROM breeds")
breedChoices <- list(
  Cat = c("Unknown", "Mixed", sort(setdiff(unique(breeds$cat_breeds), ""))),
  Dog = c("Unknown", "Mixed", sort(setdiff(unique(breeds$dog_breeds), "")))
)
vaccineTypes <- runQuery("SELECT species, vaccine FROM vaccine_types ORDER BY species, vaccine")

# Reports open on the latest month that has data
lastMonth <- runQuery("SELECT DATE_TRUNC('month', GREATEST(
                         (SELECT MAX(surrender_date) FROM animals),
                         (SELECT MAX(adoption_date) FROM adoption)))::DATE AS m")$m
if (is.na(lastMonth)) lastMonth <- Sys.Date()

# ------------------------------------------------------------------------------
# UI
# ------------------------------------------------------------------------------
backButton <- function(id) actionButton(id, "Back To Dashboard")

ui <- dashboardPage(
  dashboardHeader(title = "Inge's Animal Haven"),

  # The sidebar is hidden. It exists so the server can switch tabs.
  dashboardSidebar(collapsed = TRUE, disable = TRUE, sidebarMenu(
    id = "tabs",
    menuItem("Login", tabName = "loginTab"),
    menuItem("Animal Dashboard", tabName = "dashTab"),
    menuItem("Add Animal", tabName = "addAnimal"),
    menuItem("Animal Detail", tabName = "displayUpdateAnimal"),
    menuItem("Add Adopt App", tabName = "addAdoptApp"),
    menuItem("Review Adopt App", tabName = "reviewAdoptApp"),
    menuItem("Add Adoption", tabName = "addAdoption"),
    menuItem("Reports", tabName = "runReports")
  )),

  dashboardBody(tabItems(

    # 1. Login (all)
    tabItem(tabName = "loginTab",
            h2("Please Enter Login Details:"),
            textInput("username", "Enter Username: "),
            passwordInput("password", "Enter Password: "),
            actionButton("enterLogin", "Enter"), actionButton("cancelLogin", "Cancel")),

    # 2. Animal dashboard (all)
    tabItem(tabName = "dashTab",
            h2("Welcome: Animal Dashboard"), actionButton("logout", "Log Out"), tags$hr(),
            DTOutput("currentDashView"), tags$hr(),
            numericInput("animalIdNo", "Pet ID: ", NA, min = 1),
            actionButton("animalIdChosen", "View Animal"), tags$hr(),
            h4("Employee Options: "),
            actionButton("jumpToAddAnimal", "Add Animal"),
            actionButton("jumpToAddApp", "Add Adoption Application"),
            h4("Owner Options: "),
            actionButton("jumpToReviewApps", "Review Adoption Applications"),
            actionButton("jumpToReports", "Run Reports"),
            h4("Current Capacity:"),
            tableOutput("animalCap")),

    # 3. Add a new animal (employees)
    tabItem(tabName = "addAnimal",
            h2("Add Animal"), tags$hr(),
            textInput("animalName", "Animal Name: "),
            numericInput("animalAge", "Age in Months: ", NA, min = 0),
            radioButtons("sex", "Sex: ", choices = c("Male", "Female", "Unknown"), selected = "Unknown"),
            radioButtons("altStatus", "Neutered or Spayed: ", choices = c("Yes", "No"), selected = "No"),
            selectInput("species", "Species: ", choices = speciesLimit$species),
            selectizeInput("breed", "Breed: ", choices = breedChoices$Cat, multiple = TRUE),
            textInput("description", "Animal Description: "),
            dateInput("dateOfSurrender", "Date of Surrender: "),
            radioButtons("surrControl", "Animal Control Surrender?: ", choices = c("Yes", "No"), selected = "No"),
            textInput("surrReason", "Surrender Reason: "),
            textInput("microchipId", "Microchip ID (optional): "),
            actionButton("submitAddAnimal", "Submit"), backButton("dashFromAddAnimal")),

    # 4. View and edit an animal, and add vaccines (all)
    tabItem(tabName = "displayUpdateAnimal",
            h2("Animal Details"),
            actionButton("jumpToAddAdopt", "Add Adoption"), backButton("dashFromDetail"),
            DTOutput("currentAnimalDetail"), tags$hr(),
            h2("Edit Animal Details:"),
            helpText("Each detail can be filled in only while it is unknown or empty."),
            radioButtons("sex1", "Sex: ", choices = c("Male", "Female")),
            actionButton("addSex1", "Enter"), tags$br(), tags$br(),
            actionButton("addAltStatus1", "Mark as Neutered or Spayed"), tags$br(), tags$br(),
            selectizeInput("breed1", "Breed: ", choices = NULL, multiple = TRUE),
            actionButton("addBreed1", "Enter"),
            textInput("microchipId1", "Microchip ID: "),
            actionButton("addMicrochipId1", "Enter"), tags$hr(),
            h2("Animal's Vaccines:"),
            DTOutput("currentAnimalVacc"), tags$hr(),
            h2("Add Vaccine:"),
            dateInput("dateAdmin", "Date Administered: "),
            dateInput("dateExp", "Date of Expiration: ", value = Sys.Date() + 365),
            selectInput("vaccineType", "Vaccine Name: ", choices = NULL),
            textInput("vaccineNum", "Vaccine or Tag Number (optional): "),
            actionButton("addVacc", "Add")),

    # 5. Add an adoption application (employees)
    tabItem(tabName = "addAdoptApp",
            h2("Add New Adoption Application"),
            textInput("fName", "Applicant First Name: "), textInput("lName", "Applicant Last Name: "),
            textInput("cfName", "Co-Applicant First Name (optional): "),
            textInput("clName", "Co-Applicant Last Name (optional): "),
            textInput("add1", "Street: "), textInput("add2", "City: "), textInput("add3", "State: "),
            textInput("add4", "Zip: "), textInput("phone", "Phone Number: "),
            textInput("email", "Email Address: "),
            dateInput("dateOfAppAdd", "Date of Application: "),
            actionButton("addApp", "Submit"), backButton("dashFromAddAdoptApp"),
            h4(textOutput("addedAppNo"))),

    # 6. Review pending applications (owner)
    tabItem(tabName = "reviewAdoptApp",
            h2("Approve/Reject Adoption Applications"), tags$hr(),
            h4("Pending:"), DTOutput("currentPendingApps"),
            numericInput("appAdoptNoD", "Application No: ", NA, min = 1),
            actionButton("approveApp", "Approve"), actionButton("rejectApp", "Reject"),
            backButton("dashFromAppReview")),

    # 7. Record an adoption (employees)
    tabItem(tabName = "addAdoption",
            h2("Add New Adoption"), h4(textOutput("adoptingAnimal")), tags$hr(),
            h4("Search for an Approved Application:"),
            textInput("alnSearch", "Applicant or Co-Applicant Last Name: "),
            actionButton("submitLnSearch", "Search"),
            DTOutput("approvedAdoptApps"), tags$hr(),
            h2("Submit Adoption:"),
            numericInput("appNoForAdopt", "Application No. from the search: ", NA, min = 1),
            dateInput("dateOfAdoption", "Date of Adoption: "),
            numericInput("adoptFee", "Adoption Fee ($): ", NA, min = 0, max = 999.99),
            actionButton("submitAdopt", "Submit"), backButton("dashFromAddAdoption")),

    # 8. Reports (owner)
    tabItem(tabName = "runReports",
            backButton("dashFromReports"), tags$hr(),
            dateInput("reportMonth", "Report Month (any day in the month): ", value = lastMonth),
            h2("1. Animal Control Report"),
            actionButton("runReport1", "Run: Six Month Summary"),
            actionButton("runReport1_1", "Run: Animal Control Surrenders"),
            actionButton("runReport1_2", "Run: Adopted After 60 Days"),
            DTOutput("report1"), DTOutput("report1_1"), DTOutput("report1_2"), tags$hr(),
            h2("2. Volunteer of the Month"), actionButton("runReport2", "Run"),
            DTOutput("report2"), tags$hr(),
            h2("3. Monthly Adoption Report"), actionButton("runReport3", "Run"),
            DTOutput("report3"), tags$hr(),
            h2("4. Volunteer Lookup"),
            textInput("vlnSearch", "First or Last Name: "), actionButton("runReport4", "Run"),
            DTOutput("report4"), tags$hr(),
            h2("5. Vaccine Reminder Report"), actionButton("runReport5", "Run"),
            DTOutput("report5"))
  ))
)

# ------------------------------------------------------------------------------
# SERVER
# ------------------------------------------------------------------------------
server <- function(input, output, session) {

  # Everything here belongs to one browser session
  user <- reactiveVal(NULL)      # one-row data frame after login
  petId <- reactiveVal(NULL)     # animal being viewed
  changed <- reactiveVal(0)      # goes up after each change so tables reload

  goTo <- function(tab) updateTabItems(session, "tabs", tab)
  warn <- function(text) showNotification(text, type = "warning")
  done <- function(text) {
    changed(changed() + 1)
    showNotification(text, type = "message")
  }

  isStaff <- function() !is.null(user()) && (user()$is_employee || user()$is_owner)
  isOwner <- function() !is.null(user()) && user()$is_owner

  # These stop an action quietly or with a message if the user lacks access
  needStaff <- function() { if (!isStaff()) warn("Only employees can do that."); req(isStaff()) }
  needOwner <- function() { if (!isOwner()) warn("Only the owner can do that."); req(isOwner()) }

  # Runs a database change. Details go to the log and the user sees a short message.
  attempt <- function(expr) {
    tryCatch(expr, error = function(e) {
      message("Database error: ", conditionMessage(e))
      warn("That could not be saved. Please check the entries and try again.")
      NULL
    })
  }

  # ---- Login ----
  observeEvent(input$enterLogin, {
    found <- runQuery("SELECT username, is_volunteer, is_owner, is_employee
                       FROM users
                       WHERE username = $1 AND password = crypt($2, password)",
                      trimws(input$username), input$password)
    if (nrow(found) == 1) {
      user(found)
      updateTextInput(session, "password", value = "")
      goTo("dashTab")
    } else {
      warn("Username or password not found.")
    }
  })
  observeEvent(input$cancelLogin, session$reload())
  observeEvent(input$logout, session$reload())

  # ---- Dashboard ----
  dash <- reactive({
    req(user())
    changed()
    runFile("view_animalDash.sql")
  })

  output$currentDashView <- renderDT({
    d <- dash()
    data.frame(ID = d$pet_id, Name = d$animal_name, Species = d$species_name, Breed = d$breed,
               Sex = d$sex, Altered = ifelse(d$alt_status, "Yes", "No"),
               Age = sprintf("%dy %dm", d$age_months %/% 12L, d$age_months %% 12L),
               Adoptable = ifelse(d$adoptable, "Yes", "No"))
  }, rownames = FALSE, selection = "single")

  # Clicking a row fills in the Pet ID box
  observeEvent(input$currentDashView_rows_selected, {
    updateNumericInput(session, "animalIdNo", value = dash()$pet_id[input$currentDashView_rows_selected])
  })

  spacesLeft <- function() {
    counts <- vapply(speciesLimit$species, function(s) sum(dash()$species_name == s), integer(1))
    setNames(pmax(speciesLimit$capacity - counts, 0L), speciesLimit$species)
  }
  output$animalCap <- renderTable({
    left <- spacesLeft()
    data.frame(Species = names(left), `Spaces Left` = unname(left), check.names = FALSE)
  })

  for (id in c("dashFromAddAnimal", "dashFromDetail", "dashFromAddAdoptApp",
               "dashFromAppReview", "dashFromAddAdoption", "dashFromReports")) {
    local({ button <- id; observeEvent(input[[button]], { req(user()); goTo("dashTab") }) })
  }
  observeEvent(input$jumpToAddAnimal, { needStaff(); goTo("addAnimal") })
  observeEvent(input$jumpToAddApp, { needStaff(); goTo("addAdoptApp") })
  observeEvent(input$jumpToReviewApps, { needOwner(); goTo("reviewAdoptApp") })
  observeEvent(input$jumpToReports, { needOwner(); goTo("runReports") })

  # ---- Animal detail ----
  animal <- reactive({
    req(user(), petId())
    changed()
    runQuery("SELECT pet_id, animal_name, species_name, group_concathbbreed_name AS breed,
                     sex::TEXT AS sex, alt_status, age_months, microchip, local_control,
                     surrender_date, surrender_reason, description, username
              FROM animals WHERE pet_id = $1", petId())
  })

  openAnimal <- function(id) {
    petId(as.integer(id))
    species <- animal()$species_name
    updateSelectizeInput(session, "breed1", choices = breedChoices[[species]], selected = character(0))
    updateSelectInput(session, "vaccineType", choices = vaccineTypes$vaccine[vaccineTypes$species == species])
    goTo("displayUpdateAnimal")
  }

  observeEvent(input$animalIdChosen, {
    req(user())
    id <- input$animalIdNo
    if (!isTruthy(id) || nrow(runQuery("SELECT 1 FROM animals WHERE pet_id = $1", as.integer(id))) == 0) {
      warn("No animal has that Pet ID.")
    } else {
      openAnimal(id)
    }
  })

  output$currentAnimalDetail <- renderDT(animal(), rownames = FALSE, selection = "none",
                                         options = list(dom = "t", scrollX = TRUE))
  output$currentAnimalVacc <- renderDT({
    req(user(), petId())
    changed()
    runQuery("SELECT vaccine_name, date_adm, date_exp, vaccination_number, username
              FROM vaccinations WHERE pet_id = $1 ORDER BY date_adm DESC", petId())
  }, rownames = FALSE, selection = "none")

  # The WHERE clause stops known details from being overwritten
  editAnimal <- function(sql, ...) {
    req(user(), petId())
    rows <- attempt(runChange(sql, ..., petId()))
    if (is.null(rows)) return()
    if (rows == 1) done("Animal updated.") else warn("That detail is already recorded and can't be changed.")
  }

  observeEvent(input$addSex1, {
    editAnimal("UPDATE animals SET sex = $1::e_sex WHERE pet_id = $2 AND sex = 'Unknown'", input$sex1)
  })
  observeEvent(input$addAltStatus1, {
    editAnimal("UPDATE animals SET alt_status = TRUE WHERE pet_id = $1 AND NOT alt_status")
  })
  observeEvent(input$addBreed1, {
    if (!length(input$breed1)) { warn("Choose at least one breed."); req(FALSE) }
    editAnimal("UPDATE animals SET group_concathbbreed_name = $1
                WHERE pet_id = $2
                  AND LOWER(COALESCE(group_concathbbreed_name, 'unknown')) IN ('unknown', 'mixed')",
               paste(sort(input$breed1), collapse = ","))
  })
  observeEvent(input$addMicrochipId1, {
    if (is.na(clean(input$microchipId1))) { warn("Enter a microchip ID."); req(FALSE) }
    editAnimal("UPDATE animals SET microchip = $1
                WHERE pet_id = $2 AND COALESCE(microchip, '') = ''", clean(input$microchipId1))
  })

  # ---- Vaccines ----
  observeEvent(input$addVacc, {
    req(user(), petId())
    if (!isTruthy(input$vaccineType) || !isTruthy(input$dateAdmin) || !isTruthy(input$dateExp) ||
        input$dateExp <= input$dateAdmin) {
      warn("Choose a vaccine, and an expiration date after the date it was given.")
      req(FALSE)
    }
    rows <- attempt(runChange(
      "INSERT INTO vaccinations (pet_id, vaccine_name, date_adm, date_exp, vaccination_number, username)
       VALUES ($1, $2, $3, $4, $5, $6)",
      petId(), input$vaccineType, input$dateAdmin, input$dateExp, clean(input$vaccineNum), user()$username))
    if (!is.null(rows)) done("Vaccine added.")
  })

  # ---- Add animal (employees) ----
  observeEvent(input$species, {
    updateSelectizeInput(session, "breed", choices = breedChoices[[input$species]], selected = "Unknown")
  })

  observeEvent(input$submitAddAnimal, {
    needStaff()
    if (is.na(clean(input$animalName)) || !isTruthy(input$animalAge) || input$animalAge < 0 ||
        is.na(clean(input$description)) || is.na(clean(input$surrReason)) ||
        !isTruthy(input$dateOfSurrender)) {
      warn("Name, age, description, surrender date and surrender reason are required.")
      req(FALSE)
    }
    if (spacesLeft()[[input$species]] == 0) {
      warn("There is no space left for that species.")
      req(FALSE)
    }
    breed <- if (length(input$breed)) paste(sort(input$breed), collapse = ",") else "Unknown"
    added <- attempt(runQuery(
      "INSERT INTO animals (animal_name, sex, alt_status, local_control, surrender_date, surrender_reason,
                            description, age_months, microchip, username, species_name, group_concathbbreed_name)
       VALUES ($1, $2::e_sex, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12)
       RETURNING pet_id",
      clean(input$animalName), input$sex, input$altStatus == "Yes", input$surrControl == "Yes",
      input$dateOfSurrender, clean(input$surrReason), clean(input$description),
      as.integer(input$animalAge), clean(input$microchipId), user()$username, input$species, breed))
    if (!is.null(added)) {
      done(paste("Animal added with Pet ID", added$pet_id))
      openAnimal(added$pet_id)
    }
  })

  # ---- Adoption applications (employees) ----
  newAppNo <- reactiveVal(NULL)
  output$addedAppNo <- renderText({ req(newAppNo()); paste("Application number:", newAppNo()) })

  observeEvent(input$addApp, {
    needStaff()
    required <- c(input$fName, input$lName, input$add1, input$add2, input$add3, input$add4,
                  input$phone, input$email)
    if (any(trimws(required) == "") || !isTruthy(input$dateOfAppAdd)) {
      warn("Only the co-applicant fields can be left blank.")
      req(FALSE)
    }
    # Both inserts succeed together or not at all
    added <- attempt(dbWithTransaction(cn, {
      runChange("INSERT INTO adopter (a_email, a_f_name, a_l_name, a_street_addr, a_city, a_state,
                                      a_postal_code, a_phone)
                 VALUES ($1, $2, $3, $4, $5, $6, $7, $8)
                 ON CONFLICT (a_email) DO UPDATE SET
                   a_f_name = EXCLUDED.a_f_name, a_l_name = EXCLUDED.a_l_name,
                   a_street_addr = EXCLUDED.a_street_addr, a_city = EXCLUDED.a_city,
                   a_state = EXCLUDED.a_state, a_postal_code = EXCLUDED.a_postal_code,
                   a_phone = EXCLUDED.a_phone",
                clean(input$email), clean(input$fName), clean(input$lName), clean(input$add1),
                clean(input$add2), clean(input$add3), clean(input$add4), clean(input$phone))
      runQuery("INSERT INTO applications (app_date, coapp_f_name, coapp_l_name, a_email, is_approved, is_rejected)
                VALUES ($1, $2, $3, $4, FALSE, FALSE) RETURNING app_num",
               input$dateOfAppAdd, clean(input$cfName), clean(input$clName), clean(input$email))
    }))
    if (!is.null(added)) {
      newAppNo(added$app_num)
      done("Application added.")
    }
  })

  # ---- Review applications (owner) ----
  output$currentPendingApps <- renderDT({
    req(isOwner())
    changed()
    runQuery("SELECT ap.app_num, ap.app_date, ad.a_f_name, ad.a_l_name, ap.a_email,
                     ap.coapp_f_name, ap.coapp_l_name
              FROM applications AS ap
              INNER JOIN adopter AS ad ON ad.a_email = ap.a_email
              WHERE NOT ap.is_approved AND NOT ap.is_rejected
              ORDER BY ap.app_num")
  }, rownames = FALSE, selection = "none")

  decide <- function(column) {
    needOwner()
    req(input$appAdoptNoD)
    rows <- attempt(runChange(paste("UPDATE applications SET", column, "= TRUE
                                     WHERE app_num = $1 AND NOT is_approved AND NOT is_rejected"),
                              as.integer(input$appAdoptNoD)))
    if (is.null(rows)) return()
    if (rows == 1) done("Decision saved.") else warn("That is not a pending application.")
  }
  observeEvent(input$approveApp, decide("is_approved"))
  observeEvent(input$rejectApp, decide("is_rejected"))

  # ---- Record an adoption (employees) ----
  isAdoptable <- function(id) isTRUE(dash()$adoptable[match(id, dash()$pet_id)])

  observeEvent(input$jumpToAddAdopt, {
    needStaff()
    req(petId())
    if (isAdoptable(petId())) goTo("addAdoption")
    else warn("This animal is already adopted, or still needs to be altered or vaccinated.")
  })
  output$adoptingAnimal <- renderText(paste0("Animal: ", animal()$animal_name, " (Pet ID ", petId(), ")"))

  appSearch <- eventReactive(input$submitLnSearch, {
    needStaff()
    req(input$alnSearch)
    runQuery("SELECT ap.app_num, ap.app_date, ad.a_f_name, ad.a_l_name, ap.coapp_f_name, ap.coapp_l_name,
                     ad.a_email, ad.a_phone, ad.a_street_addr, ad.a_city, ad.a_state, ad.a_postal_code
              FROM applications AS ap
              INNER JOIN adopter AS ad ON ad.a_email = ap.a_email
              WHERE ap.is_approved
                AND NOT EXISTS (SELECT 1 FROM adoption AS x WHERE x.app_num = ap.app_num)
                AND (STRPOS(LOWER(ad.a_l_name), LOWER($1)) > 0
                     OR STRPOS(LOWER(ap.coapp_l_name), LOWER($1)) > 0)
              ORDER BY ap.app_num", trimws(input$alnSearch))
  })
  output$approvedAdoptApps <- renderDT(appSearch(), rownames = FALSE, selection = "none",
                                       options = list(scrollX = TRUE))

  observeEvent(input$submitAdopt, {
    needStaff()
    req(petId())
    if (!isAdoptable(petId())) { warn("This animal can't be adopted."); req(FALSE) }
    if (!isTruthy(input$appNoForAdopt) || !isTruthy(input$dateOfAdoption) ||
        !isTruthy(input$adoptFee) || input$adoptFee < 0) {
      warn("Enter an application number, date and fee.")
      req(FALSE)
    }
    rows <- attempt(runChange(
      "INSERT INTO adoption (pet_id, app_num, adoption_date, fee)
       SELECT an.pet_id, ap.app_num, $3::DATE, $4::NUMERIC
       FROM animals AS an, applications AS ap
       WHERE an.pet_id = $1 AND ap.app_num = $2 AND ap.is_approved
         AND $3::DATE >= an.surrender_date
         AND NOT EXISTS (SELECT 1 FROM adoption AS x WHERE x.pet_id = an.pet_id OR x.app_num = ap.app_num)",
      petId(), as.integer(input$appNoForAdopt), input$dateOfAdoption, as.numeric(input$adoptFee)))
    if (is.null(rows)) return()
    if (rows == 1) {
      done("Adoption recorded.")
      goTo("dashTab")
    } else {
      warn("Use an approved application that has no adoption yet, and a date after the surrender.")
    }
  })

  # ---- Reports (owner) ----
  reportMonth <- function() {
    req(input$reportMonth)
    as.Date(format(input$reportMonth, "%Y-%m-01"))
  }
  addReport <- function(button, table, file, param = reportMonth) {
    result <- eventReactive(input[[button]], { needOwner(); runFile(file, param()) })
    output[[table]] <- renderDT(result(), rownames = FALSE, selection = "none",
                                options = list(scrollX = TRUE))
  }
  addReport("runReport1", "report1", "report1.sql")
  addReport("runReport1_1", "report1_1", "report1_1.sql")
  addReport("runReport1_2", "report1_2", "report1_2.sql")
  addReport("runReport2", "report2", "report2.sql")
  addReport("runReport3", "report3", "report3.sql")
  addReport("runReport4", "report4", "report4.sql", function() { req(input$vlnSearch); trimws(input$vlnSearch) })
  addReport("runReport5", "report5", "report_5.sql")
}

shinyApp(ui = ui, server = server)
