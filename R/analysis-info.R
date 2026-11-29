# ==== Analysis info texts ====
# Content of the (i) popup of every analysis (`Analysis@info`, rendered by
# analysis_info_dialog() in ui-analysis-info.R). Keep it factual and short; every
# URL must be a stable public page.

.r_help <- function(topic, pkg = "stats") {
  list(label = sprintf("R documentation: %s()", topic),
       url = sprintf("https://stat.ethz.ch/R-manual/R-patched/library/%s/html/%s.html", pkg, topic))
}
.wiki <- function(page, label) {
  list(label = paste("Wikipedia:", label), url = paste0("https://en.wikipedia.org/wiki/", page))
}

info_descriptives <- function() {
  list(
    about = "Descriptive statistics summarise a variable with a few numbers and pictures, without testing any hypothesis.",
    method = c(
      "Numeric variables: count, missing values, mean, standard deviation, quartiles, minimum, maximum and the other statistics you tick. Everything is computed on the non-missing values.",
      "Categorical variables: a frequency table with counts and percentages. With a grouping variable every summary is repeated per group.",
      "Plots: histogram (optionally with a density curve), boxplot and bar chart."),
    use_when = c("As the first step with any new dataset, to learn the scale, spread and quality of each variable.",
                 "To spot outliers, skewness, impossible values and missing data before testing or modelling."),
    assumptions = "None are needed to compute the numbers, but the mean and standard deviation describe symmetric data best.",
    tips = c("A mean far from the median hints at skewness or outliers; prefer the median and quartiles then.",
             "The standard deviation is in the unit of the variable; the standard error (sd / sqrt(n)) describes how precisely the mean is estimated.",
             "The histogram shape depends on the number of bins; try a few values."),
    references = list(
      .wiki("Descriptive_statistics", "Descriptive statistics"),
      .wiki("Box_plot", "Box plot"),
      .r_help("quantile"),
      list(label = "NIST/SEMATECH e-Handbook of Statistical Methods",
           url = "https://www.itl.nist.gov/div898/handbook/"))
  )
}

info_tests <- function() {
  list(
    about = "Hypothesis tests ask whether the pattern in your sample is large enough that chance alone is an unlikely explanation.",
    method = c(
      "A null hypothesis (no difference, no association) is assumed. The test statistic measures how far the data are from it, and the p-value is the probability of a result at least this extreme if the null hypothesis were true.",
      "t-tests compare means (one sample, two groups, or paired measurements). Wilcoxon / Mann-Whitney compares locations using ranks, and Kruskal-Wallis extends it to three or more groups. The F-test compares two variances, Shapiro-Wilk checks normality, and chi-square, Fisher's exact test and McNemar's test (paired categories) handle categorical variables.",
      "Several variables at once: add more than one first variable and the same test is run for each. Every extra test gives chance another opportunity to produce a false positive, so the p-values are adjusted (Holm by default; Bonferroni and Holm control the family-wise error rate, Benjamini-Hochberg the false discovery rate). Compare the adjusted p-values with your significance level.",
      "Confidence intervals show the plausible range for the effect at the chosen confidence level."),
    use_when = c("t-test: a numeric outcome that is roughly normal, or the sample is reasonably large.",
                 "Wilcoxon / Mann-Whitney: skewed data, outliers or ordinal outcomes.",
                 "Paired test: two measurements on the same subjects (before / after).",
                 "Chi-square: two categorical variables arranged in a contingency table."),
    assumptions = c("Observations are independent (except in paired tests).",
                    "t-tests: approximately normal data or groups; use Welch (the default) unless equal variances are justified.",
                    "Chi-square: expected counts of about 5 or more per cell."),
    tips = c("A small p-value shows evidence against the null hypothesis, not that the effect is large or important. Look at the estimate and its confidence interval.",
             "A large p-value is not proof that there is no effect; the sample may simply be too small.",
             "Running many tests inflates the chance of false positives: use the adjusted p-values when you test several variables, and decide the family of tests before looking at the results.",
             "Holm is never less powerful than Bonferroni and has the same guarantee; Benjamini-Hochberg is a good choice for screening many variables when a few false leads are acceptable.",
             "Fisher's exact test is preferred to chi-square when expected counts are small.",
             "Pick the alternative hypothesis before looking at the data; one-sided tests need a good reason."),
    references = list(
      .r_help("t.test"), .r_help("wilcox.test"), .r_help("chisq.test"),
      .r_help("shapiro.test"), .r_help("var.test"), .r_help("kruskal.test"),
      .r_help("fisher.test"), .r_help("mcnemar.test"), .r_help("p.adjust"),
      .wiki("Student%27s_t-test", "Student's t-test"),
      .wiki("Mann%E2%80%93Whitney_U_test", "Mann-Whitney U test"),
      .wiki("P-value", "P-value"),
      list(label = "ASA statement on p-values (Wasserstein & Lazar, 2016)",
           url = "https://doi.org/10.1080/00031305.2016.1154108"))
  )
}

