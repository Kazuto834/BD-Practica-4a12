# Parte 4 — Disparadores (Triggers) en PostgreSQL 16

> **Referencia cruzada (Ejercicio 4.1):** Los 3 disparadores correspondientes a la base de datos institucional `universidad_avanzada` se encuentran documentados en [ejercicio-4-1-universidad.md](file:///c:/Users/mario/OneDrive/Escritorio/IPN/escom/BD%20hurtado/BD-Practica-4a12/practica9-12/ejercicio-4-1-universidad.md).

---

## Ejercicio 4.2 — Tres disparadores del proyecto propio ("El Pistón")

* **Base de datos:** `almacen_piston` (PostgreSQL 16)
* **Script de migración:** [007-triggers-piston.sql](file:///c:/Users/mario/OneDrive/Escritorio/IPN/escom/BD%20hurtado/BD-Practica-4a12/practica9-12/migraciones/007-triggers-piston.sql)
* **Script de pruebas:** [prueba-triggers-piston.sql](file:///c:/Users/mario/OneDrive/Escritorio/IPN/escom/BD%20hurtado/BD-Practica-4a12/practica9-12/pruebas/prueba-triggers-piston.sql)

Ejecución recomendada:
```bash
psql -U postgres -d almacen_piston -f practica9-12/migraciones/007-triggers-piston.sql
psql -U postgres -d almacen_piston -f practica9-12/pruebas/prueba-triggers-piston.sql
```

---

### 1. Trigger `BEFORE`: `trg_validar_stock_detalle_orden`

* **Tabla y momento:** `BEFORE INSERT OR UPDATE ON DETALLE_ORDEN FOR EACH ROW`
* **Función asociada:** `fn_validar_stock_detalle_orden()`

#### Regla del dominio
No se puede registrar ni modificar una línea en `DETALLE_ORDEN` si la `Cantidad_Pedida` supera la existencia física total disponible en `INVENTARIO_FISICO` (`SUM(Cantidad)`) para ese `SKU`. Si ocurre, la operación se aborta con `RAISE EXCEPTION` indicando el `SKU`, la cantidad solicitada y el stock disponible.

#### ¿Por qué `CHECK`, `UNIQUE` o `FK` no bastan?
* **`CHECK`:** Solo puede evaluar columnas de la fila actual dentro de `DETALLE_ORDEN`; PostgreSQL prohíbe subconsultas o funciones de agregación hacia otra tabla (`INVENTARIO_FISICO`) dentro de una restricción `CHECK`.
* **`UNIQUE`:** Únicamente garantiza que no se repitan valores o combinaciones (p. ej. `(ID_Orden, SKU)`), pero no compara magnitudes numéricas entre tablas.
* **`FK` (`FOREIGN KEY`):** Solo verifica la existencia referencial del `SKU` en `PRODUCTO`, sin comprobar si la suma de unidades físicas en `INVENTARIO_FISICO` cubre `Cantidad_Pedida`.

#### Casos de prueba
* **Caso donde SÍ actúa (rechaza):** Con `10` unidades en `INVENTARIO_FISICO` para `'SKU-TRG-TEST-01'`, intentar `INSERT INTO DETALLE_ORDEN (..., Cantidad_Pedida = 25)`. El trigger dispara `RAISE EXCEPTION 'Stock insuficiente para el SKU ...'` y revierte la inserción.
* **Caso donde NO debe actuar (permite):** Insertar `Cantidad_Pedida = 8` (`8 <= 10`) se ejecuta sin error. Asimismo, un `UPDATE DETALLE_ORDEN SET Numero_Linea = 2 ...` donde `SKU` y `Cantidad_Pedida` no cambian hace retorno temprano (`RETURN NEW`) sin consultar `INVENTARIO_FISICO`.

#### `FOR EACH ROW` vs `FOR EACH STATEMENT`
Se utiliza `FOR EACH ROW` porque la validación requiere inspeccionar `NEW.SKU` y `NEW.Cantidad_Pedida` de cada fila individual antes de escribirla en disco (`BEFORE`). Un trigger `FOR EACH STATEMENT` no tiene acceso directo a los valores `NEW` fila por fila (y en `BEFORE` tampoco existen tablas de transición `REFERENCING NEW TABLE`).

#### Impacto de carga masiva (100,000 filas) y mitigación
* **Impacto:** Si se insertan 100,000 líneas en `DETALLE_ORDEN`, el trigger ejecutará hasta 100,000 consultas `SUM(Cantidad)` sobre `INVENTARIO_FISICO` (1 por fila), multiplicando la latencia de I/O y contención de lectura.
* **Mitigación:**
  1. Garantizar un índice sobre `INVENTARIO_FISICO(SKU)` (cubierto parcialmente por la PK `(SKU, ID_Inventario)`, lo que convierte cada lookup en un *Index Only Scan* si `Cantidad` se incluye con `INCLUDE (Cantidad)`).
  2. Para cargas históricas o migraciones controladas y pre-validadas: deshabilitar temporalmente el trigger, ejecutar `COPY` / `INSERT` masivo, validar en un solo `JOIN` agregado y rehabilitar el trigger:
     ```sql
     ALTER TABLE DETALLE_ORDEN DISABLE TRIGGER trg_validar_stock_detalle_orden;
     -- Carga masiva (COPY) + validación por lote
     ALTER TABLE DETALLE_ORDEN ENABLE TRIGGER trg_validar_stock_detalle_orden;
     ```

---

### 2. Trigger `AFTER` de auditoría: `trg_auditar_orden_salida`

* **Tabla y momento:** `AFTER INSERT OR UPDATE OR DELETE ON ORDEN_SALIDA FOR EACH ROW`
* **Tabla destino:** `AUDITORIA_ORDENES(id_auditoria, id_orden, operacion, estatus_anterior, estatus_nuevo, usuario, fecha_evento)`
* **Función asociada:** `fn_auditar_orden_salida()`

#### Regla del dominio
Toda creación (`INSERT`), eliminación (`DELETE`) o transición de `Estatus` (`UPDATE`) en `ORDEN_SALIDA` debe quedar registrada de forma inmutable en `AUDITORIA_ORDENES`, capturando quién ejecutó el cambio (`current_user`), qué operación y transición de estatus ocurrió (`OLD.Estatus` $\to$ `NEW.Estatus`) y la marca de tiempo (`CURRENT_TIMESTAMP`).

#### ¿Por qué `CHECK`, `UNIQUE` o `FK` no bastan?
Las restricciones declarativas (`CHECK`, `UNIQUE`, `FK`) solo validan o restringen el estado de la fila dentro de la tabla destino, pero **no pueden generar efectos secundarios** ni insertar registros históricos en una tabla separada (`AUDITORIA_ORDENES`) al ocurrir eventos DML.

#### Casos de prueba
* **Caso donde SÍ actúa:** Insertar la orden `99001` con `'Pendiente'` registra una fila `'INSERT'` (`estatus_anterior = NULL`, `estatus_nuevo = 'Pendiente'`). Actualizar `Estatus = 'En picking'` registra una fila `'UPDATE'` (`estatus_anterior = 'Pendiente'`, `estatus_nuevo = 'En picking'`, `usuario = current_user`).
* **Caso donde NO debe actuar:** Ejecutar `UPDATE ORDEN_SALIDA SET Fecha_Emision = Fecha_Emision - INTERVAL '1 hour' WHERE ID_Orden = 99001` (sin cambiar `Estatus`). La condición `IF NEW.Estatus IS DISTINCT FROM OLD.Estatus` evita insertar ruido redundante; el conteo en `AUDITORIA_ORDENES` permanece intacto.

#### `FOR EACH ROW` vs `FOR EACH STATEMENT`
Se eligió `FOR EACH ROW` porque se necesita registrar el `ID_Orden`, `OLD.Estatus` y `NEW.Estatus` específicos de cada orden modificada en una sentencia (por ejemplo, si un `UPDATE` masivo cancela 50 órdenes, deben quedar 50 entradas individuales en `AUDITORIA_ORDENES`). Con `FOR EACH STATEMENT` sin tablas de transición, no se sabría qué filas fueron afectadas.

#### Impacto de carga masiva (100,000 filas) y mitigación
* **Impacto:** Insertar o actualizar 100,000 órdenes dispararía 100,000 `INSERT` individuales dentro de PL/pgSQL hacia `AUDITORIA_ORDENES`, generando alto overhead de cambio de contexto entre el motor SQL y PL/pgSQL, además de crecimiento de WAL e índices.
* **Mitigación:**
  1. Convertir el trigger a `AFTER INSERT OR UPDATE OR DELETE ON ORDEN_SALIDA REFERENCING OLD TABLE AS old_tbl NEW TABLE AS new_tbl FOR EACH STATEMENT`, realizando un único `INSERT INTO AUDITORIA_ORDENES SELECT ... FROM new_tbl JOIN old_tbl ...` por sentencia en lugar de 100,000 `INSERT` fila a fila.
  2. En cargas iniciales de datos históricos donde no aplica auditoría operativa, deshabilitar el trigger durante el `COPY` y rehabilitarlo al concluir.

---

### 3. Trigger de dato derivado: `trg_mantener_stock_total`

* **Columna derivada:** `PRODUCTO.Stock_Total INT NOT NULL DEFAULT 0`
* **Tabla y momento:** `AFTER INSERT OR UPDATE OF Cantidad, SKU OR DELETE ON INVENTARIO_FISICO FOR EACH ROW`
* **Función asociada:** `fn_mantener_stock_total()`

#### Justificación del dato derivado (`Stock_Total`)
Consultar el catálogo de productos con su disponibilidad total es una de las lecturas más frecuentes del almacén (paneles de inventario, búsquedas de refacciones y APIs). Calcular `SUM(Cantidad)` sobre `INVENTARIO_FISICO` en cada consulta de catálogo requeriría un `JOIN` y una agregación continua. Al materializar `Stock_Total` en `PRODUCTO` y mantenerlo sincronizado mediante trigger, las consultas de lectura se resuelven en tiempo $O(1)$ por llave primaria sin escanear `INVENTARIO_FISICO`.

#### Regla del dominio
`PRODUCTO.Stock_Total` debe reflejar en todo momento la suma exacta de `Cantidad` en `INVENTARIO_FISICO` para cada `SKU`, actualizándose automáticamente ante altas de lotes (`INSERT`), ajustes de cantidad o reasignación de `SKU` (`UPDATE OF Cantidad, SKU`) y bajas de lotes (`DELETE`).

#### ¿Por qué `CHECK`, `UNIQUE` o `FK` no bastan?
Ninguna restricción declarativa (`CHECK`, `UNIQUE`, `FK`) ni columna generada (`GENERATED ALWAYS AS (...) STORED`, que solo puede referenciar columnas de la misma fila) puede mantener sincronizado un valor agregado (`SUM`) que depende de múltiples filas en otra tabla (`INVENTARIO_FISICO`).

#### Casos de prueba
* **Caso donde SÍ actúa:** Insertar un lote de `10` unidades deja `Stock_Total = 10`; insertar un segundo lote de `5` sube a `15`; actualizar la cantidad del primer lote de `10` a `12` ajusta `Stock_Total = 17`; eliminar el segundo lote (`5`) reduce `Stock_Total = 12`.
* **Caso donde NO debe actuar:** Ejecutar `UPDATE INVENTARIO_FISICO SET ID_Ubicacion = 99002 ...` (cambiando solo la ubicación física sin alterar `Cantidad` ni `SKU`). Gracias a la cláusula `UPDATE OF Cantidad, SKU`, el trigger ni siquiera se dispara y `Stock_Total` permanece intacto.

#### `FOR EACH ROW` vs `FOR EACH STATEMENT`
Se utiliza `FOR EACH ROW` para aplicar deltas incrementales en $O(1)$ (`Stock_Total + NEW.Cantidad`, `Stock_Total - OLD.Cantidad` o `NEW.Cantidad - OLD.Cantidad`) directamente sobre la fila del `SKU` afectado en `PRODUCTO`, evitando recalcular `SUM(Cantidad)` sobre toda la tabla `INVENTARIO_FISICO` en operaciones transaccionales cotidianas.

#### Impacto de carga masiva (100,000 filas) y mitigación
* **Impacto:** Cargar 100,000 lotes en `INVENTARIO_FISICO` dispararía 100,000 `UPDATE PRODUCTO` individuales; si muchos lotes pertenecen al mismo `SKU`, además se produciría contención de bloqueos (*row-level lock contention*) sobre la misma fila de `PRODUCTO` y generación excesiva de tuplas muertas (*dead tuples* por MVCC).
* **Mitigación:**
  1. Para cargas masivas (`COPY` de inventario inicial o conteo cíclico anual): deshabilitar el trigger, cargar los lotes y recalcular `Stock_Total` en una sola sentencia agregada por `SKU`, y rehabilitar el trigger:
     ```sql
     ALTER TABLE INVENTARIO_FISICO DISABLE TRIGGER trg_mantener_stock_total;
     -- COPY / INSERT masivo en INVENTARIO_FISICO
     UPDATE PRODUCTO p
     SET Stock_Total = COALESCE((
         SELECT SUM(i.Cantidad) FROM INVENTARIO_FISICO i WHERE i.SKU = p.SKU
     ), 0);
     ALTER TABLE INVENTARIO_FISICO ENABLE TRIGGER trg_mantener_stock_total;
     ```
  2. Alternativamente, usar un trigger `FOR EACH STATEMENT` con `REFERENCING NEW TABLE AS new_tbl OLD TABLE AS old_tbl` que agrupe los deltas por `SKU` (`SUM(delta) GROUP BY SKU`) antes de ejecutar un único `UPDATE` por `SKU` afectado.
