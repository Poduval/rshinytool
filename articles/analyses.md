# Analyses in detail

All analyses share one wizard with four steps:

1.  **Variables**: drag variables from the list on the left into the
    slots, or click a variable and then a slot. Each slot says whether
    it is *required* or *optional* and which variable types it accepts
    (numeric, categorical, or any). A variable of the wrong type is
    refused with a clear message.
2.  **Options**: sensible defaults; change only what you need.
3.  **Plots**: appearance of the plots. These can also be changed after
    running.
4.  **Results**: a plain-language conclusion, a copyable methods
    paragraph, tables that download as CSV, and plots that download as
    PNG.

The result is added to your project automatically. Going back and
running again updates the same item.

| Analysis | Based on |
|----|----|
| [Descriptive statistics](#descriptive-statistics) | `summary`, `sd`, `quantile`, `table` |
| [Hypothesis tests](#hypothesis-tests) | `t.test`, `wilcox.test`, `kruskal.test`, `var.test`, `shapiro.test`, `chisq.test`, `fisher.test`, `mcnemar.test`, `p.adjust` |
| [ANOVA](#anova) | `aov`, `TukeyHSD`, `pairwise.t.test`, `pairwise.wilcox.test`, `bartlett.test`, `kruskal.test` |
| [Correlation and regression](#correlation-and-regression) | `cor`, `cor.test`, `lm` |
| [Clustering](#clustering-k-means) | `kmeans` |

## Descriptive statistics

Summarise variables with means, spread, quartiles and frequency tables.

- **Variables** (required, several, any type): numeric variables get
  statistics, categorical ones get frequency tables.
- **Group by** (optional, categorical): split every summary by a group.
- **Options**: choose which statistics to show and how many decimal
  places to use.
- **Plot options**: number of histogram bins and an optional density
  curve.

![Step 1: three numeric variables, grouped by
Species.](images/descriptives-1-variables.png)

Step 1: three numeric variables, grouped by Species.

![Step 2: choose the statistics and the number of
decimals.](images/descriptives-2-options.png)

Step 2: choose the statistics and the number of decimals.

![Step 3: histogram bins and density
overlay.](images/descriptives-3-plot-options.png)

Step 3: histogram bins and density overlay.

The results hold a numeric summary table (one row per variable and
group), plus a histogram, a boxplot and a normal Q-Q plot.

![Results: numeric summary per group, with the methods text above
it.](images/descriptives-4-results.png)

Results: numeric summary per group, with the methods text above it.

![The boxplot / histogram tabs.](images/descriptives-5-plot.png)

The boxplot / histogram tabs.

## Hypothesis tests

Seven tests, each with a plot and a plain-language conclusion:

| Test | Needs |
|----|----|
| One-sample t-test | one numeric variable and a hypothesised value |
| Two-sample t-test (Welch, or Student with *equal variances*) | numeric variable and a 2-level group |
| Paired t-test | two numeric measurements |
| Wilcoxon / Mann-Whitney | numeric variable and a 2-level group, or a one-sample / paired version |
| F-test for equal variances | numeric variable and a 2-level group |
| Shapiro-Wilk normality test | one numeric variable |
| Kruskal-Wallis | numeric variable and a grouping variable with 2 or more groups (adjusted pairwise Wilcoxon post-hoc for 3+) |
| Chi-square test of independence | two categorical variables |
| Fisher’s exact test | two categorical variables (small counts) |
| McNemar test | two paired categorical variables with the same categories |

Options are the alternative hypothesis (two-sided, less, greater), the
hypothesised value for one-sample tests, the confidence level and
whether to assume equal variances. The conclusion states the p-value
against your significance level, for example *“p = 0.0606 is not below
0.05: no statistically significant evidence of a difference between the
group means.”*

![Tooth length (len) by supplement (supp) in
ToothGrowth.](images/tests-1-variables.png)

Tooth length (len) by supplement (supp) in ToothGrowth.

![Choose the test and its options.](images/tests-2-options.png)

Choose the test and its options.

![Results: the test table with statistic, degrees of freedom, p-value,
group means and confidence interval, then a group
summary.](images/tests-3-results.png)

Results: the test table with statistic, degrees of freedom, p-value,
group means and confidence interval, then a group summary.

![The main plot compares the two groups.](images/tests-4-plot.png)

The main plot compares the two groups.

![A normal Q-Q plot to check the normality
assumption.](images/tests-5-qq.png)

A normal Q-Q plot to check the normality assumption.

**Several variables at once.** Drop more than one variable into
*Variable* and the chosen test is run for each of them (against the same
second variable). Because every extra test raises the chance of a false
positive, the results table shows raw and adjusted p-values (Holm by
default; choose Bonferroni, Benjamini-Hochberg or none under *p-value
adjustment*) and which tests stay significant after adjustment.

When a test does not fit the data (for example a chi-square test on a
numeric column, or three groups for a t-test) the wizard explains what
to change instead of failing silently. If expected counts in a
chi-square table are below 5, a note warns that the approximation may be
unreliable.

## ANOVA

Compare means across one or two factors, with assumption checks.

- **Response** (required, numeric) and **Factors** (required, one or two
  categorical variables).
- **Options**: include the interaction for two factors, post-hoc
  comparisons (on by default) with the method (Tukey HSD, pairwise
  t-tests or pairwise Wilcoxon tests) and, for the last two, the p-value
  adjustment (Holm, Bonferroni, Benjamini-Hochberg, …), and the
  significance level.
- **Outputs**: the ANOVA table, post-hoc comparisons with adjusted
  p-values, assumption tests (Bartlett for equal variances,
  Kruskal-Wallis as the non-parametric alternative), and boxplot, means,
  Tukey and residual plots.

![Weight by group in PlantGrowth.](images/anova-1-variables.png)

Weight by group in PlantGrowth.

![Interaction, Tukey and alpha.](images/anova-2-options.png)

Interaction, Tukey and alpha.

![Results: ANOVA table, post-hoc comparisons and
checks.](images/anova-3-results.png)

Results: ANOVA table, post-hoc comparisons and checks.

![Boxplot of the response by group.](images/anova-4-plot.png)

Boxplot of the response by group.

![Further diagnostic plots.](images/anova-5-plot.png)

Further diagnostic plots.

## Correlation and regression

One wizard, two modes, decided by whether you fill the **Response**
slot:

- **Correlation** (no response): pick several variables and get a
  correlation matrix, pairwise tests, a scatter matrix and a heatmap.
  Choose Pearson, Spearman or Kendall.
- **Regression** (with a response): a linear model with any mix of
  numeric and categorical predictors. Categorical predictors are turned
  into dummy variables automatically, as `lm` does.

![A regression of Petal.Length on Sepal.Length, Sepal.Width and
Species.](images/regression-1-variables.png)

A regression of Petal.Length on Sepal.Length, Sepal.Width and Species.

![Options: correlation method and confidence
level.](images/regression-2-options.png)

Options: correlation method and confidence level.

![Plot options.](images/regression-3-plot-options.png)

Plot options.

The results contain three tables (coefficients with confidence
intervals, model fit with R-squared, F and AIC, and an ANOVA table) and
a conclusion such as *“The model explains 97.5% of the variance in
Petal.Length.”*

![Results: coefficients, model fit and
ANOVA.](images/regression-4-results.png)

Results: coefficients, model fit and ANOVA.

![Observed against fitted values.](images/regression-5-plot-fit.png)

Observed against fitted values.

![Diagnostic plots: residuals vs fitted, normal Q-Q, scale-location and
residuals vs leverage.](images/regression-6-plot-diagnostics.png)

Diagnostic plots: residuals vs fitted, normal Q-Q, scale-location and
residuals vs leverage.

## Clustering (k-means)

Group observations into clusters and check how many clusters make sense.

- **Variables to cluster**: two or more numeric variables.
- **Options**: number of clusters *k*, whether to standardise the
  variables first (recommended when they are on different scales), the
  number of random starts, and a random seed so the result is
  reproducible.
- **Outputs**: cluster profiles (the mean of every variable per
  cluster), model fit (within and between sum of squares), and the
  **assignments** table, which lists the cluster of every row and
  downloads as CSV. Plots: a cluster scatter (principal components when
  there are more than two variables), an elbow plot and a bar chart of
  cluster sizes.

![Four numeric variables from iris.](images/clustering-1-variables.png)

Four numeric variables from iris.

![k, standardisation, random starts and
seed.](images/clustering-2-options.png)

k, standardisation, random starts and seed.

![Results: profiles, model fit and
assignments.](images/clustering-3-results.png)

Results: profiles, model fit and assignments.

![Cluster scatter on the first two principal
components.](images/clustering-4-scatter.png)

Cluster scatter on the first two principal components.

![The elbow plot helps to choose k.](images/clustering-5-elbow.png)

The elbow plot helps to choose k.
