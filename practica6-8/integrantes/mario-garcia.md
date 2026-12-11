# Práctica 6-8 — Trabajo Individual por Integrante

**Integrante:** Mario Garcia Castillo  
**Boleta:** 2025630545  
**Carrera:** Ingeniería en Sistemas Computacionales (Grupo 3CV2)  
**Unidad de Aprendizaje:** Bases de Datos — Escuela Superior de Cómputo (ESCOM - IPN)  
**Proyecto:** Almacén y Centro de Distribución Automotriz **"El Pistón"** (PostgreSQL 16)  
**Firma del Alumno:** *Mario Garcia Castillo*

---

## Parte A — 3 Consultas Propias en Álgebra Relacional sobre "El Pistón"

> **Nota sobre verificación de datos:** Todas las consultas y sus resultados fueron verificados de forma exacta contra los archivos CSV reales del proyecto ubicados en `BD-Practica-4a12/practica4/datos/` (`categorias.csv` [10], `empleados.csv` [20], `ordenes_salida.csv` [220], `detalle_ordenes.csv` [440], `productos.csv` [250], `fluidos_quimicos.csv` [25], `inventario_fisico.csv` [300], `ubicaciones.csv` [60]).

---

### Consulta 1 — División ($\div$): Empleados que han atendido todas las categorías de baja demanda (`Nivel_Prioridad = 4`)

#### a) Pregunta del dominio
¿Qué empleados del almacén han participado en órdenes de salida que en conjunto incluyen refacciones de **todas** las categorías automotrices con nivel de prioridad 4 (baja demanda)?

#### b) Expresión formal en Álgebra Relacional (paso a paso)
Para evitar colisiones accidentales de atributos con el mismo nombre en reuniones naturales (como `Nombre`, presente en `EMPLEADO`, `PRODUCTO` y `CATEGORIA`), primero se proyectan únicamente las llaves necesarias:

1. **Divisor** (categorías de prioridad 4):
   $$C_4 \leftarrow \pi_{\text{ID\_Categoria}}\big(\sigma_{\text{Nivel\_Prioridad} = 4}(\text{CATEGORIA})\big)$$

2. **Proyecciones mínimas para construir el dividendo:**
   $$P_{\text{cat}} \leftarrow \pi_{\text{SKU}, \text{ID\_Categoria}}(\text{PRODUCTO})$$
   $$D_{\text{ord}} \leftarrow \pi_{\text{ID\_Orden}, \text{SKU}}(\text{DETALLE\_ORDEN})$$
   $$O_{\text{emp}} \leftarrow \pi_{\text{ID\_Orden}, \text{ID\_Empleado}}(\text{ORDEN\_SALIDA})$$

3. **Dividendo** (pares empleado–categoría atendidos en órdenes):
   $$EC \leftarrow \pi_{\text{ID\_Empleado}, \text{ID\_Categoria}}(O_{\text{emp}} \bowtie D_{\text{ord}} \bowtie P_{\text{cat}})$$

4. **División relacional** (empleados relacionados con todas las categorías de $C_4$):
   $$E_{\text{ids}} \leftarrow EC \div C_4$$

5. **Enriquecimiento con datos del empleado:**
   $$\text{Resultado}_1 \leftarrow \pi_{\text{ID\_Empleado}, \text{Nombre}, \text{Turno}, \text{Certificacion\_Montacargas}}(E_{\text{ids}} \bowtie \text{EMPLEADO})$$

#### c) Representación en RelaX
En la herramienta **RelaX** (`dbis-uibk.github.io/relax`), las asignaciones se escriben con `=`, los operadores aceptan texto ASCII (`sigma`, `pi`, `join`, `/`) y la última línea corresponde a la consulta evaluada:

```text
C4 = pi ID_Categoria (sigma Nivel_Prioridad = 4 (CATEGORIA))
P_cat = pi SKU, ID_Categoria (PRODUCTO)
D_ord = pi ID_Orden, SKU (DETALLE_ORDEN)
O_emp = pi ID_Orden, ID_Empleado (ORDEN_SALIDA)
EC = pi ID_Empleado, ID_Categoria ((O_emp join D_ord) join P_cat)
E_ids = EC / C4
pi ID_Empleado, Nombre, Turno, Certificacion_Montacargas (E_ids join EMPLEADO)
```

