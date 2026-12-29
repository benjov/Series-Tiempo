# -----------------------------------------------------------------------------
# Construye BD/CO2_MaunaLoa.csv: concentración mensual de CO2 (partes por
# millón, sin estacionalidad) que usa el ejemplo de regresión espuria del cap. 4.
#
# Fuente: Xin Lan, NOAA/GML (gml.noaa.gov/ccgg/trends/) y Ralph Keeling, Scripps
# Institution of Oceanography. Datos de uso libre con cita de la fuente.
#
#   Rscript R/actualizar_co2.R            # hasta el último dato
#   Rscript R/actualizar_co2.R 2026-05    # hasta un mes dado
# -----------------------------------------------------------------------------
args <- commandArgs(trailingOnly = TRUE)

d <- read.csv("https://gml.noaa.gov/webdata/ccgg/trends/co2/co2_mm_mlo.csv",
              comment.char = "#")
d <- data.frame(Fecha = sprintf("%d-%02d-01", d$year, d$month),
                CO2 = d$deseasonalized)
d <- d[d$Fecha >= "2000-01-01", ]
if (length(args) >= 1) d <- d[substr(d$Fecha, 1, 7) <= args[1], ]

# La base debe ser mensual, sin huecos ni códigos de dato faltante (negativos)
stopifnot(!anyNA(d), all(d$CO2 > 300),
          all(as.Date(d$Fecha) == seq(as.Date("2000-01-01"), by = "month",
                                      length.out = nrow(d))))

write.csv(d, "BD/CO2_MaunaLoa.csv", row.names = FALSE)
cat("BD/CO2_MaunaLoa.csv:", nrow(d), "meses, hasta", max(d$Fecha), "\n")
