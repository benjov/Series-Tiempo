## -----------------------------------------------------------------------------
## Verificación del sitio compilado (control previo al commit)
## -----------------------------------------------------------------------------
##
## Uso:  Rscript R/verificar_sitio.R
##
## Se corre DESPUÉS de bookdown::render_book("index.Rmd") y ANTES de commitear
## docs/. Busca las fallas que **no rompen la compilación** y por eso pasan
## inadvertidas durante sesiones enteras:
##
##   1. Que estén todas las páginas del sitio (10 capítulos, apéndice,
##      presentación, bibliografía y 404).
##   2. Referencias cruzadas rotas: (??) en lugar del número de ecuación.
##   3. Que MathJax apunte a una versión fija. Es el chequeo que más ha costado:
##      la plantilla de gitbook, si no recibe una URL, carga un "latest.js" que
##      resuelve la versión en tiempo de ejecución; el día que MathJax publicó
##      la v4, todas las fórmulas del sitio pasaron a "[Math Processing Error]"
##      sin que nadie hubiera tocado el libro.
##   4. Cualquier otra dependencia externa sin versión fija (misma razón).
##   5. Figuras referenciadas que faltan y figuras presentes que nadie usa.
##   6. Restos del formato bs4_book, que sobrescribe el sitio publicado.
##   7. Que el PDF de la editorial no se haya colado al repositorio.
##   8. Rótulos de figura y cuadro en inglés.
##   9. Salidas que sobreviven a los dos formatos.
##  10. Enlaces internos y del menú que no llevan a ninguna sección.
##
## Devuelve estado de salida distinto de cero si algo falla, para poder
## encadenarlo en la terminal:  Rscript R/verificar_sitio.R && git add -A
## -----------------------------------------------------------------------------

sitio <- "docs"
paginas_esperadas <- 14

fallas <- 0L

msg <- function(...) cat(..., "\n", sep = "")
titulo <- function(x) msg("\n", strrep("=", 78), "\n", x, "\n", strrep("=", 78))

ok <- function(x) msg("  OK      ", x)
falla <- function(x) {
  fallas <<- fallas + 1L
  msg("  FALLA   ", x)
}
detalle <- function(x) msg("          ", x)

if (!dir.exists(sitio)) {
  msg("No existe el directorio '", sitio, "'. ",
      "¿Se corrió desde la raíz del repositorio, después de compilar?")
  quit(status = 2L)
}

paginas <- list.files(sitio, pattern = "[.]html$", full.names = TRUE)
html <- lapply(paginas, function(f) readLines(f, warn = FALSE, encoding = "UTF-8"))
names(html) <- basename(paginas)

# ---- 1. Páginas del sitio ---------------------------------------------------

titulo("1. Páginas del sitio")

if (length(paginas) == paginas_esperadas) {
  ok(paste0(length(paginas), " páginas HTML, como se espera"))
} else {
  falla(paste0(length(paginas), " páginas HTML; se esperaban ", paginas_esperadas))
  detalle(paste(names(html), collapse = ", "))
}

if (file.exists(file.path(sitio, "index.html"))) {
  ok("index.html presente (es la portada que sirve GitHub Pages)")
} else {
  falla("falta index.html: el sitio no tendría portada")
}

# ---- 2. Referencias cruzadas rotas -----------------------------------------

titulo("2. Referencias cruzadas")

roto <- vapply(html, function(x) sum(lengths(gregexpr("(??)", x, fixed = TRUE))
                                     * grepl("(??)", x, fixed = TRUE)), integer(1))
if (sum(roto) == 0L) {
  ok("ninguna referencia (??)")
} else {
  falla(paste0(sum(roto), " referencias (??) en el sitio"))
  for (p in names(roto)[roto > 0]) detalle(paste0(p, ": ", roto[[p]]))
  detalle("Causa habitual: \\begin{equation} pegado al final de un párrafo.")
  detalle("Debe ir en su propia línea, precedido de una línea vacía.")
}

# ---- 3. Versión de MathJax --------------------------------------------------

titulo("3. MathJax con versión fija")

src_de <- function(x) {
  m <- regmatches(x, regexpr('var src = "[^"]*"', x))
  m <- unlist(m)
  if (!length(m)) return(NA_character_)
  sub('^var src = "(.*)"$', "\\1", m[1])
}

srcs <- vapply(html, src_de, character(1))
srcs <- srcs[!is.na(srcs)]

