# ¿Qué explica el salario de un jugador de la NBA?

Implementación en R de modelos de regresión para explicar y predecir los salarios de la NBA en la temporada 2022-23.

**Autores:** María Fernanda Hernández Sosol y José Antonio Sánchez Mendieta · Estadística Avanzada, grupo 6AM1

## Contenido

| Archivo | Descripción |
|---|---|
| `proyecto_nba_modelos.R` | Código completo en R, comentado por secciones |
| `proyecto_nba_modelos.ipynb` | El mismo código como notebook, ya ejecutado |
| `data/` | Dataset `nba_2022-23_all_stats_with_salary.csv` ([fuente: Kaggle](https://www.kaggle.com/datasets/jamiewelsh2/nba-player-salaries-2022-23-season)): 467 jugadores y 51 variables |
| `figuras/` | Gráficas que genera el código |
| `presentacion/` | Presentación del proyecto en PDF |

## Instalación

1. Instala [R](https://cran.r-project.org/) 4.0 o superior.
2. Descarga este repositorio (*Code › Download ZIP*) o clónalo con `git clone`. El dataset ya viene en `data/`.
3. Instala los paquetes (el código también los instala si faltan):

   ```r
   install.packages(c("glmnet", "leaps"))
   ```

## Uso

- **Terminal:** `Rscript proyecto_nba_modelos.R`. Los resultados se imprimen en la consola y las gráficas se guardan en `Rplots.pdf`.
- **RStudio:** abre `proyecto_nba_modelos.R`, fija el directorio de trabajo en la carpeta del repositorio y ejecuta con *Source*.
- **Jupyter o Google Colab:** abre `proyecto_nba_modelos.ipynb` con el kernel de R y ejecuta todas las celdas. En Colab, crea la carpeta `data` en el panel de archivos y sube ahí el CSV.

El código lee los datos de `data/nba_2022-23_all_stats_with_salary.csv`; si los mueves, cambia la variable `ruta` al inicio de la sección 0.

## Funcionamiento

La variable respuesta es `log(Salary)`. Las secciones se ejecutan en orden, porque cada una usa los objetos de las anteriores:

| Sección | Qué hace |
|---|---|
| 0. Preparación de los datos | Deja 405 jugadores con 10 o más partidos, simplifica posiciones híbridas, pone en 0 los porcentajes sin intentos, quita variables redundantes y crea `logSal` |
| 1. Exploración | Distribución del salario y correlaciones con `log(Salary)` |
| 1b. Componentes principales | PCA con matriz de correlación, cargas y relación con el salario |
| 2. Regresión | Regresión simple y múltiple, posición como variables dummy (prueba F) e interacción puntos × edad |
| 3. Varianza de los residuos | Residuos en dólares contra logaritmo; mínimos cuadrados ponderados como alternativa |
| 4. Edad no lineal | Grado del polinomio en la edad por validación cruzada; spline cúbico |
| 5 y 5b. Selección de variables | Selección hacia adelante y atrás, y mejor subconjunto con BIC, Cp, R² ajustado y validación cruzada |
| 5c. Validación cruzada | Compara fórmulas candidatas con LOO y 10 particiones |
| 6. Regularización | Ridge, Lasso y Lasso adaptativo con partición 50/50 entrenamiento/prueba |
| 6b y 7. Comparación | Repite la selección solo con entrenamiento (sin fuga de información) y compara el error de prueba de todos los modelos |
| 8. Modelo final | `lm(logSal ~ poly(Age, 3) + MP + USG. + BLK)`: coeficientes, diagnóstico y efecto de la edad |

Las semillas (`set.seed(1)` y `set.seed(17)`) hacen que cada ejecución dé los mismos resultados.
