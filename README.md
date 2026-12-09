# ¿Qué explica el salario de un jugador de la NBA?

Implementación en R de modelos de regresión para explicar y predecir los salarios de la NBA en la temporada 2022-23.

**Autores:** María Fernanda Hernández Sosol y José Antonio Sánchez Mendieta · Estadística Avanzada, grupo 6AM1

## Contenido

| Archivo | Descripción |
|---|---|
| `proyecto_nba_modelos.R` | Código completo en R, comentado por secciones. **Es el archivo que se ejecuta** |
| `data/` | Dataset `nba_2022-23_all_stats_with_salary.csv` ([fuente: Kaggle](https://www.kaggle.com/datasets/jamiewelsh2/nba-player-salaries-2022-23-season)): 467 jugadores y 51 variables |
| `proyecto_nba_modelos.ipynb` | El mismo código como notebook, ya ejecutado, para consultar resultados sin correr nada |
| `docs/` | Documentación y presentación del proyecto en PDF |

## Requisitos

- R 4.0 o superior.
- Una terminal: *Símbolo del sistema* o *PowerShell* en Windows, *Terminal* en macOS o Linux.
- Conexión a internet solo la primera vez, para instalar dos paquetes.

## Instalación

### Paso 1. Instalar R

| Sistema | Cómo instalarlo |
|---|---|
| Windows | Descarga el instalador en [cran.r-project.org/bin/windows/base](https://cran.r-project.org/bin/windows/base/) y ejecútalo con las opciones por defecto |
| macOS | Descarga el `.pkg` para tu procesador en [cran.r-project.org/bin/macosx](https://cran.r-project.org/bin/macosx/) e instálalo |
| Linux (Ubuntu/Debian) | `sudo apt install r-base r-base-dev` |

Si R ya está instalado, pasa al paso 2.

### Paso 2. Comprobar que la terminal reconoce R

Abre una terminal y escribe:

```bash
Rscript --version
```

Debe aparecer algo como `Rscript (R) version 4.x.x`.

**En Windows**, si aparece *"Rscript no se reconoce como un comando"*, usa la ruta completa de R en todos los comandos de este README (cambia `4.4.1` por tu versión):

- Símbolo del sistema: `"C:\Program Files\R\R-4.4.1\bin\Rscript.exe" --version`
- PowerShell: `& "C:\Program Files\R\R-4.4.1\bin\Rscript.exe" --version`

### Paso 3. Descargar el repositorio

Elige una opción:

- **Sin git:** abre [github.com/mariferhs/nba-salarios-2022-23](https://github.com/mariferhs/nba-salarios-2022-23), da clic en el botón verde **Code** que está arriba de la lista de archivos y elige **Download ZIP**. Descomprime el archivo descargado: se crea la carpeta `nba-salarios-2022-23-main`.
- **Con git:**

  ```bash
  git clone https://github.com/mariferhs/nba-salarios-2022-23.git
  ```

El dataset ya viene dentro de la carpeta `data/`; no hay que descargarlo aparte.

### Paso 4. Entrar a la carpeta del repositorio

En la terminal, muévete a la carpeta que descargaste. Por ejemplo, si quedó en *Descargas*:

```bash
cd Descargas/nba-salarios-2022-23-main     # si lo descargaste como ZIP
cd nba-salarios-2022-23                    # si lo clonaste con git
```

Para comprobar que estás en el lugar correcto, lista los archivos (`dir` en Windows, `ls` en macOS y Linux): debes ver `proyecto_nba_modelos.R` y la carpeta `data`.

### Paso 5. Instalar los paquetes de R

Desde esa misma carpeta, ejecuta (funciona igual en Windows, macOS y Linux):

```bash
Rscript -e "install.packages(c('glmnet', 'leaps'), repos = 'https://cloud.r-project.org')"
```

Solo se hace una vez. Los demás paquetes que usa el código (`splines` y `boot`) ya vienen con R. Si omites este paso, el script instala los paquetes que falten al ejecutarse.

## Uso

### Ejecutar el código

Desde la carpeta del repositorio (paso 4 de la instalación):

```bash
Rscript proyecto_nba_modelos.R
```

La ejecución completa tarda entre 30 y 60 segundos.

La ejecución terminó bien si las últimas líneas de la salida son:

```
[1] 34
[1]  2.78 10.52
```

Es decir, la edad con el salario predicho más alto y el rango del salario predicho en millones de dólares.

### Consultar los resultados en el notebook (sin ejecutar)

`proyecto_nba_modelos.ipynb` contiene el mismo código ya ejecutado, con todas sus tablas y gráficas. Para leerlo:

- **En GitHub:** da clic en `proyecto_nba_modelos.ipynb` en la lista de archivos del repositorio; GitHub lo muestra completo en el navegador. Si la vista no carga, ábrelo en [nbviewer](https://nbviewer.org/github/mariferhs/nba-salarios-2022-23/blob/main/proyecto_nba_modelos.ipynb).
- **En computadora:** ábrelo con Jupyter (`jupyter notebook proyecto_nba_modelos.ipynb`) o con VS Code (extensión *Jupyter*). Para leerlo no hace falta ejecutarlo; para volver a ejecutarlo se necesita el kernel de R (`IRkernel`).

### Importante: ejecutar desde la carpeta del repositorio

El código lee los datos con la ruta relativa `data/nba_2022-23_all_stats_with_salary.csv`, así que la terminal debe estar dentro de la carpeta del repositorio al ejecutar `Rscript`. Si los datos están en otro lugar, cambia la variable `ruta` al inicio de la sección 0 del código.

### Problemas comunes

| Mensaje | Causa | Solución |
|---|---|---|
| `cannot open file 'data/nba_2022-23_all_stats_with_salary.csv'` | La terminal no está en la carpeta del repositorio | Haz `cd` a la carpeta (paso 4) y vuelve a ejecutar |
| `Rscript no se reconoce como un comando` (Windows) | R no está en el `PATH` | Usa la ruta completa de `Rscript.exe` (paso 2) |
| `there is no package called 'glmnet'` (o `leaps`) | Faltan paquetes y no hubo internet | Conéctate y repite el paso 5 de la instalación |
| Error al compilar `glmnet` (Linux) | Faltan herramientas de compilación | `sudo apt install r-base-dev` y repite el paso 5 |

## Funcionamiento

El código lee `data/nba_2022-23_all_stats_with_salary.csv`, modela `log(Salary)` y se ejecuta en orden de principio a fin.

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