> **Nota sobre captura y árbol de operadores en RelaX:** Al ejecutar la expresión en RelaX, el árbol de operadores muestra dos ramas que convergen en el nodo de división (`÷` / `/`): la rama izquierda realiza la secuencia `ORDEN_SALIDA ⋈ DETALLE_ORDEN ⋈ PRODUCTO` con proyecciones tempranas (optimización heurística que reduce el tamaño de las tuplas intermedias antes del join), y la rama derecha aplica $\sigma_{\text{Nivel\_Prioridad}=4}$ sobre `CATEGORIA` y proyecta `ID_Categoria`. La salida de la división sube hacia una reunión natural final con `EMPLEADO` sobre `ID_Empleado`.

#### d) Consulta SQL equivalente en PostgreSQL 16
La división relacional se traduce al estándar SQL mediante doble negación (`NOT EXISTS ... NOT EXISTS`): un empleado cumple si **no existe** ninguna categoría de prioridad 4 que **no haya sido** atendida en alguna de sus órdenes.

```sql
SELECT
    e.ID_Empleado,
    e.Nombre,
    e.Turno,
    e.Certificacion_Montacargas
FROM EMPLEADO e
WHERE NOT EXISTS (
    SELECT 1
    FROM CATEGORIA c
    WHERE c.Nivel_Prioridad = 4
      AND NOT EXISTS (
          SELECT 1
          FROM ORDEN_SALIDA o
          JOIN DETALLE_ORDEN d ON d.ID_Orden = o.ID_Orden
          JOIN PRODUCTO p ON p.SKU = d.SKU
          WHERE o.ID_Empleado = e.ID_Empleado
            AND p.ID_Categoria = c.ID_Categoria
      )
)
ORDER BY e.ID_Empleado;
```

#### e) Resultado verificado contra los CSV reales
En `BD-Practica-4a12/practica4/datos/categorias.csv`, las categorías con `Nivel_Prioridad = 4` son exactamente dos:
* `ID_Categoria = 9` (*Carrocería y Cerrajería*)
* `ID_Categoria = 10` (*Accesorios e Iluminación*)

Al cruzar `ordenes_salida.csv`, `detalle_ordenes.csv`, `productos.csv` y `empleados.csv`, **4 de los 20 empleados** cumplen con haber atendido productos de ambas categorías (9 y 10):

| ID_Empleado | Nombre | Turno | Certificacion_Montacargas |
| :--- | :--- | :--- | :--- |
| 3 | Diego Islas Ramirez | Nocturno | FALSE |
| 10 | Fernando Morales Ruiz | Vespertino | TRUE |
| 13 | Gabriela Romero Soto | Matutino | TRUE |
| 20 | Hugo Ramirez Luna | Mixto | FALSE |

*(Verificado directamente sobre el dataset CSV oficial del proyecto en `BD-Practica-4a12/practica4/datos/`.)*

---

### Consulta 2 — Reunión Externa Izquierda ($\text{⟕}$) y Agregación ($\gamma$): Productividad en órdenes `'Despachado'` por empleado certificado en montacargas

#### a) Pregunta del dominio
Para cada empleado con certificación vigente de montacargas (`Certificacion_Montacargas = TRUE`), ¿cuántas órdenes con estatus `'Despachado'` ha atendido, conservando en el resultado incluso a los empleados certificados con cero órdenes despachadas?

#### b) Expresión formal en Álgebra Relacional (paso a paso)
1. **Empleados certificados en montacargas:**
   $$E_{\text{cert}} \leftarrow \pi_{\text{ID\_Empleado}, \text{Nombre}, \text{Turno}}\big(\sigma_{\text{Certificacion\_Montacargas} = \text{TRUE}}(\text{EMPLEADO})\big)$$

2. **Órdenes efectivamente despachadas:**
   $$O_{\text{desp}} \leftarrow \pi_{\text{ID\_Orden}, \text{ID\_Empleado}}\big(\sigma_{\text{Estatus} = \text{'Despachado'}}(\text{ORDEN\_SALIDA})\big)$$

3. **Reunión externa izquierda** (conserva todos los empleados de $E_{\text{cert}}$; si no tienen órdenes en $O_{\text{desp}}$, `ID_Orden` queda en `NULL`):
   $$R_{\text{ext}} \leftarrow E_{\text{cert}} \text{⟕} O_{\text{desp}}$$

