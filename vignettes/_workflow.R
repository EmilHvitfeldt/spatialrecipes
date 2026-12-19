# Figure helpers for workflow.Rmd. They only draw: every number they show comes
# from the objects passed in.

# The fold each home is held out in
assessment_fold <- function(folds, n) {
  fold <- rep(NA_character_, n)
  for (i in seq_len(nrow(folds))) {
    fold[rsample::complement(folds$splits[[i]])] <- folds$id[i]
  }
  fold
}

plot_folds <- function(homes, fold) {
  homes$fold <- fold
  ggplot(homes) +
    geom_sf(aes(colour = fold), size = 0.5) +
    scale_colour_viridis_d(option = "turbo", end = 0.9) +
    labs(colour = NULL) +
    guides(colour = guide_legend(override.aes = list(size = 2))) +
    coord_map_like() +
    theme(legend.key.width = unit(0.5, "cm"))
}

# Held-out predictions of the models, one panel for each
plot_residuals <- function(homes, residuals, limit = NULL) {
  stacked <- do.call(
    rbind,
    lapply(names(residuals), \(name) {
      out <- homes[, character(0)]
      out$residual <- residuals[[name]]
      out$model <- factor(name, levels = names(residuals))
      out
    })
  )
  if (is.null(limit)) {
    limit <- stats::quantile(abs(stacked$residual), 0.99)
  }
  ggplot(stacked) +
    geom_sf(aes(colour = residual), size = 0.5) +
    scale_colour_gradientn(
      colours = hcl.colors(256, "Blue-Red 3"),
      limits = c(-limit, limit),
      oob = \(x, range) pmin(pmax(x, range[1]), range[2])
    ) +
    facet_wrap(vars(model)) +
    labs(colour = "Residual (log10 dollars)") +
    coord_map_like()
}

# The error of every recipe under each way of resampling
plot_scores <- function(scores) {
  scores$recipe <- factor(scores$recipe, levels = unique(scores$recipe))
  scores$resampling <- factor(
    scores$resampling,
    levels = unique(scores$resampling)
  )
  ggplot(scores, aes(rmse, resampling, colour = recipe)) +
    geom_line(aes(group = recipe), colour = "grey70") +
    geom_point(size = 3.5) +
    scale_colour_manual(values = c(navy, "#D1495B")) +
    labs(x = "RMSE (log10 dollars), lower is better", y = NULL, colour = NULL) +
    theme(
      legend.key.width = unit(0.5, "cm"),
      legend.title.position = "top"
    )
}