info_anova <- function() {
  list(
    about = "Analysis of variance (ANOVA) tests whether the means of a numeric response differ across the levels of one or two categorical factors.",
    method = c(
      "The total variation of the response is split into variation between groups and variation within groups. The F statistic is the ratio of the two mean squares; a large F means the group means differ more than expected by chance.",
      "With two factors you can add an interaction term, which asks whether the effect of one factor depends on the level of the other. Sums of squares are sequential (Type I).",
      "A significant result only says that at least one mean differs. Post-hoc comparisons then compare pairs of groups with an adjustment for multiple comparisons: Tukey HSD (all pairs, its own adjustment), pairwise t-tests with a pooled standard deviation, or pairwise Wilcoxon tests, the last two with Holm, Bonferroni or false-discovery-rate (Benjamini-Hochberg) p-value adjustment. The Kruskal-Wallis test is shown as a non-parametric cross-check."),
    use_when = c("Comparing three or more group means (with two groups a t-test is equivalent).",
                 "Experiments with one or two crossed factors."),
    assumptions = c("Independent observations.",
                    "Residuals are approximately normal (Shapiro-Wilk and the Q-Q plot).",
                    "Equal variances across groups (Bartlett test and the residual plot).",
                    "Moderate imbalance is fine for one factor; for two factors the order of terms matters when group sizes differ."),
    tips = c("Report the effect size (for example eta-squared) next to the p-value.",
             "If assumptions fail clearly, rely on Kruskal-Wallis or transform the response.",
             "Only use post-hoc tests when the overall F test is of interest; Tukey HSD and Holm / Bonferroni control the family-wise error rate; Benjamini-Hochberg controls the false discovery rate.",
             "Pairwise t-tests and Wilcoxon tests treat each factor on its own; use Tukey HSD when you need the two-factor model's adjusted comparisons."),
    references = list(
      .r_help("aov"), .r_help("TukeyHSD"), .r_help("kruskal.test"),
      .r_help("pairwise.t.test"), .r_help("pairwise.wilcox.test"), .r_help("p.adjust"),
      .wiki("Analysis_of_variance", "Analysis of variance"),
      .wiki("Tukey%27s_range_test", "Tukey's range test"),
      .wiki("Kruskal%E2%80%93Wallis_test", "Kruskal-Wallis test"),
      list(label = "NIST/SEMATECH e-Handbook: Analysis of variance",
           url = "https://www.itl.nist.gov/div898/handbook/prc/section4/prc43.htm"))
  )
}

