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

**Entrada:** `data/nba_2022-23_all_stats_with_salary.csv`, con una fila por jugador.
**Variable respuesta:** `log(Salary)`.
**Salida:** tablas en la terminal y gráficas en `Rplots.pdf`.

El script es lineal: las secciones se ejecutan en orden y cada una usa los objetos creados por las anteriores.

```
datos → 0. limpieza → 1–3. exploración y supuestos → 4–5c. forma del modelo y variables
      → 6. regularización → 6b–7. comparación sin fuga → 8. modelo final
```

| Sección | Qué hace | Resultado que muestra |
|---|---|---|
| 0. Preparación de los datos | Deja 405 jugadores con 10 o más partidos, simplifica posiciones híbridas (`PG-SG` → `PG`), pone en 0 los porcentajes sin intentos, quita variables redundantes y crea `logSal = log(Salary)` | Dimensiones y jugadores por posición |
| 1. Exploración | Distribución del salario y correlaciones con `log(Salary)` | Histogramas del salario y de su logaritmo |
| 1b. Componentes principales | PCA con matriz de correlación, cargas de las componentes y su correlación con el salario | Diagrama de sedimentación; CP1 contra `log(Salary)` |
| 2. Regresión | Regresión simple y múltiple, posición como variables dummy (prueba F con `anova`) e interacción puntos × edad | Coeficientes, p-valores y R² |
| 3. Varianza de los residuos | Compara residuos con el salario en dólares y en logaritmo; prueba mínimos cuadrados ponderados | Residuos contra valores ajustados |
| 4. Edad no lineal | Elige el grado del polinomio en la edad con validación cruzada de 10 particiones; ajusta un spline cúbico | Error por grado; curva del spline |
| 5 y 5b. Selección de variables | Selección hacia adelante y atrás, y mejor subconjunto sobre 20 candidatas, con BIC, Cp, R² ajustado y validación cruzada | Criterios y error por número de variables |
| 5c. Validación cruzada | Compara fórmulas candidatas con LOO y con 10 particiones | Tabla de errores; error LOO por grado |
| 6. Regularización | Divide los datos 50/50 en entrenamiento y prueba; ajusta Ridge, Lasso y Lasso adaptativo con λ elegido por validación cruzada | Error de validación y trayectoria de coeficientes de Lasso |
| 7. Comparación | Repite la selección de variables solo con el entrenamiento (sin fuga de información) y compara el error de prueba de todos los modelos | Tabla de MSE y R² de prueba; gráfica de barras |
| 8. Modelo final | Ajusta `lm(logSal ~ poly(Age, 3) + MP + USG. + BLK)` con todos los jugadores | Coeficientes, diagnóstico (`plot`) y efecto de la edad |

Las semillas `set.seed(1)` (partición y pliegues) y `set.seed(17)` (validación cruzada con `cv.glm`) hacen que cada ejecución dé exactamente los mismos resultados.
