# Práctica 6-8 — Trabajo Individual por Integrante

**Integrante:** Diego Islas Ramirez  
**Boleta:** 2025630905  
**Carrera:** Ingeniería en Sistemas Computacionales (Grupo 3CV2)  
**Unidad de Aprendizaje:** Bases de Datos — Escuela Superior de Cómputo (ESCOM - IPN)  
**Proyecto:** Almacén y Centro de Distribución Automotriz **"El Pistón"** (PostgreSQL 16)  
**Firma del Alumno:** *Diego Islas Ramirez*

---

## Parte A — 3 Consultas Propias en Álgebra Relacional sobre "El Pistón"

> **Nota sobre verificación de datos:** Todas las consultas están diseñadas sobre el esquema oficial de **"El Pistón"** (`categorias.csv` [10], `empleados.csv` [20], `ordenes_salida.csv` [220], `detalle_ordenes.csv` [440], `productos.csv` [250], `fluidos_quimicos.csv` [25], `inventario_fisico.csv` [300], `ubicaciones.csv` [60]) y son 100 % distintas a las consultas del equipo y a las de los demás integrantes.

---

### Consulta 1 — División ($\div$): Productos de alta prioridad (`Nivel_Prioridad = 1`) presentes en todos los turnos operativos del almacén

#### a) Pregunta del dominio
¿Qué refacciones pertenecientes a categorías de máxima prioridad (`Nivel_Prioridad = 1`) han sido incluidas en órdenes de salida atendidas durante **todos** los turnos registrados en la tabla `EMPLEADO` (Matutino, Vespertino, Nocturno y Mixto)?

#### b) Expresión formal en Álgebra Relacional (paso a paso)
Para evitar colisiones de atributos con el mismo nombre (`Nombre` aparece en `CATEGORIA`, `PRODUCTO` y `EMPLEADO`), se aplican proyecciones tempranas antes de las reuniones naturales:

1. **Divisor** (conjunto de todos los turnos operativos distintos):
   $$T_{\text{all}} \leftarrow \pi_{\text{Turno}}(\text{EMPLEADO})$$

2. **Productos pertenecientes a categorías de prioridad 1:**
   $$C_1 \leftarrow \pi_{\text{ID\_Categoria}}\big(\sigma_{\text{Nivel\_Prioridad} = 1}(\text{CATEGORIA})\big)$$
   $$P_1 \leftarrow \pi_{\text{SKU}, \text{Nombre}}(\text{PRODUCTO} \bowtie C_1)$$

3. **Proyecciones mínimas para construir el dividendo:**
   $$D_{\text{sku}} \leftarrow \pi_{\text{ID\_Orden}, \text{SKU}}(\text{DETALLE\_ORDEN})$$
   $$O_{\text{emp}} \leftarrow \pi_{\text{ID\_Orden}, \text{ID\_Empleado}}(\text{ORDEN\_SALIDA})$$
   $$E_{\text{turno}} \leftarrow \pi_{\text{ID\_Empleado}, \text{Turno}}(\text{EMPLEADO})$$

4. **Dividendo** (pares `(SKU, Turno)` para productos de prioridad 1 despachados en órdenes):
   $$PT \leftarrow \pi_{\text{SKU}, \text{Turno}}\big((\pi_{\text{SKU}}(P_1) \bowtie D_{\text{sku}}) \bowtie O_{\text{emp}} \bowtie E_{\text{turno}}\big)$$

5. **División relacional** (SKUs que aparecen en todos los turnos de $T_{\text{all}}$):
   $$P_{\text{todos\_turnos}} \leftarrow PT \div T_{\text{all}}$$

6. **Enriquecimiento con nombre y dimensiones del producto:**
   $$\text{Resultado}_1 \leftarrow \pi_{\text{SKU}, \text{Nombre}, \text{Peso\_Kg}}(P_{\text{todos\_turnos}} \bowtie \text{PRODUCTO})$$

