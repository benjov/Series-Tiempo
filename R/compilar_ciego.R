# =============================================================================
# Compila la VERSIÓN CIEGA del PDF, para envío a revisión por pares.
#
#   Rscript R/compilar_ciego.R
#
# Qué hace: aplica un conjunto de sustituciones exactas sobre index.Rmd y
# 01-intro.Rmd -- los dos únicos archivos con datos que identifican a los
# autores --, compila el PDF con los metadatos de autor vacíos, restaura las
# fuentes y verifica sobre el PDF resultante que no quede ningún rastro.
#
# Las fuentes SIEMPRE se restauran: se respaldan antes de tocarlas y la
# restauración va en on.exit(), de modo que ocurre también si la compilación
# falla o si se interrumpe el script.
#
# Lo que NO se puede quitar y conviene saber antes de enviar:
#   - El libro usa datos de la economía mexicana (INEGI, Banco de México). Es
#     el contenido del libro, no un dato de autoría.
#   - La bibliografía cita trabajos de los propios autores si los hubiera;
#     revisar `book.bib` si la revista o la editorial exige anonimato estricto.
# =============================================================================

if (!file.exists("index.Rmd")) {
  stop("Ejecutar desde la raíz del proyecto (donde está index.Rmd):\n",
       "  Rscript R/compilar_ciego.R")
}

salida <- "Series-Tiempo-ciego.pdf"

# Con --solo-sustituciones no compila: sólo comprueba que los fragmentos de
# texto a reemplazar siguen existiendo. Útil después de editar index.Rmd o
# 01-intro.Rmd, para no descubrir el desfase al momento del envío.
solo_prueba <- "--solo-sustituciones" %in% commandArgs(TRUE)

# --- Sustituciones -----------------------------------------------------------
# Cada elemento es exacto (fixed = TRUE) y debe aparecer al menos una vez: si
# alguno deja de encontrarse -- porque se editó el texto -- el script se detiene
# en lugar de compilar un PDF que todavía identifica a los autores.

