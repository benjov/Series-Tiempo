## -----------------------------------------------------------------------------
## Actualización de las series macroeconómicas del libro
## -----------------------------------------------------------------------------
##
## Reconstruye BD/Base_VAR.xlsx (INPC, TC, CETE28, IGAE, IPI, mensuales desde
## enero de 2000) descargando cada serie de su fuente oficial, y regenera
## BD/Datos_Ad.RData con las versiones desestacionalizadas que usan los
## capítulos 4 a 7.
##
## Fuentes:
##   INPC, IGAE : INEGI, API de indicadores del BIE
##                https://www.inegi.org.mx/servicios/api-indicadores/
##   TC, CETE28 : Banco de México, SIE API
##                https://www.banxico.org.mx/SieAPIRest/service/v1/doc/
##   IPI        : Federal Reserve Bank of St. Louis (FRED), serie INDPRO
##                (producción industrial total de EE.UU., ya desestacionalizada
##                de origen; no requiere credenciales)
##
## Ambas APIs mexicanas requieren un token gratuito que se obtiene en un par de
## minutos en las direcciones de arriba. Guárdelos en ~/.Renviron como:
##
##   INEGI_TOKEN=xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx
##   BANXICO_TOKEN=xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx
##
## Uso:
##   Rscript R/actualizar_datos_macro.R                 # actualiza hasta el último dato
##   Rscript R/actualizar_datos_macro.R 2025-06         # actualiza hasta un mes dado
##
## El script NO sobrescribe nada si alguna serie no reproduce la base anterior
## en el periodo común: cada serie se valida contra BD/Base_VAR.xlsx antes de
## escribir. Así, un identificador equivocado o un cambio de definición en la
## fuente se detecta en lugar de propagarse al libro.
## -----------------------------------------------------------------------------

suppressPackageStartupMessages({
  library(httr)
  library(jsonlite)
  library(readxl)
  library(writexl)
  library(seasonal)
})

# ---- Parámetros --------------------------------------------------------------

args     <- commandArgs(trailingOnly = TRUE)
fin_mes  <- if (length(args) >= 1) args[1] else NA_character_  # "AAAA-MM" o NA
ruta_bd  <- "BD/Base_VAR.xlsx"
inicio   <- as.Date("2000-01-01")

## Identificadores de las series en cada fuente. Se dejan como parámetros
## porque las fuentes los reasignan cuando cambian de año base; el bloque de
## validación de más abajo avisa si alguno dejó de corresponder.
ID <- list(
  # INEGI (BIE). Verifique el identificador en la propia app de indicadores:
  # https://www.inegi.org.mx/app/indicadores/  ->  el id aparece en la URL
  # del indicador seleccionado.
  inpc_inegi = "910392",   # INPC, índice general, base 2Q julio 2018 = 100
  igae_inegi = "737121",   # IGAE total, serie original, base 2018 = 100
  # Banco de México (SIE)
  tc_fix     = "SF43718",  # Tipo de cambio FIX, diario -> se promedia por mes
  cete28     = "SF43936",  # CETES 28 días, tasa de rendimiento -> promedio mensual
  # FRED
  # INDPRO es el índice de producción industrial total de EE.UU., ya
  # desestacionalizado. Es la serie que contiene BD/Base_VAR.xlsx (verificado el
  # 29-dic-2026: la correlación de tasas de crecimiento con la base es 0.998, y
  # sólo 0.63 con IPB50001N, la versión sin ajuste). Las diferencias de nivel
  # se deben a revisiones de la fuente.
  ipi_fred   = "INDPRO"
)

TOK_INEGI   <- Sys.getenv("INEGI_TOKEN")
TOK_BANXICO <- Sys.getenv("BANXICO_TOKEN")

msg <- function(...) cat(..., "\n", sep = "")

# ---- Descarga: FRED ----------------------------------------------------------

baja_fred <- function(id) {
  u <- paste0("https://fred.stlouisfed.org/graph/fredgraph.csv?id=", id)
  d <- read.csv(u, stringsAsFactors = FALSE)
  names(d) <- c("fecha", "valor")
  data.frame(fecha = as.Date(d$fecha),
             valor = suppressWarnings(as.numeric(d$valor)))
}

# ---- Descarga: INEGI --------------------------------------------------------

