-- ============================================================================
-- Migración 007: Disparadores (Triggers) del Proyecto Propio "El Pistón"
-- Base de datos: almacen_piston (PostgreSQL 16)
-- Ejercicio 4.2 — Práctica 9-12
-- ============================================================================

\set ON_ERROR_STOP on

BEGIN;

-- ============================================================================
-- TRIGGER 1 (BEFORE): Validación de stock disponible en DETALLE_ORDEN
-- ============================================================================
-- Regla del dominio:
--   No se puede registrar ni modificar una línea en DETALLE_ORDEN si la
--   Cantidad_Pedida supera la existencia física total acumulada en
--   INVENTARIO_FISICO para ese SKU.
--
-- ¿Por qué CHECK, UNIQUE o FK no bastan?
--   - CHECK: solo puede evaluar columnas de la fila actual en DETALLE_ORDEN;
--     PostgreSQL prohíbe subconsultas o agregaciones a otras tablas en CHECK.
--   - UNIQUE: únicamente garantiza unicidad de valores (p. ej. (ID_Orden, SKU)),
--     no compara magnitudes numéricas entre tablas.
--   - FK (FOREIGN KEY): solo valida que el SKU exista en PRODUCTO, pero no
--     verifica si la suma de Cantidad en INVENTARIO_FISICO cubre Cantidad_Pedida.
-- ============================================================================

CREATE OR REPLACE FUNCTION fn_validar_stock_detalle_orden()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_stock_disponible INT;
BEGIN
    -- Optimización en UPDATE: si ni el SKU ni la Cantidad_Pedida cambiaron,
    -- no es necesario volver a consultar INVENTARIO_FISICO.
    IF TG_OP = 'UPDATE'
       AND NEW.SKU IS NOT DISTINCT FROM OLD.SKU
       AND NEW.Cantidad_Pedida IS NOT DISTINCT FROM OLD.Cantidad_Pedida THEN
        RETURN NEW;
    END IF;

    SELECT COALESCE(SUM(i.Cantidad), 0)
    INTO v_stock_disponible
    FROM INVENTARIO_FISICO i
    WHERE i.SKU = NEW.SKU;

    IF NEW.Cantidad_Pedida > v_stock_disponible THEN
        RAISE EXCEPTION
            'Stock insuficiente para el SKU %: se solicitaron % unidades, pero solo hay % disponibles en INVENTARIO_FISICO.',
            NEW.SKU, NEW.Cantidad_Pedida, v_stock_disponible;
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_validar_stock_detalle_orden ON DETALLE_ORDEN;
CREATE TRIGGER trg_validar_stock_detalle_orden
BEFORE INSERT OR UPDATE ON DETALLE_ORDEN
FOR EACH ROW
EXECUTE FUNCTION fn_validar_stock_detalle_orden();


-- ============================================================================
-- TRIGGER 2 (AFTER de auditoría): Bitácora de cambios en ORDEN_SALIDA
-- ============================================================================
-- Regla del dominio:
--   Toda creación, cancelación, eliminación o cambio de estatus de una orden
--   de salida debe quedar registrada en AUDITORIA_ORDENES indicando quién
--   ejecutó la operación (current_user), qué cambió (operación y estatus
--   anterior/nuevo) y cuándo ocurrió (fecha_evento).
-- ============================================================================