if (!length(srcs)) {
  falla("ninguna página inserta el cargador de MathJax")
} else {
  # La plantilla recurre a su cargador dinámico cuando la variable llega vacía
  # o como "true", que es lo que produce `pandoc --mathjax=URL`.
  malas <- names(srcs)[srcs %in% c("", "true") | grepl("latest", srcs)]
  fijas <- unique(srcs[!(names(srcs) %in% malas)])

  if (length(malas)) {
    falla(paste0(length(malas), " de ", length(srcs),
                 " páginas cargan MathJax sin versión fija"))
    detalle(paste0("Páginas: ", paste(malas, collapse = ", ")))
    detalle("La clave 'mathjax:' de _output.yml NO corrige esto: rmarkdown la")
    detalle("traduce a 'pandoc --mathjax=URL' y pandoc fija la variable de")
    detalle("plantilla $mathjax$ en \"true\", descartando la URL. Hay que usar:")
    detalle('pandoc_args: ["--variable", "mathjax=<url con versión>"]')
  } else if (length(fijas) > 1L) {
    falla("las páginas cargan versiones distintas de MathJax")
    for (u in fijas) detalle(u)
  } else {
    ok(paste0("las ", length(srcs), " páginas cargan ", fijas))
  }
}

# ---- 4. Otras dependencias externas sin versión fija -----------------------

titulo("4. Dependencias externas con versión fija")

# Se excluye la línea del propio cargador de la plantilla: ahí el "latest.js"
# es la rama que ya no se toma (lo comprueba el punto 3).
urls_latest <- unique(unlist(lapply(html, function(x) {
  x <- x[!grepl('src === "" || src === "true"', x, fixed = TRUE)]
  unlist(regmatches(x, gregexpr("https?://[^\"' ]*latest[^\"' ]*", x)))
})))

if (!length(urls_latest)) {
  ok("ninguna dependencia externa apunta a 'latest'")
} else {
  falla("hay dependencias externas sin versión fija")
  for (u in urls_latest) detalle(u)
  detalle("Un recurso 'latest' puede romperse solo cuando su autor publica una")
  detalle("versión mayor, aunque el HTML no se haya tocado.")
}

# ---- 5. Figuras -------------------------------------------------------------

titulo("5. Figuras")

dir_fig <- file.path(sitio, "Notas-Series-Tiempo_files", "figure-html")

referidas <- unique(unlist(lapply(html, function(x) {
  m <- unlist(regmatches(x, gregexpr('(src|href)="[^"]*figure-html/[^"]*"', x)))
  basename(sub('"$', "", sub('^(src|href)="', "", m)))
})))
presentes <- if (dir.exists(dir_fig)) list.files(dir_fig) else character(0)

faltan <- setdiff(referidas, presentes)
huerfanas <- setdiff(presentes, referidas)

if (!length(faltan)) {
  ok(paste0("las ", length(referidas), " figuras referenciadas están presentes"))
} else {
  falla(paste0(length(faltan), " figuras referenciadas no existen (saldrían rotas)"))
  for (f in head(faltan, 15L)) detalle(f)
  if (length(faltan) > 15L) detalle(paste0("… y ", length(faltan) - 15L, " más"))
}

if (!length(huerfanas)) {
  ok("ninguna figura huérfana")
} else {
  falla(paste0(length(huerfanas), " figuras que ninguna página usa (sobras de",
               " compilaciones anteriores; conviene borrarlas)"))
  for (f in head(huerfanas, 15L)) detalle(f)
  if (length(huerfanas) > 15L) detalle(paste0("… y ", length(huerfanas) - 15L, " más"))
}

# ---- 6. Restos de bs4_book --------------------------------------------------

titulo("6. Formato único (gitbook)")

restos <- c(file.path(sitio, "search.json"),
            list.files(file.path(sitio, "libs"), full.names = TRUE,
                       pattern = "^(bs4_book|bootstrap|bs3compat)-"))
restos <- restos[file.exists(restos)]

if (!length(restos)) {
  ok("sin restos de bs4_book en docs/")
} else {
  falla("hay restos de bs4_book: se compiló más de un formato HTML")
  for (f in restos) detalle(f)
  detalle("El sitio se publica con gitbook. Compilar un formato a la vez.")
}

# Sólo cuenta como declaración lo que abre bloque en la primera columna; el
# archivo menciona bs4_book en un comentario que explica por qué no se usa.
salida <- readLines("_output.yml", warn = FALSE, encoding = "UTF-8")
if (any(grepl("^bookdown::bs4_book\\s*:", salida))) {
  falla("_output.yml declara bookdown::bs4_book: quitarlo")
} else {
  ok("_output.yml no declara bs4_book")
}

# ---- 7. El PDF de la editorial ---------------------------------------------

titulo("7. PDF")

pdf <- file.path(sitio, "Notas-Series-Tiempo.pdf")
rastreado <- suppressWarnings(
  system2("git", c("ls-files", "--error-unmatch", shQuote(pdf)),
          stdout = FALSE, stderr = FALSE)) == 0L

