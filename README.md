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
5. **Vectores Autorregresivos** — Causalidad de Granger, VAR, impulso-respuesta, VAR estructural
6. **Cointegración y ARDL** — Engle-Granger, Johansen, VEC, modelos ARDL
7. **Estado-Espacio y Filtro de Kalman** — Filtro, suavizador, máxima verosimilitud, brecha del producto
8. **Modelos de Volatilidad** — ARCH, GARCH univariados y multivariados, VaR
9. **Datos Panel** — Efectos fijos/aleatorios, diferencias en diferencias, Panel VAR, cointegración en panel
10. **Modelos No Lineales** — TAR, STAR, Markov-switching

**Apéndice A** — El modelo QPM del FMI en forma estado-espacio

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

### Publicación del sitio

El sitio se sirve con GitHub Pages desde la rama `main`, carpeta `docs/`, de modo que **el HTML compilado está versionado** y se actualiza con un commit. Conviene que las fuentes y el sitio viajen en el mismo commit, para que la página publicada siempre corresponda al código que la generó.

1. **Compilar un solo formato.** `bookdown::render_book("index.Rmd")`, con el botón *Build* de RStudio (eligiendo `bookdown::gitbook` en el desplegable) o desde la terminal. En una sesión no interactiva, además, no aparecen las pausas `Hit <Return> to see next plot`. Si cambiaron los datos, purgar antes `_bookdown_files/*_cache`: los chunks con `cache = TRUE` dependen de sus datos mediante `cache.extra`, pero sólo una compilación sin caché garantiza que nada quedó atrasado.

2. **Revisar el tamaño del diff.** Es la mejor alarma disponible y no la sustituye ningún script:

   ```sh
   git diff --stat docs/
   ```

   Si cambian miles de líneas cuando se esperaban unas cuantas, algo se salió de control: otro formato de salida, otra versión de pandoc, o figuras regeneradas de más.

3. **Pasar el verificador**, que revisa lo que no rompe la compilación y por eso pasa inadvertido — referencias `(??)`, dependencias externas sin versión fija, figuras faltantes o huérfanas, restos de otro formato HTML, el PDF colado al repositorio, rótulos en inglés:

   ```sh
   Rscript R/verificar_sitio.R
   ```

4. **Commitear fuentes y `docs/` juntos**, y `git push`. Pages republica en aproximadamente un minuto.

5. **Verificar en línea:** que las páginas respondan, que las fórmulas se vean —no `[Math Processing Error]`—, que carguen las figuras y que `Notas-Series-Tiempo.pdf` siga devolviendo 404, porque ese archivo no se publica.

Una advertencia que vale para todo el proyecto: **ninguna dependencia del sitio debe apuntar a una versión `latest`**. En julio de 2026 todas las fórmulas del sitio dejaron de mostrarse sin que nadie hubiera tocado el libro: el cargador de MathJax que inserta la plantilla de gitbook resolvía la versión en tiempo de ejecución y empezó a pedir una rama 4.x incompatible. La versión quedó fija en `_output.yml` y el punto 3 del verificador lo comprueba en cada compilación.

### Requisitos

- **Paquetes de R**: ver la sección *Software: R* del capítulo de Introducción (`install.packages(...)` con la lista completa).
- **PDF**: XeLaTeX vía TinyTeX. Se requieren los paquetes LaTeX `fvextra`, `upquote` y `lineno` (quiebre de líneas largas en bloques de código). Si TinyTeX es de una edición anterior de TeX Live y el espejo por defecto falla, instalarlos desde el repositorio histórico congelado, por ejemplo:

  ```sh
  tlmgr --verify-repo=none install fvextra upquote lineno \
    --repository https://ftp.math.utah.edu/pub/tex/historic/systems/texlive/2023/tlnet-final
  ```

### Versiones de los paquetes

`renv.lock` registra R 4.2.3 y la versión exacta de los 236 paquetes con los que se compila el libro, incluidas sus dependencias. El proyecto **no** activa `renv`: el archivo es un registro y no cambia la biblioteca de quien abre el repositorio. Para reproducir el entorno en una biblioteca aparte:

```r
install.packages("renv")
dir.create("~/biblioteca-series", showWarnings = FALSE)
renv::restore(library = "~/biblioteca-series", lockfile = "renv.lock")
.libPaths(c("~/biblioteca-series", .libPaths()))   # sólo en esa sesión
```

Muchas versiones ya no tienen binario y se compilan desde el código fuente, por lo que se necesitan un compilador de C/C++ y de Fortran de la misma arquitectura que R. No es necesario usar `renv` para compilar el libro con paquetes actuales, pero algunos resultados podrían cambiar.

### Reproducibilidad de los datos

- Los datos de los ejemplos están en la carpeta `BD/`.
- Las series del Bitcoin y del Ethereum (capítulo de Volatilidad) están **congeladas** en `BD/BTC_USD.RData` y `BD/ETH_USD.RData` (Yahoo Finance, corte: 2026-07-07 en ambas) para que los resultados del texto sean reproducibles. El chunk `Data_ARCH` incluye, comentado, el código para descargar datos vivos; si se actualiza el snapshot, el chunk de selección GARCH se vuelve a ejecutar solo (`cache.extra`), pero hay que revisar que las conclusiones del texto (orden GARCH óptimo) sigan siendo válidas.
- Las series macroeconómicas (`BD/Base_VAR.xlsx`) llegan a octubre de 2026. Al actualizarlas hay que regenerar `BD/Datos_Ad.RData`, que es la base desestacionalizada que consumen los capítulos 4 a 7: la escribe el propio capítulo 3 al compilar. Los textos de los capítulos 2 a 7 toman el tamaño de muestra, la fecha final, el número de rezagos y el horizonte de pronóstico **de los datos**, así que no requieren edición manual; lo que sí hay que revisar son las conclusiones cualitativas (por ejemplo, si una prueba pasa de rechazar a no rechazar).

