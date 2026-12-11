-- ============================================================================
-- Migración 005: Pruebas de Normalización, Reunión sin Pérdida y Cero Anomalías
-- Proyecto: Almacén y Centro de Distribución Automotriz "El Pistón" (PG 16)
-- Práctica 6-8 — Ejercicio 1.3 (Validación empírica sobre PostgreSQL)
--
-- Descripción:
--   1. Verifica conteos de filas en las 6 tablas normalizadas vs archivada/base.
--   2. Verifica ausencia de valores compuestos/multivaluados y cero huérfanos.
--   3. Demuestra empíricamente la REUNIÓN SIN PÉRDIDA (lossless-join) mediante
--      JOIN completo de las 6 tablas comparado con EXCEPT bidireccional contra
--      HOJA_DESPACHO_DENORMALIZADA_ARCHIVO (y contra las tablas base).
--   4. Demuestra que se eliminaron las anomalías de INSERCIÓN, ACTUALIZACIÓN
--      y BORRADO mediante transacciones reversibles con SAVEPOINT / ROLLBACK.
-- ============================================================================

\set ON_ERROR_STOP on

-- ----------------------------------------------------------------------------
-- 1. VERIFICACIÓN DE CONTEOS E INTEGRIDAD ESTRUCTURAL
-- ----------------------------------------------------------------------------
SELECT
    (SELECT COUNT(*) FROM DESPACHO_CATEGORIA_NORM)        AS categorias_norm,
    (SELECT COUNT(*) FROM DESPACHO_EMPLEADO_NORM)         AS empleados_norm,
    (SELECT COUNT(*) FROM DESPACHO_PRODUCTO_NORM)         AS productos_norm,
    (SELECT COUNT(*) FROM DESPACHO_ORDEN_NORM)            AS ordenes_norm,
    (SELECT COUNT(*) FROM DESPACHO_DETALLE_NORM)          AS detalles_norm,
    (SELECT COUNT(*) FROM DESPACHO_ETIQUETA_RIESGO_NORM)  AS etiquetas_atomicas_norm,
    (SELECT COUNT(*) FROM HOJA_DESPACHO_DENORMALIZADA_ARCHIVO) AS filas_archivo_original;

-- Verificar que no existen valores compuestos residuales (sin comas en Etiqueta_Riesgo)
DO $$
DECLARE
    v_no_atomicas INT;
    v_huerfanos INT;
BEGIN
    SELECT COUNT(*) INTO v_no_atomicas
    FROM DESPACHO_ETIQUETA_RIESGO_NORM
    WHERE Etiqueta_Riesgo LIKE '%,%';

    IF v_no_atomicas > 0 THEN
        RAISE EXCEPTION 'Violación de 1FN detectada: % etiquetas contienen comas.', v_no_atomicas;
    END IF;

    SELECT COUNT(*) INTO v_huerfanos
    FROM DESPACHO_DETALLE_NORM d
    LEFT JOIN DESPACHO_ORDEN_NORM o ON d.ID_Orden = o.ID_Orden
    LEFT JOIN DESPACHO_PRODUCTO_NORM p ON d.SKU = p.SKU
    WHERE o.ID_Orden IS NULL OR p.SKU IS NULL;

    IF v_huerfanos > 0 THEN
        RAISE EXCEPTION 'Integridad referencial rota: % renglones huérfanos en DESPACHO_DETALLE_NORM.', v_huerfanos;
    END IF;

    RAISE NOTICE 'OK [1FN e Integridad]: 0 atributos no atómicos y 0 registros huérfanos.';
END $$;

-- ----------------------------------------------------------------------------
-- 2. PRUEBA FORMAL DE REUNIÓN SIN PÉRDIDA (LOSSLESS-JOIN) CON JOIN + EXCEPT
-- ----------------------------------------------------------------------------

