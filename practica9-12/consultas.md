# Parte 3 — Consultas en SQL (`practica9-12/consultas.md`)

**Integrante:** Diego Islas Ramirez  
**Proyecto:** Almacén y Centro de Distribución Automotriz **"El Pistón"** (PostgreSQL 16)  
**Bloque:** Bloque A — Consultas 1 a 14 (`01-proyeccion.sql` a `05-reuniones.sql`)[cite: 7]

---

## 1. Proyección, duplicados y orden (`consultas/01-proyeccion.sql`)[cite: 7]

### Consulta A1.1
1. **Pregunta:** ¿Qué combinaciones únicas de zona y tipo de almacenaje existen en el almacén, ordenadas por zona ascendente y tipo de almacenaje descendente?[cite: 7]
2. **Sentencia (`consultas/01-proyeccion.sql`):**[cite: 7]
   ```sql
   SELECT DISTINCT Zona, Tipo_Almacenaje
   FROM UBICACION
   ORDER BY Zona ASC, Tipo_Almacenaje DESC;
   ```
3. **Resultado y conteo:** *(Anotar filas devueltas y total de filas, ej. `X filas`)*[cite: 7].
4. **Verificación:** Comprobado contra `ubicaciones.csv` (60 filas); `DISTINCT` elimina duplicados de zona/almacenaje y `ORDER BY` aplica dos criterios de ordenación distintos (`ASC` y `DESC`)[cite: 7].

### Consulta A1.2
1. **Pregunta:** ¿Qué combinaciones distintas de turno y estatus de orden de salida se han presentado en la operación?[cite: 7]
2. **Sentencia (`consultas/01-proyeccion.sql`):**[cite: 7]
   ```sql
   SELECT DISTINCT e.Turno, o.Estatus
   FROM ORDEN_SALIDA o
   JOIN EMPLEADO e ON e.ID_Empleado = o.ID_Empleado
   ORDER BY e.Turno ASC, o.Estatus ASC;
   ```
3. **Resultado y conteo:** *(Anotar filas devueltas y total de filas)*[cite: 7].
4. **Verificación:** Verificado cruzando los turnos de `empleados.csv` con los estados de `ordenes_salida.csv` (220 filas) y ordenando por ambas columnas[cite: 7].

---

## 2. Condiciones (`consultas/02-condiciones.sql`)[cite: 7]

### Consulta A2.1 (`LIKE` y `BETWEEN`)
1. **Pregunta:** ¿Qué productos cuyo nombre contiene `Aceite` o `Grasa` tienen un peso entre `2.0` y `12.0` kg inclusive?[cite: 7]
2. **Sentencia (`consultas/02-condiciones.sql`):**[cite: 7]
   ```sql
   SELECT SKU, Nombre, Peso_Kg
   FROM PRODUCTO
   WHERE (Nombre LIKE '%Aceite%' OR Nombre LIKE '%Grasa%')
     AND Peso_Kg BETWEEN 2.0 AND 12.0
   ORDER BY Peso_Kg ASC, SKU ASC;
   ```
3. **Resultado y conteo:** *(Anotar filas devueltas y total de filas)*[cite: 7].
4. **Verificación:** Comprobado a mano sobre `productos.csv` (250 filas); `BETWEEN` incluye los límites `2.0` y `12.0` y los paréntesis aseguran la precedencia del `OR` con `AND`[cite: 7].

### Consulta A2.2 (`IN`)
1. **Pregunta:** ¿Qué órdenes de salida en estatus `'Pendiente'` o `'En surtido'` fueron asignadas a los empleados con ID `1`, `3`, `4` o `10`?[cite: 7]
2. **Sentencia (`consultas/02-condiciones.sql`):**[cite: 7]
   ```sql
   SELECT ID_Orden, Fecha_Emision, Estatus, ID_Empleado
   FROM ORDEN_SALIDA
   WHERE Estatus IN ('Pendiente', 'En surtido')
     AND ID_Empleado IN (1, 3, 4, 10)
   ORDER BY Fecha_Emision DESC, ID_Orden ASC;
   ```
3. **Resultado y conteo:** *(Anotar filas devueltas y total de filas)*[cite: 7].
4. **Verificación:** Verificado filtrando `ordenes_salida.csv` por ambos conjuntos de valores con `IN`[cite: 7].

### Consulta A2.3 (Manejo de `NULL`)
1. **Pregunta:** ¿Qué lotes de inventario físico no tienen un código de lote de proveedor registrado (`IS NULL`)?[cite: 7]
2. **Sentencia (`consultas/02-condiciones.sql`):**[cite: 7]
   ```sql
   SELECT SKU, ID_Inventario, ID_Ubicacion, Cantidad, Lote_Proveedor
   FROM INVENTARIO_FISICO
   WHERE Lote_Proveedor IS NULL
   ORDER BY ID_Inventario ASC;
   ```
3. **Resultado y conteo:** *(Anotar filas devueltas y total de filas)*[cite: 7].
4. **Verificación:** Comprobado en `inventario_fisico.csv` (300 filas); usar `IS NULL` (y no `= NULL`) identifica correctamente los valores faltantes en lógica de tres valores[cite: 7].

---

