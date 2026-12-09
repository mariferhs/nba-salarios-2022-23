# ¿Qué explica el salario de un jugador de la NBA?

Implementación en R de modelos de regresión para explicar y predecir los salarios de la NBA en la temporada 2022-23.

**Autores:** María Fernanda Hernández Sosol y José Antonio Sánchez Mendieta · Estadística Avanzada, grupo 6AM1

## Contenido

| Archivo | Descripción |
|---|---|
| `proyecto_nba_modelos.ipynb` | Notebook de Jupyter con todo el código en R, explicado por secciones y ya ejecutado (incluye tablas y gráficas) |
| `proyecto_nba_modelos.R` | El mismo código como script de R, para ejecutarlo en RStudio |
| `data/` | Dataset `nba_2022-23_all_stats_with_salary.csv` ([fuente: Kaggle](https://www.kaggle.com/datasets/jamiewelsh2/nba-player-salaries-2022-23-season)): 467 jugadores y 51 variables |
| `docs/` | Documentación y presentación del proyecto en PDF |

Hay dos formas de revisar el proyecto. La principal es el **notebook** (opción 1). La opción 2 ejecuta el mismo código en **RStudio**. Las dos dan exactamente los mismos resultados.

## Opción 1 (principal): notebook `proyecto_nba_modelos.ipynb`

### 1A. Ver el notebook sin instalar nada

El notebook ya está ejecutado: el código, las explicaciones, las tablas y las gráficas se ven sin correr nada.

- Abre [github.com/mariferhs/nba-salarios-2022-23](https://github.com/mariferhs/nba-salarios-2022-23) y da clic en `proyecto_nba_modelos.ipynb`. GitHub lo muestra completo en el navegador.
- Si la vista de GitHub no carga, ábrelo en [nbviewer](https://nbviewer.org/github/mariferhs/nba-salarios-2022-23/blob/main/proyecto_nba_modelos.ipynb).

### 1B. Ejecutar el notebook en tu computadora

Para volver a ejecutarlo se necesitan R, Jupyter y el kernel de R para Jupyter (IRkernel).

**Paso 1. Instalar R.**

| Sistema | Cómo instalarlo |
|---|---|
| Windows | Descarga el instalador en [cran.r-project.org/bin/windows/base](https://cran.r-project.org/bin/windows/base/) y ejecútalo con las opciones por defecto |
| macOS | Descarga el `.pkg` para tu procesador en [cran.r-project.org/bin/macosx](https://cran.r-project.org/bin/macosx/) e instálalo |
| Linux (Ubuntu/Debian) | `sudo apt install r-base r-base-dev` |

**Paso 2. Instalar Jupyter.** Si tienes [Anaconda](https://www.anaconda.com/download), ya viene incluido. Si no, con Python instalado, ejecuta en una terminal:

```bash
pip install notebook
```

**Paso 3. Instalar los paquetes de R y conectar R con Jupyter.** En una terminal (*Terminal* en macOS y Linux, *Anaconda Prompt* o *Símbolo del sistema* en Windows), ejecuta una sola vez:

```bash
Rscript -e "install.packages(c('IRkernel', 'glmnet', 'leaps'), repos = 'https://cloud.r-project.org'); IRkernel::installspec()"
```

Este comando instala los paquetes que usa el código (`glmnet` y `leaps`) y registra R como lenguaje disponible en Jupyter. Si usas Anaconda, ejecútalo en la misma terminal donde está activo Anaconda (la línea empieza con `(base)`).

**Paso 4. Descargar el repositorio.** Elige una opción:

- **Sin git:** en [github.com/mariferhs/nba-salarios-2022-23](https://github.com/mariferhs/nba-salarios-2022-23) da clic en el botón verde **Code** y elige **Download ZIP**. Descomprímelo: se crea la carpeta `nba-salarios-2022-23-main`.
- **Con git:**

  ```bash
  git clone https://github.com/mariferhs/nba-salarios-2022-23.git
  ```

El dataset ya viene en la carpeta `data/`.

**Paso 5. Abrir el notebook.** En la terminal, entra a la carpeta del repositorio y abre Jupyter:

```bash
cd nba-salarios-2022-23
jupyter notebook proyecto_nba_modelos.ipynb
```

Si lo descargaste como ZIP, la carpeta se llama `nba-salarios-2022-23-main`: usa `cd nba-salarios-2022-23-main` en la primera línea.

Se abre el notebook en el navegador.

**Paso 6. Ejecutar todo.**

1. Verifica que el kernel sea **R** (arriba a la derecha). Si no, cámbialo en *Kernel › Change Kernel › R*.
2. Ejecuta todas las celdas: *Run › Run All Cells* (o *Kernel › Restart Kernel and Run All Cells*).
3. La ejecución tarda entre 30 y 60 segundos. Cada resultado y gráfica aparece debajo de su celda. La última celda de código debe mostrar `[1] 34` y `[1]  2.78 10.52`: la edad con el salario predicho más alto y el rango del salario predicho en millones de dólares.

## Opción 2: ejecutar el script en RStudio

### Instalación

1. **Instala R** (ver la tabla del paso 1 de la opción 1B).
2. **Instala RStudio Desktop** (gratuito) desde [posit.co/download/rstudio-desktop](https://posit.co/download/rstudio-desktop/).
3. **Descarga el repositorio** (ver el paso 4 de la opción 1B).
4. **Instala los paquetes.** Abre RStudio y, en la pestaña **Console** del panel de abajo a la izquierda, escribe y presiona Enter:

   ```r
   install.packages(c("glmnet", "leaps"))
   ```

   Escríbelo en la pestaña **Console**, donde la línea empieza con `>`, y **no** en la pestaña *Terminal*. Solo se hace una vez.

### Uso

1. **Abre el código.** En RStudio, ve a *File › Open File...*, entra a la carpeta del repositorio y abre `proyecto_nba_modelos.R`.
2. **Fija el directorio de trabajo** en la carpeta del repositorio: *Session › Set Working Directory › To Source File Location*. Sin este paso el código no encuentra la carpeta `data/`.
3. **Ejecuta todo con Source with Echo:** `Cmd + Shift + Enter` en macOS o `Ctrl + Shift + Enter` en Windows y Linux.
4. **Revisa los resultados:** las tablas aparecen en la consola y las gráficas en el panel **Plots** (abajo a la derecha; usa sus flechas para recorrerlas). Al final de la consola deben aparecer `[1] 34` y `[1]  2.78 10.52`.

## Problemas comunes

| Mensaje o situación | Solución |
|---|---|
| `cannot open file 'data/nba_2022-23_all_stats_with_salary.csv'` | **Notebook:** abre Jupyter desde la carpeta del repositorio (paso 5). **RStudio:** haz *Session › Set Working Directory › To Source File Location* |
| `there is no package called 'glmnet'` (o `leaps`) | Instala los paquetes: paso 3 de la opción 1B o paso 4 de la instalación de la opción 2 |
| En Jupyter no aparece el kernel **R** | Repite el paso 3 de la opción 1B en la misma terminal desde la que abres Jupyter |
| `syntax error` o `no matches found` al escribir `install.packages(...)` | Se escribió en una terminal y no en la consola de R: usa la pestaña **Console** de RStudio o el comando `Rscript -e` del paso 3 |
| En RStudio el código corre pero no aparecen tablas | Ejecuta con **Source with Echo** (`Cmd/Ctrl + Shift + Enter`) en lugar de *Source* |

## Funcionamiento

El código lee `data/nba_2022-23_all_stats_with_salary.csv`, modela `log(Salary)` y se ejecuta en orden de principio a fin. En el notebook cada sección tiene un texto que explica qué se hace y por qué.

| Sección | Qué hace |
|---|---|
| 0. Preparación | Limpia los datos: 405 jugadores con 10 o más partidos y 42 variables |
| 1 y 1b. Exploración y PCA | Revisa la distribución del salario y qué variables repiten información |
| 2 y 3. Regresión | Regresión simple y múltiple, variables dummy, interacción y revisión de supuestos |
| 4. Edad | Modela el efecto de la edad con polinomios y splines |
| 5. Selección de variables | Elige las variables con mejor subconjunto, BIC, Cp y validación cruzada |
| 6. Regularización | Ajusta Ridge, Lasso y Lasso adaptativo |
| 7. Comparación | Compara el error de prueba de todos los modelos |
| 8. Modelo final | Interpreta el mejor modelo y revisa su diagnóstico |

Las semillas (`set.seed`) hacen que cada ejecución dé los mismos resultados.