-- 2A. Consulta de reconstrucción por JOIN que debe devolver 0 filas de diferencia
WITH etiquetas_agrupadas AS (
    SELECT
        SKU,
        string_agg(Etiqueta_Riesgo, ',' ORDER BY Etiqueta_Riesgo) AS Etiquetas_Riesgo
    FROM DESPACHO_ETIQUETA_RIESGO_NORM
    GROUP BY SKU
),
reconstruida AS (
    SELECT
        o.ID_Orden,
        o.Fecha_Emision,
        o.Estatus,
        e.ID_Empleado,
        e.Nombre_Empleado,
        e.Turno,
        d.Numero_Linea,
        p.SKU,
        p.Nombre_Producto,
        p.Peso_Kg,
        c.ID_Categoria,
        c.Nombre_Categoria,
        d.Cantidad_Pedida,
        eg.Etiquetas_Riesgo
    FROM DESPACHO_DETALLE_NORM d
    JOIN DESPACHO_ORDEN_NORM o       ON d.ID_Orden = o.ID_Orden
    JOIN DESPACHO_EMPLEADO_NORM e    ON o.ID_Empleado = e.ID_Empleado
    JOIN DESPACHO_PRODUCTO_NORM p    ON d.SKU = p.SKU
    JOIN DESPACHO_CATEGORIA_NORM c   ON p.ID_Categoria = c.ID_Categoria
    JOIN etiquetas_agrupadas eg      ON p.SKU = eg.SKU
),
original_archivo AS (
    SELECT
        ID_Orden,
        Fecha_Emision,
        Estatus,
        ID_Empleado,
        Nombre_Empleado,
        Turno,
        Numero_Linea,
        SKU,
        Nombre_Producto,
        Peso_Kg,
        ID_Categoria,
        Nombre_Categoria,
        Cantidad_Pedida,
        Etiquetas_Riesgo
    FROM HOJA_DESPACHO_DENORMALIZADA_ARCHIVO
),
diferencia_simetrica AS (
    (SELECT 'EN_RECONSTRUIDA_NO_EN_ARCHIVO' AS origen, r.* FROM reconstruida r
     EXCEPT
     SELECT 'EN_RECONSTRUIDA_NO_EN_ARCHIVO' AS origen, a.* FROM original_archivo a)
    UNION ALL
    (SELECT 'EN_ARCHIVO_NO_EN_RECONSTRUIDA' AS origen, a.* FROM original_archivo a
     EXCEPT
     SELECT 'EN_ARCHIVO_NO_EN_RECONSTRUIDA' AS origen, r.* FROM reconstruida r)
)
SELECT * FROM diferencia_simetrica;

-- 2B. Aserción automática de reunión sin pérdida (0 tuplas perdidas, 0 espurias)
DO $$
DECLARE
    v_diff_reconstruida_vs_archivo INT;
    v_diff_reconstruida_vs_base INT;
    v_cnt_reconstruida INT;
    v_cnt_archivo INT;
