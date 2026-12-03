-- ============================================================================
-- Migración 004: Normalización Paso a Paso hacia 3FN / BCNF
-- Proyecto: Almacén y Centro de Distribución Automotriz "El Pistón" (PG 16)
-- Práctica 6-8 — Ejercicio 1.3 (Descomposición lossless-join y preservación de DFs)
--
-- Descripción:
--   Descompone HOJA_DESPACHO_DENORMALIZADA en 6 tablas en 3FN / BCNF:
--     1. DESPACHO_CATEGORIA_NORM      (ID_Categoria, Nombre_Categoria)
--     2. DESPACHO_PRODUCTO_NORM       (SKU, Nombre_Producto, Peso_Kg, ID_Categoria)
--     3. DESPACHO_EMPLEADO_NORM       (ID_Empleado, Nombre_Empleado, Turno)
--     4. DESPACHO_ORDEN_NORM          (ID_Orden, Fecha_Emision, Estatus, ID_Empleado)
--     5. DESPACHO_DETALLE_NORM        (ID_Orden, Numero_Linea, SKU, Cantidad_Pedida)
--     6. DESPACHO_ETIQUETA_RIESGO_NORM(SKU, Etiqueta_Riesgo)
--
--   Mueve los datos automáticamente mediante INSERT INTO ... SELECT DISTINCT
--   dentro de una transacción atómica (BEGIN; ... COMMIT;), agrega PKs, UNIQUEs
--   y FKs, y archiva la tabla desnormalizada en HOJA_DESPACHO_DENORMALIZADA_ARCHIVO
--   de manera 100% idempotente.
-- ============================================================================

\set ON_ERROR_STOP on

BEGIN;

-- ----------------------------------------------------------------------------
-- PASO 1: CREACIÓN DE LAS 6 TABLAS NORMALIZADAS (PK, UNIQUE, CHECK, FK)
-- ----------------------------------------------------------------------------

-- 1FN -> 2FN -> 3FN/BCNF: Entidad independiente de Categorías
CREATE TABLE IF NOT EXISTS DESPACHO_CATEGORIA_NORM (
    ID_Categoria     INT          PRIMARY KEY,
    Nombre_Categoria VARCHAR(100) NOT NULL,
    CONSTRAINT uq_desp_cat_nombre UNIQUE (Nombre_Categoria)
);

-- 1FN -> 2FN -> 3FN/BCNF: Entidad de Productos (referencia a Categoría)
CREATE TABLE IF NOT EXISTS DESPACHO_PRODUCTO_NORM (
    SKU             VARCHAR(50)   PRIMARY KEY,
    Nombre_Producto VARCHAR(150)  NOT NULL,
    Peso_Kg         NUMERIC(8, 2) NOT NULL CHECK (Peso_Kg > 0.00),
    ID_Categoria    INT           NOT NULL,
    CONSTRAINT fk_desp_prod_categoria FOREIGN KEY (ID_Categoria)
        REFERENCES DESPACHO_CATEGORIA_NORM(ID_Categoria)
        ON DELETE RESTRICT
        ON UPDATE CASCADE
);

-- 1FN -> 2FN -> 3FN/BCNF: Entidad independiente de Empleados
CREATE TABLE IF NOT EXISTS DESPACHO_EMPLEADO_NORM (
    ID_Empleado     INT          PRIMARY KEY,
    Nombre_Empleado VARCHAR(150) NOT NULL,
    Turno           VARCHAR(50)  NOT NULL
        CHECK (Turno IN ('Matutino', 'Vespertino', 'Nocturno', 'Mixto'))
);