4. **Agrupación y conteo de órdenes despachadas:**
   $$\text{Resultado}_2 \leftarrow \gamma_{\text{ID\_Empleado}, \text{Nombre}, \text{Turno};\; \text{COUNT}(\text{ID\_Orden}) \rightarrow \text{Ordenes\_Despachadas}}(R_{\text{ext}})$$

*(Nota semántica: `COUNT(ID_Orden)` ignora los valores `NULL` generados por $\text{⟕}$, devolviendo `0` para los empleados certificados sin órdenes despachadas, en lugar de `1` que devolvería `COUNT(*)`.)*

#### c) Representación en RelaX
```text
E_cert = pi ID_Empleado, Nombre, Turno (sigma Certificacion_Montacargas = true (EMPLEADO))
O_desp = pi ID_Orden, ID_Empleado (sigma Estatus = 'Despachado' (ORDEN_SALIDA))
R_ext = E_cert left outer join O_desp
gamma ID_Empleado, Nombre, Turno; COUNT(ID_Orden) -> Ordenes_Despachadas (R_ext)
```

> **Nota sobre captura y árbol de operadores en RelaX:** En el árbol de operadores de RelaX, la raíz es el operador de agrupación `γ` (`gamma`), alimentado por el nodo `⟕` (`left outer join`). La rama izquierda filtra `EMPLEADO` por certificación y la rama derecha filtra `ORDEN_SALIDA` por `Estatus = 'Despachado'` **antes** del join externo, lo cual es indispensable: si se filtrara `Estatus = 'Despachado'` después del `⟕`, se eliminarían las tuplas con `NULL` y la reunión externa degeneraría en una reunión interna.

#### d) Consulta SQL equivalente en PostgreSQL 16
```sql
SELECT
    e.ID_Empleado,
    e.Nombre,
    e.Turno,
    COUNT(o.ID_Orden) AS Ordenes_Despachadas
FROM EMPLEADO e
LEFT OUTER JOIN ORDEN_SALIDA o
    ON o.ID_Empleado = e.ID_Empleado
   AND o.Estatus = 'Despachado'
WHERE e.Certificacion_Montacargas = TRUE
GROUP BY e.ID_Empleado, e.Nombre, e.Turno
ORDER BY e.ID_Empleado;
```

> **Detalle clave de PostgreSQL:** La condición `o.Estatus = 'Despachado'` se coloca en la cláusula `ON` (y no en el `WHERE`) para preservar los 5 empleados certificados cuyo `o.ID_Orden` es `NULL`.

#### e) Resultado verificado contra los CSV reales
Al evaluar sobre `empleados.csv` (20 registros, 7 con `Certificacion_Montacargas = TRUE`) y `ordenes_salida.csv` (220 registros, 44 con `Estatus = 'Despachado'`), se obtienen los **7 empleados certificados** (2 con 11 órdenes despachadas cada uno y 5 preservados con `0`):

| ID_Empleado | Nombre | Turno | Ordenes_Despachadas |
| :--- | :--- | :--- | :--- |
| 1 | Mario Garcia Castillo | Matutino | 0 |
| 4 | Carlos Mendoza Silva | Mixto | 11 |
| 7 | Sofia Jimenez Reyes | Nocturno | 0 |
| 10 | Fernando Morales Ruiz | Vespertino | 0 |
| 13 | Gabriela Romero Soto | Matutino | 0 |
| 16 | Ricardo Navarro Colin | Mixto | 0 |
| 19 | Beatriz Fuentes Cano | Nocturno | 11 |

*(Verificado directamente sobre el dataset CSV oficial del proyecto en `BD-Practica-4a12/practica4/datos/`.)*

---

### Consulta 3 — Diferencia de Conjuntos ($-$) y Reuniones ($\bowtie$): Auditoría de fluidos inflamables fuera de ubicaciones de material peligroso

#### a) Pregunta del dominio
¿Qué lotes de inventario físico correspondientes a fluidos químicos altamente inflamables (`Nivel_Inflamabilidad >= 3`) se encuentran almacenados en ubicaciones cuyo `Tipo_Almacenaje` **no** es `'Material peligroso'`?

