############################################################################
## ¿Qué explica el salario de un jugador de la NBA?
## Modelos de regresión aplicados a la temporada 2022-23
##
## Datos: nba_2022-23_all_stats_with_salary.csv (Kaggle, jamiewelsh2)
## Respuesta: log(Salary) · Muestra: 405 jugadores con 10 o más partidos
## Uso: coloca el CSV en la misma carpeta y ejecuta
##      Rscript proyecto_nba_modelos.R   (o source() desde RStudio)
############################################################################


## Paquetes
## Se instalan los paquetes que falten y se cargan las librerías: glmnet
## (Ridge y Lasso), leaps (selección de variables), splines (splines cúbicos)
## y boot (validación cruzada con cv.glm).
pkgs <- c("glmnet", "leaps")
faltan <- pkgs[!pkgs %in% rownames(installed.packages())]
if (length(faltan) > 0) install.packages(faltan, repos = "https://cloud.r-project.org")

library(glmnet)
library(leaps)
library(splines)
library(boot)
if (!interactive()) pdf(NULL)

## ------------------------------------------------------------------------
## 0. Preparación de los datos
## Se dejan solo jugadores y variables que se pueden modelar sin distorsionar
## los resultados:
## - a) Jugadores con menos de 10 partidos: se quitan, porque sus promedios
## por partido son muy inestables.
## - b) Posiciones híbridas (por ejemplo PG-SG): se conserva la primera, para
## tener 5 posiciones con suficientes jugadores cada una.
## - c) Porcentajes sin intentos (por ejemplo 3P% de quien no tiró triples):
## no se pueden calcular y quedan vacíos; se ponen en 0 para no perder a esos
## jugadores.
## - d) Identificadores y variables redundantes: se quitan el nombre, la
## posición original, el equipo y las variables que son suma o producto de
## otras (FG = 2P + 3P, FGA = 2PA + 3PA, TRB = ORB + DRB, WS = OWS + DWS, BPM
## = OBPM + DBPM, Total Minutes = GP × MP), porque repiten información y
## vuelven inestable la regresión.
## Al final se crea la respuesta logSal = log(Salary).
## ------------------------------------------------------------------------
ruta <- "data/nba_2022-23_all_stats_with_salary.csv"
nba <- read.csv(ruta, check.names = FALSE)
dim(nba)

### a) jugadores con 10 o más partidos
nba <- nba[nba$GP >= 10, ]
dim(nba)

### b) posiciones híbridas: se conserva la primera
nba$Pos <- factor(sub("-.*", "", nba$Position))
table(nba$Pos)

### c) porcentajes sin intentos: vacío -> 0
pct <- c("FG%", "3P%", "2P%", "eFG%", "FT%", "TS%", "3PAr", "FTr")
for (v in pct) nba[is.na(nba[, v]), v] <- 0
sum(is.na(nba))

### d) identificadores y variables redundantes fuera; respuesta en logaritmo
fuera <- c("", "Player Name", "Position", "Team",
           "FG", "FGA", "TRB", "WS", "BPM", "Total Minutes")
datos <- nba[, !(names(nba) %in% fuera)]
names(datos) <- make.names(names(datos))            ### "3P%" -> "X3P."
datos$logSal <- log(datos$Salary)
dim(datos)


## ------------------------------------------------------------------------
## 1. Exploración de la variable respuesta
## Se revisa la distribución del salario. Si está muy sesgada (la media muy
## por encima de la mediana), conviene trabajar con su logaritmo. También se
## calculan las correlaciones de cada variable con log(Salary) para ver
## cuáles se relacionan más con el salario.
## ------------------------------------------------------------------------
summary(datos$Salary)

par(mfrow = c(1, 2))
hist(datos$Salary / 1e6, breaks = 30, main = "Salario (millones)", xlab = "")
hist(datos$logSal, breaks = 30, main = "log(Salario)", xlab = "")

### variables más correlacionadas con log(Salario)
num <- datos[, sapply(datos, is.numeric)]
cor_sal <- sort(cor(num)[, "logSal"], decreasing = TRUE)
round(head(cor_sal, 12), 3)