CREATE TABLE IF NOT EXISTS AUDITORIA_ORDENES (
    id_auditoria     SERIAL PRIMARY KEY,
    id_orden         INT,
    operacion        VARCHAR(10),
    estatus_anterior VARCHAR(50),
    estatus_nuevo    VARCHAR(50),
    usuario          VARCHAR(100),
    fecha_evento     TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE OR REPLACE FUNCTION fn_auditar_orden_salida()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        INSERT INTO AUDITORIA_ORDENES (
            id_orden, operacion, estatus_anterior, estatus_nuevo, usuario, fecha_evento
        ) VALUES (
            NEW.ID_Orden, 'INSERT', NULL, NEW.Estatus, current_user, CURRENT_TIMESTAMP
        );
        RETURN NEW;

    ELSIF TG_OP = 'UPDATE' THEN
        -- Solo registrar auditoría si el estatus realmente cambió;
        -- actualizaciones en columnas no auditadas (p. ej. Fecha_Emision) no generan ruido.
        IF NEW.Estatus IS DISTINCT FROM OLD.Estatus THEN
            INSERT INTO AUDITORIA_ORDENES (
                id_orden, operacion, estatus_anterior, estatus_nuevo, usuario, fecha_evento
            ) VALUES (
                NEW.ID_Orden, 'UPDATE', OLD.Estatus, NEW.Estatus, current_user, CURRENT_TIMESTAMP
            );
        END IF;
        RETURN NEW;

    ELSIF TG_OP = 'DELETE' THEN
        INSERT INTO AUDITORIA_ORDENES (
            id_orden, operacion, estatus_anterior, estatus_nuevo, usuario, fecha_evento
        ) VALUES (
            OLD.ID_Orden, 'DELETE', OLD.Estatus, NULL, current_user, CURRENT_TIMESTAMP
        );
        RETURN OLD;
    END IF;

    RETURN NULL;
END;
$$;

DROP TRIGGER IF EXISTS trg_auditar_orden_salida ON ORDEN_SALIDA;
CREATE TRIGGER trg_auditar_orden_salida
AFTER INSERT OR UPDATE OR DELETE ON ORDEN_SALIDA
FOR EACH ROW
EXECUTE FUNCTION fn_auditar_orden_salida();


-- ============================================================================
-- TRIGGER 3 (Dato derivado): Sincronización de PRODUCTO.Stock_Total
-- ============================================================================
-- Justificación del atributo derivado (desnormalización controlada):
--   Consultar el catálogo de productos con su existencia total es una de las
--   operaciones de lectura más frecuentes del almacén (paneles de control,
--   búsquedas de disponibilidad y APIs). Sin Stock_Total, cada lectura exigiría
--   un JOIN y una agregación SUM(Cantidad) GROUP BY SKU sobre INVENTARIO_FISICO.
--   Mantener Stock_Total en PRODUCTO permite lecturas en tiempo O(1) por PK
--   sin escanear INVENTARIO_FISICO, delegando la consistencia al trigger.
-- ============================================================================

ALTER TABLE PRODUCTO
    ADD COLUMN IF NOT EXISTS Stock_Total INT NOT NULL DEFAULT 0;

-- Recalcular valores iniciales de Stock_Total a partir de INVENTARIO_FISICO
UPDATE PRODUCTO p
SET Stock_Total = COALESCE((
    SELECT SUM(i.Cantidad)
    FROM INVENTARIO_FISICO i
    WHERE i.SKU = p.SKU
), 0);

CREATE OR REPLACE FUNCTION fn_mantener_stock_total()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        UPDATE PRODUCTO
        SET Stock_Total = Stock_Total + NEW.Cantidad
        WHERE SKU = NEW.SKU;
        RETURN NEW;

    ELSIF TG_OP = 'DELETE' THEN
        UPDATE PRODUCTO
        SET Stock_Total = GREATEST(0, Stock_Total - OLD.Cantidad)
        WHERE SKU = OLD.SKU;
        RETURN OLD;

    ELSIF TG_OP = 'UPDATE' THEN
        IF NEW.SKU IS DISTINCT FROM OLD.SKU THEN
            -- El lote cambió de SKU: descontar del SKU anterior y sumar al nuevo
            UPDATE PRODUCTO
            SET Stock_Total = GREATEST(0, Stock_Total - OLD.Cantidad)
            WHERE SKU = OLD.SKU;

            UPDATE PRODUCTO
            SET Stock_Total = Stock_Total + NEW.Cantidad
            WHERE SKU = NEW.SKU;
        ELSIF NEW.Cantidad IS DISTINCT FROM OLD.Cantidad THEN
            -- Mismo SKU, distinta cantidad: aplicar únicamente el delta
            UPDATE PRODUCTO
            SET Stock_Total = GREATEST(0, Stock_Total + (NEW.Cantidad - OLD.Cantidad))
            WHERE SKU = NEW.SKU;
        END IF;
        RETURN NEW;
    END IF;

    RETURN NULL;
END;
$$;

DROP TRIGGER IF EXISTS trg_mantener_stock_total ON INVENTARIO_FISICO;
CREATE TRIGGER trg_mantener_stock_total
AFTER INSERT OR UPDATE OF Cantidad, SKU OR DELETE ON INVENTARIO_FISICO
FOR EACH ROW
EXECUTE FUNCTION fn_mantener_stock_total();

COMMIT;
