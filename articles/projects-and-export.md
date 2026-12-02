# Projects, reports and scripts

Every analysis you run lands in a **project**. A project is one data set
plus any number of **chapters**; each chapter holds analyses and notes
and has its own row filter.

![A project: the chapter outline on the left, the row filter and the
analyses on the right.](images/project-full.png)

A project: the chapter outline on the left, the row filter and the
analyses on the right.

## Chapters

When a chapter contains two or more p-values (for example several
hypothesis tests and an ANOVA), a **Multiple testing in this chapter**
card appears above the results. It says how many false positives you
should expect by chance and lists every p-value with its adjusted value
(Holm by default; Bonferroni or Benjamini-Hochberg can be chosen). The
exported report includes the same table.

- Add, rename, reorder, duplicate and delete chapters from the outline.
- **Duplicate** a chapter, change its filter, and you can compare two
  subsets side by side with identical analyses.
- Items (analyses and notes) can be moved up and down, moved to another
  chapter, edited and deleted. A moved item uses the rows of its new
  chapter.

## Row filters

Each chapter has a structured filter, for example *Species = setosa* or
*Sepal.Length \> 5*. Conditions depend on the column type:

- numeric columns: `=`, `!=`, `<`, `<=`, `>`, `>=`, is missing, is not
  missing;
- categorical columns: is, is not, is one of, is none of, is missing, is
  not missing.

With several conditions you choose whether rows must match **all** of
them or **any**. The card always shows how many rows are in use (“150 of
150 rows”).

Analyses are stored as specifications (variables and options), not as
frozen output. Change a chapter’s filter and every analysis in it is
recomputed on the new rows.

## Edit and re-run

Click **Edit** on an item to reopen its wizard with the variables and
options restored. Running again updates the same item instead of adding
a new one.

## Notes

Add a note to a chapter to record a decision or an interpretation, and
add your own notes under any analysis. Notes are written in Markdown
(raw HTML is shown as text), can be edited in place and appear in the
report.

## Report preview

The project’s **Report** tab (or **Preview report** on the Analyses
page) shows the report as it will be exported. Your own text can be
edited there: the title, an introduction, closing remarks, chapter
titles, headings and notes. You can also insert a note anywhere in a
chapter and move chapters and items up or down. Everything R computes
(conclusions, tables, figures and methods text) is locked. The
**Export** menu on this page downloads the report as HTML, Quarto, R
Markdown or Markdown.

![The report preview, with edit buttons on your own
text.](images/report-preview.png)

The report preview, with edit buttons on your own text.

## Save and reopen

Projects are saved automatically on your computer and listed on the
**Home** page. Start a new one with **New project**: give it a name,
then upload data, pick a sample, or choose one of the 41 example data
sets from the **Data library**. The project’s pages (**Data**,
**Analyses**, **Report**) sit in their own row of tabs below the top
bar.

Apart from the report formats on the Report tab, saving and exporting is
done from a project’s row on the home page.

## Save a project folder

**Save** downloads a zip with one folder named after the project:

- `<name>.R`: the full R code (base R only).
- `<name>.RData`: the prepared data (after your preparation steps and
  column types), as the object `data`.
- `<name>-report.html`: the self-contained report.
- `<name>.qmd`: the same report as Quarto, with its `figures/` folder.
  Use the Export menu for R Markdown (`.Rmd`) instead.
- `<name>.csv`: only for large data sets, which the R code reads from a
  file instead of embedding.

## Export

The row’s **Export** menu offers single downloads: the report as HTML,
Quarto, R Markdown or Markdown, the R code, the data, and the **Project
file (.ssproj)**: one file (JSON, gzip-compressed) with the data, column
types, chapters, filters, analyses and notes. Open it again with **Open
a project file** on the home page, for example on another computer.

![The Export menu.](images/export-menu.png)

The Export menu.

### Report (HTML)

One self-contained HTML file with the whole project: each chapter with
its subset, every analysis with its conclusion, numbered tables and
figures, your notes, and a **methods and reproducibility appendix**
(data fingerprint, R and package versions, variables and options of
every analysis). Items that cannot be computed are listed as such. It
prints cleanly to PDF from the browser.

### View R code

Shows a plain base-R script that reproduces the project: the data and
column types, each chapter’s subset, and every analysis with its options
and methods text as comments. It needs no packages beyond base R and its
results are checked against the app’s. Small data sets are embedded in
the script; larger ones are read from the CSV below. Use the copy icon
at the top of the dialog to put the whole script on the clipboard and
paste it anywhere.

### Data (CSV)

The data set as a CSV file, with the column types you chose.

## Dark mode

Everything, including the project view, follows the light or dark theme.