sustituciones <- list(

  "index.Rmd" = list(

    # --- YAML ---------------------------------------------------------------
    c('github-repo: https://github.com/benjov/Series-Tiempo\n', ''),

    c(paste0('Material de los cursos Análisis de Series de Tiempo (Facultad de ',
             'Economía, UNAM) y Econometría II (Tecnológico de Monterrey). ',
             'Comentarios: benjov@ciencias.unam.mx"'),
      '"'),

    # --- Portada del sitio (sólo HTML, se blinda por consistencia) -----------
    c(paste0('  "**Facultad de Ciencias, Universidad Nacional Autónoma de México**\\\\",\n',
             '  "**Facultad de Economía, Universidad Nacional Autónoma de México**\\\\",\n',
             '  "**Departamento de Economía, Tecnológico de Monterrey, Campus Santa Fe**",\n',
             '  "",\n',
             '  "Benjamín Oliva Vázquez · Jaime Vázquez Alamilla · Omar Alfaro Rivera · Marcos Emiliano Pérez Caullieres · Luis Gerardo Ruíz González",\n',
             '  "",\n'),
      '  "",\n'),

    # --- Presentación --------------------------------------------------------
    c(paste0('Este libro corresponde al curso de **Análisis de Series de Tiempo** ',
             'de la Facultad de Economía de la Universidad Nacional Autónoma de ',
             'México (UNAM) y al curso de **Econometría II** del Tecnológico de ',
             'Monterrey, Campus Santa Fe. Está orientado'),
      paste0('Este libro corresponde a un curso semestral de **análisis de series ',
             'de tiempo**. Está orientado')),

    c(paste0('Todos los ejemplos se implementan en **R** utilizando paquetes ',
             'especializados (`forecast`, `urca`, `vars`, `rugarch`, `plm`, entre ',
             'otros). El código está disponible en el repositorio de GitHub junto ',
             'con las bases de datos empleadas.'),
      paste0('Todos los ejemplos se implementan en **R** utilizando paquetes ',
             'especializados (`forecast`, `urca`, `vars`, `rugarch`, `plm`, entre ',
             'otros). El código y las bases de datos que los reproducen acompañan ',
             'al manuscrito.')),

    c(paste0('\nEste es un trabajo en proceso de mejora continua. Para comentarios ',
             'o correcciones escribir a: benjov@ciencias.unam.mx o ',
             'omarxalpha@gmail.com.\n'),
      '\n'),

    # --- Sobre esta edición --------------------------------------------------
    # Se conserva la declaración de publicación previa -- que es la que evita
    # que una corrida de similitud lea el sitio en línea como autoplagio --
    # pero sin nombrar el sitio, el repositorio ni a los autores.
    c(paste0('if (knitr::is_latex_output()) cat(\n',
             '  "El material de este libro se ha desarrollado de forma abierta desde 2024.",\n',
             '  "Existe una **versión en línea de libre acceso** --el sitio web que aparece",\n',
             '  "en el cuadro siguiente-- y un repositorio público con el código y las bases",\n',
             '  "de datos que reproducen todos los ejemplos. Esa versión en línea y esta",\n',
             '  "edición son **un mismo proyecto de los mismos autores**: ambas se generan",\n',
             '  "del mismo código fuente, de modo que las coincidencias entre ellas son",\n',
             '  "esperables y no constituyen una publicación separada.")'),
      paste0('if (knitr::is_latex_output()) cat(\n',
             '  "El material de este libro se ha desarrollado de forma abierta desde 2024.",\n',
             '  "Existe una **versión en línea de libre acceso**, generada del mismo código",\n',
             '  "fuente que esta edición y publicada por sus mismos autores, junto con un",\n',
             '  "repositorio público con el código y las bases de datos que reproducen todos",\n',
             '  "los ejemplos. Se trata de un mismo proyecto: las coincidencias entre ambas",\n',
             '  "versiones son esperables y no constituyen una publicación separada. Las",\n',
             '  "direcciones se omiten en esta versión ciega y se entregan por separado al",\n',
             '  "comité editorial.")')),

    c(paste0('\n| Recurso | Enlace |\n',
             '|:--------|:-------|\n',
             '| Sitio web | https://benjov.github.io/Series-Tiempo/ |\n',
             '| Repositorio (código y datos) | https://github.com/benjov/Series-Tiempo |\n'),
      '\n')
  ),

  "01-intro.Rmd" = list(

    c(paste0('El objetivo de este libro es servir de apoyo a las clases de Análisis ',
             'de Series de Tiempo en la Facultad de Economía de la UNAM y de ',
             'Econometría II del Tecnológico de Monterrey, Campus Santa Fe. Por ',
             'esta razón, no pretende'),
      paste0('El objetivo de este libro es servir de apoyo a las clases de análisis ',
             'de series de tiempo y de econometría de nivel licenciatura. Por ',
             'esta razón, no pretende')),

    c(paste0('\nPara cualquier comentario o aclaración escribir a los correos ',
             'benjov@ciencias.unam.mx o omarxalpha@gmail.com.\n'),
      '\n'),

    c(paste0('Los datos empleados en los ejemplos están disponibles en la carpeta ',
             '`BD/` del repositorio del proyecto en GitHub: ',
             '[https://github.com/benjov/Series-Tiempo/tree/main/BD]',
             '(https://github.com/benjov/Series-Tiempo/tree/main/BD).'),
      paste0('Los datos empleados en los ejemplos están disponibles en la carpeta ',
             '`BD/` del material que acompaña al manuscrito.'))
  )
)

# --- Cadenas que NO deben aparecer en el PDF final ---------------------------

prohibidas <- c("benjov", "omarxalpha", "gerardorg", "emilianoprzcls",
                "jaime.vazquez", "github.com", "github.io",
                "Oliva Vázquez", "Vázquez Alamilla", "Alfaro Rivera",
                "Pérez Caullieres", "Ruíz González",
                "UNAM", "Universidad Nacional Autónoma",
                "Tecnológico de Monterrey", "Facultad de Economía",
                "Facultad de Ciencias", "Santa Fe")

# --- Respaldo y restauración -------------------------------------------------