BEGIN
    WITH etiquetas_agrupadas AS (
        SELECT SKU, string_agg(Etiqueta_Riesgo, ',' ORDER BY Etiqueta_Riesgo) AS Etiquetas_Riesgo
        FROM DESPACHO_ETIQUETA_RIESGO_NORM
        GROUP BY SKU
    ),
    reconstruida AS (
        SELECT o.ID_Orden, o.Fecha_Emision, o.Estatus, e.ID_Empleado, e.Nombre_Empleado, e.Turno,
               d.Numero_Linea, p.SKU, p.Nombre_Producto, p.Peso_Kg, c.ID_Categoria, c.Nombre_Categoria,
               d.Cantidad_Pedida, eg.Etiquetas_Riesgo
        FROM DESPACHO_DETALLE_NORM d
        JOIN DESPACHO_ORDEN_NORM o     ON d.ID_Orden = o.ID_Orden
        JOIN DESPACHO_EMPLEADO_NORM e  ON o.ID_Empleado = e.ID_Empleado
        JOIN DESPACHO_PRODUCTO_NORM p  ON d.SKU = p.SKU
        JOIN DESPACHO_CATEGORIA_NORM c ON p.ID_Categoria = c.ID_Categoria
        JOIN etiquetas_agrupadas eg    ON p.SKU = eg.SKU
    ),
    original_archivo AS (
        SELECT ID_Orden, Fecha_Emision, Estatus, ID_Empleado, Nombre_Empleado, Turno,
               Numero_Linea, SKU, Nombre_Producto, Peso_Kg, ID_Categoria, Nombre_Categoria,
               Cantidad_Pedida, Etiquetas_Riesgo
        FROM HOJA_DESPACHO_DENORMALIZADA_ARCHIVO
    )
    SELECT
        (SELECT COUNT(*) FROM reconstruida),
        (SELECT COUNT(*) FROM original_archivo),
        (SELECT COUNT(*) FROM (
            (SELECT * FROM reconstruida EXCEPT SELECT * FROM original_archivo)
            UNION ALL
            (SELECT * FROM original_archivo EXCEPT SELECT * FROM reconstruida)
        ) diff)
    INTO v_cnt_reconstruida, v_cnt_archivo, v_diff_reconstruida_vs_archivo;

    IF v_cnt_reconstruida <> v_cnt_archivo OR v_diff_reconstruida_vs_archivo <> 0 THEN
        RAISE EXCEPTION 'Fallo de reunión sin pérdida vs archivo: reconstruida=%, archivo=%, diff=%',
            v_cnt_reconstruida, v_cnt_archivo, v_diff_reconstruida_vs_archivo;
    END IF;

    -- Contraste adicional directamente contra las tablas base originales del almacén
    WITH etiquetas_agrupadas AS (
        SELECT SKU, string_agg(Etiqueta_Riesgo, ',' ORDER BY Etiqueta_Riesgo) AS Etiquetas_Riesgo
        FROM DESPACHO_ETIQUETA_RIESGO_NORM
        GROUP BY SKU
    ),
    reconstruida AS (
        SELECT o.ID_Orden, o.Fecha_Emision, o.Estatus, e.ID_Empleado, e.Nombre_Empleado, e.Turno,
               d.Numero_Linea, p.SKU, p.Nombre_Producto, p.Peso_Kg, c.ID_Categoria, c.Nombre_Categoria,
               d.Cantidad_Pedida, eg.Etiquetas_Riesgo
        FROM DESPACHO_DETALLE_NORM d
        JOIN DESPACHO_ORDEN_NORM o     ON d.ID_Orden = o.ID_Orden
        JOIN DESPACHO_EMPLEADO_NORM e  ON o.ID_Empleado = e.ID_Empleado
        JOIN DESPACHO_PRODUCTO_NORM p  ON d.SKU = p.SKU
        JOIN DESPACHO_CATEGORIA_NORM c ON p.ID_Categoria = c.ID_Categoria
        JOIN etiquetas_agrupadas eg    ON p.SKU = eg.SKU
    ),
    base_viva AS (
        SELECT o.ID_Orden, o.Fecha_Emision, o.Estatus, e.ID_Empleado, e.Nombre AS Nombre_Empleado, e.Turno,
               d.Numero_Linea, p.SKU, p.Nombre AS Nombre_Producto, p.Peso_Kg, c.ID_Categoria, c.Nombre AS Nombre_Categoria,
               d.Cantidad_Pedida,
               COALESCE(
                   NULLIF(
                       CONCAT_WS(',',
                           CASE WHEN p.Peso_Kg >= 15.00 THEN 'CARGA_PESADA' END,
                           CASE WHEN ps.Fragil IS TRUE THEN 'FRAGIL' END,
                           CASE WHEN fq.Volumen_Mililitros >= 1500.00 THEN 'GRAN_VOLUMEN' END,
                           CASE WHEN fq.Nivel_Inflamabilidad >= 2 THEN 'INFLAMABLE' END
                       ),
                       ''
                   ),
                   'ESTANDAR'
               ) AS Etiquetas_Riesgo
        FROM DETALLE_ORDEN d
        JOIN ORDEN_SALIDA o      ON d.ID_Orden = o.ID_Orden
        JOIN EMPLEADO e          ON o.ID_Empleado = e.ID_Empleado
        JOIN PRODUCTO p          ON d.SKU = p.SKU
        JOIN CATEGORIA c         ON p.ID_Categoria = c.ID_Categoria
        LEFT JOIN PIEZA_SOLIDA ps    ON p.SKU = ps.SKU
        LEFT JOIN FLUIDO_QUIMICO fq  ON p.SKU = fq.SKU
    )
    SELECT COUNT(*) INTO v_diff_reconstruida_vs_base
    FROM (
        (SELECT * FROM reconstruida EXCEPT SELECT * FROM base_viva)
        UNION ALL
        (SELECT * FROM base_viva EXCEPT SELECT * FROM reconstruida)
    ) diff2;

    IF v_diff_reconstruida_vs_base <> 0 THEN
        RAISE EXCEPTION 'Fallo de equivalencia vs tablas base: diff=%', v_diff_reconstruida_vs_base;
    END IF;

    RAISE NOTICE 'OK [Reunión Sin Pérdida]: % filas reconstruidas exactamente (0 tuplas perdidas, 0 espurias).', v_cnt_reconstruida;