## Scripts auxiliares (`R/`)

| Script | Para qué sirve |
|:-------|:---------------|
| `R/actualizar_datos_macro.R` | Reconstruye `BD/Base_VAR.xlsx` descargando INPC e IGAE del INEGI, tipo de cambio y CETES del Banco de México e IPI de FRED, y regenera la base desestacionalizada. Valida cada serie contra la anterior antes de escribir y no sobrescribe nada si alguna no reproduce el periodo común. Requiere los tokens gratuitos `INEGI_TOKEN` y `BANXICO_TOKEN` en `~/.Renviron`. |
| `R/actualizar_transporte.R` | Actualiza las bases de los capítulos 2 y 3 (`Base_1_TimeSeries.xlsx`, las dos de transporte y las dos del pronóstico) con datos del INEGI, del Banco de México y de Yahoo Finance (sólo el IPC de la bolsa). Valida cada serie contra la base anterior. Requiere los mismos tokens; acepta un mes final. |
| `R/actualizar_petroleo.R` | Descarga los precios del WTI y del Brent (EIA, vía FRED) y construye `BD/Petroleo.csv`, del capítulo 6. Acepta un mes final, por ejemplo `2026-05`. |
| `R/actualizar_eua.R` | Descarga el PIB real y el desempleo de Estados Unidos (FRED) y construye `BD/EUA_PIB_Desempleo.csv`, del capítulo 5. |
| `R/actualizar_co2.R` | Descarga la concentración de CO2 de Mauna Loa (NOAA) y construye `BD/CO2_MaunaLoa.csv`, del capítulo 4. Acepta un mes final. |
| `R/verificar_sitio.R` | Control previo al commit del sitio: revisa las páginas de `docs/` en busca de referencias `(??)`, enlaces internos rotos, dependencias externas sin versión fija, figuras faltantes o huérfanas, restos de otro formato HTML, el PDF de la editorial versionado y rótulos en inglés. Devuelve estado distinto de cero si algo falla, para encadenarlo (`Rscript R/verificar_sitio.R && git add -A`). |
| `R/revisar_atribucion.R` | Control previo al envío editorial: reporta secciones extensas sin citas, figuras incluidas como archivo, bases de datos sin acreditar, textos declarados como fuente que no se citan en el cuerpo y posibles restos de texto traducido. |
| `R/compilar_ciego.R` | Genera `docs/Series-Tiempo-ciego.pdf`, la versión anónima para revisión por pares: quita nombres, correos, instituciones y direcciones del sitio y del repositorio, compila con los metadatos de autor vacíos, restaura las fuentes y verifica sobre el PDF que no quede ningún rastro. Con `--solo-sustituciones` sólo comprueba que los fragmentos de texto que reemplaza sigan existiendo, sin compilar. |

`Diagnostico.R` reúne las pruebas de diagnóstico que se aplican desde el capítulo 3, `Caminata.R` simula la caminata aleatoria del mismo capítulo y `lag_opt_GARCH.R` compara órdenes GARCH en el capítulo 8. Las funciones `arroots.R`, `maroots.R` y `plot.armaroots.R` de la raíz del repositorio están tomadas del código publicado por Rob J. Hyndman y conservan la atribución en su encabezado. `HP_tail.R` implementa el filtro Hodrick-Prescott con corrección de fin de muestra del capítulo 3 y está basado en el código propuesto por Luis Gerardo Ruíz González.

### Versión ciega para revisión por pares

```bash
Rscript R/compilar_ciego.R
```

El script **modifica temporalmente** `index.Rmd` y `01-intro.Rmd` --los dos únicos archivos con datos de autoría-- y los restaura siempre, incluso si la compilación falla o se interrumpe. Si alguno de esos textos se edita, el script se detiene antes de compilar en lugar de generar un PDF que todavía identifique a los autores; en ese caso hay que actualizar la lista de sustituciones. Lo que el script **no** puede anonimizar y conviene revisar a mano antes de enviar: la bibliografía, si llegara a citar trabajos de los propios autores.

## Autores

- Benjamín Oliva Vázquez — benjov@ciencias.unam.mx
- Jaime Vázquez Alamilla — jaime.vazquez@ciencias.unam.mx
- Omar Alfaro Rivera — omarxalpha@gmail.com
- Marcos Emiliano Pérez Caullieres — emilianoprzcls@gmail.com
- Luis Gerardo Ruíz González — gerardorg2203@gmail.com

Para comentarios o correcciones escribir a benjov@ciencias.unam.mx.

## Derechos

© 2026, los autores. Todos los derechos reservados. Este repositorio se publica para consulta y para que los ejemplos puedan reproducirse; la obra está en preparación editorial, de modo que cualquier otro uso —redistribución, obras derivadas o uso comercial— requiere autorización previa. Escribir a benjov@ciencias.unam.mx.
