# Codebase map

How the R code, the bundled front end and the tests of **statstudio** fit together. Read this before changing code: it tells you which files move together and what to re-check afterwards.

Diagrams are Mermaid (rendered by GitHub and most editors). `CLAUDE.md` has the commands and rules; this file explains the *structure*.

> Keep this file in sync: when you add, rename or remove a file/prefix/module, update the matching table and diagram here.

---

## 1. Big picture

The package ships one Shiny app, **STATS Studio**. All app code is package code in `R/`; `inst/` only holds a launcher script and the static assets.

```mermaid
flowchart LR
  U([User]) -->|"statstudio::app()"| L["R/app.R<br/>app()"]
  L -->|"system.file('stat-studio') + runApp()"| W["inst/stat-studio/app.R<br/>thin wrapper"]
  W -->|"statstudio:::studio_app()"| A["R/studio-app.R<br/>studio_app()"]
  A --> UI["studio_ui()<br/>R/studio-ui.R"]
  A --> SV["studio_server()<br/>R/studio-server.R"]
  A -.->|"addResourcePath('studio')"| WWW["inst/stat-studio/www/<br/>css/ + js/"]
  UI -.->|"link / script tags"| WWW
```

The R side depends only on **shiny, S7, jsonlite and commonmark** (plus base R). The UI is hand-written HTML/CSS/JS; there is no Bootstrap, bslib, DT or ggplot2.

---

## 2. File-naming layers (R/ is flat)

`R/` cannot have sub-folders, so layers are **filename prefixes**.

```mermaid
flowchart TB
  subgraph shell["App shell: studio-*"]
    direction LR
    s1[studio-ui] --- s2[studio-server] --- s3[studio-app] --- s4[studio-state] --- s5[studio-contract] --- s6[studio-registry]
  end
  subgraph mods["Modules: mod-NAME-ui / mod-NAME-server"]
    direction LR
    m1[landing] --- m7[newproject] --- m8[datasets] --- m10[dataset] --- m2[data-overview] --- m11[data-explore] --- m6[data-prep] --- m3[project] --- m9[report] --- m5[hub] --- m4["wizard (+ -results)"]
  end
  subgraph proj["Project document: project-* (pure R)"]
    direction LR
    p1[project-model] --- p2[project-filter] --- p7[project-prep] --- p3[project-resolve] --- p12[project-notes] --- p4[project-io] --- p9[project-workspace] --- p11[project-folder] --- p8[project-family] --- p5[project-report] --- p10[project-markdown] --- p6[project-script]
  end
  subgraph ana["Per analysis: one quartet"]
    direction LR
    a1["analysis-X<br/>(spec)"] --- a2["calc-X<br/>(pure engine)"] --- a3["plot-X<br/>(base graphics)"] --- a4["script-X<br/>(R script generator)"]
  end
  subgraph shared["Shared helpers"]
    direction LR
    c1["core-data-import / -data-profile / -datasets"] --- c2["core-validate"] --- c3["core-results"] --- c4["core-plot-theme"] --- c6["core-methods"] --- c5["ui-components / ui-icons"]
  end
  shell --> mods --> ana --> shared
  mods --> proj
  shell --> shared
  mods --> shared
```

Arrows mean "may depend on". Never point the other way (e.g. a `calc-` file must not call Shiny or a `mod-` file).

