# ==== Data library: catalogue of built-in example data sets ====
# Small and medium classic data sets from the `datasets` package (part of base
# R) and the recommended packages `MASS` and `survival` (installed with R
# itself). Nothing is downloaded and nothing is added to the package size.
# Only the descriptive text lives here; rows, columns, types and missing
# values are measured from the data when the catalogue is built.

# id, package, title, field, about, good_for (what to try in the app)
.dataset_specs <- list(
  list("iris", "datasets", "Iris flowers", "Biology",
       "Sepal and petal sizes of 150 flowers from three iris species (Fisher, 1936).",
       "Group comparison, ANOVA, clustering, correlation"),
  list("mtcars", "datasets", "Motor Trend cars", "Engineering",
       "Fuel use and design of 32 cars from 1974 (cylinders as a category).",
       "Regression, correlation, t-test"),
  list("ToothGrowth", "datasets", "Tooth growth in guinea pigs", "Medicine",
       "Tooth length after vitamin C at three doses by two delivery methods.",
       "t-test, two-way ANOVA"),
  list("PlantGrowth", "datasets", "Plant growth", "Biology",
       "Dried plant weight in a control and two treatment groups.",
       "One-way ANOVA, Kruskal-Wallis"),
  list("sleep", "datasets", "Student's sleep data", "Medicine",
       "Extra sleep after two drugs in 10 patients (the original paired t-test example).",
       "Paired t-test, Wilcoxon"),
  list("chickwts", "datasets", "Chicken weights by feed", "Agriculture",
       "Weight of chicks after six weeks on six different feed supplements.",
       "One-way ANOVA, post-hoc comparisons"),
  list("InsectSprays", "datasets", "Insect sprays", "Agriculture",
       "Insect counts in plots sprayed with one of six insecticides.",
       "ANOVA, Kruskal-Wallis, skewed counts"),
  list("warpbreaks", "datasets", "Wool warp breaks", "Industry",
       "Yarn breaks per loom by wool type and tension level.",
       "Two-way ANOVA, count data"),
  list("npk", "datasets", "Pea yields (NPK fertiliser)", "Agriculture",
       "Classical block experiment: pea yield with nitrogen, phosphate and potassium.",
       "Factorial ANOVA, regression"),
  list("OrchardSprays", "datasets", "Orchard sprays", "Agriculture",
       "Honeybee repellent: how much sugar solution bees drank by spray treatment.",
       "ANOVA, transformations"),
  list("morley", "datasets", "Speed of light", "Physics",
       "Michelson-Morley measurements of the speed of light in 5 experiments.",
       "ANOVA, one-sample t-test, outliers"),
  list("women", "datasets", "Height and weight of women", "Health",
       "Average height and weight of 15 American women aged 30-39.",
       "Simple linear regression, correlation"),
  list("cars", "datasets", "Stopping distance of cars", "Engineering",
       "Speed and stopping distance of 50 cars from the 1920s.",
       "Simple regression, correlation"),
  list("trees", "datasets", "Black cherry trees", "Forestry",
       "Girth, height and timber volume of 31 felled trees.",
       "Multiple regression, correlation"),
  list("faithful", "datasets", "Old Faithful geyser", "Earth science",
       "Eruption length and waiting time for 272 eruptions.",
       "Distributions, clustering, correlation"),
  list("pressure", "datasets", "Vapour pressure of mercury", "Chemistry",
       "Vapour pressure at 19 temperatures: a clear non-linear curve.",
       "Scatter plots, curved relationships"),
  list("anscombe", "datasets", "Anscombe's quartet", "Teaching",
       "Four x/y pairs with nearly identical statistics but very different shapes.",
       "Why you must plot data, regression"),
  list("stackloss", "datasets", "Stack loss (ammonia plant)", "Chemistry",
       "Operating data from 21 days of a plant oxidising ammonia to nitric acid.",
       "Multiple regression"),
  list("longley", "datasets", "Longley's economic data", "Economics",
       "US employment and economic indicators, 1947-1962; strongly collinear.",
       "Multiple regression, correlation"),
  list("attitude", "datasets", "Employee survey", "Social science",
       "Ratings of 30 departments of a financial organisation.",
       "Correlation, multiple regression"),
  list("LifeCycleSavings", "datasets", "Life-cycle savings", "Economics",
       "Savings rates and demographic data for 50 countries.",
       "Multiple regression, correlation"),
  list("swiss", "datasets", "Swiss fertility 1888", "Social science",
       "Fertility and socio-economic indicators for 47 French-speaking provinces.",
       "Multiple regression, correlation"),
  list("USArrests", "datasets", "US arrests", "Social science",
       "Violent crime rates and urban population in the 50 US states, 1973.",
       "Clustering, correlation"),
  list("rock", "datasets", "Rock samples", "Earth science",
       "Area, perimeter, shape and permeability of 48 rock cross-sections.",
       "Multiple regression, correlation"),
  list("airquality", "datasets", "New York air quality", "Environment",
       "Daily ozone, solar radiation, wind and temperature, May-September 1973.",
       "Missing values, regression, group comparison"),
  list("quakes", "datasets", "Fiji earthquakes", "Earth science",
       "1000 earthquakes near Fiji: location, depth, magnitude and stations.",
       "Correlation, distributions"),
  list("esoph", "datasets", "Oesophageal cancer", "Medicine",
       "Case-control study in France: age, alcohol and tobacco use, cases and controls.",
       "Chi-square, counts, risk factors"),
  list("infert", "datasets", "Infertility after abortion", "Medicine",
       "Matched case-control study: infertility, education and previous abortions.",
       "Chi-square, group comparison"),
  list("CO2", "datasets", "CO2 uptake of grasses", "Biology",
       "Carbon dioxide uptake of Quebec and Mississippi plants, chilled or not.",
       "ANOVA, group comparison, regression"),
  list("Orange", "datasets", "Orange tree growth", "Agriculture",
       "Trunk circumference of 5 orange trees measured at 7 ages.",
       "Regression, growth curves"),
  list("ChickWeight", "datasets", "Chick weight over time", "Agriculture",
       "Weight of 50 chicks on four diets, measured every two days.",
       "ANOVA, regression, group comparison"),
  list("Cars93", "MASS", "1993 car models", "Engineering",
       "Price, mileage and specifications of 93 cars on sale in the USA in 1993.",
       "Regression, group comparison, clustering"),
  list("birthwt", "MASS", "Low birth weight", "Medicine",
       "Risk factors for low birth weight in 189 babies (Baystate Medical Center).",
       "t-test, chi-square, regression"),
  list("cats", "MASS", "Cats' body and heart weight", "Biology",
       "Body weight, heart weight and sex of 144 adult cats.",
       "t-test, regression"),
  list("Boston", "MASS", "Boston housing", "Economics",
       "Housing values and neighbourhood features for 506 Boston suburbs.",
       "Multiple regression, correlation, clustering"),
  list("UScrime", "MASS", "US crime rates", "Social science",
       "Crime rates and socio-economic variables for 47 US states in 1960.",
       "Multiple regression"),
  list("anorexia", "MASS", "Anorexia treatments", "Medicine",
       "Weight before and after treatment for 72 young women in three therapy groups.",
       "Paired t-test, ANOVA"),
  list("crabs", "MASS", "Leptograpsus crabs", "Biology",
       "Body measurements of 200 crabs of two colour forms and both sexes.",
       "Clustering, group comparison"),
  list("lung", "survival", "Lung cancer survival", "Medicine",
       "Survival of 228 advanced lung cancer patients (NCCTG study).",
       "Group comparison, regression, missing values"),
  list("ovarian", "survival", "Ovarian cancer trial", "Medicine",
       "Follow-up of 26 patients in a randomised two-treatment trial.",
       "t-test, small samples"),
  list("veteran", "survival", "Veterans' lung cancer trial", "Medicine",
       "Two treatments of lung cancer in 137 patients, with cell type and survival time.",
       "ANOVA, group comparison")
)

