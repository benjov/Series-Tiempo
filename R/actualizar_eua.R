# -----------------------------------------------------------------------------
# Construye BD/EUA_PIB_Desempleo.csv: PIB real (miles de millones de dólares
# encadenados, anualizado) y tasa de desempleo (promedio trimestral, %) de
# Estados Unidos, que usa el ejemplo de Blanchard y Quah del capítulo 5.
#
# Fuente: U.S. Bureau of Economic Analysis y U.S. Bureau of Labor Statistics,
# a través de FRED (series GDPC1 y UNRATE). No requiere credenciales.
#
# La muestra termina en 2019-T4 para no mezclar la dinámica normal con la
# pandemia. El PIB se revisa: una nueva descarga puede cambiar toda la serie.
#
#   Rscript R/actualizar_eua.R
# -----------------------------------------------------------------------------
baja <- function(id, nombre) {
  u <- paste0("https://fred.stlouisfed.org/graph/fredgraph.csv?id=", id)
  d <- read.csv(u, na.strings = c("", "."))
  names(d) <- c("Fecha", nombre)
  d[d$Fecha >= "1948-01-01" & d$Fecha <= "2019-12-01", ]
}

pib <- baja("GDPC1", "PIB")
des <- baja("UNRATE", "Desempleo")
stopifnot(!anyNA(pib), !anyNA(des), nrow(pib) == 288, nrow(des) == 3 * 288)

pib$Desempleo <- round(colMeans(matrix(des$Desempleo, nrow = 3)), 4)
write.csv(pib, "BD/EUA_PIB_Desempleo.csv", row.names = FALSE)
cat("BD/EUA_PIB_Desempleo.csv:", nrow(pib), "trimestres\n")