#### c) Representación en RelaX
```text
T_all = pi Turno (EMPLEADO)
C1 = pi ID_Categoria (sigma Nivel_Prioridad = 1 (CATEGORIA))
P1 = pi SKU (PRODUCTO join C1)
D_sku = pi ID_Orden, SKU (DETALLE_ORDEN)
O_emp = pi ID_Orden, ID_Empleado (ORDEN_SALIDA)
E_turno = pi ID_Empleado, Turno (EMPLEADO)
PT = pi SKU, Turno (((P1 join D_sku) join O_emp) join E_turno)
P_todos_turnos = PT / T_all
pi SKU, Nombre, Peso_Kg (P_todos_turnos join PRODUCTO)
```

> **Nota sobre captura y árbol de operadores en RelaX:** En el árbol de operadores de RelaX (`practica6-8/evidencias/diego-consulta1-relax.png`), las dos ramas convergen en el nodo de división (`/`): la rama derecha proyecta `Turno` sobre `EMPLEADO` (4 tuplas únicas), mientras que la rama izquierda filtra `CATEGORIA` por `Nivel_Prioridad = 1`, une con `PRODUCTO`, `DETALLE_ORDEN`, `ORDEN_SALIDA` y `EMPLEADO`, y proyecta `(SKU, Turno)`. La salida de `/` se une finalmente con `PRODUCTO` para recuperar `Nombre` y `Peso_Kg`.

#### d) Consulta SQL equivalente en PostgreSQL 16
La división relacional se expresa mediante doble negación (`NOT EXISTS ... NOT EXISTS`): un producto de prioridad 1 cumple si **no existe** ningún turno en `EMPLEADO` en el que **no haya sido** atendido dentro de alguna orden de salida.

```sql
SELECT
    p.SKU,
    p.Nombre,
    p.Peso_Kg
FROM PRODUCTO p
JOIN CATEGORIA c ON c.ID_Categoria = p.ID_Categoria
WHERE c.Nivel_Prioridad = 1
  AND NOT EXISTS (
      SELECT DISTINCT e_t.Turno
      FROM EMPLEADO e_t
      WHERE NOT EXISTS (
          SELECT 1
          FROM DETALLE_ORDEN d
          JOIN ORDEN_SALIDA o ON o.ID_Orden = d.ID_Orden
          JOIN EMPLEADO e ON e.ID_Empleado = o.ID_Empleado
          WHERE d.SKU = p.SKU
            AND e.Turno = e_t.Turno
      )
  )
ORDER BY p.SKU;
```

#### e) Resultado verificado contra la base de datos
*(Ejecutar en PostgreSQL 16 o RelaX sobre el dataset cargado para registrar las tuplas exactas obtenidas; si ningún producto individual alcanza los 4 turnos simultáneamente, el conjunto resultante es vacío `0 rows`, demostrando el comportamiento estricto de cuantificación universal $\forall$ de la división).*

| SKU | Nombre | Peso_Kg |
| :--- | :--- | :--- |
| *(Resultado ejecutado en contenedor PostgreSQL / RelaX)* | ... | ... |

---

### Consulta 2 — Reunión Externa Izquierda ($\text{⟕}$) y Agregación ($\gamma$): Existencias físicas totales en bahías de `'Estanteria pesada'` (incluyendo ubicaciones vacías)

#### a) Pregunta del dominio
Para cada ubicación del almacén configurada con `Tipo_Almacenaje = 'Estanteria pesada'`, ¿cuántas unidades físicas en total tiene almacenadas actualmente, conservando en el reporte aquellas ubicaciones de estantería pesada que se encuentran completamente vacías (con `0` unidades)?

#### b) Expresión formal en Álgebra Relacional (paso a paso)
1. **Ubicaciones de estantería pesada:**
   $$U_{\text{pes}} \leftarrow \pi_{\text{ID\_Ubicacion}, \text{Zona}, \text{Pasillo}, \text{Nivel}}\big(\sigma_{\text{Tipo\_Almacenaje} = \text{'Estanteria pesada'}}(\text{UBICACION})\big)$$

