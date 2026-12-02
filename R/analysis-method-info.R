# ==== Per-method info box texts ====
# What the "About this method" box on the options step shows for the method
# currently selected (`Analysis@method_help`, rendered by method_help_ui() in
# ui-analysis-info.R). The (i) popup texts for a whole card are in
# analysis-info.R. `functions` names the R functions the engine calls, so their
# installed help can be shown (core-rdocs.R); keep it in step with calc-*.R.

# One entry: `about` (what it does), `check` (what must hold), `read` (how to
# read the output), `functions` (list of c(package, topic)).
.method <- function(title, about, check, read, functions) {
  list(title = title, about = about, check = check, read = read, functions = functions)
}

.fn <- function(topic, pkg = "stats") c(pkg, topic)

# ---- hypothesis tests -----------------------------------------------------

.test_methods <- function() {
  list(
    t1 = .method("One-sample t-test",
      "Tests whether the mean of a numeric variable differs from a value you choose.",
      c("Observations are independent.", "The data are roughly normal, or the sample is reasonably large."),
      "The estimate is the sample mean. A p-value below your significance level suggests the true mean differs from the hypothesised value.",
      list(.fn("t.test"))),
    t2 = .method("Two-sample t-test",
      "Compares the means of a numeric variable between two independent groups. Welch's version (the default) does not assume equal variances.",
      c("The two groups are independent of each other.", "Each group is roughly normal or reasonably large.",
        "Only for Student's version: both groups have similar variances."),
      "The confidence interval is for the difference between the group means; an interval that excludes 0 agrees with a significant two-sided test.",
      list(.fn("t.test"))),
    tpair = .method("Paired t-test",
      "Compares two numeric measurements taken on the same subjects by testing whether the mean difference is zero.",
      c("Each row holds both measurements of one subject.", "The differences are roughly normal, or there are many pairs."),
      "The estimate is the mean difference (first minus second). Rows with either value missing are left out.",
      list(.fn("t.test"))),
    wilcox = .method("Wilcoxon / Mann-Whitney test",
      "A rank-based alternative to the t-test. With a grouping variable it compares two independent groups (Mann-Whitney); with a second numeric variable it is the paired signed-rank test; with one variable it compares its location with a value.",
      c("Observations (or pairs) are independent.",
        "Signed-rank tests: the differences are roughly symmetric.",
        "To read a group difference as a shift in medians, the two distributions must have a similar shape."),
      "A small p-value suggests one set of values tends to be larger than the other. The estimate is a location shift, not a difference of means.",
      list(.fn("wilcox.test"))),
    kruskal = .method("Kruskal-Wallis test",
      "A rank-based test of whether three or more independent groups come from the same distribution; the non-parametric counterpart of one-way ANOVA.",
      c("Observations and groups are independent.", "Group distributions have a similar shape if you want to speak of medians."),
      "A significant result says at least one group differs. The pairwise Wilcoxon table shows which pairs, with adjusted p-values.",
      list(.fn("kruskal.test"), .fn("pairwise.wilcox.test"))),
    var = .method("F-test for equal variances",
      "Compares the variances of a numeric variable between two groups.",
      c("The groups are independent.", "Both groups are normally distributed: this test is very sensitive to departures from normality."),
      "The estimate is the ratio of the two variances; a value near 1 means similar spread.",
      list(.fn("var.test"))),
    shapiro = .method("Shapiro-Wilk normality test",
      "Tests whether a numeric variable could come from a normal distribution.",
      c("Observations are independent.", "Between 3 and 5000 non-missing values."),
      "A small p-value is evidence against normality. With large samples tiny departures become significant, so look at the Q-Q plot as well.",
      list(.fn("shapiro.test"))),
    chisq = .method("Chi-square test of independence",
      "Tests whether two categorical variables are associated, by comparing observed counts with those expected if they were independent.",
      c("Each case is counted once and cases are independent.", "Expected counts of about 5 or more in each cell.",
        "For 2 x 2 tables R applies Yates' continuity correction."),
      "A small p-value suggests an association. Compare the observed and expected count tables to see where it lies.",
      list(.fn("chisq.test"))),
    fisher = .method("Fisher's exact test",
      "An exact test of association between two categorical variables, suited to small counts.",
      c("Cases are independent.", "Best for small tables; very large tables may not be computable."),
      "For 2 x 2 tables the estimate is an odds ratio; 1 means no association.",
      list(.fn("fisher.test"))),
    mcnemar = .method("McNemar's test",
      "For paired categorical data (for example yes / no before and after): tests whether the proportions changed.",
      c("Both variables use the same categories.", "Each row is one pair and pairs are independent."),
      "Only the pairs that changed category carry information. A small p-value suggests change in one direction is more common than in the other.",
      list(.fn("mcnemar.test")))
  )
}

.adjust_method_help <- function() {
  .method("p-value adjustment",
    "Running one test per variable gives chance several opportunities to produce a false positive, so the p-values are adjusted.",
    c("Holm and Bonferroni control the family-wise error rate.",
      "Benjamini-Hochberg and Benjamini-Yekutieli control the false discovery rate."),
    "Compare the adjusted p-values, not the raw ones, with your significance level.",
    list(.fn("p.adjust")))
}

method_help_tests <- function(opts, roles) {
  entry <- .test_methods()[[opt_chr(opts, "test", "t1")]]
  if (is.null(entry)) return(list())
  c(list(entry), if (length(role_vars(roles, "x")) > 1L) list(.adjust_method_help()))
}

# ---- ANOVA ------------------------------------------------------------------

