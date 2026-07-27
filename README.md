# Análisis de Series de Tiempo
## Teoría y aplicaciones en R con datos de la economía mexicana

Libro de texto para los cursos **Análisis de Series de Tiempo** (Facultad de Economía, UNAM) y **Econometría II** (Tecnológico de Monterrey), orientado a estudiantes de licenciatura con conocimientos previos de econometría y probabilidad. Cada tema se desarrolla con su fundamento formal, una aplicación en R con datos de la economía mexicana y ejercicios teóricos y computacionales al final del capítulo.

## Recursos

| Recurso | Enlace |
|:--------|:-------|
| Sitio web | https://benjov.github.io/Series-Tiempo/ |
| Repositorio (código y datos) | https://github.com/benjov/Series-Tiempo |

## Contenido

1. **Introducción** — Objetivos, estructura, prerrequisitos y convenciones notacionales
2. **Ecuaciones en Diferencia** — Operador de rezagos, estabilidad, procesos deterministas y estocásticos
3. **Procesos Estacionarios y Modelos Univariados** — AR, MA, ARMA, ARIMA, ARIMAX, desestacionalización, filtro HP
4. **Procesos No Estacionarios** — Raíz unitaria, pruebas DF, ADF, PP, KPSS, Zivot-Andrews
5. **Modelos Multivariados** — VAR, causalidad de Granger, cointegración, VEC, ARDL, filtro Kalman
6. **Modelos de Volatilidad** — ARCH, GARCH univariados y multivariados, VaR
7. **Datos Panel y Modelos No Lineales** — Efectos fijos/aleatorios, Panel VAR, TAR, STAR, Markov-switching

Todos los ejemplos se implementan en **R**. El código y los datos están disponibles en este repositorio.

## Compilación

Desde R o RStudio:

```r
bookdown::render_book("index.Rmd")                          # HTML (gitbook) → docs/
bookdown::render_book("index.Rmd", "bookdown::pdf_book")   # PDF → docs/Notas-Series-Tiempo.pdf
```

Sin segundo argumento se usa el primer formato de `_output.yml` (`gitbook`), que es el del sitio publicado. Conviene compilar siempre un formato a la vez y no *todos los formatos*, para no sobrescribir `docs/` con una salida distinta de la que se publica.

El repositorio publica **el sitio web**: las fuentes, las bases de datos y los scripts permiten reproducir tanto el HTML como el PDF, pero el archivo `docs/Notas-Series-Tiempo.pdf` no se versiona (está en `.gitignore`) porque es el material que se envía a la editorial. Quien clone el repositorio lo obtiene compilando la segunda línea del bloque anterior.

Desde la terminal, `Rscript` necesita saber dónde está pandoc (en macOS, el que trae RStudio):

```sh
# En las versiones recientes de RStudio el binario está en un subdirectorio por
# arquitectura: aarch64 (Apple Silicon) o x86_64 (Intel).
export RSTUDIO_PANDOC=/Applications/RStudio.app/Contents/Resources/app/quarto/bin/tools/aarch64
Rscript -e 'bookdown::render_book("index.Rmd", "bookdown::gitbook")'
```

### Requisitos

- **Paquetes de R**: ver la sección *Software: R* del capítulo de Introducción (`install.packages(...)` con la lista completa).
- **PDF**: XeLaTeX vía TinyTeX. Se requieren los paquetes LaTeX `fvextra`, `upquote` y `lineno` (quiebre de líneas largas en bloques de código). Si TinyTeX es de una edición anterior de TeX Live y el espejo por defecto falla, instalarlos desde el repositorio histórico congelado, por ejemplo:

  ```sh
  tlmgr --verify-repo=none install fvextra upquote lineno \
    --repository https://ftp.math.utah.edu/pub/tex/historic/systems/texlive/2023/tlnet-final
  ```

### Reproducibilidad de los datos

- Los datos de los ejemplos están en la carpeta `BD/`.
- Las series del Bitcoin y del Ethereum (capítulo de Volatilidad) están **congeladas** en `BD/BTC_USD.RData` y `BD/ETH_USD.RData` (Yahoo Finance, corte: 2026-07-07 en ambas) para que los resultados del texto sean reproducibles. El chunk `Data_ARCH` incluye, comentado, el código para descargar datos vivos; si se actualiza el snapshot hay que **purgar el caché de knitr** del chunk de selección GARCH (`_bookdown_files/*_cache/*/criterios*`), porque `cache=TRUE` no se invalida al cambiar los datos, y revisar que las conclusiones del texto (orden GARCH óptimo) sigan siendo válidas.
- Las series macroeconómicas (`BD/Base_VAR.xlsx`) llegan a mayo de 2026. Al actualizarlas hay que regenerar `BD/Datos_Ad.RData`, que es la base desestacionalizada que consumen los capítulos 4 y 5: la escribe el propio capítulo 3 al compilar. Los textos de los capítulos 2 a 5 toman el tamaño de muestra, la fecha final, el número de rezagos y el horizonte de pronóstico **de los datos**, así que no requieren edición manual; lo que sí hay que revisar son las conclusiones cualitativas (por ejemplo, si una prueba pasa de rechazar a no rechazar).

## Scripts auxiliares (`R/`)

| Script | Para qué sirve |
|:-------|:---------------|
| `R/actualizar_datos_macro.R` | Reconstruye `BD/Base_VAR.xlsx` descargando INPC e IGAE del INEGI, tipo de cambio y CETES del Banco de México e IPI de FRED, y regenera la base desestacionalizada. Valida cada serie contra la anterior antes de escribir y no sobrescribe nada si alguna no reproduce el periodo común. Requiere los tokens gratuitos `INEGI_TOKEN` y `BANXICO_TOKEN` en `~/.Renviron`. |
| `R/revisar_atribucion.R` | Control previo al envío editorial: reporta secciones extensas sin citas, figuras incluidas como archivo, bases de datos sin acreditar, textos declarados como fuente que no se citan en el cuerpo y posibles restos de texto traducido. |

Las funciones `arroots.R`, `maroots.R` y `plot.armaroots.R` de la raíz del repositorio están tomadas del código publicado por Rob J. Hyndman y conservan la atribución en su encabezado.

## Autores

- Benjamín Oliva Vázquez — benjov@ciencias.unam.mx
- Jaime Vázquez Alamilla — jaime.vazquez@ciencias.unam.mx
- Omar Alfaro Rivera — omarxalpha@gmail.com
- Marcos Emiliano Pérez Caullieres — emilianoprzcls@gmail.com
- Luis Gerardo Ruíz González — gerardorg2203@gmail.com

Para comentarios o correcciones escribir a benjov@ciencias.unam.mx.

## Derechos

© 2026, los autores. Todos los derechos reservados. Este repositorio se publica para consulta y para que los ejemplos puedan reproducirse; la obra está en preparación editorial, de modo que cualquier otro uso —redistribución, obras derivadas o uso comercial— requiere autorización previa. Escribir a benjov@ciencias.unam.mx.