if (rastreado) {
  falla("el PDF está versionado; es el material que va a la editorial")
  detalle("Sacarlo del índice: git rm --cached docs/Notas-Series-Tiempo.pdf")
} else {
  ok("el PDF no está versionado")
}

enlazan <- names(html)[vapply(html, function(x)
  any(grepl("Notas-Series-Tiempo.pdf", x, fixed = TRUE)), logical(1))]

if (!length(enlazan)) {
  ok("ninguna página ofrece el PDF en descarga")
} else {
  falla("hay páginas que enlazan un PDF que el sitio no publica (daría 404)")
  for (p in enlazan) detalle(p)
  detalle("Revisar 'download: no' en la sección config de _output.yml.")
}

# ---- 8. Idioma de los rótulos ----------------------------------------------

titulo("8. Rótulos en español")

ingles <- unique(unlist(lapply(html, function(x)
  unlist(regmatches(x, gregexpr(">(Figure|Table) [0-9]+", x))))))

if (!length(ingles)) {
  ok("los rótulos de figura y cuadro están en español")
} else {
  falla("hay rótulos en inglés")
  for (r in head(ingles, 10L)) detalle(sub("^>", "", r))
  detalle("Revisar 'language: label:' en _bookdown.yml (preamble.tex sólo")
  detalle("cubre el PDF).")
}

# ---- 9. Salidas de R que emiten HTML crudo ---------------------------------

titulo("9. Salidas que sobreviven a los dos formatos")

# panelvar (y otros paquetes) registran métodos knit_print que devuelven HTML
# codificado a mano con knitr::asis_output(). knitr los prefiere sobre el
# método de texto en CUALQUIER formato: el sitio se ve bien, pero al convertir
# a LaTeX pandoc descarta los <br> y la salida llega al PDF con todos los
# renglones pegados y la tabla deshecha. Sólo se detecta abriendo el PDF, así
# que aquí se vigila la huella que deja en el HTML.
crudo <- names(html)[vapply(html, function(x)
  any(grepl('class="texreg"', x, fixed = TRUE)), logical(1))]

if (!length(crudo)) {
  ok("ninguna salida de R inserta tablas HTML de texreg")
} else {
  falla("hay salidas que emiten HTML crudo: se verán mal en el PDF")
  for (p in crudo) detalle(p)
  detalle("Añadir 'render = print' a las opciones del chunk para que se use el")
  detalle("método de texto, que es idéntico en los dos formatos.")
}

# ---- 10. Enlaces internos ---------------------------------------------------

titulo("10. Enlaces internos y del menú lateral")

# Los enlaces con acentos llegaban como "#introducci%C3%B3n" sin el nombre de
# la página: sólo funcionaban dentro de ella. Lo corrige un bloque de index.Rmd.
anclas <- lapply(html, function(x) {
  m <- unlist(regmatches(x, gregexpr(' id="[^"]+"', x)))
  sub('"$', "", sub('^ id="', "", m))
})
rotos <- character(0)
for (p in setdiff(names(html), "404.html")) {
  h <- unlist(regmatches(html[[p]], gregexpr('href="[^"]+"', html[[p]])))
  h <- unique(sub('"$', "", sub('^href="', "", h)))
  h <- h[grepl("^#.|^[^:/]+[.]html(#.*)?$", h)]
  h <- vapply(h, utils::URLdecode, "", USE.NAMES = FALSE)
  Encoding(h) <- "UTF-8"
  destino <- sub("#.*$", "", h)
  destino[destino == ""] <- p
  ancla <- ifelse(grepl("#", h, fixed = TRUE), sub("^[^#]*#", "", h), "")
  bien <- mapply(function(d, a) d %in% names(anclas) &&
                   (a == "" || a %in% anclas[[d]]), destino, ancla)
  rotos <- c(rotos, paste0(p, " -> ", h[!bien]))[seq_len(length(rotos) + sum(!bien))]
}

if (!length(rotos)) {
  ok("todos los enlaces internos llevan a una sección que existe")
} else {
  falla(paste0(length(rotos), " enlaces internos sin destino"))
  for (r in head(rotos, 10L)) detalle(r)
}

# ---- Resumen ----------------------------------------------------------------

titulo(if (fallas == 0L) "Sin hallazgos: el sitio se puede commitear"
       else paste0(fallas, " hallazgo(s) que revisar antes de commitear"))

if (fallas == 0L) {
  msg("\nFalta un control que ningún script puede hacer por ti: revisar el")
  msg("tamaño del diff.\n")
  msg("    git diff --stat docs/\n")
  msg("Si cambian miles de líneas cuando esperabas unas cuantas, algo se salió")
  msg("de control (otro formato, otra versión de pandoc, figuras regeneradas).")
}

quit(status = if (fallas == 0L) 0L else 1L)