-- 1FN -> 2FN -> 3FN/BCNF: Cabecera de Órdenes (referencia a Empleado)
CREATE TABLE IF NOT EXISTS DESPACHO_ORDEN_NORM (
    ID_Orden      INT         PRIMARY KEY,
    Fecha_Emision TIMESTAMP   NOT NULL,
    Estatus       VARCHAR(50) NOT NULL
        CHECK (Estatus IN ('Pendiente', 'En picking', 'Empacado', 'Despachado', 'Cancelado')),
    ID_Empleado   INT         NOT NULL,
    CONSTRAINT fk_desp_orden_empleado FOREIGN KEY (ID_Empleado)
        REFERENCES DESPACHO_EMPLEADO_NORM(ID_Empleado)
        ON DELETE RESTRICT
        ON UPDATE CASCADE
);

-- 1FN -> 2FN -> BCNF: Detalle de líneas de pedido (dos claves candidatas)
CREATE TABLE IF NOT EXISTS DESPACHO_DETALLE_NORM (
    ID_Orden        INT         NOT NULL,
    Numero_Linea    INT         NOT NULL CHECK (Numero_Linea >= 1),
    SKU             VARCHAR(50) NOT NULL,
    Cantidad_Pedida INT         NOT NULL CHECK (Cantidad_Pedida > 0),
    PRIMARY KEY (ID_Orden, Numero_Linea),
    CONSTRAINT uq_desp_detalle_orden_sku UNIQUE (ID_Orden, SKU),
    CONSTRAINT fk_desp_detalle_orden FOREIGN KEY (ID_Orden)
        REFERENCES DESPACHO_ORDEN_NORM(ID_Orden)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    CONSTRAINT fk_desp_detalle_producto FOREIGN KEY (SKU)
        REFERENCES DESPACHO_PRODUCTO_NORM(SKU)
        ON DELETE RESTRICT
        ON UPDATE CASCADE
);

-- 0FN -> 1FN / 4FN: Descomposición atómica del atributo multivaluado Etiquetas_Riesgo
CREATE TABLE IF NOT EXISTS DESPACHO_ETIQUETA_RIESGO_NORM (
    SKU             VARCHAR(50) NOT NULL,
    Etiqueta_Riesgo VARCHAR(50) NOT NULL CHECK (length(trim(Etiqueta_Riesgo)) > 0),
    PRIMARY KEY (SKU, Etiqueta_Riesgo),
    CONSTRAINT fk_desp_etiqueta_producto FOREIGN KEY (SKU)
        REFERENCES DESPACHO_PRODUCTO_NORM(SKU)
        ON DELETE CASCADE
        ON UPDATE CASCADE
);