## ------------------------------------------------------------------------
## 1b. Componentes principales
## Muchas estadísticas miden casi lo mismo (quien juega más también anota,
## tira y pierde más balones). El análisis de componentes principales resume
## las 41 estadísticas numéricas en pocas componentes.
## - Primero se muestran las correlaciones entre cinco estadísticas de
## participación.
## - Se compara la matriz de covarianza (princomp) con la de correlación
## (prcomp(scale = TRUE)). Como las variables tienen unidades muy distintas,
## se usa la de correlación; con covarianza domina la variable de mayor
## escala.
## - Las cargas (rotation) dicen qué mide cada componente, y la correlación
## con log(Salary) dice si se relaciona con el salario.
## ------------------------------------------------------------------------
pred.num <- datos[, sapply(datos, is.numeric) & !(names(datos) %in% c("Salary", "logSal"))]
round(cor(pred.num)[c("PTS", "MP", "X2PA", "FTA", "TOV"), c("PTS", "MP", "X2PA", "FTA", "TOV")], 2)

### matriz de covarianza contra matriz de correlación
nba_pca_cov <- princomp(pred.num)
summary(nba_pca_cov)$sdev[1:3]^2 / sum(summary(nba_pca_cov)$sdev^2)
nba_pca <- prcomp(pred.num, scale = TRUE)
summary(nba_pca)$importance[, 1:6]

par(mfrow = c(1, 1))
plot(nba_pca$sdev^2, xlab = "Componente", ylab = "Varianza", type = "l",
     main = "Diagrama de sedimentación (scree)")

### cargas de las dos primeras componentes y relación con el salario
round(sort(nba_pca$rotation[, 1]), 2)             ### CP1: participación en el juego
round(sort(nba_pca$rotation[, 2]), 2)             ### CP2: jugadores interiores contra exteriores
cor(datos$logSal, nba_pca$x[, 1:3])
plot(nba_pca$x[, 1], datos$logSal, xlab = "CP1", ylab = "log(Salario)",
     main = "Primera componente contra log(Salario)")


## ------------------------------------------------------------------------
## 2. Regresión lineal simple y múltiple
## Se construye el modelo paso a paso:
## 1. Regresión simple con los puntos por partido, la estadística más
## intuitiva.
## 2. Regresión múltiple agregando minutos, edad, asistencias y rebotes
## defensivos.
## 3. Variables dummy: la posición entra como 4 indicadores (el pívot, C, es
## la categoría base) y una prueba F (anova) compara el modelo con y sin
## posición.
## 4. Interacción puntos × edad: prueba si el premio por cada punto cambia
## con la edad del jugador.
## ------------------------------------------------------------------------
lm.simple <- lm(logSal ~ PTS, data = datos)
summary(lm.simple)

lm.mult <- lm(logSal ~ PTS + MP + Age + AST + DRB, data = datos)
summary(lm.mult)

### posición como variables dummy y prueba F
lm.dummy <- lm(logSal ~ PTS + MP + Age + Pos, data = datos)
summary(lm.dummy)
anova(lm(logSal ~ PTS + MP + Age, data = datos), lm.dummy)

### interacción puntos x edad
lm.inter <- lm(logSal ~ PTS * Age + MP, data = datos)
summary(lm.inter)


## ------------------------------------------------------------------------
## 3. Varianza de los residuos: salario contra log(salario)
## La regresión supone que la varianza de los residuos es constante. Se
## ajusta el mismo modelo con el salario en dólares y en logaritmo, y se
## grafican los residuos contra los valores ajustados: un embudo indica que
## la varianza crece con el salario.
## Como alternativa se prueba mínimos cuadrados ponderados. Corrige la
## varianza, pero no el sesgo de la distribución ni las predicciones
## negativas, así que se descarta y en adelante se usa log(Salary).
## ------------------------------------------------------------------------
lm.raw <- lm(Salary ~ PTS + MP + Age, data = datos)
lm.log <- lm(logSal ~ PTS + MP + Age, data = datos)