#### b) Expresión formal en Álgebra Relacional (paso a paso)
1. **Fluidos de alto riesgo inflamable:**
   $$F_3 \leftarrow \pi_{\text{SKU}, \text{Nivel\_Inflamabilidad}}\big(\sigma_{\text{Nivel\_Inflamabilidad} \ge 3}(\text{FLUIDO\_QUIMICO})\big)$$

2. **Lotes en inventario correspondientes a esos fluidos** (llave compuesta `(SKU, ID_Inventario)`):
   $$\text{Inv}_{F3} \leftarrow \pi_{\text{SKU}, \text{ID\_Inventario}}(\text{INVENTARIO\_FISICO} \bowtie F_3)$$

3. **Lotes almacenados en bahías certificadas para material peligroso:**
   $$U_{\text{seg}} \leftarrow \pi_{\text{ID\_Ubicacion}}\big(\sigma_{\text{Tipo\_Almacenaje} = \text{'Material peligroso'}}(\text{UBICACION})\big)$$
   $$\text{Inv}_{\text{seg}} \leftarrow \pi_{\text{SKU}, \text{ID\_Inventario}}(\text{INVENTARIO\_FISICO} \bowtie U_{\text{seg}})$$

4. **Diferencia de conjuntos** (lotes de fluidos inflamables que NO están en ubicaciones seguras):
   $$\text{Lotes}_{\text{riesgo}} \leftarrow \text{Inv}_{F3} - \text{Inv}_{\text{seg}}$$

5. **Detalle completo para el reporte de auditoría** (proyectando primero los atributos descriptivos sin colisión de nombres):
   $$P_{\text{nom}} \leftarrow \pi_{\text{SKU}, \text{Nombre}}(\text{PRODUCTO})$$
   $$U_{\text{info}} \leftarrow \pi_{\text{ID\_Ubicacion}, \text{Zona}, \text{Tipo\_Almacenaje}}(\text{UBICACION})$$
   $$\text{Resultado}_3 \leftarrow \pi_{\text{SKU}, \text{Nombre}, \text{Nivel\_Inflamabilidad}, \text{ID\_Inventario}, \text{Cantidad}, \text{ID\_Ubicacion}, \text{Zona}, \text{Tipo\_Almacenaje}}\big(\text{Lotes}_{\text{riesgo}} \bowtie \text{INVENTARIO\_FISICO} \bowtie P_{\text{nom}} \bowtie F_3 \bowtie U_{\text{info}}\big)$$

#### c) Representación en RelaX
```text
F3 = pi SKU, Nivel_Inflamabilidad (sigma Nivel_Inflamabilidad >= 3 (FLUIDO_QUIMICO))
Inv_F3 = pi SKU, ID_Inventario (INVENTARIO_FISICO join F3)
U_seg = pi ID_Ubicacion (sigma Tipo_Almacenaje = 'Material peligroso' (UBICACION))
Inv_seg = pi SKU, ID_Inventario (INVENTARIO_FISICO join U_seg)
Lotes_riesgo = Inv_F3 - Inv_seg
P_nom = pi SKU, Nombre (PRODUCTO)
U_info = pi ID_Ubicacion, Zona, Tipo_Almacenaje (UBICACION)
pi SKU, Nombre, Nivel_Inflamabilidad, ID_Inventario, Cantidad, ID_Ubicacion, Zona, Tipo_Almacenaje ((((Lotes_riesgo join INVENTARIO_FISICO) join P_nom) join F3) join U_info)
```

> **Nota sobre captura y árbol de operadores en RelaX:** En el árbol de operadores, la pieza central es el nodo de diferencia (`-`) que exige compatibilidad de unión entre `Inv_F3` e `Inv_seg` (ambas tienen exactamente el esquema `(SKU, ID_Inventario)`). Después de la diferencia, la cadena de joins naturales recupera `Cantidad` desde `INVENTARIO_FISICO`, `Nombre` desde `PRODUCTO`, `Nivel_Inflamabilidad` desde `F3` y `Zona`/`Tipo_Almacenaje` desde `U_info`.

