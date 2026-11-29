# ==== Visualisation: R script ====
# Mirrors calc_visualisation(); the plots are simplified versions of the app's.

script_visualisation <- function(df, name, id, roles, opts) {
  type <- opt_chr(opts, "type", "scatter")
  x <- role_vars(roles, "x"); y <- role_vars(roles, "y"); group <- role_vars(roles, "group")
  stat <- opt_chr(opts, "stat", "count")
  # reuse the engine's validation and its normalisation of X/Y for box plots
  res <- calc_visualisation(df, type, x, y, group, stat)
  d <- id
  if (type %in% c("scatter", "line")) {
    out <- c(
      sprintf("%s <- na.omit(data.frame(x = %s, y = %s%s))", d, script_col(name, x), script_col(name, y),
              if (length(group)) sprintf(", g = droplevels(as.factor(%s))", script_col(name, group)) else ""),
      if (type == "line") sprintf("%s <- %s[order(%s$x), ]", d, d, d),
      sprintf("print(summary(%s))", d))
    if (!length(group)) {
      out <- c(out, sprintf("plot(%s$x, %s$y, type = %s, pch = 19, xlab = %s, ylab = %s)", d, d,
                            script_str(if (type == "line") "b" else "p"), script_str(x), script_str(y)))
    } else {
      out <- c(out,
        sprintf("cols <- seq_len(nlevels(%s$g))", d),
        sprintf("plot(%s$x, %s$y, type = %s, pch = 19, col = cols[%s$g], xlab = %s, ylab = %s)", d, d,
                script_str(if (type == "line") "n" else "p"), d, script_str(x), script_str(y)),
        if (type == "line") sprintf("for (l in levels(%s$g)) lines(%s$x[%s$g == l], %s$y[%s$g == l], col = cols[match(l, levels(%s$g))], type = \"b\", pch = 19)", d, d, d, d, d, d),
        sprintf("legend(\"topright\", legend = levels(%s$g), col = cols, pch = 19, bty = \"n\")", d))
    }
    return(c(out, if (type == "scatter") "# Add a trend line with: abline(lm(y ~ x, data = <data frame above>))"))
  }
  if (type == "box") {
    xv <- if (!is.null(res$d$x)) res$xlab else NULL
    v <- res$ylab
    num <- if (identical(v, x)) x else y
    cat_var <- if (!is.null(xv)) xv
    out <- sprintf("%s <- na.omit(data.frame(%s))", d,
                   paste(c(sprintf("y = %s", script_col(name, num)),
                           if (!is.null(cat_var)) sprintf("x = as.factor(%s)", script_col(name, cat_var))), collapse = ", "))
    return(c(out, sprintf("print(summary(%s))", d),
             if (is.null(cat_var)) sprintf("boxplot(%s$y, ylab = %s)", d, script_str(num))
             else sprintf("boxplot(y ~ x, data = %s, xlab = %s, ylab = %s)", d, script_str(cat_var), script_str(num))))
  }
  # bar and pie
  stat <- res$stat
  gv <- type == "bar" && length(group)
  key <- if (gv) sprintf("list(x = %s_d$x, g = %s_d$g)", d, d) else sprintf("list(x = %s_d$x)", d)
  out <- c(
    sprintf("%s_d <- na.omit(data.frame(x = as.factor(%s)%s%s))", d, script_col(name, x),
            if (length(y)) sprintf(", y = %s", script_col(name, y)) else "",
            if (gv) sprintf(", g = as.factor(%s)", script_col(name, group)) else ""),
    sprintf("%s <- tapply(%s, %s, %s)", d,
            if (stat == "count") sprintf("rep(1, nrow(%s_d))", d) else sprintf("%s_d$y", d), key,
            switch(stat, count = "sum", mean = "mean", median = "median", sum = "sum")),
    sprintf("%s[is.na(%s)] <- 0", d, d),
    sprintf("print(%s)", d))
  c(out, if (type == "pie") sprintf("pie(%s, labels = names(%s))", d, d)
         else if (gv) sprintf("barplot(t(%s), beside = TRUE, legend.text = colnames(%s), xlab = %s)", d, d, script_str(x))
         else sprintf("barplot(%s, xlab = %s, ylab = %s)", d, script_str(x), script_str(res$ylab)))
}