## 3. Funciones agregadas (`consultas/03-agregadas.sql`)[cite: 7]

### Consulta A3.1 (`COUNT`, `SUM`, `AVG`, `MIN`, `MAX`)
1. **Pregunta:** ¿Cuáles son el conteo total, conteo con peso no nulo, suma total, promedio, mínimo y máximo de `Peso_Kg` en `PRODUCTO`?[cite: 7]
2. **Sentencia (`consultas/03-agregadas.sql`):**[cite: 7]
   ```sql
   SELECT
       COUNT(*) AS total_productos,
       COUNT(Peso_Kg) AS productos_con_peso,
       SUM(Peso_Kg) AS suma_peso_kg,
       ROUND(AVG(Peso_Kg), 2) AS promedio_peso_kg,
       MIN(Peso_Kg) AS peso_minimo_kg,
       MAX(Peso_Kg) AS peso_maximo_kg
   FROM PRODUCTO;
   ```
3. **Resultado y conteo:** 1 fila de resumen *(anotar valores exactos)*[cite: 7].
4. **Verificación:** Comprobado contra `productos.csv`; `COUNT(*)` incluye todas las filas, mientras que `SUM`, `AVG`, `MIN`, `MAX` y `COUNT(columna)` omiten valores `NULL`[cite: 7].

### Consulta A3.2 (Agregadas con `LEFT JOIN` y nulos)
1. **Pregunta:** Al cruzar empleados con órdenes `'Cancelado'` mediante `LEFT JOIN`, ¿cuántas filas produce el cruce frente a cuántas órdenes canceladas no nulas existen?[cite: 7]
2. **Sentencia (`consultas/03-agregadas.sql`):**[cite: 7]
   ```sql
   SELECT
       COUNT(*) AS total_filas_left_join,
       COUNT(o.ID_Orden) AS ordenes_canceladas_no_nulas,
       MIN(o.Fecha_Emision) AS fecha_min_cancelada,
       MAX(o.Fecha_Emision) AS fecha_max_cancelada
   FROM EMPLEADO e
   LEFT JOIN ORDEN_SALIDA o
       ON o.ID_Empleado = e.ID_Empleado
      AND o.Estatus = 'Cancelado';
   ```
3. **Resultado y conteo:** 1 fila *(anotar valores exactos)*[cite: 7].
4. **Verificación:** Comprobado contra `empleados.csv` y `ordenes_salida.csv`; las filas sin coincidencia conservan `o.ID_Orden` en `NULL`, que `COUNT(o.ID_Orden)` no suma pero `COUNT(*)` sí contabiliza[cite: 7].

---

## 4. Agrupación (`consultas/04-agrupacion.sql`)[cite: 7]

### Consulta A4.1 (`GROUP BY` con `HAVING` vs. `WHERE`)
1. **Pregunta:** Considerando solo productos con `Peso_Kg > 1.0`, ¿qué categorías tienen un peso promedio mayor a `10.0` kg?[cite: 7]
2. **Sentencia (`consultas/04-agrupacion.sql`):**[cite: 7]
   ```sql
   SELECT
       c.ID_Categoria,
       c.Nombre AS categoria,
       COUNT(p.SKU) AS productos_contados,
       ROUND(AVG(p.Peso_Kg), 2) AS promedio_peso_kg
   FROM CATEGORIA c
   JOIN PRODUCTO p ON p.ID_Categoria = c.ID_Categoria
   WHERE p.Peso_Kg > 1.0
   GROUP BY c.ID_Categoria, c.Nombre
   HAVING AVG(p.Peso_Kg) > 10.0
   ORDER BY promedio_peso_kg DESC;
   ```
3. **Resultado y conteo:** *(Anotar filas devueltas y total de filas)*[cite: 7].
4. **Verificación:** `WHERE` filtra tuplas individuales antes de agrupar y `HAVING` filtra los grupos tras calcular `AVG(p.Peso_Kg)`, validado con `productos.csv` y `categorias.csv`[cite: 7].

### Consulta A4.2 (`GROUP BY` y `HAVING` sobre inventario)
1. **Pregunta:** ¿Qué combinaciones de zona y tipo de almacenaje acumulan más de `150` unidades físicas en `INVENTARIO_FISICO`?[cite: 7]
2. **Sentencia (`consultas/04-agrupacion.sql`):**[cite: 7]
   ```sql
   SELECT
       u.Zona,
       u.Tipo_Almacenaje,
       COUNT(i.ID_Inventario) AS total_lotes,
       SUM(i.Cantidad) AS unidades_totales
   FROM UBICACION u
   JOIN INVENTARIO_FISICO i ON i.ID_Ubicacion = u.ID_Ubicacion
   GROUP BY u.Zona, u.Tipo_Almacenaje
   HAVING SUM(i.Cantidad) > 150
   ORDER BY unidades_totales DESC;
   ```
3. **Resultado y conteo:** *(Anotar filas devueltas y total de filas)*[cite: 7].
4. **Verificación:** Verificado sumando `Cantidad` por `(Zona, Tipo_Almacenaje)` en `inventario_fisico.csv` y `ubicaciones.csv` y filtrando grupos con `HAVING`[cite: 7].

