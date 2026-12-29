# -----------------------------------------------------------------------------
# Construye BD/Petroleo.csv: precios spot mensuales del petróleo WTI y Brent, en
# dólares por barril, que usa el ejemplo de cointegración del capítulo 5.
#
# Fuente: U.S. Energy Information Administration, consultada a través de FRED
# (series MCOILWTICO y MCOILBRENTEU). No requiere credenciales.
#
#   Rscript R/actualizar_petroleo.R            # hasta el último dato
#   Rscript R/actualizar_petroleo.R 2026-05    # hasta un mes dado
#
# Al actualizar, el capítulo se detiene si alguna conclusión deja de cumplirse.
# -----------------------------------------------------------------------------
args <- commandArgs(trailingOnly = TRUE)

baja <- function(id, nombre) {
  u <- paste0("https://fred.stlouisfed.org/graph/fredgraph.csv?id=", id)
  d <- read.csv(u, na.strings = c("", "."))
  names(d) <- c("Fecha", nombre)
  d
}

d <- merge(baja("MCOILWTICO", "WTI"), baja("MCOILBRENTEU", "Brent"))
d <- d[d$Fecha >= "1990-01-01", ]
if (length(args) >= 1) d <- d[substr(d$Fecha, 1, 7) <= args[1], ]

# La base debe ser mensual, sin huecos ni datos faltantes
stopifnot(!anyNA(d), nrow(d) > 400,
          all(as.Date(d$Fecha) == seq(as.Date("1990-01-01"), by = "month",
                                      length.out = nrow(d))))

write.csv(d, "BD/Petroleo.csv", row.names = FALSE)
cat("BD/Petroleo.csv:", nrow(d), "meses, hasta", max(d$Fecha), "\n")