#### d) Consulta SQL equivalente en PostgreSQL 16
```sql
SELECT
    lotes.SKU,
    p.Nombre,
    f.Nivel_Inflamabilidad,
    lotes.ID_Inventario,
    i.Cantidad,
    u.ID_Ubicacion,
    u.Zona,
    u.Tipo_Almacenaje
FROM (
    SELECT i.SKU, i.ID_Inventario
    FROM INVENTARIO_FISICO i
    JOIN FLUIDO_QUIMICO f ON f.SKU = i.SKU
    WHERE f.Nivel_Inflamabilidad >= 3
    EXCEPT
    SELECT i.SKU, i.ID_Inventario
    FROM INVENTARIO_FISICO i
    JOIN UBICACION u ON u.ID_Ubicacion = i.ID_Ubicacion
    WHERE u.Tipo_Almacenaje = 'Material peligroso'
) AS lotes
JOIN INVENTARIO_FISICO i
    ON i.SKU = lotes.SKU AND i.ID_Inventario = lotes.ID_Inventario
JOIN PRODUCTO p ON p.SKU = lotes.SKU
JOIN FLUIDO_QUIMICO f ON f.SKU = lotes.SKU
JOIN UBICACION u ON u.ID_Ubicacion = i.ID_Ubicacion
ORDER BY lotes.SKU, lotes.ID_Inventario;
```

#### e) Resultado verificado contra los CSV reales
De los 16 lotes en `inventario_fisico.csv` correspondientes a fluidos con `Nivel_Inflamabilidad >= 3`, exactamente **11 lotes** se encuentran en ubicaciones distintas a `'Material peligroso'` (`Racks selectivos`, `Caja ligera` y `Estanteria pesada`):

| SKU | Nombre | Nivel_Inflamabilidad | ID_Inventario | Cantidad | ID_Ubicacion | Zona | Tipo_Almacenaje |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| REP-QUI-0006 | Aceite de Motor Semi-Sintético 10W-40 Spec-6 | 3 | 5 | 6 | 6 | ZONA-A | Racks selectivos |
| REP-QUI-0026 | Anticongelante Refrigerante 50/50 OAT Spec-26 | 3 | 25 | 9 | 26 | ZONA-B | Caja ligera |
| REP-QUI-0026 | Anticongelante Refrigerante 50/50 OAT Spec-26 | 3 | 275 | 13 | 36 | ZONA-C | Estanteria pesada |
| REP-QUI-0046 | Grasa para Baleros de Alta Temperatura Spec-46 | 3 | 295 | 14 | 56 | ZONA-D | Racks selectivos |
| REP-QUI-0066 | Líquido de Dirección Asistida Hidráulica Spec-66 | 3 | 65 | 5 | 6 | ZONA-A | Racks selectivos |
| REP-QUI-0086 | Desengrasante Biodegradable para Motor Spec-86 | 3 | 85 | 7 | 26 | ZONA-B | Caja ligera |
| REP-QUI-0126 | Anticongelante Refrigerante 50/50 OAT Spec-126 | 3 | 125 | 5 | 6 | ZONA-A | Racks selectivos |
| REP-QUI-0146 | Grasa para Baleros de Alta Temperatura Spec-146 | 3 | 145 | 6 | 26 | ZONA-B | Caja ligera |
| REP-QUI-0186 | Desengrasante Biodegradable para Motor Spec-186 | 3 | 185 | 4 | 6 | ZONA-A | Racks selectivos |
| REP-QUI-0206 | Aceite de Motor Semi-Sintético 10W-40 Spec-206 | 3 | 205 | 6 | 26 | ZONA-B | Caja ligera |
| REP-QUI-0246 | Grasa para Baleros de Alta Temperatura Spec-246 | 3 | 245 | 4 | 6 | ZONA-A | Racks selectivos |

*(Verificado directamente sobre el dataset CSV oficial del proyecto en `BD-Practica-4a12/practica4/datos/`.)*

---

## Parte B — Explicación con Palabras Propias de la Descomposición de `HOJA_DESPACHO_DENORMALIZADA` (Para Defensa Oral)

