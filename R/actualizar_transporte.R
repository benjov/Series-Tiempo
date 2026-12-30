## -----------------------------------------------------------------------------
## Actualización de las bases de los capítulos 2 y 3
## -----------------------------------------------------------------------------
##
## Extiende BD/Base_1_TimeSeries.xlsx (cap. 2) y BD/Base_Transporte.xlsx,
## BD/Base_Transporte_ARIMA.xlsx, BD/Predict_Base_Transporte_ARIMA.xlsx y
## BD/Pronostico_ARIMA.xlsx (cap. 3). Todas las series terminan en el mismo mes.
##
## Fuentes (identificadas y comparadas con las bases el 30-dic-2026):
##   Pax_*, Vue_*   : INEGI, BIE. LLEGADAS de la aviación comercial regular. El
##                    BIE sólo las ofrece desde 2021; los años anteriores se
##                    conservan de la base.
##   Pax_Metro      : INEGI, datos abiertos de la Estadística de Transporte Urbano
##                    de Pasajeros (Sistema de Transporte Colectivo Metro).
##   IGAE_2018      : INEGI, IGAE total CORREGIDO POR EFECTOS DE CALENDARIO.
##   IGAE_PRIM_2018 : INEGI, IGAE de las actividades primarias, serie original.
##   ICC, ICC_LAG   : INEGI. ICC_LAG es la pregunta sobre la situación económica
##                    del HOGAR comparada con la de hace 12 meses.
##   TDC            : Banco de México, tipo de cambio FIX, promedio del mes.
##   IPC_BMV        : Yahoo Finance (^MXX), último cierre del mes. Sólo se usa
##                    para los meses nuevos.
##
## Uso:
##   Rscript R/actualizar_transporte.R            # hasta el último mes común
##   Rscript R/actualizar_transporte.R 2026-10    # hasta un mes dado
##
## Requiere INEGI_TOKEN y BANXICO_TOKEN en ~/.Renviron. No escribe nada si alguna
## serie deja de reproducir la base en el periodo común.
## -----------------------------------------------------------------------------

suppressPackageStartupMessages({
  library(httr); library(jsonlite); library(readxl); library(writexl)
})

args <- commandArgs(trailingOnly = TRUE)
fin  <- if (length(args) >= 1) sub("-", "/", args[1]) else NA_character_
H    <- 24                                       # meses a pronosticar

ID <- c(Vue_Nal = "15107", Vue_Int = "15108", Pax_Nal = "15112", Pax_Int = "15113",
        IGAE_2018 = "737217", IGAE_PRIM_2018 = "737122",
        ICC = "454168", ICC_LAG = "454169")
URL_ETUP <- paste0("https://www.inegi.org.mx/contenidos/programas/transporteurbano/",
                   "datosabiertos/conjunto_de_datos_etup_mensual_csv.zip")

texto <- function(r) content(r, "text", encoding = "UTF-8")

# ---- Descargas: vectores con nombres "AAAA/MM" -------------------------------

baja_inegi <- function(id) {
  r <- GET(sprintf(paste0("https://www.inegi.org.mx/app/api/indicadores/",
                          "desarrolladores/jsonxml/INDICATOR/%s/es/00/false/",
                          "BIE-BISE/2.0/%s?type=json"), id, Sys.getenv("INEGI_TOKEN")),
           timeout(120))
  j <- fromJSON(texto(r), simplifyVector = FALSE)
  if (is.null(names(j)) || is.null(j$Series))
    stop("INEGI no devolvió datos para el indicador ", id, call. = FALSE)
  o <- j$Series[[1]]$OBSERVATIONS
  v <- vapply(o, function(z) if (is.null(z$OBS_VALUE)) NA_real_ else
    suppressWarnings(as.numeric(z$OBS_VALUE)), numeric(1))
  names(v) <- vapply(o, function(z) z$TIME_PERIOD, character(1))
  v <- v[!is.na(v)]
  v[order(names(v))]
}

baja_metro <- function() {
  zip <- tempfile(fileext = ".zip"); dir <- tempfile()
  writeBin(content(GET(URL_ETUP, timeout(120)), "raw"), zip)
  unzip(zip, exdir = dir)
  f <- list.files(file.path(dir, "conjunto_de_datos"), "\\.csv$", full.names = TRUE)[1]
  d <- read.csv(f, colClasses = "character", fileEncoding = "UTF-8-BOM")
  d[] <- lapply(d, trimws)
  d <- d[d$TRANSPORTE == "Sistema de Transporte Colectivo Metro" &
           d$VARIABLE == "Pasajeros transportados", ]
  v <- setNames(as.numeric(d$VALOR) / 1e6, paste0(d$ANIO, "/", d$ID_MES))
  v[order(names(v))]
}

baja_fix <- function() {
  r <- GET(paste0("https://www.banxico.org.mx/SieAPIRest/service/v1/series/SF43718/",
                  "datos/2002-01-01/", Sys.Date()),
           add_headers(`Bmx-Token` = Sys.getenv("BANXICO_TOKEN")), timeout(120))
  stop_for_status(r)
  o <- fromJSON(texto(r))$bmx$series$datos[[1]]
  v <- suppressWarnings(as.numeric(o$dato))
  c(tapply(v, paste0(substr(o$fecha, 7, 10), "/", substr(o$fecha, 4, 5)), mean,
           na.rm = TRUE))
}

baja_ipc <- function() {
  r <- GET(paste0("https://query1.finance.yahoo.com/v8/finance/chart/%5EMXX?period1=",
                  "1007164800&period2=", round(as.numeric(Sys.time())), "&interval=1d"),
           user_agent("Mozilla/5.0"), timeout(120))
  j <- fromJSON(texto(r))$chart$result
  f <- as.POSIXct(j$timestamp[[1]], origin = "1970-01-01", tz = "America/Mexico_City")
  q <- j$indicators$quote[[1]]$close[[1]]
  ok <- !is.na(q)
  c(tapply(q[ok], format(f[ok], "%Y/%m", tz = "America/Mexico_City"), tail, 1))
}