par(mfrow = c(1, 2))
plot(fitted(lm.raw), resid(lm.raw), xlab = "Ajuste", ylab = "Residuos", main = "Salario")
abline(0, 0)
plot(fitted(lm.log), resid(lm.log), xlab = "Ajuste", ylab = "Residuos", main = "log(Salario)")
abline(0, 0)

### alternativa descartada: mínimos cuadrados ponderados
pesos <- 1 / lm(abs(lm.raw$residuals) ~ lm.raw$fitted.values)$fitted.values^2
lm.wls <- lm(Salary ~ PTS + MP + Age, data = datos, weights = pesos)
summary(lm.wls)$r.squared


## ------------------------------------------------------------------------
## 4. Efecto no lineal de la edad: polinomios y splines
## Una recta supone que cada año de edad suma lo mismo al salario. En la NBA
## se espera otra forma: los jóvenes tienen contratos de novato baratos, el
## salario sube en la mejor etapa y baja con los veteranos.
## - Se prueban polinomios en la edad de grado 1 a 6, junto con minutos, % de
## uso y tapones, y el grado se elige con validación cruzada de 10
## particiones (el punto rojo marca el mínimo).
## - Como contraste se ajusta un spline cúbico con nodos en 23, 27 y 31 años.
## ------------------------------------------------------------------------
set.seed(17)
cv.poly <- rep(0, 6)
for (d in 1:6) {
  fit <- glm(logSal ~ poly(Age, d) + MP + USG. + BLK, data = datos)
  cv.poly[d] <- cv.glm(datos, fit, K = 10)$delta[1]
}
round(cv.poly, 4)
par(mfrow = c(1, 1))
plot(cv.poly, type = "b", xlab = "Grado del polinomio en Edad", ylab = "VC 10-fold MSE",
     main = "Error de validación cruzada por grado")
points(which.min(cv.poly), min(cv.poly), col = "red", cex = 2, pch = 20)

### spline cúbico con nodos en 23, 27 y 31 años
fit.bs <- lm(logSal ~ bs(Age, knots = c(23, 27, 31), Boundary.knots = c(19, 42)) + MP + USG. + BLK, data = datos)
summary(fit.bs)

edad.grid <- seq(min(datos$Age), 38)
nuevo <- data.frame(Age = edad.grid, MP = median(datos$MP),
                    USG. = median(datos$USG.), BLK = median(datos$BLK))
pred.bs <- predict(fit.bs, newdata = nuevo, se = TRUE)
plot(datos$Age, datos$logSal, col = "gray", xlab = "Edad", ylab = "log(Salario)",
     main = "Spline cúbico en la edad")
lines(edad.grid, pred.bs$fit, lwd = 2)
lines(edad.grid, pred.bs$fit + 2 * pred.bs$se, lty = 2)
lines(edad.grid, pred.bs$fit - 2 * pred.bs$se, lty = 2)


## ------------------------------------------------------------------------
## 5. Selección de variables: hacia adelante y hacia atrás
## Con unas 45 columnas, probar todas las combinaciones (2^45 modelos) no es
## viable. Se usan la selección hacia adelante (agrega una variable a la vez)
## y la eliminación hacia atrás (quita una a la vez), con BIC, Cp y R²
## ajustado. El número de variables se elige con validación cruzada de 10
## particiones.
## ------------------------------------------------------------------------
datos.sel <- datos[, names(datos) != "Salary"]
p <- ncol(model.matrix(logSal ~ ., datos.sel)) - 1
nv <- 25

regfit.fwd <- regsubsets(logSal ~ ., data = datos.sel, nvmax = nv, method = "forward")
regfit.bwd <- regsubsets(logSal ~ ., data = datos.sel, nvmax = nv, method = "backward")
sfwd <- summary(regfit.fwd)
which.min(sfwd$bic); which.min(sfwd$cp); which.max(sfwd$adjr2)

par(mfrow = c(1, 3))
plot(sfwd$bic, type = "l", xlab = "N° de variables", ylab = "BIC")
plot(sfwd$cp, type = "l", xlab = "N° de variables", ylab = "Cp")
plot(sfwd$adjr2, type = "l", xlab = "N° de variables", ylab = "R2 ajustado")

