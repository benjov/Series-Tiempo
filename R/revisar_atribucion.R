## -----------------------------------------------------------------------------
## Revisión de atribución (control previo al envío editorial)
## -----------------------------------------------------------------------------
##
## Uso:  Rscript R/revisar_atribucion.R
##
## Recorre los capítulos y reporta los puntos donde la atribución suele fallar
## en un libro de texto derivado de otras fuentes:
##
##   1. Secciones extensas de prosa sin ninguna cita.
##   2. Figuras de terceros incluidas con include_graphics() o Markdown.
##   3. Bases de datos de paquetes usadas sin citar su fuente original.
##   4. Libros de texto declarados como fuente en la introducción que nunca se
##      citan en el cuerpo.
##   5. Restos de texto en inglés, que suelen delatar pasajes traducidos.
##
## Ninguno de estos hallazgos prueba por sí mismo que haya un problema: son los
## lugares que hay que revisar a mano y, en su caso, atribuir.
## -----------------------------------------------------------------------------

caps <- sort(list.files(".", pattern = "^(0[1-9]|1[01])-.*[.]Rmd$"))
umbral_palabras <- 500

sin_chunks <- function(x) gsub("```\\{r.*?```", "", x, perl = TRUE)

msg <- function(...) cat(..., "\n", sep = "")
titulo <- function(x) msg("\n", strrep("=", 78), "\n", x, "\n", strrep("=", 78))

# ---- 1. Secciones sin citas -------------------------------------------------

titulo("1. Secciones de prosa extensas sin ninguna cita")

for (f in caps) {
  txt <- paste(readLines(f, warn = FALSE), collapse = "\n")
  partes <- strsplit(txt, "(?m)^(#{2,3} )", perl = TRUE)[[1]]
  encabezados <- regmatches(txt, gregexpr("(?m)^#{2,3} .+$", txt, perl = TRUE))[[1]]
  if (!length(encabezados)) next
  cuerpos <- partes[-1]
  for (i in seq_along(cuerpos)) {
    cuerpo <- sin_chunks(cuerpos[i])
    n_pal  <- length(strsplit(cuerpo, "\\s+")[[1]])
    n_cita <- length(gregexpr("@[a-z]+[0-9]{4}", cuerpo)[[1]])
    n_cita <- if (attr(gregexpr("@[a-z]+[0-9]{4}", cuerpo)[[1]], "match.length")[1] == -1) 0 else n_cita
    if (n_pal > umbral_palabras && n_cita == 0)
      msg(sprintf("  %-26s %5d palabras  %s", f, n_pal,
                  substr(gsub("^#+ ", "", encabezados[min(i, length(encabezados))]), 1, 60)))
  }
}

# ---- 2. Figuras de terceros -------------------------------------------------

titulo("2. Figuras incluidas como archivo (revisar permisos de reproducción)")

for (f in caps) {
  ln <- readLines(f, warn = FALSE)
  hit <- grep("include_graphics|^!\\[", ln)
  for (i in hit) {
    ctx <- paste(ln[max(1, i - 3):min(length(ln), i + 1)], collapse = " ")
    ajeno <- grepl("tomad|recuperad|retomad|adaptad|fuente:|source", ctx, ignore.case = TRUE)
    msg(sprintf("  %-26s línea %5d  %s%s", f, i, trimws(substr(ln[i], 1, 52)),
                if (ajeno) "   <-- atribuida a un tercero: verificar permiso" else ""))
  }
}

# ---- 3. Bases de datos de paquetes ------------------------------------------

titulo("3. Bases de datos de terceros y su fuente original")

bases <- list(
  Grunfeld = "grunfeld1958", Dahlberg = "dahlbergjohansson2000",
  abdata   = "arrellanobond1991", denmark = "johansenjuselius1990",
  Produc   = "munnell1990", flu = "shumwaystoffer2017",
  USA      = "R-svars",            # base distribuida con el paquete svars
  EmplUK   = "arrellanobond1991", Wages = NA
)
todo <- paste(unlist(lapply(caps, function(f)
  paste(readLines(f, warn = FALSE), collapse = "\n"))), collapse = "\n")

for (b in names(bases)) {
  usos <- length(gregexpr(paste0("\\b", b, "\\b"), todo)[[1]])
  if (attr(gregexpr(paste0("\\b", b, "\\b"), todo)[[1]], "match.length")[1] == -1) next
  clave <- bases[[b]]
  citada <- !is.na(clave) && grepl(paste0("@", clave), todo, fixed = TRUE)
  msg(sprintf("  %-10s usos: %3d   fuente original: %s", b, usos,
              if (is.na(clave)) "sin fuente identificada: revisar"
              else if (citada) paste0("citada (@", clave, ")")
              else paste0("FALTA CITAR (@", clave, ")")))
}

# ---- 4. Libros declarados como fuente pero nunca citados en el cuerpo -------

titulo("4. Libros de texto de la introducción que no se citan en los capítulos")

intro  <- paste(readLines("01-intro.Rmd", warn = FALSE), collapse = "\n")

## Sólo interesan los textos que la introducción declara como fuente de la
## exposición. Los que aparecen bajo "lecturas recomendadas" --el párrafo que
## empieza con "Además de los anteriores"-- no deben citarse en el cuerpo, así
## que se excluyen para no generar falsas alarmas.
corte  <- regexpr("Además de los anteriores", intro, fixed = TRUE)
intro_fuentes <- if (corte > 0) substr(intro, 1, corte - 1) else intro

claves <- unique(gsub("[^a-z0-9]", "",
                      regmatches(intro_fuentes,
                                 gregexpr("@[a-z]+[0-9]{4}", intro_fuentes))[[1]]))
cuerpo <- paste(unlist(lapply(setdiff(caps, "01-intro.Rmd"), function(f)
  paste(readLines(f, warn = FALSE), collapse = "\n"))), collapse = "\n")

for (k in claves) {
  if (k == "Rbase") next
  n <- length(gregexpr(paste0("@", k), cuerpo, fixed = TRUE)[[1]])
  if (attr(gregexpr(paste0("@", k), cuerpo, fixed = TRUE)[[1]], "match.length")[1] == -1) n <- 0
  if (n == 0)
    msg(sprintf("  %-24s se declara como fuente del libro, 0 citas en los capítulos", k))
}

# ---- 5. Restos de texto en inglés -------------------------------------------

titulo("5. Posibles restos de texto traducido (palabras en inglés en la prosa)")

patron <- paste0("\\b(the|this|these|Consider|based on|Source|Note that|",
                 "we have|shows that|dummy variable)\\b")
for (f in caps) {
  ln <- readLines(f, warn = FALSE)
  dentro <- FALSE
  for (i in seq_along(ln)) {
    if (grepl("^```", ln[i])) { dentro <- !dentro; next }
    if (dentro) next
    if (grepl(patron, ln[i]) && !grepl("^\\s*#|`r |http", ln[i]))
      msg(sprintf("  %-26s línea %5d  %s", f, i, trimws(substr(ln[i], 1, 60))))
  }
}

msg("\nFin de la revisión. Los puntos 1, 4 y 5 requieren juicio del autor; los",
    " puntos 2 y 3 son verificables contra la fuente.")
