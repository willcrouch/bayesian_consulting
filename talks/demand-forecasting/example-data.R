# Example data and model fits for the demand forecasting slides.
# Everything here is simulated: one made-up product, 156 weeks. No company data.
# Base R only. Run:  Rscript --vanilla example-data.R   (prints CSV blocks)

set.seed(2026)
n <- 156; t <- 1:n; w <- 2 * pi * t / 52

# ---- The product: trend, price, a yearly pattern, and noise that carries over
price <- rep(10, n); price[t > 104] <- 10.5
promo <- c(9, 22, 35, 47, 61, 73, 88, 99, 113, 124, 135, 147)
for (p in promo) price[p:(p + 1)] <- price[p:(p + 1)] - 1.5
season <- 190 * cos(w - 2 * pi * 28 / 52) + 85 * cos(2 * w - 4 * pi * 49 / 52) + 35 * cos(3 * w - 6 * pi * 10 / 52)
carry <- as.numeric(arima.sim(list(ar = 0.5), n, sd = 90))
y <- round(1000 + 1.2 * t + season - 140 * (price - 10) + carry)

# ---- The test: fit on weeks 1-126, then forecast each of weeks 130-156 from
# what was known four weeks earlier. Prices are planned, so they are known.
last <- 126; h <- 4; target <- (last + h):n
miss <- function(f) 100 * sum(abs(y[target] - f)) / sum(y[target])
K <- 3
waves <- do.call(cbind, lapply(1:K, function(k) cbind(sin(k * w), cos(k * w))))
colnames(waves) <- paste0(c("s", "c"), rep(1:K, each = 2))

naive <- y[target - 52]

d <- data.frame(y, t, price, waves); tr <- d[1:last, ]
reg <- lm(y ~ t + price, tr); reg_all <- predict(reg, d)
sea <- lm(y ~ ., tr); sea_all <- predict(sea, d)

# Re-run a fitted ARIMA with its coefficients held, on data up to each origin
roll <- function(fit, order, xreg = NULL) sapply(target, function(j) {
  o <- j - h
  m <- arima(y[1:o], order = order, fixed = coef(fit), transform.pars = FALSE,
             xreg = if (is.null(xreg)) NULL else xreg[1:o, , drop = FALSE])
  p <- if (is.null(xreg)) predict(m, h) else predict(m, h, newxreg = xreg[(o + 1):j, , drop = FALSE])
  p$pred[h]
})
ar1 <- arima(y[1:last], c(1, 0, 0)); ari <- arima(y[1:last], c(1, 1, 1))
f_ar <- roll(ar1, c(1, 0, 0)); f_ari <- roll(ari, c(1, 1, 1))

# ---- State space: a level that drifts, plus price and the same waves.
# A Kalman filter written out: predict, compare, update.
Z <- cbind(1, price - 10, waves); m0 <- ncol(Z)
kf <- function(q, r, upto) {
  a <- c(1000, rep(0, m0 - 1)); P <- diag(1e6, m0); ll <- 0
  A <- matrix(NA, upto, m0); V <- numeric(upto)
  for (i in 1:upto) {
    P[1, 1] <- P[1, 1] + q
    z <- Z[i, ]; Fv <- as.numeric(t(z) %*% P %*% z) + r; g <- (P %*% z) / Fv
    e <- y[i] - sum(z * a); a <- a + as.numeric(g) * e; P <- P - g %*% t(z) %*% P
    if (i > m0 + 1) ll <- ll - 0.5 * (log(Fv) + e^2 / Fv)
    A[i, ] <- a; V[i] <- P[1, 1]
  }
  list(ll = ll, A = A, V = V)
}
op <- optim(log(c(1000, 8000)), function(p) -kf(exp(p[1]), exp(p[2]), last)$ll)
q <- exp(op$par[1]); r <- exp(op$par[2]); ks <- kf(q, r, n)
f_ss <- sapply(target, function(j) sum(Z[j, ] * ks$A[j - h, ]))
one_ss <- c(rep(NA, 60), sapply(61:n, function(j) if (j < last + h) sum(Z[j, ] * ks$A[j - 1, ]) else f_ss[j - last - h + 1]))

