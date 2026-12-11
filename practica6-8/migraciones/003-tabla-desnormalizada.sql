-- ============================================================================
-- Migración 003: Creación y Poblado de Tabla Desnormalizada a Propósito
-- Proyecto: Almacén y Centro de Distribución Automotriz "El Pistón" (PG 16)
-- Práctica 6-8 — Ejercicio 1.3 (Paso previo de demostración de normalización)
--
-- Descripción:
--   Crea la tabla HOJA_DESPACHO_DENORMALIZADA mezclando atributos de orden,
--   empleado, detalle de línea, producto, categoría y un atributo multivaluado
--   (Etiquetas_Riesgo separado por comas), violando 1FN, 2FN y 3FN.
--   Se puebla automáticamente desde las tablas base ya cargadas sin recarga
--   manual, de forma transaccional e idempotente.
-- ============================================================================

\set ON_ERROR_STOP on

BEGIN;

-- 1. Creación idempotente de la tabla universal de hoja de despacho (0FN)
CREATE TABLE IF NOT EXISTS HOJA_DESPACHO_DENORMALIZADA (
    ID_Orden         INT            NOT NULL,
    Fecha_Emision    TIMESTAMP      NOT NULL,
    Estatus          VARCHAR(50)    NOT NULL,
    ID_Empleado      INT            NOT NULL,
    Nombre_Empleado  VARCHAR(150)   NOT NULL,
    Turno            VARCHAR(50)    NOT NULL,
    Numero_Linea     INT            NOT NULL,
    SKU              VARCHAR(50)    NOT NULL,
    Nombre_Producto  VARCHAR(150)   NOT NULL,
    Peso_Kg          NUMERIC(8, 2)  NOT NULL,
    ID_Categoria     INT            NOT NULL,
    Nombre_Categoria VARCHAR(100)   NOT NULL,
    Cantidad_Pedida  INT            NOT NULL,
    Etiquetas_Riesgo VARCHAR(255)   NOT NULL,
    CONSTRAINT pk_hoja_despacho_denorm PRIMARY KEY (ID_Orden, Numero_Linea)
);

COMMENT ON TABLE HOJA_DESPACHO_DENORMALIZADA IS
    'Tabla intencionalmente desnormalizada (0FN/1FN rota) para demostrar el proceso 1FN -> 2FN -> 3FN -> BCNF en la Práctica 6-8.';

-- 2. Poblado automático e idempotente desde las tablas base del almacén
--    Las etiquetas de riesgo se concatenan en orden alfabético canónico
--    (CARGA_PESADA, FRAGIL, GRAN_VOLUMEN, INFLAMABLE; o ESTANDAR si no aplica ninguna)
--    para simular un atributo multivaluado/compuesto no atómico (violación de 1FN).
WITH origen_despacho AS (
    SELECT
        o.ID_Orden,
        o.Fecha_Emision,
        o.Estatus,
        e.ID_Empleado,
        e.Nombre AS Nombre_Empleado,
        e.Turno,
        d.Numero_Linea,
        p.SKU,
        p.Nombre AS Nombre_Producto,
        p.Peso_Kg,
        c.ID_Categoria,
        c.Nombre AS Nombre_Categoria,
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
),
insertados AS (
    INSERT INTO HOJA_DESPACHO_DENORMALIZADA (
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
    )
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
    FROM origen_despacho
    ON CONFLICT (ID_Orden, Numero_Linea) DO NOTHING
    RETURNING 1
)
SELECT
    (SELECT COUNT(*) FROM origen_despacho) AS filas_origen,
    (SELECT COUNT(*) FROM insertados) AS filas_insertadas_ahora;

SELECT COUNT(*) AS total_en_hoja_denorm
FROM HOJA_DESPACHO_DENORMALIZADA;

COMMIT;

-- 3. Muestra de verificación de registros con atributo multivaluado
SELECT
    ID_Orden,
    Numero_Linea,
    SKU,
    Nombre_Categoria,
    Nombre_Empleado,
    Etiquetas_Riesgo
FROM HOJA_DESPACHO_DENORMALIZADA
WHERE Etiquetas_Riesgo LIKE '%,%'
ORDER BY ID_Orden, Numero_Linea
LIMIT 10;