baja_inegi <- function(id, token) {
  if (!nzchar(token))
    stop("Falta INEGI_TOKEN (ver el encabezado de este script).", call. = FALSE)
  # El INEGI cambió el nombre de la fuente de "BIE" a "BIE-BISE": se prueba
  # primero el vigente y después el anterior. La clave geográfica nacional es
  # "00" (antes "0700"). Verificado el 29-dic-2026.
  j <- NULL
  for (fuente in c("BIE-BISE", "BIE")) {
    u <- sprintf(paste0("https://www.inegi.org.mx/app/api/indicadores/",
                        "desarrolladores/jsonxml/INDICATOR/%s/es/00/false/",
                        "%s/2.0/%s?type=json"), id, fuente, token)
    r <- GET(u, timeout(120))
    # Si no encuentra el indicador, la API responde con estado 400
    if (http_error(r)) next
    j <- fromJSON(content(r, "text", encoding = "UTF-8"), simplifyVector = FALSE)
    if (!is.null(names(j)) && !is.null(j$Series)) break
    j <- NULL
  }
  if (is.null(j))
    stop("INEGI no devolvió datos para el indicador ", id,
         ". Verifique el token y el identificador en la app de indicadores.",
         call. = FALSE)
  obs <- j$Series[[1]]$OBSERVATIONS
  d <- data.frame(
    per   = vapply(obs, function(o) o$TIME_PERIOD, character(1)),
    valor = vapply(obs, function(o) if (is.null(o$OBS_VALUE)) NA_real_ else
                     suppressWarnings(as.numeric(o$OBS_VALUE)), numeric(1)),
    stringsAsFactors = FALSE)
  # INEGI entrega el periodo mensual como "AAAA/MM"
  d$fecha <- as.Date(paste0(sub("/", "-", d$per), "-01"))
  d <- d[!is.na(d$fecha) & !is.na(d$valor), c("fecha", "valor")]
  d[order(d$fecha), ]
}

# ---- Descarga: Banco de México ----------------------------------------------

baja_banxico <- function(id, token, desde, hasta) {
  if (!nzchar(token))
    stop("Falta BANXICO_TOKEN (ver el encabezado de este script).", call. = FALSE)
  u <- sprintf(paste0("https://www.banxico.org.mx/SieAPIRest/service/v1/",
                      "series/%s/datos/%s/%s"), id,
               format(desde, "%Y-%m-%d"), format(hasta, "%Y-%m-%d"))
  r <- GET(u, add_headers(`Bmx-Token` = token), timeout(120))
  stop_for_status(r)
  j <- fromJSON(content(r, "text", encoding = "UTF-8"), simplifyVector = FALSE)
  obs <- j$bmx$series[[1]]$datos
  d <- data.frame(
    fecha = as.Date(vapply(obs, function(o) o$fecha, character(1)), "%d/%m/%Y"),
    valor = vapply(obs, function(o) suppressWarnings(
      as.numeric(gsub(",", "", o$dato))), numeric(1)),
    stringsAsFactors = FALSE)
  d[!is.na(d$fecha) & !is.na(d$valor), ]
}

## Promedio mensual de una serie diaria o semanal
a_mensual <- function(d) {
  mes <- as.Date(format(d$fecha, "%Y-%m-01"))
  agg <- aggregate(list(valor = d$valor), list(fecha = mes), mean, na.rm = TRUE)
  agg[order(agg$fecha), ]
}

# ---- Validación contra la base anterior -------------------------------------

## Cada serie nueva debe reproducir a la anterior en el periodo común. Los
## índices (INPC, IGAE, IPI) pueden venir en otro año base y estar revisados, de
## modo que la comparación de niveles no basta: el criterio principal es la
## correlación de las tasas de crecimiento (invariante al año base y robusta a
## revisiones), y se reporta además el factor de reescalamiento implícito.
valida <- function(nombre, nueva, vieja, cor_min = 0.95) {
  m <- merge(vieja, nueva, by = "fecha", suffixes = c("_ant", "_nvo"))
  m <- m[order(m$fecha), ]
  if (nrow(m) < 100)
    stop("Traslape insuficiente en ", nombre, " (", nrow(m), " meses).",
         call. = FALSE)
  g_ant <- diff(log(m$valor_ant))
  g_nvo <- diff(log(m$valor_nvo))
  rho_g <- cor(g_ant, g_nvo)
  rho_n <- cor(m$valor_ant, m$valor_nvo)
  raz   <- m$valor_ant / m$valor_nvo
  cv    <- sd(raz)/mean(raz)
  msg(sprintf(paste0("  %-7s traslape %3d meses | cor. tasas %.4f | ",
                     "cor. niveles %.4f | factor %.5f (cv %.4f)"),
              nombre, nrow(m), rho_g, rho_n, mean(raz), cv))
  if (rho_g < cor_min)
    stop("La serie ", nombre, " no reproduce la anterior: la correlación de ",
         "sus tasas de crecimiento es ", round(rho_g, 4), ". Revise el ",
         "identificador de la fuente.", call. = FALSE)
  if (cv > 0.02)
    msg("     nota: el factor de reescalamiento no es constante (cv ",
        round(cv, 4), "), lo que indica que la fuente revisó la serie ",
        "además de cambiar el año base. Es lo esperado en el IPI de EE.UU.")
  invisible(list(cor_tasas = rho_g, cor_niveles = rho_n,
                 factor = mean(raz), cv = cv))
}