| Prefix | Files | Responsibility |
|---|---|---|
| (none) | `app.R`, `statstudio-package.R` | Exported surface: the launcher `app()` (the only export), package imports and `.onLoad`. |
| `studio-` | `ui`, `server`, `app`, `state`, `contract`, `registry` | Page skeleton, router, app object, shared state, extension contract (S7 classes), analysis list. |
| `project-` | `model`, `filter`, `prep`, `resolve`, `notes` (the user's Markdown made safe: `note_html()`, `note_markdown()`), `family` (p-values of a chapter's analyses, adjustment, warning), `io`, `report`, `script` | The project document (`Project` > `Chapter` > `Item`, plus ordered data-preparation `PrepStep`s: new columns, row filters, column filters), structured row filters, `project-prep` (step types, checking, applying, describing, and the script lines of each step), item -> result resolver with cache keys, `.ssproj` save/load, `project-workspace` (autosaved `<id>.ssproj` + `<id>.json` summary per project in `getOption("statstudio.workspace")`; lists/loads/deletes for the landing-page dashboard; the summary holds data size, analyses by type, steps, chapters and notes, and `workspace_totals()`/`workspace_filter()` feed the dashboard), the self-contained HTML report (built as `report_blocks()`, shared with the preview), and `project-folder` (the saved project folder zip: `.R`, `.RData`, report `.html`, `.qmd`/`.Rmd`), the R script export assembler (with the `script_str()`/`script_num()`/... escaping helpers). No Shiny. |
| `mod-` | `landing` (home: totals over all projects, searchable/sortable project table, guide, every export), `newproject` (name + upload/sample, creates the project), `datasets` (the Data library page: data of saved projects and every built-in example data set, searchable; starts a project), `dataset` (detail page of one of them), `data-overview` (the project's Data page, tabs Overview / Prepare / Explore), `data-prep` (the Prepare tab), `data-explore` (the Explore tab: `explore_chart()` picks a chart and reuses `run_descriptives()`/`run_visualisation()`), `project`, `report` (preview with edit controls on the user's text), `hub`, `wizard` (`-ui`, `-server`, `-results`) | One Shiny module per screen. UI and server in separate files, coupled only by `id` and arguments. |
| `analysis-` | `descriptives`, `tests`, `anova`, `regression`, `clustering`, `visualisation` (+ `analysis-info.R`: info popup texts, one `info_X()` each; `analysis-method-info.R`: "About this method" box, one `method_help_X()` each) | The `Analysis` spec: roles, options UI, plot-options UI, and a `run_*()` that glues calc + plot into an `AnalysisResult`. |
| `calc-` | same six | Pure statistics. No Shiny. Raise readable `stop(call. = FALSE)` errors. |
| `plot-` | same six | Base-graphics functions `function(result, popts)`. |
| `script-` | same six | `script_X(df, name, id, roles, opts)`: returns plain base-R code lines that reproduce the analysis for the R script export. Mirrors `calc-X`; every literal goes through the escaping helpers in `project-script.R`. |
| `core-` | `rdocs` (`r_doc_text()`: help of installed packages as text), `data-import`, `data-profile`, `datasets` (`dataset_library()`, `load_library_dataset()`, `filter_library()`; the catalogue text is `.dataset_specs`, rows/columns are measured), `validate`, `results`, `adjust`, `plot-theme`, `methods` | Upload parsing + sample data, type detection/overrides/profile, role validation, formatting/option/tidy helpers, multiple-comparison helpers (`core-adjust.R`: `adjust_choices`, `adjust_method()`, `pairwise_table()`), plot theme, wording helpers for the methods text (`methods_and()`, `methods_alpha()`, ...). |
| `ui-` | `components`, `icons`, `analysis-info` | Reusable HTML builders (`studio_card`, `var_chip`, `role_slot`, `stepper_ui`, `results_table`, `studio_toast`, `studio_icon`, ...). |

---

## 3. Runtime structure: modules and state

`studio_server()` creates one `studio_state()` per session and passes it explicitly to every module (no globals).