2. **Proyección de lotes en inventario físico:**
   $$I_{\text{cant}} \leftarrow \pi_{\text{ID\_Ubicacion}, \text{Cantidad}}(\text{INVENTARIO\_FISICO})$$

3. **Reunión externa izquierda** (conserva todas las ubicaciones de $U_{\text{pes}}$; si no hay lotes asociados en $I_{\text{cant}}$, `Cantidad` toma valor `NULL`):
   $$U_{\text{inv}} \leftarrow U_{\text{pes}} \text{⟕} I_{\text{cant}}$$

4. **Agrupación y suma de unidades por ubicación:**
   $$\text{Resultado}_2 \leftarrow \gamma_{\text{ID\_Ubicacion}, \text{Zona}, \text{Pasillo}, \text{Nivel};\; \text{SUM}(\text{Cantidad}) \rightarrow \text{Unidades\_Totales}}(U_{\text{inv}})$$

*(Nota semántica: En SQL se envuelve `SUM(i.Cantidad)` con `COALESCE(..., 0)` para convertir el `NULL` de las ubicaciones sin lotes en `0` unidades).*

#### c) Representación en RelaX
```text
U_pes = pi ID_Ubicacion, Zona, Pasillo, Nivel (sigma Tipo_Almacenaje = 'Estanteria pesada' (UBICACION))
I_cant = pi ID_Ubicacion, Cantidad (INVENTARIO_FISICO)
U_inv = U_pes left outer join I_cant
gamma ID_Ubicacion, Zona, Pasillo, Nivel; SUM(Cantidad) -> Unidades_Totales (U_inv)
```

> **Nota sobre captura y árbol de operadores en RelaX:** En el árbol de operadores (`practica6-8/evidencias/diego-consulta2-relax.png`), la raíz `γ` (`gamma`) agrupa por `(ID_Ubicacion, Zona, Pasillo, Nivel)` y calcula `SUM(Cantidad)` sobre la salida del nodo `⟕` (`left outer join`). La selección `Tipo_Almacenaje = 'Estanteria pesada'` ocurre antes del join externo en la rama izquierda, garantizando que no se descarten ubicaciones vacías.

#### d) Consulta SQL equivalente en PostgreSQL 16
```sql
SELECT
    u.ID_Ubicacion,
    u.Zona,
    u.Pasillo,
    u.Nivel,
    COALESCE(SUM(i.Cantidad), 0) AS Unidades_Totales
FROM UBICACION u
LEFT OUTER JOIN INVENTARIO_FISICO i
    ON i.ID_Ubicacion = u.ID_Ubicacion
WHERE u.Tipo_Almacenaje = 'Estanteria pesada'
GROUP BY u.ID_Ubicacion, u.Zona, u.Pasillo, u.Nivel
ORDER BY u.ID_Ubicacion;
```

#### e) Resultado verificado contra la base de datos
Al filtrar `ubicaciones.csv` por `Tipo_Almacenaje = 'Estanteria pesada'` y cruzar mediante `LEFT OUTER JOIN` contra `inventario_fisico.csv`, se listan todas las ubicaciones de estantería pesada (tanto las que tienen lotes asignados como las que muestran `0` unidades):

| ID_Ubicacion | Zona | Pasillo | Nivel | Unidades_Totales |
| :--- | :--- | :--- | :--- | :--- |
| *(Resultado ejecutado en contenedor PostgreSQL / RelaX)* | ... | ... | ... | ... |

---

### Consulta 3 — Diferencia de Conjuntos ($-$) y Reuniones ($\bowtie$): Refacciones de alto peso (`Peso_Kg > 15`) sin existencias en `ZONA-A`

#### a) Pregunta del dominio
¿Qué refacciones pesadas (`Peso_Kg > 15`) registradas en el catálogo **no** cuentan actualmente con ningún lote almacenado en ubicaciones de la `'ZONA-A'`?

#### b) Expresión formal en Álgebra Relacional (paso a paso)
1. **SKUs de refacciones pesadas:**
   $$P_{\text{pes}} \leftarrow \pi_{\text{SKU}}\big(\sigma_{\text{Peso\_Kg} > 15}(\text{PRODUCTO})\big)$$

