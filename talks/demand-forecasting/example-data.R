# Randomly generated data and the model fits for the demand forecasting slides.
# One simulated product over 156 weeks, then 200 more to compare the models on.
# No company data. Base R only; takes about a minute.
# Run:  Rscript --vanilla example-data.R   (prints one block per series)

out <- function(name, ...) cat("#", name, "\n", paste(c(...), collapse = ","), "\n", sep = "")
n <- 156; t <- 1:n; w <- 2 * pi * t / 52; K <- 3
waves <- do.call(cbind, lapply(1:K, function(k) cbind(sin(k * w), cos(k * w))))
colnames(waves) <- paste0(c("s", "c"), rep(1:K, each = 2)); wv <- colnames(waves)

# ---- The product: growth, a yearly pattern, promotions, one price rise, and
# noise that carries over from week to week
set.seed(2026)
price <- rep(10, n); price[t > 104] <- 10.5
starts <- c(9, 22, 35, 47, 61, 73, 88, 99, 113, 124, 135, 147)
promo <- as.integer(t %in% c(starts, starts + 1))
season <- 190 * cos(w - 2 * pi * 28 / 52) + 85 * cos(2 * w - 4 * pi * 49 / 52) + 35 * cos(3 * w - 6 * pi * 10 / 52)
carry <- as.numeric(arima.sim(list(ar = 0.5), n, sd = 90))
y <- round(1000 + 1.2 * t + season - 140 * (price - 1.5 * promo - 10) + carry)

# ---- The test: fit on weeks 1-126, then forecast each of weeks 130-156 from
# what was known four weeks earlier. Promotions are planned, so they are known.
last <- 126; h <- 4; target <- (last + h):n; tr <- 1:last
miss <- function(f, y) 100 * sum(abs(y[target] - f)) / sum(y[target])
d <- data.frame(y, t, waves, promo, price)
reg <- function(v, d) lm(reformulate(v, "y"), d[tr, ])
passes <- list("t", c("t", wv), c("t", wv, "promo"), c("t", wv, "promo", "price"))
fits <- lapply(passes, reg, d); pred <- lapply(fits, predict, d)

# ARIMA(p, d, q) with p, d, q of 0 or 1: coefficients from weeks 1-126, then
# forecasts from every later week by plain recursion
roll <- function(y, order, h) {
  m <- tryCatch(arima(y[tr], order), error = function(e) arima(y[tr], order, method = "CSS"))
  b <- coef(m); g <- function(k) if (k %in% names(b)) b[[k]] else 0
  ar <- g("ar1"); ma <- g("ma1"); mu <- g("intercept")
  x <- if (order[2] == 1) c(NA, diff(y)) else y - mu
  from <- if (order[2] == 1) 2 else 1; e <- numeric(length(y)); one <- rep(NA, length(y))
  for (i in from:length(y)) {
    f <- if (i == from) 0 else ar * x[i - 1] + ma * e[i - 1]
    e[i] <- x[i] - f; one[i] <- if (order[2] == 1) y[i - 1] + f else mu + f
  }
  f <- sapply(target, function(j) { o <- j - h; s <- (ar * x[o] + ma * e[o]) * ar^(0:(h - 1)); if (order[2] == 1) y[o] + sum(s) else mu + s[h] })
  list(f = f, coef = b, one = one)
}

# State space: a level that drifts, plus promotions and the same waves. A
# Kalman filter written out: predict, compare, update.
kalman <- function(y, Z, q, r, upto) {
  m <- ncol(Z); a <- c(mean(y[1:10]), rep(0, m - 1)); P <- diag(1e6, m); ll <- 0; A <- matrix(NA, upto, m)
  for (i in 1:upto) {
    P[1, 1] <- P[1, 1] + q; z <- Z[i, ]; Pz <- drop(P %*% z); Fv <- sum(z * Pz) + r
    e <- y[i] - sum(z * a); a <- a + Pz * e / Fv; P <- P - tcrossprod(Pz) / Fv
    if (i > m + 1) ll <- ll - 0.5 * (log(Fv) + e^2 / Fv)
    A[i, ] <- a
  }
  list(ll = ll, A = A)
}
space <- function(y, Z) {
  op <- optim(log(c(1000, 8000)), function(p) -kalman(y, Z, exp(p[1]), exp(p[2]), last)$ll, control = list(maxit = 120, reltol = 1e-5))
  A <- kalman(y, Z, exp(op$par[1]), exp(op$par[2]), n)$A
  list(f = sapply(target, function(j) sum(Z[j, ] * A[j - h, ])), qr = exp(op$par))
}