```mermaid
flowchart TB
  SS["studio_server()"] --> ST[("studio_state()<br/>rv: project, data, active, view, reset, edit, project_id, workspace, dataset<br/>data(), chapter_data(): reactives; result cache")]
  SS --> ROUTER{{"router<br/>observeEvent(input$studio_nav)"}}
  SS --> LAND["mod_landing_server('landing')"]
  SS --> NEWP["mod_newproject_server('new')"]
  SS --> OV["mod_data_overview_server('overview')"]
  SS --> LIB["mod_datasets_server('datasets')"]
  SS --> DS["mod_dataset_server('dataset')"]
  LIB -->|"state$show_dataset()"| ST
  ST -->|"rv$dataset"| DS
  SS --> HUB["mod_hub_server('hub')"]
  SS --> PRJ["mod_project_server('project')"]
  SS --> REP["mod_report_server('report')"]
  REP -->|"edit titles and notes"| ST
  SS --> WIZ["mod_wizard_server('wiz_ID', analysis, state)<br/>one per registry entry, made with lapply"]

  NEWP -->|"state$set_data()"| ST
  OV -->|"state$set_override()"| ST
  PRJ -->|"edit chapters / items"| ST
  HUB -.->|"cards send studio_nav = wiz-ID"| ROUTER
  ROUTER -->|"state$go(view)"| ST
  ST -->|"state$data()"| OV
  ST -->|"state$data()"| WIZ
  ST -->|"rv$view -> 'studio:view' message"| JS["www/js"]
```

Routing rules (`studio-server.R`, `studio-state.R`):

- Views are `landing`, `new`, `datasets`, `dataset`, `overview`, `project`, `report`, `hub` and `wiz-<analysis id>`; `studio_views()` builds the list from the registry.
- The client *asks* for a view (`studio_nav`); the server *decides*. Without data, `overview`, `project`, `report`, `hub` and `wiz-*` bounce to `landing` with a toast; `landing`, `new` and `datasets` always work, as does `dataset` once a data set is chosen (otherwise it shows the library).
- Two navigation rows (`studio-ui.R`): the top bar has Home (`landing`) and Data library (`datasets`); the project bar has Data (`overview`), Analyses (`project`, also `hub`, `wiz-*`) and Report. `showView()` in `studio.js` sets `data-section` on `.studio-root`, which shows the project bar (`layout.css`). A new project page must be listed there. Exports are offered on the landing project rows (download handlers per project id, `mod-landing-server.R`); the report preview also exports the open project's report and Markdown files.
- Changing the dataset or a type override sends `studio:reset`, which clears wizard slots on the client and resets each wizard on the server.

---

## 4. The extension contract (the heart of the app)

Everything analysis-specific is declared once as an `Analysis` S7 object. The hub, the landing page, the router and the wizard are **generated** from it. See `studio-contract.R`.

```mermaid
classDiagram
  class Analysis {
    id : kebab-case
    title
    description
    icon : studio_icon name
    roles : list of RoleSpec
    options_ui(opt)
    plot_options_ui(popt)
    run(data, roles, opts)
    script(df, name, id, roles, opts)
    info : list for the (i) popup
  }
  class RoleSpec {
    name
    label
    accepts : any / numeric / categorical
    multiple
    required
    hint
  }
  class AnalysisResult {
    tables : named list of data.frames
    plots : named list of function(result, popts)
    notes : character
    summary : one-line interpretation
    methods : sentences describing the run
    payload : list passed to plots
  }
  Analysis "1" o-- "1..*" RoleSpec
  Analysis ..> AnalysisResult : run() returns
```

Where each piece is consumed:

| Piece | Consumed by |
|---|---|
| `Analysis@id/title/description/icon` | `mod_hub_ui` (cards), `mod_wizard_ui` (header), `studio_views()`, view/module ids (`wiz-<id>`, `wiz_<id>`) |
| `Analysis@roles` | `mod_wizard_ui` (`role_slot`), `mod_wizard_server` (`roles()`), `validate_roles()` |
| `Analysis@options_ui(opt)` | wizard step 2; ids become `opt_<name>`, collected into `opts` |
| `Analysis@plot_options_ui(popt)` | wizard step 3; ids become `popt_<name>`, reach plots as `popts` |
| `Analysis@run` | `mod_wizard_server::run_analysis()` inside a `tryCatch` |
| `Analysis@script` | `project-script.R` (Export > View R code, shown in a dialog with a copy icon: `studio:code` message) |
| `Analysis@info` | `analysis_info_button()` / `analysis_info_dialog()` (`ui-analysis-info.R`): (i) button + `<dialog>` in the wizard header; texts live in `analysis-info.R`; open/close in `studio.js` |
| `Analysis@method_help` | `mod_wizard_server` (`output$method_help`, options step) -> `method_help_ui()` (`ui-analysis-info.R`) -> `r_doc_text()` |
| `AnalysisResult` | `mod-wizard-results.R` (tabs, tables, plot renderers, CSV/PNG downloads, the copyable "Methods text" block from `@methods`) |