### variables elegidas por BIC: hacia adelante y hacia atrás
coef(regfit.fwd, which.min(sfwd$bic))
coef(regfit.bwd, which.min(summary(regfit.bwd)$bic))

### número de variables por validación cruzada de 10 particiones
k <- 10; n <- nrow(datos.sel)
set.seed(1)
folds <- sample(rep(1:k, length = n))
cv.errors <- matrix(NA, k, nv, dimnames = list(NULL, paste(1:nv)))
for (j in 1:k) {
  best.fit <- regsubsets(logSal ~ ., data = datos.sel[folds != j, ],
                         nvmax = nv, method = "forward")
  test.mat <- model.matrix(logSal ~ ., data = datos.sel[folds == j, ])
  for (i in 1:nv) {
    coefi <- coef(best.fit, id = i)
    pred <- test.mat[, names(coefi)] %*% coefi
    cv.errors[j, i] <- mean((datos.sel$logSal[folds == j] - pred)^2)
  }
}
mean.cv.errors <- apply(cv.errors, 2, mean)
round(mean.cv.errors, 4)
par(mfrow = c(1, 1))
plot(mean.cv.errors, type = "b", xlab = "N° de variables", ylab = "VC 10-fold MSE",
     main = "Selección hacia adelante: error por número de variables")
n.opt <- which.min(mean.cv.errors); n.opt
coef(regsubsets(logSal ~ ., data = datos.sel, nvmax = nv, method = "forward"), n.opt)


## ------------------------------------------------------------------------
## 5b. Mejor subconjunto sobre 20 variables candidatas
## El mejor subconjunto prueba todas las combinaciones posibles. Con 20
## candidatas (una por cada grupo de variables parecidas, para no meter
## duplicados) son cerca de un millón de modelos, que leaps recorre de forma
## eficiente.
## - Se grafican RSS, R² ajustado, Cp y BIC según el número de variables; el
## punto rojo marca el mejor de cada criterio.
## - Como los criterios no coinciden, el número de variables se decide con
## validación cruzada de 10 particiones.
## ------------------------------------------------------------------------
cand <- c("logSal", "Age", "GP", "GS", "MP", "PTS", "AST", "ORB", "DRB", "STL",
          "BLK", "TOV", "PF", "X3P.", "FT.", "TS.", "USG.", "PER", "WS.48", "VORP", "Pos")
datos.bs <- datos[, cand]
nv.bs <- ncol(model.matrix(logSal ~ ., datos.bs)) - 1        ### 23 columnas: Pos son 4 dummies

regfit.full <- regsubsets(logSal ~ ., data = datos.bs, nvmax = nv.bs)
reg.summary <- summary(regfit.full)
reg.summary$rsq

par(mfrow = c(2, 2))
plot(reg.summary$rss, xlab = "N° de variables", ylab = "RSS", type = "l")
plot(reg.summary$adjr2, xlab = "N° de variables", ylab = "R2 ajustado", type = "l")
points(which.max(reg.summary$adjr2), max(reg.summary$adjr2), col = "red", cex = 2, pch = 20)
plot(reg.summary$cp, xlab = "N° de variables", ylab = "Cp", type = "l")
points(which.min(reg.summary$cp), min(reg.summary$cp), col = "red", cex = 2, pch = 20)
plot(reg.summary$bic, xlab = "N° de variables", ylab = "BIC", type = "l")
points(which.min(reg.summary$bic), min(reg.summary$bic), col = "red", cex = 2, pch = 20)

which.max(reg.summary$adjr2); which.min(reg.summary$cp); which.min(reg.summary$bic)
par(mfrow = c(1, 1)); plot(regfit.full, scale = "bic")
coef(regfit.full, which.min(reg.summary$bic))