# ---- Proceso principal ------------------------------------------------------

msg("1. Leyendo la base actual: ", ruta_bd)
ant <- read_excel(ruta_bd, sheet = "Datos")
ant$FECHA <- as.Date(ant$FECHA)
msg("   ", nrow(ant), " observaciones, de ", format(min(ant$FECHA), "%Y-%m"),
    " a ", format(max(ant$FECHA), "%Y-%m"))

hasta <- if (is.na(fin_mes)) Sys.Date() else
  seq(as.Date(paste0(fin_mes, "-01")), by = "month", length.out = 2)[2] - 1

msg("2. Descargando series")
nuevas <- list(
  INPC   = baja_inegi(ID$inpc_inegi, TOK_INEGI),
  IGAE   = baja_inegi(ID$igae_inegi, TOK_INEGI),
  TC     = a_mensual(baja_banxico(ID$tc_fix, TOK_BANXICO, inicio, hasta)),
  CETE28 = a_mensual(baja_banxico(ID$cete28, TOK_BANXICO, inicio, hasta)),
  IPI    = baja_fred(ID$ipi_fred)
)
for (n in names(nuevas)) {
  d <- nuevas[[n]]
  d <- d[d$fecha >= inicio & d$fecha <= hasta, ]
  nuevas[[n]] <- d
  msg("   ", n, ": ", nrow(d), " meses, hasta ", format(max(d$fecha), "%Y-%m"))
}

msg("3. Validando contra la base anterior")
info <- list()
for (n in names(nuevas))
  info[[n]] <- valida(n, nuevas[[n]], data.frame(fecha = ant$FECHA,
                                                valor = ant[[n]]))

msg("4. Armando la nueva base")
# do.call(c, ...) conserva la clase Date, que sapply() pierde
fin_comun <- min(do.call(c, lapply(nuevas, function(d) max(d$fecha))))
fechas <- seq(inicio, fin_comun, by = "month")
msg("   fecha final común a las cinco series: ", format(fin_comun, "%Y-%m"))

base <- data.frame(FECHA = fechas)
for (n in names(nuevas))
  base[[n]] <- nuevas[[n]]$valor[match(base$FECHA, nuevas[[n]]$fecha)]

if (anyNA(base)) {
  faltan <- base$FECHA[!complete.cases(base)]
  stop("Hay meses incompletos: ", paste(format(faltan, "%Y-%m"), collapse = ", "),
       call. = FALSE)
}
base <- base[, c("FECHA", "INPC", "TC", "CETE28", "IGAE", "IPI")]

msg("5. Escribiendo ", ruta_bd, " (", nrow(base), " observaciones)")
file.copy(ruta_bd, paste0(ruta_bd, ".bak"), overwrite = TRUE)
write_xlsx(list(Datos = base), ruta_bd)

msg("6. Desestacionalizando con X-13ARIMA-SEATS y guardando BD/Datos_Ad.RData")
ts_mes <- function(x) ts(x, start = c(2000, 1), frequency = 12)
Datos_Ad <- base
for (n in c("INPC", "TC", "CETE28", "IGAE", "IPI"))
  Datos_Ad[[paste0(n, "_Ad")]] <- as.numeric(final(seas(ts_mes(base[[n]]))))
save(Datos_Ad, file = "BD/Datos_Ad.RData")

msg("\nListo. Recompile el libro para propagar los cambios:")
msg("  bookdown::render_book(\"index.Rmd\")")
msg("Los textos de los capítulos 4 a 7 toman el tamaño de muestra, la fecha",
    " final y el número de rezagos de los datos, por lo que no requieren",
    " edición manual. Si alguna conclusión deja de cumplirse, la compilación",
    " se detiene y hay que reescribirla.")