archivos <- names(sustituciones)

# --- Aplicar las sustituciones -----------------------------------------------

aplicar <- function(escribir) {
  for (arch in archivos) {
    txt <- paste(readLines(arch, warn = FALSE), collapse = "\n")
    for (par in sustituciones[[arch]]) {
      if (!grepl(par[1], txt, fixed = TRUE)) {
        stop("No se encontró en ", arch, " el fragmento:\n  ",
             substr(par[1], 1, 90), "...\n",
             "El texto cambió: actualizar R/compilar_ciego.R antes de enviar.")
      }
      txt <- sub(par[1], par[2], txt, fixed = TRUE)
    }
    if (escribir) writeLines(txt, arch)
    message("  ", arch, ": ", length(sustituciones[[arch]]), " sustituciones")
  }
}

message("Aplicando sustituciones:")

if (solo_prueba) {
  aplicar(escribir = FALSE)
  message("\nTodos los fragmentos siguen existiendo. No se compiló nada.")
  quit(status = 0)
}

# --- Compilar ----------------------------------------------------------------
# El ciclo modificar -> compilar -> restaurar va dentro de una función porque
# on.exit() sólo protege el cuerpo de una función: a nivel superior de un
# script se dispara al terminar la expresión en curso y no cubriría nada. Así,
# las fuentes se restauran también si la compilación aborta o si se interrumpe
# el script con Ctrl-C.
#
# --metadata gana sobre el bloque YAML del documento: con author vacío, la
# plantilla de pandoc no emite \author{} ni pdfauthor{}.

compilar_ciego <- function() {

  respaldo <- tempfile("fuentes-")
  dir.create(respaldo)
  stopifnot(all(file.copy(archivos, respaldo, overwrite = TRUE)))

  on.exit({
    ok <- file.copy(file.path(respaldo, archivos), archivos, overwrite = TRUE)
    if (all(ok)) {
      message("Fuentes restauradas.")
    } else {
      warning("NO se pudieron restaurar las fuentes. Copias en: ", respaldo,
              "\nRestaurar a mano o con: git checkout -- ",
              paste(archivos, collapse = " "))
    }
  }, add = TRUE)

  aplicar(escribir = TRUE)

  message("\nCompilando el PDF ciego (esto tarda varios minutos)...")

  formato <- bookdown::pdf_book(
    includes         = rmarkdown::includes(in_header = "preamble.tex"),
    latex_engine     = "xelatex",
    citation_package = "natbib",
    keep_tex         = TRUE,
    pandoc_args      = c("--metadata", "author=")
  )

  bookdown::render_book("index.Rmd", output_format = formato,
                        output_file = salida, output_dir = "docs")
}

compilar_ciego()

# --- Verificación sobre el PDF -----------------------------------------------

pdf <- file.path("docs", salida)
if (!file.exists(pdf)) stop("No se generó ", pdf)

message("\nVerificando el PDF...")
if (nzchar(Sys.which("pdftotext"))) {
  txt_pdf <- paste(system2("pdftotext", c("-layout", shQuote(pdf), "-"),
                           stdout = TRUE), collapse = "\n")
  hallazgos <- prohibidas[vapply(prohibidas,
                                 function(p) grepl(p, txt_pdf, fixed = TRUE),
                                 logical(1))]
  if (length(hallazgos)) {
    stop("El PDF todavía contiene: ", paste(hallazgos, collapse = ", "))
  }
  message("  texto: 0 de ", length(prohibidas), " cadenas identificatorias")
} else {
  warning("pdftotext no está disponible: no se verificó el texto del PDF.")
}

meta <- system2("strings", shQuote(pdf), stdout = TRUE)
meta <- grep("Author|Creator|Title", meta, value = TRUE)
if (any(grepl(paste(prohibidas, collapse = "|"), meta))) {
  stop("Los metadatos del PDF todavía identifican a los autores:\n",
       paste(meta, collapse = "\n"))
}
message("  metadatos: sin autor")

message("\nListo: ", pdf)
message("Revisar a mano la portada y la sección \"Sobre esta edición\" ",
        "antes de enviar.")
