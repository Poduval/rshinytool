# ==== Extension contract ====
# An analysis is declared once as an `Analysis` object (see analysis_registry()
# in studio-registry.R). The hub, the landing page and the generic wizard
# (mod-wizard-*.R) are all generated from that declaration.

#' Role slot specification (internal)
#'
#' One drop target in the wizard, e.g. "Response" or "Factors".
#'
#' @param name Machine name, the key in the `roles` list given to `run`.
#' @param label Label shown on the slot.
#' @param accepts One of `"numeric"`, `"categorical"`, `"any"`.
#' @param multiple Can several variables be dropped?
#' @param required Must the slot be filled before continuing?
#' @param hint Short helper text under the label.
#' @noRd
RoleSpec <- new_class(
  "RoleSpec",
  properties = list(
    name = class_character,
    label = class_character,
    accepts = class_character,
    multiple = class_logical,
    required = class_logical,
    hint = class_character
  ),
  constructor = function(name, label = name, accepts = "any",
                         multiple = FALSE, required = TRUE, hint = "") {
    new_object(S7_object(), name = name, label = label,
               accepts = match.arg(accepts, c("any", "numeric", "categorical")),
               multiple = multiple, required = required, hint = hint)
  }
)

#' Analysis result (internal)
#'
#' What `Analysis@run` returns and the generic results view renders.
#'
#' @param tables Named list of data frames.
#' @param plots Named list of `function(result, popts)` drawing base graphics.
#' @param notes Character vector of assumptions / warnings.
#' @param summary One-line plain-language interpretation.
#' @param payload Named list of anything the plot functions need.
#' @param methods Character vector of sentences describing what was done
#'   (test used, options, sample size, significance level), written from the
#'   actual run. Shown as copyable text and collected in the report's methods
#'   section; leave empty if an analysis has nothing to say.
#' @param pvalues Named numeric vector of the p-values this result tests
#'   (names say what each one tests), for the chapter-level multiple-testing
#'   summary (`project-family.R`). Leave empty for analyses that do not test
#'   hypotheses. Raw, unadjusted values.
#' @noRd
AnalysisResult <- new_class(
  "AnalysisResult",
  properties = list(
    tables = class_list,
    plots = class_list,
    notes = class_character,
    summary = class_character,
    payload = class_list,
    methods = class_character,
    pvalues = S7::class_numeric
  ),
  constructor = function(tables = list(), plots = list(), notes = character(),
                         summary = "", payload = list(), methods = character(),
                         pvalues = numeric()) {
    new_object(S7_object(), tables = tables, plots = plots, notes = notes,
               summary = summary, payload = payload, methods = methods,
               pvalues = pvalues)
  }
)

#' Analysis specification (internal)
#'
#' @param id Kebab-case id, also used in input ids and the view name.
#' @param title,description,icon Hub card metadata (`icon` is a name known to
#'   `studio_icon()`).
#' @param roles List of `RoleSpec` objects.
#' @param options_ui `function(opt)` returning the options step UI. Use
#'   `opt("name")` for every input id; values arrive as `opts$name`.
#' @param plot_options_ui `function(popt)`; same idea, values arrive as
#'   `popts$name` in plot functions.
#' @param run `function(data, roles, opts)` returning an `AnalysisResult`.
#' @param script `function(df, name, id, roles, opts)` returning the lines of
#'   plain base-R code that reproduces the analysis for the script export:
#'   `df` is the chapter's typed data, `name` the variable holding it in the
#'   script, `id` (`"r3"`) the variable the main result must be assigned to.
#'   Build every literal with `script_str()` / `script_chr()` / `script_num()`
#'   (user text must never become code). `NULL` means no script yet.
#' @param info Named list shown in the info popup of the wizard header (see
#'   `analysis_info_button()` and `analysis_info_dialog()`): `about` (one sentence), `method`, `use_when`,
#'   `assumptions`, `tips` (character vectors, one bullet or paragraph each)
#'   and `references` (list of `list(label =, url =)`). Every field is
#'   optional; an empty list hides the info button.
#' @param method_help `function(opts, roles)` returning the entries of the
#'   "About this method" box on the options step, for the method currently
#'   selected (see analysis-method-info.R). An empty list shows no box.
#' @noRd
Analysis <- new_class(
  "Analysis",
  properties = list(
    id = class_character,
    title = class_character,
    description = class_character,
    icon = class_character,
    roles = class_list,
    options_ui = class_function,
    plot_options_ui = class_function,
    run = class_function,
    script = class_function,
    info = class_list,
    method_help = class_function
  ),
  constructor = function(id, title, description, icon = "chart", roles,
                         options_ui = function(opt) NULL,
                         plot_options_ui = function(popt) NULL, run,
                         script = function(df, name, id, roles, opts) NULL,
                         info = list(),
                         method_help = function(opts, roles) list()) {
    new_object(S7_object(), id = id, title = title, description = description,
               icon = icon, roles = roles, options_ui = options_ui,
               plot_options_ui = plot_options_ui, run = run, script = script,
               info = info, method_help = method_help)
  },
  validator = function(self) {
    if (length(self@id) != 1L || !grepl("^[a-z][a-z0-9-]*$", self@id)) {
      "@id must be a kebab-case string"
    } else if (!all(vapply(self@roles, S7::S7_inherits, logical(1), RoleSpec))) {
      "@roles must all be RoleSpec objects"
    }
  }
)