### 1. ¿Qué contenía la tabla desnormalizada?
Imaginemos la hoja impresa o archivo de Excel que usaba el almacén **"El Pistón"** antes de tener una base de datos relacional: `HOJA_DESPACHO_DENORMALIZADA`. En un solo renglón (o tabla gigante) mezclaba información de **cinco conceptos distintos**:
* La cabecera de la orden (`ID_Orden`, `Fecha_Emision`, `Estatus`),
* Los datos del empleado que la atiende (`ID_Empleado`, `Nombre_Empleado`, `Turno`, `Certificacion_Montacargas`),
* Los renglones del pedido (`Numero_Linea`, `SKU`, `Cantidad_Pedida`),
* Los datos físicos del producto (`Nombre_Producto`, `Peso_Kg`, `ID_Categoria`),
* Y los datos de la categoría (`Nombre_Categoria`, `Nivel_Prioridad`).

---

### 2. ¿Por qué fallaba 1FN, 2FN y 3FN?

* **Falla en 1FN (Primera Forma Normal — Atomicidad y grupos repetitivos):**  
  En la hoja original de despacho, por cada `ID_Orden` solía anotarse en una sola celda una lista de refacciones y cantidades (por ejemplo: `"REP-TRA-0005 (3), REP-QUI-0006 (4)"`) o bien columnas repetidas (`SKU_1, Cant_1, SKU_2, Cant_2`). Eso rompe la **1FN** porque los campos no son atómicos y hay grupos repetitivos. Cuando la aplanamos para cumplir 1FN (un renglón por cada línea de producto), la clave primaria de la tabla resultante queda compuesta: **`(ID_Orden, Numero_Linea)`**.

* **Falla en 2FN (Segunda Forma Normal — Dependencias parciales):**  
  Con la clave primaria compuesta `(ID_Orden, Numero_Linea)`, para estar en 2FN cada atributo no primo debe depender de la **clave completa**. Sin embargo, atributos como `Fecha_Emision`, `Estatus`, `ID_Empleado`, `Nombre_Empleado` y `Turno` dependen **únicamente de `ID_Orden`** (solo una parte de la clave), sin importar el `Numero_Linea`. Esa es una **dependencia funcional parcial** (`ID_Orden → Fecha_Emision, Estatus, ID_Empleado, ...`), por lo que falla la **2FN**.

* **Falla en 3FN (Tercera Forma Normal — Dependencias transitivas):**  
  Incluso si separamos la cabecera de las líneas, siguen existiendo atributos no primos que determinan a otros atributos no primos (dependencias en cadena):
  1. En las órdenes: `ID_Orden → ID_Empleado → Nombre_Empleado, Turno, Certificacion_Montacargas`. Los datos del trabajador dependen del `ID_Empleado`, no directamente de la orden.
  2. En el detalle de productos: `(ID_Orden, Numero_Linea) → SKU → Nombre_Producto, Peso_Kg, ID_Categoria`, y además `SKU → ID_Categoria → Nombre_Categoria, Nivel_Prioridad`. Ni el nombre de la pieza ni la prioridad de su categoría dependen directamente de la línea de orden, sino transitivamente a través del `SKU` y de `ID_Categoria`.

---

### 3. ¿Qué anomalías provocaba mantener todo junto?
* **Anomalía de inserción:** No podía registrar un empleado nuevo recién contratado, un producto recién llegado al catálogo ni una categoría nueva si todavía no existía una orden de salida en la que aparecieran (porque `ID_Orden` y `Numero_Linea` forman la llave primaria y no pueden ser `NULL`).
* **Anomalía de actualización:** Si Mario Garcia Castillo cambia de turno o consigue su certificación de montacargas, o si se corrige el `Peso_Kg` de un pistón, habría que modificar decenas o cientos de renglones históricos donde aparezca repetido. Si se olvida actualizar un solo renglón, la base de datos se contradice a sí misma.
* **Anomalía de eliminación:** Si se cancela o borra la única orden de salida donde aparecía un empleado o una refacción de baja rotación, al borrar ese renglón desaparecería por completo el registro de ese empleado o de ese producto del catálogo del almacén.

---

### 4. ¿Cómo se descompuso en 3FN sin pérdida de información y preservando dependencias?