### Adding an analysis (`/add-analysis`)

```mermaid
flowchart LR
  C["calc-NAME.R<br/>pure engine"] --> AN
  P["plot-NAME.R<br/>function(result, popts)"] --> AN
  S["script-NAME.R<br/>script_NAME()"] --> AN
  AN["analysis-NAME.R<br/>Analysis(...) + run_NAME()"] --> REG["studio-registry.R<br/>one line in analysis_registry()"]
  REG --> AUTO(["hub card, wizard, router view,<br/>module wiring: automatic"])
  C -.-> T1["tests/testthat/test-calc.R"]
  P -.-> T2["tests/testthat/test-plots.R"]
  S -.-> T4["tests/testthat/test-project-script.R"]
  REG -.-> T3["tests/testthat/test-registry.R<br/>(runs every analysis on sample data)"]
```

Nothing else changes: not the hub, router, wizard or CSS.

---

## 5. The wizard flow (one analysis, end to end)

```mermaid
sequenceDiagram
  autonumber
  actor User
  participant JS as www/js (dnd.js, wizard.js)
  participant WS as mod_wizard_server
  participant V as validate_roles()
  participant AR as Analysis@run()
  participant CALC as calc-X + core-results
  participant WR as mod-wizard-results.R
  participant PL as plot-X

  User->>JS: drag variables into slots
  JS->>WS: input$roles (data-roles-input)
  WS->>V: roles(), data()
  V-->>WS: issues() shown in step 1
  User->>JS: click Next / step
  JS->>WS: input$step_go
  alt step 4 and no issues
    WS->>AR: data, roles, opts (opt_*)
    AR->>CALC: calc_*()
    CALC-->>AR: engine result
    AR-->>WS: AnalysisResult (tables, plots, notes, summary, methods, payload)
    WS->>WR: wizard_register_outputs()
    WR->>PL: renderPlot(fn(result, popts()))
  else issues or error
    WS-->>JS: toast / error callout
  end
  WS-->>JS: 'studio:step' message (moves the stepper)
  WR-->>User: summary, tables (CSV), plots (PNG)
```

Steps: 1 Variables, 2 Options, 3 Plot options, 4 Results. Jumping forward more than one step is refused (`mod_wizard_server`).

---

## 6. R <-> front end contract

The server and the browser only talk through a few names. Renaming either side breaks the other silently, so change both.

| Direction | Mechanism | Name | Defined in | Handled in |
|---|---|---|---|---|
| JS -> R | `data-set-input` + `data-value` on any element | `studio_nav`, `<ns>-step_go`, `<ns>-toggle_type`, ... | `ui-components.R`, `studio-ui.R`, `mod-*-ui.R` | `www/js/studio.js` click handler -> `Shiny.setInputValue` |
| JS -> R | `data-roles-input` on the wizard root | `<ns>-roles` | `mod-wizard-ui.R` | `www/js/dnd.js` |
| R -> JS | `session$sendCustomMessage` | `studio:view` | `studio-server.R` | `studio.js` |
| R -> JS | same | `studio:reset` | `studio-server.R` | `studio.js` (re-dispatched as a DOM event for `dnd.js`, `wizard.js`) |
| R -> JS | same | `studio:set-roles` | `mod-wizard-server.R` (restores roles when editing an item) | `dnd.js` |
| R -> JS | same | `studio:step` | `mod-wizard-server.R` | `wizard.js` |
| R -> JS | `studio_toast()` | `studio:toast` | `ui-components.R` | `studio.js` |
| JS -> R | drop on `.outline-list[data-reorder-input]` sends the chapter ids in the new order | `project-chapter_reorder` | `mod-project-server.R` (`output$outline`) | `www/js/project.js` -> `project_reorder_chapters()` |