### número de variables por validación cruzada de 10 particiones
set.seed(1)
folds.bs <- sample(rep(1:k, length = nrow(datos.bs)))
cv.errors.bs <- matrix(NA, k, nv.bs, dimnames = list(NULL, paste(1:nv.bs)))
for (j in 1:k) {
  best.fit <- regsubsets(logSal ~ ., data = datos.bs[folds.bs != j, ], nvmax = nv.bs)
  test.mat <- model.matrix(logSal ~ ., data = datos.bs[folds.bs == j, ])
  for (i in 1:nv.bs) {
    coefi <- coef(best.fit, id = i)
    pred <- test.mat[, names(coefi)] %*% coefi
    cv.errors.bs[j, i] <- mean((datos.bs$logSal[folds.bs == j] - pred)^2)
  }
}
mean.cv.bs <- apply(cv.errors.bs, 2, mean)
round(mean.cv.bs, 4)
plot(mean.cv.bs, type = "b", xlab = "N° de variables", ylab = "VC 10-fold MSE",
     main = "Mejor subconjunto: error por número de variables")
n.bs <- which.min(mean.cv.bs); n.bs
coef(regfit.full, n.bs)


## ------------------------------------------------------------------------
## 5c. Validación cruzada LOO y k-fold para comparar fórmulas
## Se comparan seis fórmulas candidatas con dos validaciones: LOO (deja fuera
## un jugador a la vez y ajusta 405 veces) y 10 particiones. Así se ve cuánto
## mejora cada paso, de solo puntos a las cuatro variables elegidas con la
## edad en curva. También se repite con LOO la elección del grado del
## polinomio.
## Estas variables se eligieron con todos los jugadores, así que estos
## errores sirven para elegir la forma del modelo; el error de prueba sin
## fuga de información se mide en la sección 7.
## ------------------------------------------------------------------------
cands <- list(
  "PTS"                         = logSal ~ PTS,
  "PTS + MP + Edad"             = logSal ~ PTS + MP + Age,
  "Edad + MP + USG% + BLK"      = logSal ~ Age + MP + USG. + BLK,
  "Edad^2 + MP + USG% + BLK"    = logSal ~ poly(Age, 2) + MP + USG. + BLK,
  "Edad^3 + MP + USG% + BLK"    = logSal ~ poly(Age, 3) + MP + USG. + BLK,
  "Spline Edad + MP + USG% + BLK" = logSal ~ bs(Age, knots = c(23, 27, 31), Boundary.knots = c(19, 42)) + MP + USG. + BLK)
cv.tabla <- t(sapply(cands, function(f) {
  g <- glm(f, data = datos)
  set.seed(17)
  c(LOO = cv.glm(datos, g)$delta[1],
    kfold10 = cv.glm(datos, g, K = 10)$delta[1])
}))
round(cv.tabla, 4)

### grado del polinomio en la edad con LOO
cv.loo.poly <- rep(0, 6)
for (d in 1:6) {
  g <- glm(logSal ~ poly(Age, d) + MP + USG. + BLK, data = datos)
  cv.loo.poly[d] <- cv.glm(datos, g)$delta[1]
}
round(cv.loo.poly, 4)
plot(cv.loo.poly, type = "l", col = "blue", xlab = "Grado", ylab = "LOO MSE",
     main = "Error LOO por grado del polinomio en la edad")


## ------------------------------------------------------------------------
## 6. Regularización: Ridge, Lasso y Lasso adaptativo
## En lugar de elegir variables, la regularización usa todas las columnas y
## penaliza los coeficientes: Ridge los encoge, Lasso puede volverlos cero, y
## el Lasso adaptativo penaliza menos a las variables que Ridge considera
## importantes (pesos 1/|β Ridge|).
## Los datos se dividen 50/50 en entrenamiento y prueba. El parámetro λ se
## elige con validación cruzada solo con el entrenamiento (lambda.min), y el
## error se mide una vez en la prueba. Como referencia se ajusta también la
## regresión con todas las variables (MCO completo).
## ------------------------------------------------------------------------
x <- model.matrix(logSal ~ ., datos.sel)[, -1]
y <- datos.sel$logSal

set.seed(1)
train <- sample(1:nrow(x), nrow(x) / 2)
test <- (-train)
y.test <- y[test]
mse <- function(pred) mean((pred - y.test)^2)
nz  <- function(b) sum(b[-1] != 0)


## Ridge
set.seed(1)
cv.ridge <- cv.glmnet(x[train, ], y[train], alpha = 0)
ridge.pred <- predict(cv.ridge, s = "lambda.min", newx = x[test, ])
ridge.coef <- as.numeric(coef(cv.ridge, s = "lambda.min"))[-1]