Se aplicó una descomposición en **5 relaciones** alineadas exactamente con el esquema oficial del proyecto:
1. **`CATEGORIA`** `(ID_Categoria [PK], Nombre, Nivel_Prioridad)`
2. **`PRODUCTO`** `(SKU [PK], Nombre, Largo_cm, Ancho_cm, Alto_cm, Peso_Kg, ID_Categoria [FK])`
3. **`EMPLEADO`** `(ID_Empleado [PK], Nombre, Turno, Certificacion_Montacargas)`
4. **`ORDEN_SALIDA`** `(ID_Orden [PK], Fecha_Emision, Estatus, ID_Empleado [FK])`
5. **`DETALLE_ORDEN`** `(ID_Orden [PK, FK], Numero_Linea [PK], SKU [FK], Cantidad_Pedida)`

#### A. Prueba de reunión sin pérdida (Lossless Join) por atributos comunes
Por el teorema de descomposición binaria (regla de Heath), al dividir una tabla $R$ en $R_1$ y $R_2$, el `JOIN` natural reconstruye exactamente la información original (sin generar filas falsas o *tuplas espurias*) si y solo si **la intersección de atributos comunes ($R_1 \cap R_2$) es superclave en $R_1$ o en $R_2$**. Verificamos paso a paso:
1. Al separar **`CATEGORIA`** del resto: el atributo común es `ID_Categoria`, que es **PK (superclave)** de `CATEGORIA` $\Rightarrow$ **sin pérdida**.
2. Al separar **`PRODUCTO`** del detalle: el atributo común es `SKU`, que es **PK (superclave)** de `PRODUCTO` $\Rightarrow$ **sin pérdida**.
3. Al separar **`EMPLEADO`** de las órdenes: el atributo común es `ID_Empleado`, que es **PK (superclave)** de `EMPLEADO` $\Rightarrow$ **sin pérdida**.
4. Al separar **`ORDEN_SALIDA`** de **`DETALLE_ORDEN`**: el atributo común es `ID_Orden`, que es **PK (superclave)** de `ORDEN_SALIDA` $\Rightarrow$ **sin pérdida**.

Como en los cuatro cortes el puente entre tablas es siempre la clave primaria de una de ellas, al unirlas con `JOIN` recuperamos exactamente cada hoja de despacho original, ni una tupla más ni una menos.

#### B. Preservación de dependencias funcionales
Cada dependencia funcional del conjunto original $F$ queda encapsulada **completa dentro de una sola tabla** del esquema normalizado:
* `ID_Categoria → Nombre, Nivel_Prioridad` vive entera en `CATEGORIA`.
* `SKU → Nombre, Largo_cm, Ancho_cm, Alto_cm, Peso_Kg, ID_Categoria` vive entera en `PRODUCTO`.
* `ID_Empleado → Nombre, Turno, Certificacion_Montacargas` vive entera en `EMPLEADO`.
* `ID_Orden → Fecha_Emision, Estatus, ID_Empleado` vive entera en `ORDEN_SALIDA`.
* `(ID_Orden, Numero_Linea) → SKU, Cantidad_Pedida` vive entera en `DETALLE_ORDEN`.

Al cumplirse que $(F_1 \cup F_2 \cup F_3 \cup F_4 \cup F_5)^+ = F^+$, PostgreSQL 16 puede validar todas las reglas del dominio de forma local mediante llaves primarias (`PRIMARY KEY`) y foráneas (`FOREIGN KEY`), sin tener que hacer uniones costosas en cada inserción o actualización.

### 5. Guion corto para defensa oral (30 segundos)
> *"La tabla `HOJA_DESPACHO_DENORMALIZADA` rompía 1FN por traer varias refacciones en un mismo registro; al aplanarla con clave `(ID_Orden, Numero_Linea)` rompía 2FN porque los datos de la orden y del empleado dependían solo de `ID_Orden`, y rompía 3FN por dependencias transitivas hacia `EMPLEADO`, `PRODUCTO` y `CATEGORIA`. Eso nos generaba duplicidad y anomalías al insertar, actualizar o borrar. La descompusimos en cinco tablas (`CATEGORIA`, `PRODUCTO`, `EMPLEADO`, `ORDEN_SALIDA` y `DETALLE_ORDEN`) garantizando **reunión sin pérdida** porque en cada corte el atributo común (`ID_Categoria`, `SKU`, `ID_Empleado`, `ID_Orden`) es clave primaria de una de las dos tablas, y garantizando **preservación de dependencias** porque cada regla funcional quedó íntegra dentro de su propia tabla."*

---
*Documento firmado electrónicamente por Mario Garcia Castillo.*