method_help_anova <- function(opts, roles) {
  two <- length(role_vars(roles, "factors")) == 2L
  main <- .method(if (two) "Two-way ANOVA" else "One-way ANOVA",
    if (two) {
      "Splits the variation of a numeric response into parts due to each of two factors (and optionally their interaction) and unexplained variation."
    } else "Tests whether the mean of a numeric response differs across the levels of one factor.",
    c("Observations are independent.", "Residuals are roughly normal.", "Groups have similar variances."),
    "A large F with a small p-value says at least one mean differs; it does not say which.",
    list(.fn("aov")))
  if (!opt_flag(opts, "posthoc", TRUE)) return(list(main))
  post <- switch(opt_chr(opts, "posthoc_method", "tukey"),
    t = .method("Pairwise t-tests",
      "Compares every pair of levels with t-tests that use a pooled standard deviation.",
      c("The ANOVA assumptions hold.", "Each factor is treated on its own."),
      "Read the adjusted p-values.", list(.fn("pairwise.t.test"), .fn("p.adjust"))),
    wilcox = .method("Pairwise Wilcoxon tests",
      "Compares every pair of levels with rank-based tests, for data that are far from normal.",
      c("Observations are independent.", "Each factor is treated on its own."),
      "Read the adjusted p-values.", list(.fn("pairwise.wilcox.test"), .fn("p.adjust"))),
    .method("Tukey's HSD",
      "Compares every pair of means while keeping the family-wise error rate at your significance level.",
      c("The ANOVA assumptions hold.", "Group sizes are not badly unbalanced."),
      "A pair differs when its confidence interval excludes 0.", list(.fn("TukeyHSD"))))
  list(main, post)
}

# ---- correlation and regression ---------------------------------------------

method_help_regression <- function(opts, roles) {
  if (length(role_vars(roles, "response"))) {
    return(list(.method("Linear regression",
      "Models a numeric response as a weighted sum of the predictors, fitted by ordinary least squares.",
      c("The relationship is roughly linear.", "Residuals are independent, with constant spread and roughly normal.",
        "Predictors are not close copies of each other."),
      "Each coefficient is the expected change in the response per unit of that predictor, holding the others fixed. R-squared is the share of variance explained.",
      list(.fn("lm")))))
  }
  how <- opt_chr(opts, "method", "pearson")
  entry <- switch(how,
    spearman = .method("Spearman rank correlation",
      "Measures how consistently one variable increases (or decreases) as another does, using ranks.",
      c("Observations are independent.", "The relationship is monotone."),
      "Values run from -1 to 1; 0 means no monotone trend.", list(.fn("cor.test"), .fn("cor"))),
    kendall = .method("Kendall rank correlation",
      "Compares the numbers of pairs of observations ordered the same way and the opposite way on two variables.",
      c("Observations are independent.", "The relationship is monotone."),
      "Values run from -1 to 1 and are usually smaller in size than Spearman's.", list(.fn("cor.test"), .fn("cor"))),
    .method("Pearson correlation",
      "Measures the strength of the straight-line association between two numeric variables.",
      c("Observations are independent.", "The relationship is roughly linear, without strong outliers.",
        "The test and interval assume approximately normal data."),
      "Values run from -1 to 1; 0 means no linear association. Correlation does not show cause.",
      list(.fn("cor.test"), .fn("cor"))))
  list(entry)
}

# ---- descriptives, clustering, plots ----------------------------------------

method_help_descriptives <- function(opts, roles) {
  list(.method("Descriptive statistics",
    "Summarises numeric variables with measures of centre and spread, and categorical variables with counts and percentages.",
    c("No assumptions are needed to compute them.", "Mean and standard deviation describe roughly symmetric data best."),
    "A mean far from the median suggests skewness or outliers.",
    list(.fn("quantile"), .fn("sd"), .fn("median"))))
}

method_help_clustering <- function(opts, roles) {
  list(.method("K-means clustering",
    "Divides the rows into k groups so that rows in a group are close to the group's centre.",
    c("Variables are numeric and on comparable scales (or standardised).",
      "Clusters are roughly round and similar in size."),
    "Use the cluster means to describe each group and the elbow plot to judge k. Cluster numbers are only labels.",
    list(.fn("kmeans"), .fn("prcomp"), .fn("scale", "base"))))
}

method_help_visualisation <- function(opts, roles) {
  entry <- switch(opt_chr(opts, "type", "scatter"),
    line = .method("Line plot", "Joins the points in order of X.",
      "X is time or another ordered, numeric variable.", "Look for trends, cycles and jumps.",
      list(.fn("lines", "graphics"))),
    bar = .method("Bar plot", "One bar per category: a count, or the mean, median or sum of a numeric variable.",
      "X is categorical with a modest number of levels.", "Bar heights hide the spread within a category.",
      list(.fn("barplot", "graphics"))),
    pie = .method("Pie chart", "Shows each category's share of a total.",
      "A few categories with non-negative values.", "Small differences are hard to see; a bar plot is often clearer.",
      list(.fn("pie", "graphics"))),
    box = .method("Box plot", "Shows the median, quartiles, whiskers and outlying points of a numeric variable.",
      "A numeric variable, optionally split by a category.", "Compare the medians, box heights and outliers between groups.",
      list(.fn("boxplot", "graphics"), .fn("boxplot.stats", "grDevices"))),
    .method("Scatter plot", "One point per row for two numeric variables.",
      "Both variables are numeric.", "Look at the direction, shape and strength of the relationship, and for outliers.",
      list(.fn("plot.default", "graphics"))))
  list(entry)
}