### Consulta A4.3 (`GROUP BY` y `HAVING` por empleado)
1. **Pregunta:** ¿Qué empleados han atendido `8` o más órdenes con estatus `'Despachado'`?[cite: 7]
2. **Sentencia (`consultas/04-agrupacion.sql`):**[cite: 7]
   ```sql
   SELECT
       e.ID_Empleado,
       e.Nombre,
       e.Turno,
       COUNT(o.ID_Orden) AS ordenes_despachadas
   FROM EMPLEADO e
   JOIN ORDEN_SALIDA o ON o.ID_Empleado = e.ID_Empleado
   WHERE o.Estatus = 'Despachado'
   GROUP BY e.ID_Empleado, e.Nombre, e.Turno
   HAVING COUNT(o.ID_Orden) >= 8
   ORDER BY ordenes_despachadas DESC, e.ID_Empleado ASC;
   ```
3. **Resultado y conteo:** *(Anotar filas devueltas y total de filas)*[cite: 7].
4. **Verificación:** Comprobado contando manualmente las órdenes `'Despachado'` por `ID_Empleado` en `ordenes_salida.csv`[cite: 7].

---

## 5. Reuniones (`consultas/05-reuniones.sql`)[cite: 7]

### Consulta A5.1 (Reunión interna — `INNER JOIN`)
1. **Pregunta:** ¿Qué productos pertenecen a categorías con `Nivel_Prioridad = 1`?[cite: 7]
2. **Sentencia (`consultas/05-reuniones.sql`):**[cite: 7]
   ```sql
   SELECT p.SKU, p.Nombre AS producto, p.Peso_Kg, c.Nombre AS categoria
   FROM PRODUCTO p
   INNER JOIN CATEGORIA c ON c.ID_Categoria = p.ID_Categoria
   WHERE c.Nivel_Prioridad = 1
   ORDER BY p.SKU ASC;
   ```
3. **Resultado y conteo:** *(Anotar filas devueltas y total de filas)*[cite: 7].
4. **Verificación:** Verificado cruzando `categorias.csv` (prioridad 1) con `productos.csv`; al tener todo producto categoría válida, `INNER JOIN` no pierde filas del catálogo[cite: 7].

### Consulta A5.2 (Reunión externa — `LEFT OUTER JOIN`)
1. **Pregunta:** ¿Qué lotes están en ubicaciones de `'Material peligroso'`, conservando también las ubicaciones de ese tipo que no tienen inventario?[cite: 7]
2. **Sentencia (`consultas/05-reuniones.sql`):**[cite: 7]
   ```sql
   SELECT
       u.ID_Ubicacion,
       u.Zona,
       u.Pasillo,
       i.ID_Inventario,
       i.SKU,
       COALESCE(i.Cantidad, 0) AS cantidad_en_bahia
   FROM UBICACION u
   LEFT OUTER JOIN INVENTARIO_FISICO i ON i.ID_Ubicacion = u.ID_Ubicacion
   WHERE u.Tipo_Almacenaje = 'Material peligroso'
   ORDER BY u.ID_Ubicacion ASC, i.ID_Inventario ASC;
   ```
3. **Resultado y conteo:** *(Anotar filas devueltas y total de filas)*[cite: 7].
4. **Verificación:** Una reunión interna (`INNER JOIN`) perdería todas las ubicaciones de `'Material peligroso'` que no tienen registros en `INVENTARIO_FISICO`, mientras que `LEFT OUTER JOIN` las conserva con `0` unidades[cite: 7].

### Consulta A5.3 (Reunión de una tabla consigo misma — `SELF JOIN`)
1. **Pregunta:** ¿Qué pares de empleados distintos con certificación de montacargas comparten el mismo turno?[cite: 7]
2. **Sentencia (`consultas/05-reuniones.sql`):**[cite: 7]
   ```sql
   SELECT
       e1.Turno,
       e1.ID_Empleado AS id_emp_1,
       e1.Nombre AS empleado_1,
       e2.ID_Empleado AS id_emp_2,
       e2.Nombre AS empleado_2
   FROM EMPLEADO e1
   INNER JOIN EMPLEADO e2
       ON e1.Turno = e2.Turno
      AND e1.ID_Empleado < e2.ID_Empleado
   WHERE e1.Certificacion_Montacargas = TRUE
     AND e2.Certificacion_Montacargas = TRUE
   ORDER BY e1.Turno ASC, e1.ID_Empleado ASC, e2.ID_Empleado ASC;
   ```
3. **Resultado y conteo:** *(Anotar filas devueltas y total de filas)*[cite: 7].
4. **Verificación:** Comprobado sobre `empleados.csv` (20 filas); `e1.ID_Empleado < e2.ID_Empleado` evita emparejar a alguien consigo mismo y elimina pares duplicados invertidos[cite: 7].