nuevo <- lapply(ID, baja_inegi)
nuevo$Pax_Metro <- baja_metro()
nuevo$TDC       <- baja_fix()
nuevo$IPC_BMV   <- baja_ipc()

# El mes en curso puede estar incompleto en las series diarias
en_curso <- format(Sys.Date(), "%Y/%m")
nuevo <- lapply(nuevo, function(v) v[names(v) < en_curso])
ult   <- vapply(nuevo, function(v) max(names(v)), character(1))
if (is.na(fin)) fin <- min(ult)
if (any(ult < fin))
  stop("Sin datos hasta ", fin, ": ", paste(names(ult)[ult < fin], collapse = ", "),
       call. = FALSE)

# ---- Bases actuales ----------------------------------------------------------

b1 <- as.data.frame(read_excel("BD/Base_1_TimeSeries.xlsx"))
bt <- as.data.frame(read_excel("BD/Base_Transporte.xlsx", "Datos"))
ba <- as.data.frame(read_excel("BD/Base_Transporte_ARIMA.xlsx", "Datos"))
bp <- as.data.frame(read_excel("BD/Predict_Base_Transporte_ARIMA.xlsx", "Datos"))

meses <- function(ini, fin) format(seq(as.Date(paste0(ini, "/01")),
                                       as.Date(paste0(fin, "/01")), by = "month"), "%Y/%m")
viejo <- c(lapply(b1[-1], setNames, b1$Periodo),
           lapply(bt[-1], setNames, format(bt$Periodo, "%Y/%m")))
m1 <- meses(b1$Periodo[1], fin)
mt <- meses("2000/01", fin)
if (length(m1) < nrow(b1) || length(mt) < nrow(bt))
  stop("El mes final es anterior al último de las bases.", call. = FALSE)

# ---- Validación: mediana y peor diferencia en el periodo común ---------------

# Tolerancia (%) de la mediana de las diferencias. Las cifras recientes se
# revisan, por eso no se exige que todos los meses coincidan.
cat(sprintf("%-15s %5s %9s %9s  %s\n", "serie", "meses", "mediana%", "máx%", "último"))
mal <- character(0)
for (s in names(nuevo)) {
  k <- intersect(names(nuevo[[s]]), names(viejo[[s]]))
  d <- 100 * abs(nuevo[[s]][k] / viejo[[s]][k] - 1)
  cat(sprintf("%-15s %5d %9.4f %9.3f  %s\n", s, length(k), median(d), max(d), ult[[s]]))
  if (length(k) < 24 || median(d) > 0.5) mal <- c(mal, s)
}
if (length(mal))
  stop("No reproducen la base: ", paste(mal, collapse = ", "), call. = FALSE)

# Los valores nuevos sustituyen a los anteriores donde la fuente los ofrece
une <- function(s, m) {
  v <- setNames(rep(NA_real_, length(m)), m)
  k <- intersect(m, names(viejo[[s]])); v[k] <- viejo[[s]][k]
  k <- intersect(m, names(nuevo[[s]]))
  if (s == "IPC_BMV") k <- setdiff(k, names(viejo[[s]]))
  v[k] <- nuevo[[s]][k]
  if (anyNA(v)) stop("Faltan meses en ", s, call. = FALSE)
  unname(v)
}

# ---- Escritura ---------------------------------------------------------------

fecha  <- function(m) as.POSIXct(paste0(sub("/", "-", m), "-01"), tz = "UTC")
n_mes  <- function(m) as.integer(substr(m, 6, 7))
dummies <- function(m) {
  # Variables de un mes específico (D_Mar2020) y estacionales (D_Ene)
  abr <- c("Ene", "Feb", "Mar", "Abr", "May", "Jun", "Jul", "Ago", "Sep", "Oct",
           "Nov", "Dic")
  v <- setdiff(names(ba), names(bt))
  r <- sapply(v, function(x) {
    mes  <- match(substr(x, 3, 5), abr); anio <- substr(x, 6, 9)
    as.numeric(n_mes(m) == mes & (anio == "" | substr(m, 1, 4) == anio))
  })
  as.data.frame(r)
}
stopifnot(all.equal(dummies(format(ba$Periodo, "%Y/%m")), ba[setdiff(names(ba), names(bt))],
                    check.attributes = FALSE))

n1 <- data.frame(Periodo = m1, sapply(names(b1)[-1], une, m = m1))
nt <- data.frame(Periodo = fecha(mt), sapply(names(bt)[-1], une, m = mt))
na <- cbind(nt, dummies(mt))
mf <- format(seq(as.Date(paste0(fin, "/01")), by = "month", length.out = H + 1)[-1], "%Y/%m")
np <- cbind(Periodo = fecha(mf), dummies(mf))[names(bp)]
nf <- data.frame(Periodo = fecha(c(mt, mf)), Pax_Nal = c(nt$Pax_Nal, rep(NA, H)))

write_xlsx(list(Datos = n1), "BD/Base_1_TimeSeries.xlsx")
write_xlsx(list(Datos = nt), "BD/Base_Transporte.xlsx")
write_xlsx(list(Datos = na), "BD/Base_Transporte_ARIMA.xlsx")
write_xlsx(list(Datos = np), "BD/Predict_Base_Transporte_ARIMA.xlsx")
write_xlsx(list(Datos = nf), "BD/Pronostico_ARIMA.xlsx")
cat("Bases escritas hasta", fin, ":", nrow(n1), "y", nrow(nt), "meses\n")