## Lasso
## A la izquierda, el error de validación cruzada según log(λ); a la derecha,
## la trayectoria de los coeficientes. La línea punteada marca lambda.min.
set.seed(1)
cv.lasso <- cv.glmnet(x[train, ], y[train], alpha = 1)
par(mfrow = c(1, 2))
plot(cv.lasso)
plot(cv.lasso$glmnet.fit, xvar = "lambda")
abline(v = log(cv.lasso$lambda.min), lty = 2)
par(mfrow = c(1, 1))
lasso.pred.min <- predict(cv.lasso, s = "lambda.min", newx = x[test, ])
coef(cv.lasso, s = "lambda.min")


## Lasso adaptativo (pesos 1/|β Ridge|)
set.seed(1)
cv.alasso <- cv.glmnet(x[train, ], y[train], alpha = 1,
                       penalty.factor = 1 / abs(ridge.coef))
alasso.pred <- predict(cv.alasso, s = "lambda.min", newx = x[test, ])
coef(cv.alasso, s = "lambda.min")


## MCO con todas las variables (misma partición)
lm.full <- lm(logSal ~ ., data = datos.sel[train, ])
lm.pred <- predict(lm.full, newdata = datos.sel[test, ])


## ------------------------------------------------------------------------
## 6b. Selección sin fuga de información
## En las secciones 4, 5 y 5c, las variables (Edad, MP, USG%, BLK) y el grado
## de la edad se eligieron con todos los jugadores, incluidos los de prueba.
## Medir después el error con esos jugadores sería fuga de información: el
## conjunto de prueba ya habría influido en el modelo y el error saldría
## optimista.
## Por eso aquí toda la selección se repite solo con el entrenamiento, igual
## que Ridge y Lasso eligen λ:
## 1. Mejor subconjunto con validación cruzada de 10 particiones dentro del
## entrenamiento.
## 2. Grado del polinomio en la edad con validación cruzada dentro del
## entrenamiento.
## 3. Ajuste con el entrenamiento y una sola evaluación en la prueba.
## También se repite la selección hacia adelante dentro del entrenamiento.
## ------------------------------------------------------------------------
X.bs <- data.frame(model.matrix(logSal ~ ., datos.bs)[, -1])   ### Pos como dummies
X.bs$logSal <- datos.bs$logSal
tr <- X.bs[train, ]
te <- X.bs[test, ]


## 1) Mejor subconjunto con validación cruzada dentro del entrenamiento
set.seed(1)
folds.tr <- sample(rep(1:k, length = nrow(tr)))
cv.err.tr <- matrix(NA, k, nv.bs, dimnames = list(NULL, paste(1:nv.bs)))
for (j in 1:k) {
  best.fit <- regsubsets(logSal ~ ., data = tr[folds.tr != j, ], nvmax = nv.bs)
  test.mat <- model.matrix(logSal ~ ., data = tr[folds.tr == j, ])
  for (i in 1:nv.bs) {
    coefi <- coef(best.fit, id = i)
    pred <- test.mat[, names(coefi)] %*% coefi
    cv.err.tr[j, i] <- mean((tr$logSal[folds.tr == j] - pred)^2)
  }
}
n.tr <- which.min(apply(cv.err.tr, 2, mean)); n.tr
best.tr <- regsubsets(logSal ~ ., data = tr, nvmax = nv.bs)
vars.tr <- names(coef(best.tr, n.tr))[-1]
vars.tr

### modelo lineal con esas variables, evaluado una vez en la prueba
f.lin <- as.formula(paste("logSal ~", paste(vars.tr, collapse = " + ")))
sel.pred <- predict(lm(f.lin, data = tr), newdata = te)


## 2) Grado del polinomio en la edad dentro del entrenamiento
otras <- setdiff(vars.tr, "Age")
rhs <- if (length(otras) > 0) paste("+", paste(otras, collapse = " + ")) else ""
cv.grado.tr <- rep(0, 6)
for (d in 1:6) {
  set.seed(17)
  g <- glm(as.formula(paste0("logSal ~ poly(Age, ", d, ")", rhs)), data = tr)
  cv.grado.tr[d] <- cv.glm(tr, g, K = 10)$delta[1]
}
round(cv.grado.tr, 4)
d.tr <- which.min(cv.grado.tr); d.tr