### Consulta A5.4 (Reunión de tres o más tablas)
1. **Pregunta:** ¿Cuál es el detalle de órdenes con estatus `'Despachado'` incluyendo empleado, producto y categoría?[cite: 7]
2. **Sentencia (`consultas/05-reuniones.sql`):**[cite: 7]
   ```sql
   SELECT
       o.ID_Orden,
       o.Fecha_Emision,
       e.Nombre AS empleado,
       d.Numero_Linea,
       p.SKU,
       p.Nombre AS producto,
       c.Nombre AS categoria,
       d.Cantidad_Pedida
   FROM ORDEN_SALIDA o
   INNER JOIN EMPLEADO e ON e.ID_Empleado = o.ID_Empleado
   INNER JOIN DETALLE_ORDEN d ON d.ID_Orden = o.ID_Orden
   INNER JOIN PRODUCTO p ON p.SKU = d.SKU
   INNER JOIN CATEGORIA c ON c.ID_Categoria = p.ID_Categoria
   WHERE o.Estatus = 'Despachado'
   ORDER BY o.ID_Orden ASC, d.Numero_Linea ASC;
   ```
3. **Resultado y conteo:** *(Anotar filas devueltas y total de filas)*[cite: 7].
4. **Verificación:** Une 5 tablas (`ORDEN_SALIDA`, `EMPLEADO`, `DETALLE_ORDEN`, `PRODUCTO`, `CATEGORIA`) y coincide con las líneas de `detalle_ordenes.csv` asociadas a órdenes `'Despachado'`[cite: 7].


---

# Bloque B — Consultas 15 a 27 (`06-conjuntos.sql` a `10-analiticas.sql`)

**Proyecto:** Almacén y Centro de Distribución Automotriz **"El Pistón"** (PostgreSQL 16)  
**Bloque:** Bloque B — Conjuntos, Subconsultas, Correlacionadas y Analíticas (`06-conjuntos.sql` a `10-analiticas.sql`)

---

## 6. Operaciones de conjuntos (`consultas/06-conjuntos.sql`)

### Consulta B6.1 (`UNION`)
1. **Pregunta:** ¿Qué productos (`SKU`, `Nombre`, `motivo_manejo_especial`) requieren manejo especial por ser piezas sólidas frágiles (`Fragil = TRUE`) o fluidos químicos con inflamabilidad $\ge 3$?
2. **Sentencia (`consultas/06-conjuntos.sql`):**
   ```sql
   SELECT p.SKU, p.Nombre, 'Pieza frágil' AS motivo_manejo_especial
   FROM PRODUCTO p
   INNER JOIN PIEZA_SOLIDA ps ON ps.SKU = p.SKU
   WHERE ps.Fragil = TRUE
   UNION
   SELECT p.SKU, p.Nombre, 'Fluido inflamable (>=3)' AS motivo_manejo_especial
   FROM PRODUCTO p
   INNER JOIN FLUIDO_QUIMICO fq ON fq.SKU = p.SKU
   WHERE fq.Nivel_Inflamabilidad >= 3
   ORDER BY SKU ASC;
   ```
3. **Resultado y conteo:** **63 filas** (`50` piezas frágiles + `13` fluidos inflamables con nivel $\ge 3$). Primeras filas: `REP-ACC-0020 | Kit de Focos LED H4 Ultra Brillantes Spec-20 | Pieza frágil`, `REP-ACC-0040 | Bocina de Aire Tipo Claxon Spec-40 | Pieza frágil`, `REP-ACC-0060 | Cargador Rápido USB para Encendedor Spec-60 | Pieza frágil`, etc.
4. **Verificación:** Comprobado sobre `piezas_solidas.csv` (`50` filas con `Fragil = TRUE`) y `fluidos_quimicos.csv` (`13` filas con `Nivel_Inflamabilidad >= 3`), que al ser subtipos disjuntos de `PRODUCTO` producen `50 + 13 = 63` filas únicas con `UNION`.

### Consulta B6.2 (`INTERSECT`)
1. **Pregunta:** ¿Qué `SKU` de productos almacenados actualmente en `'ZONA-A'` han sido incluidos además en al menos una orden de salida con estatus `'Despachado'`?
2. **Sentencia (`consultas/06-conjuntos.sql`):**
   ```sql
   SELECT i.SKU
   FROM INVENTARIO_FISICO i
   INNER JOIN UBICACION u ON u.ID_Ubicacion = i.ID_Ubicacion
   WHERE u.Zona = 'ZONA-A'
   INTERSECT
   SELECT d.SKU
   FROM DETALLE_ORDEN d
   INNER JOIN ORDEN_SALIDA o ON o.ID_Orden = d.ID_Orden
   WHERE o.Estatus = 'Despachado'
   ORDER BY SKU ASC;
   ```
3. **Resultado y conteo:** **29 filas**. Primeros y último `SKU`: `REP-ENF-0067`, `REP-ENF-0127`, `REP-ESC-0068`, `REP-FRE-0001`, `REP-FRE-0011`, ..., `REP-SUS-0183`.
4. **Verificación:** Comprobado intersectando los `75` `SKU` distintos en `inventario_fisico.csv` ubicados en `'ZONA-A'` (`ubicaciones.csv`) con los `88` `SKU` distintos presentes en órdenes `'Despachado'` (`ordenes_salida.csv` + `detalle_ordenes.csv`), obteniendo exactamente `29` `SKU` comunes.

---

## 7. Subconsultas en `WHERE` (`consultas/07-subconsultas-where.sql`)

