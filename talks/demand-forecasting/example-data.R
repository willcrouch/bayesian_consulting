# Randomly generated data and the model fits for the demand forecasting slides.
# One simulated product over 156 weeks, then 600 random versions of it to
# compare the models on. No company data. Base R only; takes about a minute.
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
sales <- function(carry, drift = 0) round(1000 + 1.2 * t + season - 140 * (price - 1.5 * promo - 10) + drift + carry)
y <- sales(carry)

# ---- The test: fit on weeks 1-126, then forecast each of weeks 130-156 from
# what was known four weeks earlier. Promotions are planned, so they are known.
last <- 126; h <- 4; target <- (last + h):n; tr <- 1:last
miss <- function(f, y) 100 * sum(abs(y[target] - f)) / sum(y[target])
d <- data.frame(y, t, waves, promo, price)
reg <- function(v, d) lm(reformulate(v, "y"), d[tr, ])
passes <- list("t", c("t", wv), c("t", wv, "promo"), c("t", wv, "promo", "price"))
fits <- lapply(passes, reg, d); pred <- lapply(fits, predict, d)

# ARIMA(p, d, q) with p, d, q of 0 or 1: coefficients from weeks 1-126, held
# fixed, then forecasts from every later week. X holds any inputs (the waves,
# promotions). one = the forecast of each week from the week before it.
roll <- function(y, order, h, X = NULL) {
  m <- tryCatch(arima(y[tr], order, xreg = X[tr, ]), error = function(e) arima(y[tr], order, xreg = X[tr, ], method = "CSS"))
  b <- coef(m); to <- function(k) if (!is.null(X)) X[k, , drop = FALSE]
  ahead <- function(o, h) {
    now <- arima(y[1:o], order, xreg = to(1:o), fixed = b, transform.pars = FALSE)
    predict(now, n.ahead = h, newxreg = to(o + 1:h))$pred[h]
  }
  list(f = sapply(target - h, ahead, h), coef = b, one = function(j) ahead(j - 1, 1))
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
aris <- roll(y, c(1, 1, 1), h, waves); arip <- roll(y, c(1, 1, 1), h, cbind(waves, promo))
best <- pred[[3]][target]; avg <- (best + arip$f + ss$f) / 3
out("y", y); out("promo", promo); out("price", price); out("target", target); out("naive", y[target - 52])
for (k in 1:4) { out(paste0("pass", k), round(pred[[k]], 1)); out(paste0("coef", k), round(coef(fits[[k]]), 4)) }
out("season", round(drop(waves %*% coef(fits[[3]])[wv]), 1))
out("ar", round(ar1$f, 1)); out("arima", round(ari$f, 1)); out("arima_s", round(aris$f, 1)); out("arima_sp", round(arip$f, 1)); out("ss", round(ss$f, 1)); out("avg", round(avg, 1))
out("ar_coef", round(ar1$coef, 4)); out("arima_coef", round(ari$coef, 4)); out("ss_qr", round(ss$qr, 1)); out("arima_one", round(ari$one(147), 2), round(ari$one(148), 2))
out("miss", round(c(miss(y[target - 52], y), sapply(pred, function(p) miss(p[target], y)), miss(ar1$f, y), miss(ari$f, y), miss(aris$f, y), miss(arip$f, y), miss(ss$f, y), miss(avg, y)), 3))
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

# ---- The same test on 600 random versions of the product: 200 with steady
# demand, 200 where its level drifts a little and 200 where it drifts a lot.
# The three models get the same inputs: the waves and the promotions.
version <- function(seed, drift) {
  set.seed(seed); carry <- as.numeric(arima.sim(list(ar = 0.5), n, sd = 90))
  y <- sales(carry, if (drift > 0) cumsum(rnorm(n, 0, drift)) else 0)
  f1 <- predict(reg(c("t", wv, "promo"), data.frame(y, t, waves, promo)), d)[target]
  f2 <- roll(y, c(1, 1, 1), h, cbind(waves, promo))$f; f3 <- space(y, cbind(1, promo, waves))$f
  f <- list(f1, f2, f3, (f1 + f2 + f3) / 3); list(y = y, f = f, miss = c(miss(y[target - 52], y), sapply(f, miss, y)))
}
runs <- expand.grid(seed = 2026:2225, drift = c(0, 8, 14))
R <- do.call(rbind, parallel::mclapply(seq_len(nrow(runs)), function(i) version(runs$seed[i], runs$drift[i])$miss, mc.cores = max(1, min(4, parallel::detectCores() - 2))))
M <- R[, 2:5]; out("all_mean", round(colMeans(R), 3)); for (k in c(0, 8, 14)) out(paste0("all_mean_drift", k), round(colMeans(R[runs$drift == k, ]), 3))
out("all_first", tabulate(apply(M, 1, which.min), 4)); out("all_last", tabulate(apply(M, 1, which.max), 4))

# ---- The second product on the ensemble slides. It is one of those 600, picked
# by hand because the average clearly wins on it. It illustrates, it proves nothing.
p2 <- version(2033, 8); out("p2_y", p2$y); out("p2_miss", round(p2$miss, 3))
for (k in 1:4) out(paste0("p2_f", k), round(p2$f[[k]], 1))