## 3) Ajuste con el entrenamiento y evaluación en la prueba
f.poly <- as.formula(paste0("logSal ~ poly(Age, ", d.tr, ")", rhs))
poly.pred <- predict(lm(f.poly, data = tr), newdata = te)

f.bs <- as.formula(paste0("logSal ~ bs(Age, knots = c(23, 27, 31), Boundary.knots = c(19, 42))", rhs))
bs.pred <- predict(lm(f.bs, data = tr), newdata = te)


## Selección hacia adelante con validación cruzada dentro del entrenamiento
set.seed(1)
cv.err.fwd <- matrix(NA, k, nv, dimnames = list(NULL, paste(1:nv)))
dtr <- datos.sel[train, ]
for (j in 1:k) {
  fit.j <- regsubsets(logSal ~ ., data = dtr[folds.tr != j, ], nvmax = nv, method = "forward")
  test.mat <- model.matrix(logSal ~ ., data = dtr[folds.tr == j, ])
  for (i in 1:nv) {
    coefi <- coef(fit.j, id = i)
    pred <- test.mat[, names(coefi)] %*% coefi
    cv.err.fwd[j, i] <- mean((dtr$logSal[folds.tr == j] - pred)^2)
  }
}
n.fwd.tr <- which.min(apply(cv.err.fwd, 2, mean)); n.fwd.tr
cf <- coef(regsubsets(logSal ~ ., data = dtr, nvmax = nv, method = "forward"), n.fwd.tr)
fwd.pred <- model.matrix(logSal ~ ., datos.sel[test, ])[, names(cf)] %*% cf


## ------------------------------------------------------------------------
## 7. Comparación final de modelos
## Se comparan todos los modelos con su error cuadrático medio (MSE) de
## prueba en log(Salary). Todos eligieron sus variables, su grado o su λ solo
## con el entrenamiento. El R² de prueba compara cada modelo con el modelo
## nulo, que predice a todos con el promedio.
## ------------------------------------------------------------------------
resultados <- data.frame(
  modelo = c("Nulo (media)", "MCO completo",
             paste0("Selección hacia adelante (", n.fwd.tr, " variables)"),
             paste0("Mejor subconjunto (", length(vars.tr), " variables)"),
             paste0("Mejor subconjunto + polinomio grado ", d.tr, " en Edad"),
             "Mejor subconjunto + spline en Edad",
             "Ridge", "Lasso (lambda.min)", "Lasso adaptativo"),
  MSE_prueba = c(mse(mean(y[train])), mse(lm.pred), mse(fwd.pred), mse(sel.pred),
                 mse(poly.pred), mse(bs.pred), mse(ridge.pred), mse(lasso.pred.min),
                 mse(alasso.pred)),
  n_vars = c(0, p, n.fwd.tr, length(vars.tr), length(otras) + d.tr, length(otras) + 6, p,
             nz(coef(cv.lasso, s = "lambda.min")),
             nz(coef(cv.alasso, s = "lambda.min"))))
resultados$R2_prueba <- 1 - resultados$MSE_prueba / resultados$MSE_prueba[1]
resultados[, 2:4] <- round(resultados[, 2:4], 4)
resultados[order(resultados$MSE_prueba), ]

### gráfica de la comparación (sin el modelo nulo)
comp <- resultados[resultados$modelo != "Nulo (media)", ]
comp <- comp[order(comp$MSE_prueba, decreasing = TRUE), ]
par(mfrow = c(1, 1), mar = c(5, 22, 3, 2))
barplot(comp$MSE_prueba, names.arg = comp$modelo, horiz = TRUE, las = 1,
        col = ifelse(comp$MSE_prueba == min(comp$MSE_prueba), "darkorange", "gray70"),
        xlab = "MSE de prueba en log(salario)", main = "Comparación de modelos sin fuga de información",
        xlim = c(0, 0.7))