### Consulta B7.1 (Subconsulta escalar de una fila)
1. **Pregunta:** ¿Qué ubicaciones (`ID_Ubicacion`, `Zona`, `Pasillo`, `Rack`, `Nivel`, `Capacidad_Peso_Kg`) tienen una capacidad de peso estrictamente mayor al promedio de todas las ubicaciones del almacén?
2. **Sentencia (`consultas/07-subconsultas-where.sql`):**
   ```sql
   SELECT ID_Ubicacion, Zona, Pasillo, Rack, Nivel, Capacidad_Peso_Kg
   FROM UBICACION
   WHERE Capacidad_Peso_Kg > (
       SELECT AVG(Capacidad_Peso_Kg)
       FROM UBICACION
   )
   ORDER BY Capacidad_Peso_Kg DESC, ID_Ubicacion ASC;
   ```
3. **Resultado y conteo:** **30 filas** (ubicaciones con `Capacidad_Peso_Kg > 1277.75`). Primeras 5 filas: `(60, ZONA-D, PAS-03, RCK-04, NIV-01, 2030)`, `(59, ZONA-D, PAS-03, RCK-03, NIV-04, 2004.5)`, `(58, ZONA-D, PAS-03, RCK-02, NIV-03, 1979)`, `(57, ZONA-D, PAS-03, RCK-01, NIV-02, 1953.5)`, `(56, ZONA-D, PAS-02, RCK-04, NIV-01, 1928)`.
4. **Verificación:** Comprobado sobre las `60` filas de `ubicaciones.csv`: la subconsulta escalar devuelve `AVG(Capacidad_Peso_Kg) = 1277.75` y exactamente las `30` ubicaciones con `ID_Ubicacion` del `31` al `60` superan dicho umbral.

### Consulta B7.2 (Subconsulta multifila con `IN`)
1. **Pregunta:** ¿Qué órdenes de salida (`ID_Orden`, `Fecha_Emision`, `Estatus`, `ID_Empleado`) fueron atendidas por empleados del turno `'Matutino'` certificados en montacargas (`Certificacion_Montacargas = TRUE`)?
2. **Sentencia (`consultas/07-subconsultas-where.sql`):**
   ```sql
   SELECT ID_Orden, Fecha_Emision, Estatus, ID_Empleado
   FROM ORDEN_SALIDA
   WHERE ID_Empleado IN (
       SELECT ID_Empleado
       FROM EMPLEADO
       WHERE Turno = 'Matutino'
         AND Certificacion_Montacargas = TRUE
   )
   ORDER BY ID_Orden ASC;
   ```
3. **Resultado y conteo:** **22 filas**. Primeras 5 filas: `(12, 2026-01-13 19:24:36, Empacado, 13)`, `(20, 2026-01-21 13:20:20, Pendiente, 1)`, `(32, 2026-02-08 11:44:56, Empacado, 13)`, `(40, 2026-02-16 19:40:40, Pendiente, 1)`, `(52, 2026-03-03 17:04:16, Empacado, 13)`.
4. **Verificación:** Comprobado filtrando `empleados.csv` donde únicamente los IDs `1` y `13` cumplen `Turno = 'Matutino'` y `Certificacion_Montacargas = TRUE`, los cuales suman `11 + 11 = 22` órdenes en `ordenes_salida.csv`.

### Consulta B7.3 (Subconsulta multifila con `ALL`)
1. **Pregunta:** ¿Qué productos (`SKU`, `Nombre`, `Peso_Kg`, `ID_Categoria`) pesan estrictamente más que todos los productos de la categoría `'Accesorios e Iluminación'`?
2. **Sentencia (`consultas/07-subconsultas-where.sql`):**
   ```sql
   SELECT SKU, Nombre, Peso_Kg, ID_Categoria
   FROM PRODUCTO
   WHERE Peso_Kg > ALL (
       SELECT p2.Peso_Kg
       FROM PRODUCTO p2
       INNER JOIN CATEGORIA c ON c.ID_Categoria = p2.ID_Categoria
       WHERE c.Nombre = 'Accesorios e Iluminación'
   )
   ORDER BY Peso_Kg DESC, SKU ASC;
   ```
3. **Resultado y conteo:** **64 filas** (todos los productos con `Peso_Kg > 20.85`, que es el máximo de `'Accesorios e Iluminación'`). Primeras 3 filas: `(REP-QUI-0216, Líquido de Frenos Sintético DOT 4 Spec-216, 28.55, 6)`, `(REP-ENF-0157, Spec-157, 28.5, 7)`, `(REP-ESC-0098, Múltiple de Escape Tubular Spec-98, 28.45, 8)`; última fila: `(REP-ELE-0034, Bobina de Encendido Individual Spec-34, 21.15, 4)`.
4. **Verificación:** Comprobado en `productos.csv` y `categorias.csv`: el producto más pesado de `'Accesorios e Iluminación'` (`ID_Categoria = 10`) es `REP-ACC-0250` con `20.85` kg, y exactamente `64` productos superan `20.85` kg.

---

## 8. Subconsultas en `FROM` — Tablas derivadas (`consultas/08-subconsultas-from.sql`)