Asset registration: the CSS/JS file lists live in `.studio_css` and `.studio_js` in `R/studio-ui.R` (plus `theme-init.js` loaded in `<head>`). A new file under `www/` is not used until it is listed there (`/add-frontend-asset`). Custom message handlers must take one argument.

```mermaid
flowchart LR
  subgraph css["www/css (load order)"]
    direction LR
    c1[tokens] --> c2[base] --> c3[layout] --> c4[components] --> c5[wizard] --> c6[results] --> c7[project] --> c8[report] --> c9[dark]
  end
  subgraph js["www/js"]
    direction LR
    j0["theme-init (head)"] --> j1[studio] --> j2[dnd] --> j3[upload] --> j4[wizard] --> j5[project]
  end
  REG[".studio_css / .studio_js<br/>R/studio-ui.R"] --> css
  REG --> js
```

---

## 7. Change map: "if I touch X, also check Y"

| If you change... | Also update / re-check |
|---|---|
| A `calc-X.R` function signature or return shape | `analysis-X.R` (`run_X`), `plot-X.R` (reads `result@payload`), `script-X.R` (mirrors the engine branch by branch), `tests/testthat/test-calc.R`, `test-plots.R`, `test-project-script.R`, `test-registry.R` |
| An `analysis-X.R` role name or option id | `calc`/`run_X` (`role_vars()`, `opt_*()`), the `opt("...")` ids in `options_ui`, tests that pass roles/options (`test-registry.R`, `test-studio-app.R`) |
| `Analysis`/`RoleSpec`/`AnalysisResult` in `studio-contract.R` | every `analysis-*.R`, `mod-wizard-ui/-server/-results.R`, `mod-hub-ui.R`, `core-validate.R`, `test-registry.R` |
| `analysis_registry()` order or entries | hub card order, `studio_views()`, `studio_ui()` views, `studio_server()` modules (all automatic), `test-studio-app.R` |
| `project_data()` / `project_prepared()` (resolve) or a `PrepStep` type (`project-prep.R`) | the step's four mirrors: `step_problems()`, `apply_step()`, `describe_step()`, `script_step_lines()`; `mod-data-prep-ui/-server.R` (form), `item_key()` (steps are in the cache key), `project-io.R` (`steps`), the report appendix, `test-project-prep.R` (runs the script and compares it with the app's data) |
| The profile table or headline tiles of a data set | `profile_table()`, `data_kpis()` in `ui-components.R`, used by `mod-data-overview-server.R` and `mod-dataset-server.R` |
| `studio_state()` fields or helpers | every `mod-*-server.R`, `studio-server.R`, `test-studio-app.R` |
| `detect_type()`, `apply_types()` or `profile_data()` | `validate_roles()` (`accepts`), wizard variable chips, `mod-data-overview-server.R`, `test-core.R` |
| `validate_roles()` messages | wizard issue callout and toast, `test-core.R`, `test-studio-app.R` |
| `AnalysisResult@methods` or `methods_*()` helpers in `core-methods.R` | each `methods_X()` in `analysis-X.R` (built from the fitted result and the options, so it must follow `calc-X`), `result_body_ui()` in `mod-wizard-results.R`, `.methods-text` in `results.css`, `test-methods.R` |
| `AnalysisResult@pvalues` (filled by `run_tests`, `run_anova`; raw p-values, named by what they test) | `project-family.R` (chapter family), `mod-project-server.R` (`output$family`), `project-report.R` (`report_family`), `test-project-family.R`; a new analysis that tests hypotheses should fill it |
| `core-adjust.R` (`adjust_choices`, `adjust_method()`, `pairwise_table()`) | `calc-tests.R` (`calc_test_multi`, Kruskal post-hoc), `calc-anova.R` (pairwise post-hoc), their `analysis-`/`script-`/`plot-` files and `test-calc.R` |
| A method option or the R function an engine calls | the matching entry in `analysis-method-info.R` (`test-method-info.R` checks every choice) |
| `Item@text` / `Item@title`, `Project@intro` / `@closing` (the user's text) | `mod-wizard-ui/-server.R` (notes box), `item_comment()` and `note_view()` in `mod-project-server.R`, `mod-report-server.R`, `project-notes.R`, `project-report.R`, `project-markdown.R`, `project-script.R`, `project-io.R`, `test-method-info.R`, `test-project-notes.R` |
| `report_blocks()` (kinds, ids) or `.report_css` | `mod-report-server.R` (controls per kind), `report.css`; every CSS rule must stay scoped to `.report`, or it leaks into the app |
| `core-results.R` helpers (`fmt_*`, `opt_*`, `tidy_*`, `with_seed`) | all `calc-*` and `analysis-*` (grep before editing) |
| `core-plot-theme.R` (`studio_palette`, `local_studio_par`) | every `plot-*.R`, `test-plots.R` (checks `par()` is restored) |
| `ui-components.R` / `ui-icons.R` | all `mod-*-ui.R`; a new icon name must exist in `studio_icon()` before an `Analysis@icon` uses it; matching CSS in `www/css/components.css` |
| An HTML class name or `data-*` attribute | the matching selector in `www/css/*` and `www/js/*` (grep both) |
| A custom message or input name | both sides in section 6 |
| A `mod-X-ui.R` id or output id | the same module's `-server.R` (and `testServer` calls in `test-studio-app.R`) |
| `studio-ui.R` css/js lists | files in `inst/stat-studio/www/` |
| Roxygen on an exported object (`app.R`) | run `devtools::document()`; `man/` and `NAMESPACE` are generated, never hand-edit; `test-apps.R` |
| Package version | `DESCRIPTION` + `NEWS.md` together (`/release-package`) |
| UI or CSS visible in the app | `man/figures/*.png` and README (`/update-screenshots`); also `vignettes/articles/images/` via `dev/screenshots/shoot-docs.js` |
| Any file added, moved or removed in `R/` | this file, `CLAUDE.md` layout table, then `/check-package` |

---

## 8. Tests map

`tests/testthat/` (edition 3), run with `devtools::test()`.

| Test file | Covers | Touches |
|---|---|---|
| `test-apps.R` | Launcher exported, `inst/stat-studio` exists with `app.R` and assets, app object builds, only one app dir | `app.R`, `studio-app.R`, `inst/` |
| `test-core.R` | Upload sniffing, type detection/overrides/profile, `validate_roles`, formatting and seed helpers | `core-*.R` |
| `test-project.R`, `test-project-io.R` | Project model edits, filters, resolver/cache keys, `.ssproj` round trip | `project-model/filter/resolve/io.R` |
| `test-project-family.R` | Analyses expose raw `AnalysisResult@pvalues`, chapter family, adjustment/warning text, report section, project-page outputs | `project-family.R`, `studio-contract.R`, `mod-project-server.R` |
| `test-project-notes.R` | Safe Markdown, inserting notes, intro/closing in every export and the save file, preview module edits | `project-notes.R`, `mod-report-*.R`, `project-*.R` |
| `test-project-report.R` | Report HTML content, numbering, escaping, items that cannot be computed | `project-report.R` |
| `test-project-prep.R` | Each prep step against direct R, refused/skipped steps, cache key, save/load, the exported script rebuilding the prepared data, the prep module | `project-prep.R`, `mod-data-prep-*.R` |
| `test-project-folder.R` | Project folder zip, landing-card exports, new-project module, router for `new` | `project-folder.R`, `mod-landing-*.R`, `mod-newproject-*.R` |
| `test-datasets.R` | Data library catalogue, every data set loads and profiles, search filter, the page starts a project | `core-datasets.R`, `mod-datasets-*.R` |
| `test-project-workspace.R` | Workspace save/list/load/delete, id safety, dashboard open/delete/report via the landing module | `project-workspace.R`, `mod-landing-server.R` |
| `test-data-pages.R` | Navigation rows, data set grouping, library and detail pages, Explore chart rules, Data page tabs | `studio-ui.R`, `mod-datasets-*.R`, `mod-dataset-*.R`, `mod-data-explore-*.R`, `mod-data-overview-ui.R` |
| `test-landing-dashboard.R` | Totals and project table wording, escaping, empty and workspace-off states, delete rules, the guide styles staying off the wizard step bar | `mod-landing-*.R`, `project-workspace.R`, `layout.css` |
| `test-project-script.R` | Escaping helpers, assembled script; the generated script is run and its numbers compared with each engine | `project-script.R`, `script-*.R` |
| `test-studio-project.R` | State/project behaviour: dataset -> project, overrides reset views | `studio-state.R`, `mod-project-*.R` |
| `test-methods.R` | Wording helpers; every analysis returns methods text that names the options actually used; the wizard block appears only when there is text | `core-methods.R`, `analysis-*.R`, `mod-wizard-results.R` |
| `test-method-info.R` | Method info entries and R help lookup, the wizard box, notes on results (wizard, project page, every export, save/load) | `analysis-method-info.R`, `core-rdocs.R`, `mod-wizard-*.R`, `project-*.R` |
| `test-registry.R` | Registry satisfies the contract, bad ids/roles rejected, every analysis runs on sample data | `studio-contract.R`, `studio-registry.R`, `analysis-*.R` |
| `test-calc.R` | Engines match direct base-R calls | `calc-*.R` |
| `test-plots.R` | Every plot of every analysis draws and restores `par()` | `plot-*.R`, `core-plot-theme.R` |
| `test-studio-app.R` | UI has every view; per-module capture; router guard; wizard steps, blocking and error paths; type toggle (all through `testServer`) | `studio-*.R`, `mod-*.R` |

---

## 9. Non-code files

| Path | Notes |
|---|---|
| `NAMESPACE`, `man/*.Rd` | Generated by roxygen2 (`devtools::document()`). Never hand-edit. |
| `DESCRIPTION`, `NEWS.md` | Version and changelog; change together. New dependencies go in `Imports` and `renv.lock`. |
| `.Rbuildignore` | Dev-only files that must stay out of the tarball (`dev` (holds this file), `.github`, `renv`, `.claude`, `CLAUDE.md`, ...). |
| `.claude/rules/` | Path-scoped rules: `r-style.md`, `shiny-apps.md`, `packaging.md`. |
| `.claude/skills/` | `add-analysis`, `add-module`, `add-frontend-asset`, `check-package`, `commit-by-topic`, `release-package`, `update-screenshots`. |
| `dev/build.R` | Manual build/check script, not part of the package. |
| `.github/workflows/` | R-CMD-check CI and the `pkgdown` site build. |

---

## 10. Conventions that bite

- Create module servers with `lapply`, not a `for` loop (lazy-evaluation capture bug; tested in `test-studio-app.R`).
- Engines stay Shiny-free; plots take `(result, popts)`; restore any changed global (`par()`, `palette()`, RNG via `with_seed()`) with `on.exit()`.
- User-facing errors: `stop("...", call. = FALSE)`; validation goes through `validate_roles()` or `req()`.
- Each R file starts with a banner naming its layer, e.g. `# ==== Landing page: UI ====`.
- Internal helpers are snake_case with `@noRd`; `app()` is the only export.