info_regression <- function() {
  list(
    about = "Correlation measures how strongly two variables move together; linear regression models a numeric response as a function of one or more predictors.",
    method = c(
      "Correlation (no response chosen): Pearson measures linear association, Spearman and Kendall use ranks and capture monotone relationships. Each pair gets a coefficient, a confidence interval and a test.",
      "Regression (response chosen): ordinary least squares fits the line that minimises the squared residuals. Coefficients are the expected change in the response per unit of a predictor, holding the others fixed. R-squared and the overall F test describe the fit.",
      "Diagnostic plots show residuals versus fitted values, a normal Q-Q plot and influential points."),
    use_when = c("Exploring which numeric variables are related before modelling.",
                 "Predicting a numeric outcome or estimating the effect of a predictor while adjusting for others."),
    assumptions = c("Linear relationship between predictors and response.",
                    "Independent residuals with constant variance and approximately normal shape.",
                    "No extreme outliers or highly collinear predictors."),
    tips = c("Correlation is not causation, and a correlation near zero can still hide a curved relationship: always look at the scatter plot.",
             "Pearson is sensitive to outliers; Spearman is more robust.",
             "A high R-squared does not mean the model is correct; check the residual plots.",
             "Do not predict far outside the range of the observed data."),
    references = list(
      .r_help("cor.test"), .r_help("lm"),
      .wiki("Pearson_correlation_coefficient", "Pearson correlation coefficient"),
      .wiki("Spearman%27s_rank_correlation_coefficient", "Spearman's rank correlation"),
      .wiki("Linear_regression", "Linear regression"),
      .wiki("Anscombe%27s_quartet", "Anscombe's quartet (why to plot your data)"),
      list(label = "An Introduction to Statistical Learning (free book), chapter 3",
           url = "https://www.statlearning.com/"))
  )
}

info_clustering <- function() {
  list(
    about = "K-means clustering groups observations into k clusters so that observations in the same cluster are close to each other.",
    method = c(
      "You choose the number of clusters k. The algorithm places k centres, assigns every observation to the nearest centre, moves each centre to the mean of its cluster and repeats until nothing changes. It minimises the within-cluster sum of squares.",
      "Because the result depends on the starting centres, several random starts are run and the best solution is kept. The seed makes the result reproducible.",
      "The elbow plot shows the within-cluster sum of squares for increasing k; a bend suggests a reasonable k. With more than two variables the scatter plot shows the first two principal components."),
    use_when = c("Looking for natural groups (customer segments, similar samples) without a known outcome.",
                 "Compressing many observations into a few typical profiles."),
    assumptions = c("Numeric variables only; rows with missing values are left out.",
                    "Clusters are roughly round and similar in size and spread.",
                    "Variables should be on comparable scales: keep 'Standardise variables first' on unless the units already agree."),
    tips = c("The elbow is a guide, not a rule; check that clusters make sense in your domain.",
             "K-means is sensitive to outliers and does not find elongated or nested clusters.",
             "Cluster numbers are arbitrary labels and can change between runs with another seed.",
             "The share of variance explained always grows with k; do not choose k by that alone."),
    references = list(
      .r_help("kmeans"),
      .wiki("K-means_clustering", "k-means clustering"),
      .wiki("Elbow_method_(clustering)", "Elbow method"),
      .wiki("Principal_component_analysis", "Principal component analysis"),
      list(label = "An Introduction to Statistical Learning (free book), chapter 12",
           url = "https://www.statlearning.com/"))
  )
}

info_visualisation <- function() {
  list(
    about = "Plots show the shape of your data and often reveal what no summary number can, before any test or model is run.",
    method = c(
      "Scatter plot: one point per row for two numeric variables; optionally a least-squares trend line.",
      "Line plot: the same points joined in order of X, best for time or other ordered variables.",
      "Bar plot: counts per category, or the mean, median or sum of a numeric Y variable per category.",
      "Pie chart: each category's share of the row count (or of the sum of Y).",
      "Box plot: median, quartiles and whiskers (1.5 x IQR) of a numeric variable, optionally per category. Rows with missing values are left out."),
    use_when = c("To explore relationships, trends and group differences before testing.",
                 "To check for outliers and unusual patterns, and to produce figures for a report."),
    assumptions = "No statistical assumptions; the chart type must match the variable types (numeric or categorical).",
    tips = c("Prefer bar or box plots to pie charts when there are more than a few categories.",
             "A trend line is a description, not a test: use regression for estimates and p-values.",
             "Download any plot as PNG from its tab."),
    references = list(
      .wiki("Box_plot", "Box plot"),
      .wiki("Scatter_plot", "Scatter plot"),
      .r_help("boxplot", "graphics"),
      .r_help("barplot", "graphics"))
  )
}