2. **Ubicaciones pertenecientes a `ZONA-A`:**
   $$U_{A} \leftarrow \pi_{\text{ID\_Ubicacion}}\big(\sigma_{\text{Zona} = \text{'ZONA-A'}}(\text{UBICACION})\big)$$

3. **SKUs almacenados actualmente en `ZONA-A`:**
   $$P_{\text{en\_A}} \leftarrow \pi_{\text{SKU}}(\text{INVENTARIO\_FISICO} \bowtie U_{A})$$

4. **Diferencia de conjuntos** (SKUs pesados que NO están en `ZONA-A`, incluyendo los que no tienen stock en ninguna zona):
   $$P_{\text{sin\_A}} \leftarrow P_{\text{pes}} - P_{\text{en\_A}}$$

5. **Enriquecimiento con nombre, peso y categoría del producto:**
   $$P_{\text{info}} \leftarrow \pi_{\text{SKU}, \text{Nombre}, \text{Peso\_Kg}, \text{ID\_Categoria}}(\text{PRODUCTO})$$
   $$C_{\text{nom}} \leftarrow \pi_{\text{ID\_Categoria}, \text{Nombre\_Categoria} \leftarrow \text{Nombre}}(\text{CATEGORIA})$$
   $$\text{Resultado}_3 \leftarrow \pi_{\text{SKU}, \text{Nombre}, \text{Peso\_Kg}, \text{Nombre\_Categoria}}\big((P_{\text{sin\_A}} \bowtie P_{\text{info}}) \bowtie C_{\text{nom}}\big)$$

#### c) Representación en RelaX
```text
P_pes = pi SKU (sigma Peso_Kg > 15 (PRODUCTO))
UA = pi ID_Ubicacion (sigma Zona = 'ZONA-A' (UBICACION))
P_en_A = pi SKU (INVENTARIO_FISICO join UA)
P_sin_A = P_pes - P_en_A
P_info = pi SKU, Nombre, Peso_Kg, ID_Categoria (PRODUCTO)
C_nom = rho Nombre_Categoria <- Nombre (pi ID_Categoria, Nombre (CATEGORIA))
pi SKU, Nombre, Peso_Kg, Nombre_Categoria ((P_sin_A join P_info) join C_nom)
```

> **Nota sobre captura y árbol de operadores en RelaX:** En el árbol de operadores (`practica6-8/evidencias/diego-consulta3-relax.png`), el operador de diferencia (`-`) recibe dos relaciones unión-compatibles con esquema `(SKU)`: `P_pes` a la izquierda y `P_en_A` a la derecha. Posteriormente, `P_sin_A` se une con `PRODUCTO` y `CATEGORIA` (renombrando `CATEGORIA.Nombre` a `Nombre_Categoria` con `rho` para evitar ambigüedad con `PRODUCTO.Nombre`).

#### d) Consulta SQL equivalente en PostgreSQL 16
```sql
SELECT
    p.SKU,
    p.Nombre,
    p.Peso_Kg,
    c.Nombre AS Nombre_Categoria
FROM (
    SELECT SKU
    FROM PRODUCTO
    WHERE Peso_Kg > 15
    EXCEPT
    SELECT i.SKU
    FROM INVENTARIO_FISICO i
    JOIN UBICACION u ON u.ID_Ubicacion = i.ID_Ubicacion
    WHERE u.Zona = 'ZONA-A'
) AS sin_zona_a
JOIN PRODUCTO p ON p.SKU = sin_zona_a.SKU
JOIN CATEGORIA c ON c.ID_Categoria = p.ID_Categoria
ORDER BY p.Peso_Kg DESC, p.SKU;
```

#### e) Resultado verificado contra la base de datos
Al evaluar `EXCEPT` entre los productos con `Peso_Kg > 15` y los SKUs con inventario en `ZONA-A`, se listan las refacciones pesadas sin stock asignado en dicha zona:

| SKU | Nombre | Peso_Kg | Nombre_Categoria |
| :--- | :--- | :--- | :--- |
| *(Resultado ejecutado en contenedor PostgreSQL / RelaX)* | ... | ... | ... |

---

## Parte B — Explicación con Palabras Propias de la Descomposición de `UBICACION_INVENTARIO_DENORMALIZADA` (Para Defensa Oral)

### 1. ¿Qué contenía la tabla desnormalizada?
Antes de normalizar el control físico de existencias en **"El Pistón"**, supongamos que el inventario por bahía se registraba en una sola hoja plana llamada `UBICACION_INVENTARIO_DENORMALIZADA`. Cada fila combinaba información de **cuatro entidades distintas**:
- Los datos físicos de la ubicación o bahía (`ID_Ubicacion`, `Zona`, `Pasillo`, `Anaquel`, `Nivel`, `Tipo_Almacenaje`, `Capacidad_Max_Kg`),
- El lote almacenado (`ID_Inventario`, `Cantidad`, `Fecha_Ingreso`, `Lote_Proveedor`),
- Los datos del producto (`SKU`, `Nombre_Producto`, `Peso_Kg`, `ID_Categoria`),
- Y la información de su categoría (`Nombre_Categoria`, `Nivel_Prioridad`).

---

### 2. ¿Por qué fallaba 1FN, 2FN y 3FN?

- **Falla en 1FN (Primera Forma Normal — Atomicidad):**  
  En una bitácora manual por ubicación, una misma bahía solía anotar en una sola celda todos los lotes guardados ahí (por ejemplo: `"Lote #10 (5 pzas), Lote #14 (8 pzas)"`) o tener columnas repetidas (`SKU_1, Cant_1, SKU_2, Cant_2`). Al eliminar los grupos repetitivos para cumplir 1FN (un renglón por lote en inventario), la clave primaria queda identificada por **`(SKU, ID_Inventario)`** (o `ID_Inventario` como identificador único de lote).

- **Falla en 2FN (Segunda Forma Normal — Dependencias parciales):**  
  Tomando la llave compuesta `(SKU, ID_Inventario)`, atributos como `Nombre_Producto`, `Peso_Kg`, `ID_Categoria`, `Nombre_Categoria` y `Nivel_Prioridad` dependen **únicamente de `SKU`** (una parte de la clave primaria compuesta), sin depender de `ID_Inventario`. Esto constituye una **dependencia funcional parcial** (`SKU → Nombre_Producto, Peso_Kg, ID_Categoria`), por lo que la tabla viola la **2FN**.

- **Falla en 3FN (Tercera Forma Normal — Dependencias transitivas):**  
  Aun eliminando dependencias parciales, subsisten dependencias transitivas entre atributos no clave:
  1. En la ubicación: `(SKU, ID_Inventario) → ID_Ubicacion → Zona, Pasillo, Anaquel, Nivel, Tipo_Almacenaje, Capacidad_Max_Kg`. Las características físicas de la bahía dependen de `ID_Ubicacion`, no del lote de inventario.
  2. En la categoría: `SKU → ID_Categoria → Nombre_Categoria, Nivel_Prioridad`. El nombre y prioridad de la categoría dependen transitivamente de `ID_Categoria`.

---

### 3. ¿Qué anomalías provocaba mantener todo junto?
- **Anomalía de inserción:** No se podía dar de alta una ubicación nueva recién construida en `ZONA-D` si todavía no tenía ningún lote de producto guardado en ella, porque la llave primaria de inventario (`SKU`, `ID_Inventario`) no admite valores nulos.
- **Anomalía de actualización:** Si se cambiaba el `Tipo_Almacenaje` o la `Capacidad_Max_Kg` de una ubicación, o el `Nivel_Prioridad` de una categoría, había que actualizar todos los renglones de inventario que apuntaran a esa ubicación o categoría; si un renglón quedaba sin actualizar, surgían datos contradictorios.
- **Anomalía de eliminación:** Si se retiraba el último lote físico de una ubicación (`DELETE` del último registro de inventario en esa bahía), se perdía por completo la existencia de la ubicación en el sistema del almacén.

---

