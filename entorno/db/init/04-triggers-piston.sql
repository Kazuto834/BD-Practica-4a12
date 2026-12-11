-- ============================================================================
-- 04-triggers-piston.sql
-- Disparadores (Triggers) de Negocio, Auditoría y Dato Derivado (Práctica 9-12)
-- Base de datos: almacen_piston (PostgreSQL 16)
-- ============================================================================

-- ============================================================================
-- TRIGGER 1 (BEFORE): Validación de stock disponible en DETALLE_ORDEN
-- ============================================================================
CREATE OR REPLACE FUNCTION fn_validar_stock_detalle_orden()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_stock_disponible INT;
BEGIN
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
-- Captura el usuario autenticado en la aplicación web (app.usuario_actual)
-- o en su defecto current_user de PostgreSQL.
-- ============================================================================
CREATE TABLE IF NOT EXISTS AUDITORIA_ORDENES (
    id_auditoria     SERIAL PRIMARY KEY,
    id_orden         INT,
    operacion        VARCHAR(10),
    estatus_anterior VARCHAR(50),
    estatus_nuevo    VARCHAR(50),
    usuario          VARCHAR(150),
    fecha_evento     TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE OR REPLACE FUNCTION fn_auditar_orden_salida()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_usuario_actor VARCHAR(150);
BEGIN
    v_usuario_actor := COALESCE(
        NULLIF(TRIM(current_setting('app.usuario_actual', true)), ''),
        current_user::VARCHAR
    );

    IF TG_OP = 'INSERT' THEN
        INSERT INTO AUDITORIA_ORDENES (
            id_orden, operacion, estatus_anterior, estatus_nuevo, usuario, fecha_evento
        ) VALUES (
            NEW.ID_Orden, 'INSERT', NULL, NEW.Estatus, v_usuario_actor, CURRENT_TIMESTAMP
        );
        RETURN NEW;

    ELSIF TG_OP = 'UPDATE' THEN
        IF NEW.Estatus IS DISTINCT FROM OLD.Estatus THEN
            INSERT INTO AUDITORIA_ORDENES (
                id_orden, operacion, estatus_anterior, estatus_nuevo, usuario, fecha_evento
            ) VALUES (
                NEW.ID_Orden, 'UPDATE', OLD.Estatus, NEW.Estatus, v_usuario_actor, CURRENT_TIMESTAMP
            );
        END IF;
        RETURN NEW;

    ELSIF TG_OP = 'DELETE' THEN
        INSERT INTO AUDITORIA_ORDENES (
            id_orden, operacion, estatus_anterior, estatus_nuevo, usuario, fecha_evento
        ) VALUES (
            OLD.ID_Orden, 'DELETE', OLD.Estatus, NULL, v_usuario_actor, CURRENT_TIMESTAMP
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
ALTER TABLE PRODUCTO
    ADD COLUMN IF NOT EXISTS Stock_Total INT NOT NULL DEFAULT 0;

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
            UPDATE PRODUCTO
            SET Stock_Total = GREATEST(0, Stock_Total - OLD.Cantidad)
            WHERE SKU = OLD.SKU;

            UPDATE PRODUCTO
            SET Stock_Total = Stock_Total + NEW.Cantidad
            WHERE SKU = NEW.SKU;
        ELSIF NEW.Cantidad IS DISTINCT FROM OLD.Cantidad THEN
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