END $$;

-- ----------------------------------------------------------------------------
-- 3. PRUEBAS DE AUSENCIA DE ANOMALÍAS (INSERCIÓN, ACTUALIZACIÓN Y BORRADO)
--    Se ejecutan dentro de un bloque transaccional con ROLLBACK final para
--    mantener el estado limpio tras verificar cada propiedad.
-- ----------------------------------------------------------------------------
BEGIN;

-- 3.1 Prueba de NO anomalía de INSERCIÓN
--     Se puede registrar una categoría, producto, etiqueta y empleado nuevos
--     sin necesidad de fabricar una orden de salida ficticia.
SAVEPOINT sp_anomalia_insercion;

INSERT INTO DESPACHO_CATEGORIA_NORM (ID_Categoria, Nombre_Categoria)
VALUES (99, 'Diagnóstico Electrónico Avanzado');

INSERT INTO DESPACHO_PRODUCTO_NORM (SKU, Nombre_Producto, Peso_Kg, ID_Categoria)
VALUES ('REP-DIA-9999', 'Escáner OBD-II Industrial', 2.40, 99);

INSERT INTO DESPACHO_ETIQUETA_RIESGO_NORM (SKU, Etiqueta_Riesgo)
VALUES ('REP-DIA-9999', 'FRAGIL');

INSERT INTO DESPACHO_EMPLEADO_NORM (ID_Empleado, Nombre_Empleado, Turno)
VALUES (9901, 'Laura Méndez Vega', 'Matutino');

DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM DESPACHO_PRODUCTO_NORM WHERE SKU = 'REP-DIA-9999')
       OR NOT EXISTS (SELECT 1 FROM DESPACHO_EMPLEADO_NORM WHERE ID_Empleado = 9901) THEN
        RAISE EXCEPTION 'Fallo en inserción independiente de entidades maestras.';
    END IF;

    -- Verifica que tampoco se permita insertar detalle con SKU inexistente (FK)
    BEGIN
        INSERT INTO DESPACHO_DETALLE_NORM (ID_Orden, Numero_Linea, SKU, Cantidad_Pedida)
        VALUES ((SELECT MIN(ID_Orden) FROM DESPACHO_ORDEN_NORM), 99, 'SKU-INEXISTENTE', 1);
        RAISE EXCEPTION 'Debió fallar la FK de producto inexistente.';
    EXCEPTION
        WHEN foreign_key_violation THEN
            RAISE NOTICE 'OK [Inserción]: Entidades maestras insertables sin orden ficticia; FK bloquea SKU inexistente.';
    END;
END $$;

ROLLBACK TO SAVEPOINT sp_anomalia_insercion;

-- 3.2 Prueba de NO anomalía de ACTUALIZACIÓN
--     Modificar Nombre_Categoria o Turno requiere tocar exactamente 1 fila
--     y se propaga consistentemente a todas las órdenes en cualquier JOIN.
SAVEPOINT sp_anomalia_actualizacion;

UPDATE DESPACHO_CATEGORIA_NORM
SET Nombre_Categoria = 'Sistemas de Frenos ABS/Cerámicos'
WHERE ID_Categoria = 1;