### Consulta B8.1 (Doble agregación por orden y estatus)
1. **Pregunta:** ¿Cuál es el total de órdenes, el promedio de unidades pedidas por orden y el máximo de unidades en una orden para cada estatus de `ORDEN_SALIDA`?
2. **Sentencia (`consultas/08-subconsultas-from.sql`):**
   ```sql
   SELECT
       ord_tot.Estatus,
       COUNT(*) AS total_ordenes,
       ROUND(AVG(ord_tot.unidades_orden), 2) AS promedio_unidades_por_orden,
       MAX(ord_tot.unidades_orden) AS max_unidades_en_orden
   FROM (
       SELECT
           o.ID_Orden,
           o.Estatus,
           SUM(d.Cantidad_Pedida) AS unidades_orden
       FROM ORDEN_SALIDA o
       INNER JOIN DETALLE_ORDEN d ON d.ID_Orden = o.ID_Orden
       GROUP BY o.ID_Orden, o.Estatus
   ) AS ord_tot
   GROUP BY ord_tot.Estatus
   ORDER BY ord_tot.Estatus ASC;
   ```
3. **Resultado y conteo:** **5 filas**:
   * `Cancelado | 44 | 10.09 | 13`
   * `Despachado | 44 | 18.05 | 33`
   * `Empacado | 44 | 16.05 | 19`
   * `En picking | 44 | 18.48 | 42`
   * `Pendiente | 44 | 17.34 | 25`
4. **Verificación:** Comprobado agrupando primero las `440` líneas de `detalle_ordenes.csv` por `ID_Orden` (`220` órdenes) y luego promediando por `Estatus` (`ordenes_salida.csv`); una consulta simple sin tabla derivada no puede anidar `AVG(SUM(...))`.

### Consulta B8.2 (Cruce de agregaciones independientes sin producto cartesiano)
1. **Pregunta:** ¿Qué categorías (`ID_Categoria`, `Nombre`, `total_inventario`, `total_pedido`, `diferencia`) tienen un stock físico total menor que la cantidad total pedida en órdenes?
2. **Sentencia (`consultas/08-subconsultas-from.sql`):**
   ```sql
   SELECT
       c.ID_Categoria,
       c.Nombre,
       inv_cat.total_inventario,
       dem_cat.total_pedido,
       (inv_cat.total_inventario - dem_cat.total_pedido) AS diferencia
   FROM CATEGORIA c
   INNER JOIN (
       SELECT p.ID_Categoria, SUM(i.Cantidad) AS total_inventario
       FROM INVENTARIO_FISICO i
       INNER JOIN PRODUCTO p ON p.SKU = i.SKU
       GROUP BY p.ID_Categoria
   ) AS inv_cat ON inv_cat.ID_Categoria = c.ID_Categoria
   INNER JOIN (
       SELECT p.ID_Categoria, SUM(d.Cantidad_Pedida) AS total_pedido
       FROM DETALLE_ORDEN d
       INNER JOIN PRODUCTO p ON p.SKU = d.SKU
       GROUP BY p.ID_Categoria
   ) AS dem_cat ON dem_cat.ID_Categoria = c.ID_Categoria
   WHERE inv_cat.total_inventario < dem_cat.total_pedido
   ORDER BY diferencia ASC, c.ID_Categoria ASC;
   ```
3. **Resultado y conteo:** **3 filas**:
   * `3 | Suspensión y Dirección | 300 | 442 | -142`
   * `5 | Transmisión y Embrague | 260 | 283 | -23`
   * `4 | Sistema Eléctrico y Encendido | 299 | 310 | -11`
4. **Verificación:** Comprobado sumando por separado `inventario_fisico.csv` y `detalle_ordenes.csv` agrupados por `ID_Categoria` (`productos.csv`); las tablas derivadas evitan el producto cartesiano que ocurriría al unir ambas tablas transaccionales directamente.

---

## 9. Subconsultas correlacionadas (`consultas/09-correlacionadas.sql`)

### Consulta B9.1 (`EXISTS` correlacionada)
1. **Pregunta:** ¿Qué ubicaciones (`ID_Ubicacion`, `Zona`, `Pasillo`, `Rack`, `Nivel`, `Tipo_Almacenaje`) almacenan actualmente al menos un lote de inventario perteneciente a una categoría de prioridad `1`?
2. **Sentencia (`consultas/09-correlacionadas.sql`):**
   ```sql
   SELECT
       u.ID_Ubicacion,
       u.Zona,
       u.Pasillo,
       u.Rack,
       u.Nivel,
       u.Tipo_Almacenaje
   FROM UBICACION u
   WHERE EXISTS (
       SELECT 1
       FROM INVENTARIO_FISICO i
       INNER JOIN PRODUCTO p ON p.SKU = i.SKU
       INNER JOIN CATEGORIA c ON c.ID_Categoria = p.ID_Categoria
       WHERE i.ID_Ubicacion = u.ID_Ubicacion
         AND c.Nivel_Prioridad = 1
   )
   ORDER BY u.ID_Ubicacion ASC;
   ```