-- ----------------------------------------------------------------------------
-- PASO 2: MIGRACIÓN IDEMPOTENTE DE DATOS CON INSERT INTO ... SELECT DISTINCT
--         Y ARCHIVADO DE LA TABLA DESNORMALIZADA
-- ----------------------------------------------------------------------------
DO $$
BEGIN
    IF to_regclass('public.hoja_despacho_denormalizada') IS NOT NULL THEN

        -- 2.1 Categorías distintas (de 2FN/3FN)
        INSERT INTO DESPACHO_CATEGORIA_NORM (ID_Categoria, Nombre_Categoria)
        SELECT DISTINCT
            ID_Categoria,
            Nombre_Categoria
        FROM HOJA_DESPACHO_DENORMALIZADA
        ON CONFLICT (ID_Categoria) DO NOTHING;

        -- 2.2 Productos distintos (dependencia parcial sobre SKU respecto a (ID_Orden, SKU))
        INSERT INTO DESPACHO_PRODUCTO_NORM (SKU, Nombre_Producto, Peso_Kg, ID_Categoria)
        SELECT DISTINCT
            SKU,
            Nombre_Producto,
            Peso_Kg,
            ID_Categoria
        FROM HOJA_DESPACHO_DENORMALIZADA
        ON CONFLICT (SKU) DO NOTHING;

        -- 2.3 Empleados distintos (dependencia transitiva ID_Orden -> ID_Empleado -> Nombre, Turno)
        INSERT INTO DESPACHO_EMPLEADO_NORM (ID_Empleado, Nombre_Empleado, Turno)
        SELECT DISTINCT
            ID_Empleado,
            Nombre_Empleado,
            Turno
        FROM HOJA_DESPACHO_DENORMALIZADA
        ON CONFLICT (ID_Empleado) DO NOTHING;

        -- 2.4 Órdenes distintas (dependencia parcial sobre ID_Orden)
        INSERT INTO DESPACHO_ORDEN_NORM (ID_Orden, Fecha_Emision, Estatus, ID_Empleado)
        SELECT DISTINCT
            ID_Orden,
            Fecha_Emision,
            Estatus,
            ID_Empleado
        FROM HOJA_DESPACHO_DENORMALIZADA
        ON CONFLICT (ID_Orden) DO NOTHING;

        -- 2.5 Líneas de detalle de orden
        INSERT INTO DESPACHO_DETALLE_NORM (ID_Orden, Numero_Linea, SKU, Cantidad_Pedida)
        SELECT DISTINCT
            ID_Orden,
            Numero_Linea,
            SKU,
            Cantidad_Pedida
        FROM HOJA_DESPACHO_DENORMALIZADA
        ON CONFLICT (ID_Orden, Numero_Linea) DO NOTHING;

        -- 2.6 Etiquetas de riesgo atómicas (normalización de atributo multivaluado)
        INSERT INTO DESPACHO_ETIQUETA_RIESGO_NORM (SKU, Etiqueta_Riesgo)
        SELECT DISTINCT
            h.SKU,
            trim(etiqueta.val) AS Etiqueta_Riesgo
        FROM HOJA_DESPACHO_DENORMALIZADA h
        CROSS JOIN LATERAL unnest(string_to_array(h.Etiquetas_Riesgo, ',')) AS etiqueta(val)
        WHERE length(trim(etiqueta.val)) > 0
        ON CONFLICT (SKU, Etiqueta_Riesgo) DO NOTHING;

        -- 2.7 Archivado de la tabla desnormalizada para permitir verificación EXCEPT sin pérdida
        IF to_regclass('public.hoja_despacho_denormalizada_archivo') IS NOT NULL THEN
            DROP TABLE HOJA_DESPACHO_DENORMALIZADA_ARCHIVO;
        END IF;

        ALTER TABLE HOJA_DESPACHO_DENORMALIZADA
            RENAME TO HOJA_DESPACHO_DENORMALIZADA_ARCHIVO;

        COMMENT ON TABLE HOJA_DESPACHO_DENORMALIZADA_ARCHIVO IS
            'Instantánea histórica archivada tras ejecutar 004-normalizacion-3fn.sql (solo referencia de auditoría y prueba EXCEPT).';

        RAISE NOTICE 'Migración 004 completada: datos normalizados en 6 tablas BCNF y tabla origen archivada.';
    ELSE
        RAISE NOTICE 'Idempotencia 004: HOJA_DESPACHO_DENORMALIZADA ya fue migrada y archivada previamente; sin cambios.';
    END IF;
END $$;

COMMIT;

-- ----------------------------------------------------------------------------
-- PASO 3: REPORTE DE CONTEOS POST-MIGRACIÓN
-- ----------------------------------------------------------------------------
SELECT 'DESPACHO_CATEGORIA_NORM'       AS tabla, COUNT(*) AS filas FROM DESPACHO_CATEGORIA_NORM
UNION ALL
SELECT 'DESPACHO_PRODUCTO_NORM',        COUNT(*) FROM DESPACHO_PRODUCTO_NORM
UNION ALL
SELECT 'DESPACHO_EMPLEADO_NORM',        COUNT(*) FROM DESPACHO_EMPLEADO_NORM
UNION ALL
SELECT 'DESPACHO_ORDEN_NORM',           COUNT(*) FROM DESPACHO_ORDEN_NORM
UNION ALL
SELECT 'DESPACHO_DETALLE_NORM',         COUNT(*) FROM DESPACHO_DETALLE_NORM
UNION ALL
SELECT 'DESPACHO_ETIQUETA_RIESGO_NORM', COUNT(*) FROM DESPACHO_ETIQUETA_RIESGO_NORM
ORDER BY tabla;
