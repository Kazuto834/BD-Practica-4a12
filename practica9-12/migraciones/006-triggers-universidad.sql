\set ON_ERROR_STOP on

-- 006-triggers-universidad.sql
-- Base de datos: universidad_avanzada (PostgreSQL 16)
-- Ejercicio 4.1: Mantenimiento del dato derivado grupos.inscritos

-- ============================================================================
-- 1. Recálculo inicial de grupos.inscritos a partir del conteo real
-- ============================================================================
UPDATE grupos g
SET inscritos = (
    SELECT COUNT(*)
    FROM inscripciones i
    WHERE i.id_grupo = g.id_grupo
);

-- ============================================================================
-- 2. Función trigger PL/pgSQL para mantener grupos.inscritos sincronizado
-- ============================================================================
CREATE OR REPLACE FUNCTION fn_mantener_inscritos_grupo()
RETURNS TRIGGER AS $func$
BEGIN
    IF TG_OP = 'INSERT' THEN
        UPDATE grupos
        SET inscritos = inscritos + 1
        WHERE id_grupo = NEW.id_grupo;
        RETURN NEW;

    ELSIF TG_OP = 'DELETE' THEN
        UPDATE grupos
        SET inscritos = inscritos - 1
        WHERE id_grupo = OLD.id_grupo;
        RETURN OLD;

    ELSIF TG_OP = 'UPDATE' THEN
        IF OLD.id_grupo IS DISTINCT FROM NEW.id_grupo THEN
            UPDATE grupos
            SET inscritos = inscritos - 1
            WHERE id_grupo = OLD.id_grupo;

            UPDATE grupos
            SET inscritos = inscritos + 1
            WHERE id_grupo = NEW.id_grupo;
        END IF;
        RETURN NEW;
    END IF;

    RETURN NULL;
END;
$func$ LANGUAGE plpgsql;

-- ============================================================================
-- 3. Creación idempotente del trigger sobre inscripciones
-- ============================================================================
DROP TRIGGER IF EXISTS trg_mantener_inscritos_grupo ON inscripciones;
CREATE TRIGGER trg_mantener_inscritos_grupo
AFTER INSERT OR DELETE OR UPDATE OF id_grupo ON inscripciones
FOR EACH ROW
EXECUTE FUNCTION fn_mantener_inscritos_grupo();