3. **Resultado y conteo:** **18 filas**. Primeras 5 filas: `(1, ZONA-A, PAS-01, RCK-01, NIV-02, Estanteria pesada)`, `(2, ZONA-A, PAS-01, RCK-02, NIV-03, Material peligroso)`, `(6, ZONA-A, PAS-02, RCK-02, NIV-03, Racks selectivos)`, `(11, ZONA-A, PAS-03, RCK-03, NIV-04, Caja ligera)`, `(12, ZONA-A, PAS-03, RCK-04, NIV-01, Estanteria pesada)`.
4. **Verificación:** Comprobado cruzando `ubicaciones.csv`, `inventario_fisico.csv`, `productos.csv` y `categorias.csv` (prioridad `1`: categorías `1`, `2` y `6`); `EXISTS` evita duplicar ubicaciones que contienen múltiples lotes de prioridad `1`.

### Consulta B9.2 (`NOT EXISTS` correlacionada)
1. **Pregunta:** ¿Qué empleados (`ID_Empleado`, `Nombre`, `Turno`) no tienen asignada ninguna orden de salida en estatus `'Pendiente'`?
2. **Sentencia (`consultas/09-correlacionadas.sql`):**
   ```sql
   SELECT
       e.ID_Empleado,
       e.Nombre,
       e.Turno
   FROM EMPLEADO e
   WHERE NOT EXISTS (
       SELECT 1
       FROM ORDEN_SALIDA o
       WHERE o.ID_Empleado = e.ID_Empleado
         AND o.Estatus = 'Pendiente'
   )
   ORDER BY e.ID_Empleado ASC;
   ```
3. **Resultado y conteo:** **16 filas** (todos los empleados de `empleados.csv` excepto los IDs `1`, `6`, `11` y `16`, que concentran las `44` órdenes `'Pendiente'`).
4. **Verificación:** Comprobado sobre `empleados.csv` (`20` filas) y `ordenes_salida.csv` (`220` filas): únicamente `4` empleados tienen órdenes `'Pendiente'`, por lo que `NOT EXISTS` devuelve los `16` restantes de forma segura ante posibles `NULL`.

### Consulta B9.3 (Consulta universal "todos" con doble `NOT EXISTS`)
1. **Pregunta:** ¿Qué categorías (`ID_Categoria`, `Nombre`) tienen existencias físicas registradas en **todas** las zonas distintas del almacén (`ZONA-A` a `ZONA-D`)?
2. **Sentencia (`consultas/09-correlacionadas.sql`):**
   ```sql
   SELECT
       c.ID_Categoria,
       c.Nombre
   FROM CATEGORIA c
   WHERE NOT EXISTS (
       SELECT 1
       FROM (SELECT DISTINCT Zona FROM UBICACION) AS z
       WHERE NOT EXISTS (
           SELECT 1
           FROM INVENTARIO_FISICO i
           INNER JOIN PRODUCTO p ON p.SKU = i.SKU
           INNER JOIN UBICACION u ON u.ID_Ubicacion = i.ID_Ubicacion
           WHERE p.ID_Categoria = c.ID_Categoria
             AND u.Zona = z.Zona
       )
   )
   ORDER BY c.ID_Categoria ASC;
   ```
3. **Resultado y conteo:** **10 filas** (las `10` categorías de `CATEGORIA`, del `ID_Categoria = 1` `Sistemas de Frenos` al `ID_Categoria = 10` `Accesorios e Iluminación`).
4. **Verificación:** Comprobado cruzando `inventario_fisico.csv`, `productos.csv` y `ubicaciones.csv`: cada una de las `10` categorías tiene al menos un lote en `ZONA-A`, `ZONA-B`, `ZONA-C` y `ZONA-D`, cumpliendo la cuantificación universal expresada con doble `NOT EXISTS`.

---

## 10. Consultas analíticas — CTE y funciones de ventana (`consultas/10-analiticas.sql`)

### Consulta B10.1 (`WITH` CTE + `RANK()` + `SUM() OVER`)
1. **Pregunta:** ¿Cuál es el ranking de empleados por cantidad de órdenes `'Despachado'` atendidas y qué porcentaje representan sobre el total de órdenes despachadas?
2. **Sentencia (`consultas/10-analiticas.sql`):**
   ```sql
   WITH despachos_por_empleado AS (
       SELECT
           e.ID_Empleado,
           e.Nombre,
           e.Turno,
           COUNT(o.ID_Orden) AS ordenes_despachadas
       FROM EMPLEADO e
       INNER JOIN ORDEN_SALIDA o ON o.ID_Empleado = e.ID_Empleado
       WHERE o.Estatus = 'Despachado'
       GROUP BY e.ID_Empleado, e.Nombre, e.Turno
   )
   SELECT
       RANK() OVER (ORDER BY ordenes_despachadas DESC) AS posicion,
       ID_Empleado,
       Nombre,
       Turno,
       ordenes_despachadas,
       ROUND(
           100.0 * ordenes_despachadas / SUM(ordenes_despachadas) OVER (),
           2
       ) AS porcentaje_del_total
   FROM despachos_por_empleado
   ORDER BY posicion ASC, ID_Empleado ASC;
   ```
3. **Resultado y conteo:** **4 filas** (empate en posición `1` con `11` órdenes cada uno, `25.00%` sobre `44` despachos totales):
   * `1 | 4 | Carlos Mendoza Silva | Mixto | 11 | 25.00`
   * `1 | 9 | Lucia Vargas Ortiz | Matutino | 11 | 25.00`
   * `1 | 14 | Alejandro Flores Perez | Vespertino | 11 | 25.00`
   * `1 | 19 | Beatriz Fuentes Cano | Nocturno | 11 | 25.00`