UPDATE DESPACHO_EMPLEADO_NORM
SET Turno = 'Mixto'
WHERE ID_Empleado = 1;

DO $$
DECLARE
    v_distintos_cat INT;
    v_distintos_turno INT;
BEGIN
    SELECT COUNT(DISTINCT c.Nombre_Categoria) INTO v_distintos_cat
    FROM DESPACHO_DETALLE_NORM d
    JOIN DESPACHO_PRODUCTO_NORM p ON d.SKU = p.SKU
    JOIN DESPACHO_CATEGORIA_NORM c ON p.ID_Categoria = c.ID_Categoria
    WHERE c.ID_Categoria = 1;

    SELECT COUNT(DISTINCT e.Turno) INTO v_distintos_turno
    FROM DESPACHO_ORDEN_NORM o
    JOIN DESPACHO_EMPLEADO_NORM e ON o.ID_Empleado = e.ID_Empleado
    WHERE e.ID_Empleado = 1;

    IF v_distintos_cat <> 1 OR v_distintos_turno <> 1 THEN
        RAISE EXCEPTION 'Inconsistencia tras actualización única: cat=%, turno=%', v_distintos_cat, v_distintos_turno;
    END IF;

    RAISE NOTICE 'OK [Actualización]: Cambio de 1 fila en tabla maestra propagado sin divergencias a todas las órdenes.';
END $$;

ROLLBACK TO SAVEPOINT sp_anomalia_actualizacion;

-- 3.3 Prueba de NO anomalía de BORRADO
--     Eliminar una orden de despacho NO borra al empleado, producto ni categoría
--     asociados; además RESTRICT impide borrar entidades maestras referenciadas.
SAVEPOINT sp_anomalia_borrado;

INSERT INTO DESPACHO_EMPLEADO_NORM (ID_Empleado, Nombre_Empleado, Turno)
VALUES (9902, 'Operador Temporal Prueba', 'Nocturno');

INSERT INTO DESPACHO_ORDEN_NORM (ID_Orden, Fecha_Emision, Estatus, ID_Empleado)
VALUES (99902, CURRENT_TIMESTAMP, 'Pendiente', 9902);

INSERT INTO DESPACHO_DETALLE_NORM (ID_Orden, Numero_Linea, SKU, Cantidad_Pedida)
VALUES (99902, 1, 'REP-FRE-0001', 2);

-- Borramos la única orden del empleado 9902
DELETE FROM DESPACHO_ORDEN_NORM WHERE ID_Orden = 99902;

DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM DESPACHO_EMPLEADO_NORM WHERE ID_Empleado = 9902) THEN
        RAISE EXCEPTION 'Anomalía de borrado: desapareció el empleado 9902 al borrar su única orden.';
    END IF;

    IF NOT EXISTS (SELECT 1 FROM DESPACHO_PRODUCTO_NORM WHERE SKU = 'REP-FRE-0001') THEN
        RAISE EXCEPTION 'Anomalía de borrado: desapareció el producto REP-FRE-0001 al borrar la orden.';
    END IF;

    IF EXISTS (SELECT 1 FROM DESPACHO_DETALLE_NORM WHERE ID_Orden = 99902) THEN
        RAISE EXCEPTION 'Fallo de CASCADE: quedaron renglones de detalle de la orden borrada 99902.';
    END IF;

    -- Verifica que ON DELETE RESTRICT protege categorías/productos referenciados
    BEGIN
        DELETE FROM DESPACHO_PRODUCTO_NORM WHERE SKU = 'REP-FRE-0001';
        RAISE EXCEPTION 'Debió fallar ON DELETE RESTRICT sobre producto con órdenes históricas.';
    EXCEPTION
        WHEN foreign_key_violation THEN
            RAISE NOTICE 'OK [Borrado]: Eliminar una orden preserva catálogo y personal; RESTRICT protege historial.';
    END;
END $$;

ROLLBACK TO SAVEPOINT sp_anomalia_borrado;

ROLLBACK;
