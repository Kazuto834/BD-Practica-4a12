-- ============================================================================
-- Pruebas de Disparadores: Proyecto Propio "El Pistón"
-- Base de datos: almacen_piston (PostgreSQL 16)
-- Ejercicio 4.2 — Práctica 9-12
--
-- Todas las pruebas se ejecutan dentro de BEGIN ... ROLLBACK para dejar
-- la base de datos completamente limpia al finalizar.
-- ============================================================================

\set ON_ERROR_STOP on

BEGIN;

-- ----------------------------------------------------------------------------
-- 0. Datos semilla aislados para las pruebas (IDs 99001-99002)
-- ----------------------------------------------------------------------------
INSERT INTO CATEGORIA (ID_Categoria, Nombre, Nivel_Prioridad)
VALUES (99001, 'CAT_PRUEBA_TRIGGERS', 3);

INSERT INTO EMPLEADO (ID_Empleado, Nombre, Turno, Certificacion_Montacargas)
VALUES (99001, 'Empleado Prueba Triggers', 'Matutino', TRUE);

INSERT INTO UBICACION (ID_Ubicacion, Zona, Pasillo, Rack, Nivel, Capacidad_Peso_Kg, Tipo_Almacenaje)
VALUES
    (99001, 'Z99', 'P99', 'R99', 'N99', 10000.00, 'Paletizado'),
    (99002, 'Z99', 'P99', 'R99', 'N98', 10000.00, 'Paletizado');

INSERT INTO PRODUCTO (SKU, Nombre, Largo_cm, Ancho_cm, Alto_cm, Peso_Kg, ID_Categoria)
VALUES ('SKU-TRG-TEST-01', 'Bujía Prueba Trigger', 10.00, 5.00, 5.00, 0.50, 99001);

-- Al insertar la orden 99001, Trigger 2 debe registrar el evento INSERT
INSERT INTO ORDEN_SALIDA (ID_Orden, Fecha_Emision, Estatus, ID_Empleado)
VALUES (99001, CURRENT_TIMESTAMP, 'Pendiente', 99001);

-- Al insertar 10 unidades en inventario, Trigger 3 debe actualizar Stock_Total = 10
INSERT INTO INVENTARIO_FISICO (SKU, ID_Ubicacion, ID_Inventario, Cantidad, Fecha_Ingreso)
VALUES ('SKU-TRG-TEST-01', 99001, 99001, 10, CURRENT_DATE);


-- ============================================================================
-- PRUEBA TRIGGER 1: trg_validar_stock_detalle_orden (BEFORE INSERT OR UPDATE)
-- ============================================================================

-- Caso 1A (DEBE ACTUAR): Solicitar 25 unidades cuando solo hay 10 en inventario
DO $$
DECLARE
    v_rechazado BOOLEAN := FALSE;
BEGIN
    BEGIN
        INSERT INTO DETALLE_ORDEN (ID_Orden, Numero_Linea, SKU, Cantidad_Pedida)
        VALUES (99001, 1, 'SKU-TRG-TEST-01', 25);
    EXCEPTION
        WHEN OTHERS THEN
            IF SQLERRM LIKE '%Stock insuficiente%' THEN
                v_rechazado := TRUE;
                RAISE NOTICE '[OK] Trigger 1 ACTUÓ: rechazó pedido sin stock -> %', SQLERRM;
            ELSE
                RAISE EXCEPTION '[FALLO] Error inesperado en Trigger 1: %', SQLERRM;
            END IF;
    END;

    IF NOT v_rechazado THEN
        RAISE EXCEPTION '[FALLO] Trigger 1 NO actuó: permitió insertar Cantidad_Pedida > Stock.';
    END IF;
END;
$$;

-- Caso 1B (NO DEBE ACTUAR / DEBE PERMITIR): Solicitar 8 unidades (8 <= 10)
-- y actualizar una columna ajena al stock (Numero_Linea)
DO $$
DECLARE
    v_cantidad INT;
BEGIN
    INSERT INTO DETALLE_ORDEN (ID_Orden, Numero_Linea, SKU, Cantidad_Pedida)
    VALUES (99001, 1, 'SKU-TRG-TEST-01', 8);

    UPDATE DETALLE_ORDEN
    SET Numero_Linea = 2
    WHERE ID_Orden = 99001 AND Numero_Linea = 1;

    SELECT Cantidad_Pedida INTO v_cantidad
    FROM DETALLE_ORDEN
    WHERE ID_Orden = 99001 AND Numero_Linea = 2;

    IF v_cantidad <> 8 THEN
        RAISE EXCEPTION '[FALLO] Trigger 1 alteró o impidió un detalle válido.';
    END IF;

    RAISE NOTICE '[OK] Trigger 1 NO actuó ante pedido válido (8 <= 10) ni al renumerar línea.';
END;
$$;


-- ============================================================================
-- PRUEBA TRIGGER 2: trg_auditar_orden_salida (AFTER INSERT/UPDATE/DELETE)
-- ============================================================================

-- Caso 2A (DEBE ACTUAR): Cambiar Estatus de 'Pendiente' a 'En picking'
DO $$
DECLARE
    v_total_logs INT;
    v_ant        VARCHAR(50);
    v_nuevo      VARCHAR(50);
    v_usuario    VARCHAR(100);