ar1 <- roll(y, c(1, 0, 0), h); ari <- roll(y, c(1, 1, 1), h); ss <- space(y, cbind(1, promo, waves))
best <- pred[[3]][target]; avg <- (best + ari$f + ss$f) / 3
out("y", y); out("promo", promo); out("price", price); out("target", target); out("naive", y[target - 52])
for (k in 1:4) { out(paste0("pass", k), round(pred[[k]], 1)); out(paste0("coef", k), round(coef(fits[[k]]), 4)) }
out("season", round(drop(waves %*% coef(fits[[3]])[wv]), 1))
out("ar", round(ar1$f, 1)); out("arima", round(ari$f, 1)); out("ss", round(ss$f, 1)); out("avg", round(avg, 1))
out("ar_coef", round(ar1$coef, 4)); out("arima_coef", round(ari$coef, 4)); out("ss_qr", round(ss$qr, 1)); out("arima_one", round(ari$one, 2))
out("miss", round(c(miss(y[target - 52], y), sapply(pred, function(p) miss(p[target], y)), miss(ar1$f, y), miss(ari$f, y), miss(ss$f, y), miss(avg, y)), 3))
out("ar_next_miss", round(miss(roll(y, c(1, 0, 0), 1)$f, y), 2))
b <- coef(fits[[3]]); wk <- (t - 1) %% 52 + 1
adj <- y - b[["t"]] * (t - 78) - b[["promo"]] * promo
out("wk_avg", round(tapply(adj[tr], wk[tr], mean), 1)); out("base", round(b[["(Intercept)"]] + b[["t"]] * 78, 1))
for (k in 1:K) { v <- 2 * pi * (1:52) / 52; out(paste0("wave", k), round(b[[paste0("s", k)]] * sin(k * v) + b[[paste0("c", k)]] * cos(k * v), 1)) }

# ---- Twelve months for the first line
set.seed(12); mo <- 1:12; mu <- round(800 + 20 * mo + rnorm(12, 0, 45)); l <- coef(lm(mu ~ mo))
out("month_units", mu); out("month_line", round(l, 4))
for (s in c(0, 2.4 * l[[2]], l[[2]])) out(paste0("gap", which(c(0, 2.4 * l[[2]], l[[2]]) == s)), round(c(s, mean(abs(mu - mean(mu) - s * (mo - 6.5)))), 3))

# ---- One miss, for the moving average: normal is 500, half of a miss carries on
set.seed(192); out("ma", 500, round(500 + rnorm(1, 0, 60)))

# ---- A step up in demand, followed by a Kalman filter
set.seed(11); sn <- 52; lvl <- c(rep(500, 26), rep(600, 26)); sy <- round(lvl + rnorm(sn, 0, 32))
st <- StructTS(ts(sy), "level"); sq <- st$coef[["level"]]; sr <- st$coef[["epsilon"]]
a <- sy[1]; P <- sr; sl <- a; sv <- P
for (i in 2:sn) { P <- P + sq; g <- P / (P + sr); a <- a + g * (sy[i] - a); P <- P * (1 - g); sl[i] <- a; sv[i] <- P }
out("sy", sy); out("sl", round(sl, 1)); out("ssd", round(sqrt(sv), 1)); out("lvl", lvl)

# ---- Six weeks of a Kalman filter, starting from a rough guess of 1,000
set.seed(3); ky <- round(1100 + cumsum(rnorm(6, 0, 15)) + rnorm(6, 0, 60)); a <- 1000; P <- 100^2; km <- a; ks <- 100; kp <- NA; kg <- NA
for (i in 1:6) { P <- P + 15^2; kp[i + 1] <- sqrt(P); g <- P / (P + 60^2); a <- a + g * (ky[i] - a); P <- P * (1 - g); km[i + 1] <- a; ks[i + 1] <- sqrt(P); kg[i + 1] <- g }
out("ky", ky); out("km", round(km, 1)); out("ks", round(ks, 1)); out("kp", round(kp[-1], 1)); out("kg", round(kg[-1], 3))

# ---- In the long run: 200 products, each with its own growth, season,
# promotions, noise and drift. One in three also has a sudden shift.
product <- function(i) {
  set.seed(9000 + i); u <- function(a, b) runif(1, a, b)
  on <- 13 * (0:11) + sample(1:12, 12, TRUE); pr <- as.integer(t %in% c(on, on + 1))
  level <- 1000 + rnorm(1, 0, 1) * t + cumsum(rnorm(n, 0, u(0, 25)))
  if (u(0, 1) < 1 / 3) level <- level + sample(c(-1, 1), 1) * u(100, 300) * (t >= sample(60:150, 1))
  s <- u(0, 250) * cos(w - u(0, 2 * pi)) + u(0, 100) * cos(2 * w - u(0, 2 * pi))
  y <- pmax(50, round(level + s + u(0, 300) * pr + as.numeric(arima.sim(list(ar = u(0, 0.7)), n, sd = u(40, 110)))))
  f1 <- predict(reg(c("t", wv, "promo"), data.frame(y, t, waves, promo = pr)), data.frame(t, waves, promo = pr))[target]
  f2 <- roll(y, c(1, 1, 1), h)$f; f3 <- space(y, cbind(1, pr, waves))$f
  sapply(list(y[target - 52], f1, f2, f3, (f1 + f2 + f3) / 3), miss, y)
}
R <- do.call(rbind, parallel::mclapply(1:200, product, mc.cores = max(1, min(4, parallel::detectCores() - 2))))
out("long_mean", round(colMeans(R), 2)); out("long_median", round(apply(R, 2, median), 2)); out("long_worst10", round(apply(R, 2, quantile, 0.9), 2))
M <- R[, 2:4]; out("long_best", tabulate(apply(M, 1, which.min), 3)); out("long_last", tabulate(apply(M, 1, which.max), 3))
out("long_beats", colSums(R[, 5] < M), sum(R[, 5] < apply(M, 1, min)), sum(R[, 5] <= apply(M, 1, median)), nrow(R))