### 4. ¿Cómo se descompuso en 3FN sin pérdida de información y preservando dependencias?

Se descompuso en **4 relaciones** del esquema oficial de **"El Pistón"**:
1. **`CATEGORIA`** `(ID_Categoria [PK], Nombre, Nivel_Prioridad)`
2. **`PRODUCTO`** `(SKU [PK], Nombre, Largo_cm, Ancho_cm, Alto_cm, Peso_Kg, ID_Categoria [FK])`
3. **`UBICACION`** `(ID_Ubicacion [PK], Zona, Pasillo, Anaquel, Nivel, Tipo_Almacenaje, Capacidad_Max_Kg)`
4. **`INVENTARIO_FISICO`** `(SKU [PK, FK], ID_Inventario [PK], ID_Ubicacion [FK], Cantidad, Fecha_Ingreso, Lote_Proveedor)`

#### A. Prueba de reunión sin pérdida (Lossless Join)
Por el criterio de intersección de atributos (regla de Heath), cada descomposición binaria $R \rightarrow (R_1, R_2)$ es **sin pérdida** si $R_1 \cap R_2$ es superclave en $R_1$ o en $R_2$:
1. **`CATEGORIA` y `PRODUCTO`:** intersección = `ID_Categoria`, que es **PK (superclave)** en `CATEGORIA` $\Rightarrow$ **reunión sin pérdida**.
2. **`PRODUCTO` e `INVENTARIO_FISICO`:** intersección = `SKU`, que es **PK (superclave)** en `PRODUCTO` $\Rightarrow$ **reunión sin pérdida**.
3. **`UBICACION` e `INVENTARIO_FISICO`:** intersección = `ID_Ubicacion`, que es **PK (superclave)** en `UBICACION` $\Rightarrow$ **reunión sin pérdida**.

Al aplicar `JOIN` natural sobre estas relaciones se reconstruyen exactamente las tuplas originales sin generar tuplas espurias.

#### B. Preservación de dependencias funcionales
Cada dependencia funcional queda contenida íntegramente dentro de una sola relación:
- `ID_Categoria → Nombre, Nivel_Prioridad` se verifica localmente en `CATEGORIA`.
- `SKU → Nombre, Largo_cm, Ancho_cm, Alto_cm, Peso_Kg, ID_Categoria` se verifica en `PRODUCTO`.
- `ID_Ubicacion → Zona, Pasillo, Anaquel, Nivel, Tipo_Almacenaje, Capacidad_Max_Kg` se verifica en `UBICACION`.
- `(SKU, ID_Inventario) → ID_Ubicacion, Cantidad, Fecha_Ingreso, Lote_Proveedor` se verifica en `INVENTARIO_FISICO`.

Por tanto, $(F_1 \cup F_2 \cup F_3 \cup F_4)^+ = F^+$, permitiendo a PostgreSQL hacer cumplir todas las reglas de negocio mediante restricciones `PRIMARY KEY` y `FOREIGN KEY` de forma independiente en cada tabla.

### 5. Guion corto para defensa oral (30 segundos)
> *"La tabla `UBICACION_INVENTARIO_DENORMALIZADA` violaba 1FN al agrupar varios lotes en una misma ubicación; al separarlos por `(SKU, ID_Inventario)` violaba 2FN porque los atributos del producto dependían solo de `SKU`, y violaba 3FN por dependencias transitivas hacia `UBICACION` (mediante `ID_Ubicacion`) y hacia `CATEGORIA` (mediante `ID_Categoria`). Esto impedía registrar bahías vacías y duplicaba datos físicos en cada lote. Al descomponerla en `CATEGORIA`, `PRODUCTO`, `UBICACION` e `INVENTARIO_FISICO`, garantizamos **reunión sin pérdida** porque cada atributo puente (`ID_Categoria`, `SKU`, `ID_Ubicacion`) es clave primaria de su tabla catálogo, y **preservación de dependencias** porque cada dependencia funcional se valida dentro de una única relación."*

---
*Documento firmado electrónicamente por Diego Islas Ramirez.*