text(comp$MSE_prueba, seq(0.7, by = 1.2, length.out = nrow(comp)),
     labels = round(comp$MSE_prueba, 3), pos = 4, cex = 0.9)
par(mar = c(5, 4, 4, 2) + 0.1)


## ------------------------------------------------------------------------
## 8. Modelo final
## El modelo con menor error de prueba usa las variables del mejor
## subconjunto (Edad, MP, USG% y BLK) con la edad como polinomio de grado 3.
## Una vez evaluado sin fuga, se reajusta con los 405 jugadores para
## interpretarlo:
## - summary(final): coeficientes, significancia y R² ajustado.
## - plot(final): diagnóstico de los supuestos (residuos, normalidad,
## varianza y observaciones influyentes).
## - Efecto de la edad: salario predicho para cada edad, con MP, USG% y BLK
## fijos en su mediana.
## ------------------------------------------------------------------------
final <- lm(logSal ~ poly(Age, 3) + MP + USG. + BLK, data = datos)
summary(final)
par(mfrow = c(2, 2)); plot(final)

### efecto de la edad en el modelo final
par(mfrow = c(1, 1))
edad.grid <- 19:39
nuevo <- data.frame(Age = edad.grid, MP = median(datos$MP),
                    USG. = median(datos$USG.), BLK = median(datos$BLK))
pred.f <- predict(final, newdata = nuevo, se = TRUE)
plot(datos$Age, datos$logSal, col = "gray", xlab = "Edad", ylab = "log(Salario)",
     main = "Modelo final: efecto de la edad")
lines(edad.grid, pred.f$fit, lwd = 3, col = "darkorange")
lines(edad.grid, pred.f$fit + 2 * pred.f$se.fit, lty = 2)
lines(edad.grid, pred.f$fit - 2 * pred.f$se.fit, lty = 2)
edad.grid[which.max(pred.f$fit)]                  ### edad con el salario predicho más alto
round(exp(range(pred.f$fit)) / 1e6, 2)            ### rango del salario predicho (millones)


## ------------------------------------------------------------------------
## Conclusiones
## Error de prueba sin fuga de información (cada modelo eligió sus variables,
## su grado o su λ solo con el entrenamiento):
## | Modelo | MSE de prueba | Coeficientes |
## |---|---|---|
## | Mejor subconjunto + polinomio grado 3 en Edad | 0.459 | 7 |
## | Mejor subconjunto + spline en Edad | 0.464 | 10 |
## | Ridge | 0.482 | 45 |
## | Mejor subconjunto (5 variables) | 0.485 | 5 |
## | Lasso adaptativo | 0.522 | 16 |
## | Lasso (lambda.min) | 0.528 | 27 |
## | Selección hacia adelante (16 variables) | 0.535 | 16 |
## | MCO con todas las variables | 0.617 | 45 |
## Modelo final: lm(logSal ~ poly(Age, 3) + MP + USG. + BLK), con R² ajustado
## de 0.675 y R² de prueba de 0.67.
## 1. Pocas variables bastan. Las estadísticas repiten información (la
## primera componente principal resume la participación del jugador y tiene
## correlación de −0.69 con el salario). Con 4 variables el error de prueba
## es 0.459; con todas, 0.617.
## 2. Qué se asocia con el salario. Con lo demás constante, los tres
## coeficientes son positivos y significativos (p < 0.001): minutos por
## partido (β = 0.069), % de uso (β = 0.043) y tapones por partido (β =
## 0.356). La posición (prueba F, p = 0.34) y la interacción puntos × edad (p
## = 0.27) no aportan.
## 3. La edad tiene un efecto curvo. El salario predicho sube con la edad
## hasta los 34 años y luego baja; el grado 3 lo eligen LOO, 10 particiones y
## la validación cruzada dentro del entrenamiento.
## 4. La regularización no mejora la predicción. Ridge, Lasso y Lasso
## adaptativo no superan al modelo de 4 variables.
## Limitaciones: el dataset no incluye el tipo de contrato (los jugadores con
## contrato de novato ganan menos de lo que predice su rendimiento), se usó
## una sola partición 50/50 y los resultados muestran asociación, no causa.
## ------------------------------------------------------------------------