#' Turn a raw dataset (data frame, groupedData, ...) into a plain data frame:
#' row names that carry information become a first column, ordered factors
#' become plain factors, extra attributes are dropped.
#' @noRd
tidy_library_data <- function(x) {
  x <- as.data.frame(x)
  rn <- rownames(x)
  df <- as.data.frame(lapply(x, function(col) {
    col <- as.vector(col, if (is.factor(col)) "any" else typeof(col))
    if (is.ordered(col)) factor(col, ordered = FALSE) else col
  }), stringsAsFactors = FALSE, check.names = FALSE)
  # keep informative row names (cars, states, ...), not the 1..n default
  if (!identical(rn, as.character(seq_len(nrow(x))))) {
    df <- cbind(row = rn, df, stringsAsFactors = FALSE)
    names(df)[1L] <- "name"
    if (any(duplicated(names(df)))) names(df)[1L] <- "row_name"
  }
  df
}

#' Is the package behind a library data set installed?
#' @noRd
library_pkg_ok <- function(pkg) pkg == "datasets" || requireNamespace(pkg, quietly = TRUE)

#' Load one library data set by id; `NULL` when it is not available.
#' @noRd
load_library_dataset <- function(id) {
  spec <- base::Filter(function(s) identical(s[[1L]], id), .dataset_specs)
  if (!length(spec) || !library_pkg_ok(spec[[1L]][[2L]])) return(NULL)
  tidy_library_data(getExportedValue(spec[[1L]][[2L]], id))
}

.library_cache <- new.env(parent = emptyenv())

#' The data library: one row per data set with the descriptive text and the
#' facts measured from the data. Built once per R session.
#'
#' @return A data frame: `id`, `title`, `package`, `field`, `about`,
#'   `good_for`, `rows`, `cols`, `numeric`, `categorical`, `missing` (share of
#'   missing cells, 0-1).
#' @noRd
dataset_library <- function() {
  if (!is.null(.library_cache$catalog)) return(.library_cache$catalog)
  rows <- lapply(.dataset_specs, function(s) {
    df <- tryCatch(load_library_dataset(s[[1L]]), error = function(e) NULL)
    if (is.null(df)) return(NULL)
    num <- sum(vapply(df, is.numeric, logical(1)))
    data.frame(id = s[[1L]], title = s[[3L]], package = s[[2L]], field = s[[4L]],
               about = s[[5L]], good_for = s[[6L]], rows = nrow(df), cols = ncol(df),
               numeric = num, categorical = ncol(df) - num,
               missing = sum(is.na(df)) / max(1, nrow(df) * ncol(df)),
               stringsAsFactors = FALSE)
  })
  cat <- do.call(rbind, rows)
  assign("catalog", cat, envir = .library_cache)
  cat
}

#' Filter the library by free text (title, id, field, about, good_for) and field.
#' @noRd
filter_library <- function(lib, query = "", field = "all") {
  keep <- rep(TRUE, nrow(lib))
  if (!identical(field, "all")) keep <- keep & lib$field == field
  q <- trimws(query %||% "")
  if (nzchar(q)) {
    hay <- tolower(paste(lib$id, lib$title, lib$field, lib$about, lib$good_for))
    keep <- keep & grepl(tolower(q), hay, fixed = TRUE)
  }
  lib[keep, , drop = FALSE]
}
