# ==============================================================================
# Filtro Hodrick-Prescott con corrección de fin de muestra (St-Amant y van
# Norden, 1997)
#
# Implementación de la forma cerrada de la ecuación (eq:GSAVN) del Capítulo 3:
#
#   G_SAVN = [ I_T + lambda K'K + lambda_ss D_j'D_j ]^{-1} ( Y + lambda_ss u_ss D_j' iota )
#
# Con lambda_ss = 0 se recupera exactamente el filtro HP tradicional,
# G_hp = [I_T + lambda K'K]^{-1} Y.
#
# Basado en el código propuesto por Luis Gerardo Ruíz González.
# ==============================================================================

HP_tail <- function(variable, lambda, lambda_ss = 0, g_ss = 0, j = 7,
                    frecuencia = 4, en_logaritmos = TRUE) {

  # --- Validaciones de entrada ----------------------------------------------

  if (!is.numeric(variable) && !is.ts(variable)) {
    stop("'variable' debe ser un vector numérico o un objeto ts.")
  }
  if (!is.numeric(lambda) || length(lambda) != 1L || lambda <= 0) {
    stop("'lambda' debe ser un número positivo.")
  }
  if (!is.numeric(lambda_ss) || length(lambda_ss) != 1L || lambda_ss < 0) {
    stop("'lambda_ss' debe ser un número no negativo (0 = filtro HP tradicional).")
  }
  if (j < 1 || j != round(j)) {
    stop("'j' debe ser un entero positivo.")
  }
  if (!frecuencia %in% c(1, 4, 12)) {
    stop("'frecuencia' debe ser 1 (anual), 4 (trimestral) o 12 (mensual).")
  }

  y <- as.numeric(variable)
  n <- length(y)   # se evita el nombre T, que enmascara a base::T

  # D_j necesita la diferencia en t = T-j, es decir tau_{T-j} - tau_{T-j-1}
  if (j > n - 2) {
    stop("'j' debe ser menor o igual que T - 2.")
  }
  if (en_logaritmos) {
    if (any(y <= 0, na.rm = TRUE)) {
      stop("La serie tiene valores no positivos: no puede tomarse logaritmo.")
    }
    y <- log(y)
  }
  if (anyNA(y)) {
    stop("La serie no puede contener valores faltantes.")
  }

  # --- Tasa de crecimiento de estado estacionario por periodo ---------------
  # g_ss se declara en por ciento anual. Como el filtro opera sobre la serie en
  # logaritmos, las diferencias que penaliza D_j son log-diferencias, de modo
  # que la tasa por periodo es logarítmica y no neta: log(1+g)/frecuencia.
  # Para g_ss = 0 el ancla es una tendencia plana.

  u_ss <- log(1 + g_ss / 100) / frecuencia

  # --- Matriz de segundas diferencias K, de dimensión (T-2) x T -------------
  # Renglón t de K G = tau_{t+2} - 2 tau_{t+1} + tau_t. No se imponen valores
  # iniciales a tau_0 ni a tau_{-1}: una matriz T x T que los fije en cero
  # penaliza el nivel de las dos primeras observaciones y destruye la tendencia
  # al inicio de la muestra.

  K <- matrix(0, nrow = n - 2, ncol = n)
  for (i in 1:(n - 2)) {
    K[i, i]     <-  1
    K[i, i + 1] <- -2
    K[i, i + 2] <-  1
  }

  # --- Matriz D_j, de dimensión (j+1) x T, y vector iota --------------------
  # D_j G = (Delta tau_{T-j}, Delta tau_{T-j+1}, ..., Delta tau_T)'

  D <- matrix(0, nrow = j + 1, ncol = n)
  for (k in 0:j) {
    t_k <- n - j + k
    D[k + 1, t_k - 1] <- -1
    D[k + 1, t_k]     <-  1
  }
  iota <- rep(1, j + 1)

  # --- Solución del sistema de condiciones de primer orden ------------------

  A <- diag(1, n) + lambda * crossprod(K) + lambda_ss * crossprod(D)
  b <- y + lambda_ss * u_ss * crossprod(D, iota)

  tau <- as.numeric(solve(A, b))

  # --- Tendencia y ciclo ----------------------------------------------------
  # El ciclo se reporta en la misma escala en que se filtró: si se trabajó en
  # logaritmos, ciclo = y - tau es la brecha relativa (x 100 = por ciento).

  ciclo <- y - tau

  if (is.ts(variable)) {
    tau   <- ts(tau,   start = stats::start(variable), frequency = stats::frequency(variable))
    ciclo <- ts(ciclo, start = stats::start(variable), frequency = stats::frequency(variable))
  }

  list(tendencia = tau,
       ciclo     = ciclo,
       nivel     = if (en_logaritmos) exp(tau) else tau,
       lambda    = lambda,
       lambda_ss = lambda_ss,
       u_ss      = u_ss,
       j         = j)
}


# ==============================================================================
# Calibración de lambda por la regla 1 de Marcet y Ravn (2004)
# ==============================================================================
# F(lambda) es la variabilidad de la aceleración de la tendencia relativa a la
# del ciclo -- ecuación (8) de Marcet y Ravn --, y la regla consiste en elegir
# el lambda que iguala F a un valor V calculado sobre una serie de REFERENCIA
# con el lambda convencional. Marcet y Ravn usan el PIB trimestral de Estados
# Unidos con lambda = 1600 y reportan V = 1.81e-4.
#
# Advertencia: V depende de la frecuencia de los datos, así que la serie de
# interés y la de referencia deben estar en la misma frecuencia.

F_MR <- function(variable, lambda, en_logaritmos = TRUE) {
  y   <- if (en_logaritmos) log(as.numeric(variable)) else as.numeric(variable)
  tau <- as.numeric(HP_tail(y, lambda = lambda, lambda_ss = 0,
                            en_logaritmos = FALSE)$tendencia)
  sum(diff(tau, differences = 2)^2) / sum((y - tau)^2)
}

calibrar_lambda <- function(variable, V = 1.81e-4, en_logaritmos = TRUE,
                            intervalo = c(1, 1e6)) {

  if (!is.numeric(V) || length(V) != 1L || V <= 0) {
    stop("'V' debe ser un número positivo.")
  }

  # F es decreciente en lambda (más suavizamiento = tendencia más plana y ciclo
  # más amplio), de modo que la raíz es única. Se busca en logaritmos porque
  # lambda recorre varios órdenes de magnitud.
  g <- function(z) F_MR(variable, exp(z), en_logaritmos) - V

  extremos <- c(g(log(intervalo[1])), g(log(intervalo[2])))
  if (extremos[1] < 0 || extremos[2] > 0) {
    stop("No hay solución en el intervalo: F va de ",
         signif(extremos[1] + V, 3), " a ", signif(extremos[2] + V, 3),
         " y se busca V = ", signif(V, 3), ".")
  }

  exp(stats::uniroot(g, log(intervalo), tol = 1e-8)$root)
}