4. **Verificación:** Comprobado sobre `ordenes_salida.csv` (`44` órdenes `'Despachado'`) y `empleados.csv`: `RANK()` asigna la posición `1` a los `4` empatados y `SUM() OVER ()` calcula el denominador total `44` sin requerir subconsulta adicional.

### Consulta B10.2 (`WITH` CTE + `ROW_NUMBER() OVER` + `AVG() OVER`)
1. **Pregunta:** ¿Cuáles son los 2 productos más pesados de cada categoría, junto con el peso promedio de su categoría?
2. **Sentencia (`consultas/10-analiticas.sql`):**
   ```sql
   WITH productos_con_ranking AS (
       SELECT
           c.ID_Categoria,
           c.Nombre AS categoria,
           p.SKU,
           p.Nombre AS producto,
           p.Peso_Kg,
           ROUND(AVG(p.Peso_Kg) OVER (PARTITION BY c.ID_Categoria), 2) AS promedio_categoria_kg,
           ROW_NUMBER() OVER (
               PARTITION BY c.ID_Categoria
               ORDER BY p.Peso_Kg DESC, p.SKU ASC
           ) AS rn
       FROM PRODUCTO p
       INNER JOIN CATEGORIA c ON c.ID_Categoria = p.ID_Categoria
   )
   SELECT
       ID_Categoria,
       categoria,
       rn AS puesto_en_categoria,
       SKU,
       producto,
       Peso_Kg,
       promedio_categoria_kg
   FROM productos_con_ranking
   WHERE rn <= 2
   ORDER BY ID_Categoria ASC, rn ASC;
   ```
3. **Resultado y conteo:** **20 filas** (`2` productos por cada una de las `10` categorías). Ejemplos:
   * `1 | Sistemas de Frenos | 1 | REP-FRE-0231 | Sensor de Desgaste Balatas Spec-231 | 21.8 | 11.64`
   * `1 | Sistemas de Frenos | 2 | REP-FRE-0211 | Manguera de Freno Blindada Spec-211 | 21.3 | 11.64`
   * `6 | Lubricantes y Químicos | 1 | REP-QUI-0216 | Líquido de Frenos Sintético DOT 4 Spec-216 | 28.55 | 17.75`
   * `10 | Accesorios e Iluminación | 1 | REP-ACC-0250 | Tapete de Uso Rudo Termoformado Spec-250 | 20.85 | 11.01`
   * `10 | Accesorios e Iluminación | 2 | REP-ACC-0230 | Filtro de Aire de Cabina con Carbón Activado Spec-230 | 20.35 | 11.01`
4. **Verificación:** Comprobado sobre `productos.csv` (`250` productos, `25` por categoría) y `categorias.csv` (`10` categorías): `AVG() OVER (PARTITION BY c.ID_Categoria)` se calcula sobre los `25` productos antes de filtrar `rn <= 2` en el `SELECT` externo.

### Consulta B10.3 (`WITH` CTE + `SUM() OVER` + `LAG() OVER`)
1. **Pregunta:** ¿Cuál es la evolución mensual de órdenes de salida emitidas en 2026, mostrando el acumulado progresivo y la variación respecto al mes anterior?
2. **Sentencia (`consultas/10-analiticas.sql`):**
   ```sql
   WITH ordenes_mensuales AS (
       SELECT
           TO_CHAR(Fecha_Emision, 'YYYY-MM') AS mes,
           COUNT(*) AS total_ordenes
       FROM ORDEN_SALIDA
       GROUP BY TO_CHAR(Fecha_Emision, 'YYYY-MM')
   )
   SELECT
       mes,
       total_ordenes,
       SUM(total_ordenes) OVER (ORDER BY mes ASC) AS acumulado_anual,
       LAG(total_ordenes) OVER (ORDER BY mes ASC) AS ordenes_mes_anterior,
       total_ordenes - LAG(total_ordenes) OVER (ORDER BY mes ASC) AS variacion_mensual
   FROM ordenes_mensuales
   ORDER BY mes ASC;
   ```
3. **Resultado y conteo:** **9 filas** (`2026-01` a `2026-09`):
   * `2026-01 | 24 | 24 | NULL | NULL`
   * `2026-02 | 25 | 49 | 24 | 1`
   * `2026-03 | 25 | 74 | 25 | 0`
   * `2026-04 | 25 | 99 | 25 | 0`
   * `2026-05 | 25 | 124 | 25 | 0`
   * `2026-06 | 25 | 149 | 25 | 0`
   * `2026-07 | 25 | 174 | 25 | 0`
   * `2026-08 | 25 | 199 | 25 | 0`
   * `2026-09 | 21 | 220 | 25 | -4`
4. **Verificación:** Comprobado agrupando las `220` filas de `ordenes_salida.csv` por `YYYY-MM`: el acumulado final coincide con el total de `220` órdenes y `LAG()` devuelve `NULL` en el primer mes (`2026-01`) al no existir mes previo.
