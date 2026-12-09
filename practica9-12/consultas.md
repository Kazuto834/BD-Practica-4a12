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