BEGIN
    UPDATE ORDEN_SALIDA
    SET Estatus = 'En picking'
    WHERE ID_Orden = 99001;

    SELECT COUNT(*) INTO v_total_logs
    FROM AUDITORIA_ORDENES
    WHERE id_orden = 99001;

    IF v_total_logs <> 2 THEN
        RAISE EXCEPTION '[FALLO] Trigger 2: se esperaban 2 registros (INSERT + UPDATE), hay %.', v_total_logs;
    END IF;

    SELECT estatus_anterior, estatus_nuevo, usuario
    INTO v_ant, v_nuevo, v_usuario
    FROM AUDITORIA_ORDENES
    WHERE id_orden = 99001 AND operacion = 'UPDATE'
    ORDER BY id_auditoria DESC
    LIMIT 1;

    IF v_ant <> 'Pendiente' OR v_nuevo <> 'En picking' OR v_usuario <> current_user THEN
        RAISE EXCEPTION '[FALLO] Trigger 2 registró datos incorrectos (ant=%, nuevo=%, usr=%).',
            v_ant, v_nuevo, v_usuario;
    END IF;

    RAISE NOTICE '[OK] Trigger 2 ACTUÓ: auditó cambio Pendiente -> En picking por usuario %.', v_usuario;
END;
$$;

-- Caso 2B (NO DEBE ACTUAR): Actualizar Fecha_Emision sin cambiar Estatus
DO $$
DECLARE
    v_antes   INT;
    v_despues INT;
BEGIN
    SELECT COUNT(*) INTO v_antes
    FROM AUDITORIA_ORDENES
    WHERE id_orden = 99001;

    UPDATE ORDEN_SALIDA
    SET Fecha_Emision = Fecha_Emision - INTERVAL '1 hour'
    WHERE ID_Orden = 99001;

    SELECT COUNT(*) INTO v_despues
    FROM AUDITORIA_ORDENES
    WHERE id_orden = 99001;

    IF v_despues <> v_antes THEN
        RAISE EXCEPTION '[FALLO] Trigger 2 actuó indebidamente al modificar columna no auditada (% -> %).',
            v_antes, v_despues;
    END IF;

    RAISE NOTICE '[OK] Trigger 2 NO actuó al actualizar Fecha_Emision sin cambiar Estatus (logs=%).', v_despues;
END;
$$;


-- ============================================================================
-- PRUEBA TRIGGER 3: trg_mantener_stock_total (AFTER I/U/D en INVENTARIO_FISICO)
-- ============================================================================

-- Caso 3A (DEBE ACTUAR): Verificar Stock_Total tras INSERT (10), segundo lote (+5 = 15),
-- UPDATE de cantidad (10 -> 12, total = 17) y DELETE del segundo lote (-5 = 12)
DO $$
DECLARE
    v_stock INT;
BEGIN
    SELECT Stock_Total INTO v_stock FROM PRODUCTO WHERE SKU = 'SKU-TRG-TEST-01';
    IF v_stock <> 10 THEN
        RAISE EXCEPTION '[FALLO] Trigger 3 tras INSERT inicial: esperaba 10, obtuvo %.', v_stock;
    END IF;

    INSERT INTO INVENTARIO_FISICO (SKU, ID_Ubicacion, ID_Inventario, Cantidad, Fecha_Ingreso)
    VALUES ('SKU-TRG-TEST-01', 99002, 99002, 5, CURRENT_DATE);

    SELECT Stock_Total INTO v_stock FROM PRODUCTO WHERE SKU = 'SKU-TRG-TEST-01';
    IF v_stock <> 15 THEN
        RAISE EXCEPTION '[FALLO] Trigger 3 tras segundo INSERT: esperaba 15, obtuvo %.', v_stock;
    END IF;

    UPDATE INVENTARIO_FISICO
    SET Cantidad = 12
    WHERE SKU = 'SKU-TRG-TEST-01' AND ID_Inventario = 99001;

    SELECT Stock_Total INTO v_stock FROM PRODUCTO WHERE SKU = 'SKU-TRG-TEST-01';
    IF v_stock <> 17 THEN
        RAISE EXCEPTION '[FALLO] Trigger 3 tras UPDATE de Cantidad: esperaba 17, obtuvo %.', v_stock;
    END IF;

    DELETE FROM INVENTARIO_FISICO
    WHERE SKU = 'SKU-TRG-TEST-01' AND ID_Inventario = 99002;

    SELECT Stock_Total INTO v_stock FROM PRODUCTO WHERE SKU = 'SKU-TRG-TEST-01';
    IF v_stock <> 12 THEN
        RAISE EXCEPTION '[FALLO] Trigger 3 tras DELETE de lote: esperaba 12, obtuvo %.', v_stock;
    END IF;

    RAISE NOTICE '[OK] Trigger 3 ACTUÓ correctamente en INSERT, UPDATE y DELETE (Stock_Total = %).', v_stock;
END;
$$;

-- Caso 3B (NO DEBE ACTUAR): Actualizar ID_Ubicacion (columna fuera de UPDATE OF Cantidad, SKU)
DO $$
DECLARE
    v_stock_antes   INT;
    v_stock_despues INT;
BEGIN
    SELECT Stock_Total INTO v_stock_antes FROM PRODUCTO WHERE SKU = 'SKU-TRG-TEST-01';

    UPDATE INVENTARIO_FISICO
    SET ID_Ubicacion = 99002
    WHERE SKU = 'SKU-TRG-TEST-01' AND ID_Inventario = 99001;

    SELECT Stock_Total INTO v_stock_despues FROM PRODUCTO WHERE SKU = 'SKU-TRG-TEST-01';

    IF v_stock_despues <> v_stock_antes THEN
        RAISE EXCEPTION '[FALLO] Trigger 3 modificó Stock_Total al cambiar solo ID_Ubicacion (% -> %).',
            v_stock_antes, v_stock_despues;
    END IF;

    RAISE NOTICE '[OK] Trigger 3 NO actuó al cambiar ID_Ubicacion (Stock_Total intacto = %).', v_stock_despues;
END;
$$;

ROLLBACK;
