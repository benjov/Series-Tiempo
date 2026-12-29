# -----------------------------------------------------------------------------
# Diagnóstico de los residuales de un modelo estimado con arima().
#
# Aplica en un solo paso las pruebas que se explican en el capítulo 3, para que
# todos los ejemplos se evalúen con el mismo criterio:
#
#   Q(m)   Ljung-Box, con m - k grados de libertad (k = parámetros ARMA)
#   JB     Jarque-Bera de normalidad
#   ARCH   prueba LM de Engle (1982) sobre los residuales al cuadrado
#   Raíz   mayor módulo de las raíces inversas de los polinomios AR y MA;
#          debe ser menor que 1
# -----------------------------------------------------------------------------

residuales <- function(mod) as.numeric(na.omit(residuals(mod)))

# Número de coeficientes ARMA, incluidos los estacionales
n_arma <- function(mod) sum(mod$arma[1:4])

jarque_bera <- function(x) {
  x  <- as.numeric(na.omit(x))
  n  <- length(x)
  u  <- x - mean(x)
  s2 <- mean(u^2)
  S  <- mean(u^3) / s2^1.5
  K  <- mean(u^4) / s2^2
  JB <- n / 6 * (S^2 + (K - 3)^2 / 4)
  c(S = S, K = K, JB = JB, p = pchisq(JB, df = 2, lower.tail = FALSE))
}

ljung_box <- function(mod, m) {
  gl <- m - n_arma(mod)
  if (gl <= 0) return(NA_real_)
  Box.test(residuales(mod), lag = m, type = "Ljung-Box",
           fitdf = n_arma(mod))$p.value
}

arch_lm <- function(mod, m = 12) {
  e2 <- embed(residuales(mod)^2, m + 1)
  R2 <- summary(lm(e2[, 1] ~ e2[, -1]))$r.squared
  pchisq(nrow(e2) * R2, df = m, lower.tail = FALSE)
}

raiz_max <- function(mod) {
  modulo <- function(coefs) {
    coefs <- coefs[seq_len(max(c(0, which(abs(coefs) > 1e-08))))]
    if (length(coefs) == 0) return(0)
    max(1 / Mod(polyroot(c(1, coefs))))
  }
  max(modulo(-mod$model$phi), modulo(mod$model$theta))
}

# Valor p con formato: los muy pequeños se reportan como cota
fmt_p <- function(p) {
  ifelse(is.na(p), "--", ifelse(p < 0.001, "$<0.001$", formatC(p, digits = 3, format = "f")))
}

# En el PDF reduce el cuadro sólo si es más ancho que la caja de texto
ajusta_ancho <- function(cuadro) {
  if (!knitr::is_latex_output()) return(cuadro)
  kableExtra::kable_styling(cuadro, latex_options = "scale_down")
}

# Cuadro con una fila por modelo. `modelos` es una lista con nombres.
tabla_diagnostico <- function(modelos, cap, rezagos = c(24, 36)) {
  filas <- lapply(modelos, function(mod) {
    data.frame(
      raiz = formatC(raiz_max(mod), digits = 3, format = "f"),
      q1   = fmt_p(ljung_box(mod, rezagos[1])),
      q2   = fmt_p(ljung_box(mod, rezagos[2])),
      jb   = fmt_p(jarque_bera(residuales(mod))[["p"]]),
      arch = fmt_p(arch_lm(mod)),
      aic  = formatC(AIC(mod), digits = 1, format = "f"))
  })
  df <- cbind(Modelo = names(modelos), do.call(rbind, filas))
  ajusta_ancho(
    knitr::kable(df, row.names = FALSE, booktabs = TRUE, escape = FALSE,
                 align = c("l", rep("r", 6)), caption = cap,
                 col.names = c("Modelo", "Raíz máx.",
                               paste0("$Q(", rezagos, ")$"),
                               "$JB$", "ARCH(12)", "AIC")))
}

# Residuales, su función de autocorrelación y su gráfica de cuantiles
grafica_diagnostico <- function(mod, rezagos = 36) {
  op <- par(no.readonly = TRUE)
  on.exit(par(op))
  layout(matrix(c(1, 1, 2, 3), nrow = 2, byrow = TRUE))
  par(mar = c(4, 4, 2.5, 1))
  plot(residuals(mod), col = "darkblue", xlab = "Tiempo", ylab = "Residuales",
       main = "Residuales")
  abline(h = 0, lty = 2, col = "gray40")
  # as.numeric() hace que el eje se lea en meses y no en años
  r <- acf(residuales(mod), lag.max = rezagos, plot = FALSE)
  plot(r[1:rezagos], xlab = "Rezagos en meses", ylab = "ACF", main = "")
  title("Autocorrelación")
  z <- residuales(mod) / sd(residuales(mod))
  qqnorm(z, main = "Cuantiles vs. normal", xlab = "Cuantiles teóricos",
         ylab = "Cuantiles muestrales", col = "darkblue", cex = 0.6)
  qqline(z, col = "darkred")
}