# ---- A line through twelve prices
set.seed(7); px <- c(8, 8.4, 8.8, 9.2, 9.5, 9.9, 10.2, 10.6, 11, 11.3, 11.7, 12)
pu <- round(2000 - 100 * px + rnorm(12, 0, 55)); line <- lm(pu ~ px)

# ---- A step up in demand
set.seed(11); sn <- 52; lvl <- c(rep(500, 26), rep(600, 26)); sy <- round(lvl + rnorm(sn, 0, 32))
st <- StructTS(ts(sy), "level"); sq <- st$coef[["level"]]; sr <- st$coef[["epsilon"]]
a <- sy[1]; P <- sr; sl <- a; sv <- P
for (i in 2:sn) { P <- P + sq; g <- P / (P + sr); a <- a + g * (sy[i] - a); P <- P * (1 - g); sl[i] <- a; sv[i] <- P }

# The same autoregression, asked for one week ahead in place of four
f_ar_next <- sapply(target, function(j) predict(arima(y[1:(j - 1)], c(1, 0, 0), fixed = coef(ar1), transform.pars = FALSE), 1)$pred[1])

out <- function(name, ...) cat("#", name, "\n", paste(c(...), collapse = ","), "\n", sep = "")
out("y", y); out("price", price); out("target", target); out("naive", naive)
out("reg", round(reg_all, 1)); out("ar", round(f_ar, 1)); out("arima", round(f_ari, 1)); out("sea", round(sea_all, 1)); out("ss", round(f_ss, 1))
out("ar_fit", round(y[1:last] - residuals(ar1), 1)); out("arima_fit", round(y[1:last] - residuals(ari), 1)); out("ss_fit", round(one_ss, 1))
out("level", round(ks$A[, 1], 1)); out("level_sd", round(sqrt(ks$V), 1))
out("miss", round(sapply(list(naive, reg_all[target], f_ar, f_ari, sea_all[target], f_ss), miss), 2))
out("reg_coef", round(coef(reg), 3)); out("ar_coef", round(coef(ar1), 3)); out("arima_coef", round(coef(ari), 3)); out("sea_coef", round(coef(sea), 3))
out("qr", round(c(q, r, op$convergence), 2)); out("px", px); out("pu", pu); out("line", round(coef(line), 2))
out("sy", sy); out("sl", round(sl, 1)); out("ssd", round(sqrt(sv), 1)); out("sqr", round(c(sq, sr), 1)); out("lvl", lvl)
adj <- y - coef(sea)[["t"]] * (t - 78) - coef(sea)[["price"]] * (price - 10)
wk <- (t - 1) %% 52 + 1; use <- 1:last; out("wk_avg", round(tapply(adj[use], wk[use], mean), 1))
b <- coef(sea); base <- b[["(Intercept)"]] + b[["t"]] * 78 + b[["price"]] * 10
for (k in 1:K) { i <- 1:52; v <- 2 * pi * i / 52; out(paste0("wave", k), round(b[[paste0("s", k)]] * sin(k * v) + b[[paste0("c", k)]] * cos(k * v), 1)) }
out("base", round(base, 1))
out("ar_next_miss", round(miss(f_ar_next), 2))
out("reg_centred", round(c(coef(reg)[[1]] + 10 * coef(reg)[["price"]], coef(reg)[["t"]], coef(reg)[["price"]]), 3))
out("wk135", c(y[135], price[135], round(reg_all[135], 1)))
for (s in c(coef(line)[[2]], coef(line)[[2]] * 0.35, coef(line)[[2]] * 1.8)) out("abs_miss", round(c(s, mean(abs(pu - (mean(pu) + s * (px - mean(px)))))), 1))
