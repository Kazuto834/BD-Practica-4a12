\set ON_ERROR_STOP on

-- prueba-triggers-universidad.sql
-- Base de datos: universidad_avanzada (PostgreSQL 16)
-- Prueba transaccional del trigger trg_mantener_inscritos_grupo (Ejercicio 4.1)

BEGIN;

-- ============================================================================
-- 0. Verificación previa: 0 grupos desincronizados antes de las pruebas
-- ============================================================================
SELECT g.id_grupo,
       g.inscritos,
       COUNT(i.id_inscripcion) AS real
FROM grupos g
LEFT JOIN inscripciones i ON i.id_grupo = g.id_grupo
GROUP BY g.id_grupo, g.inscritos
HAVING g.inscritos <> COUNT(i.id_inscripcion);

-- ============================================================================
-- 1. Alta de una inscripción (INSERT)
-- ============================================================================
INSERT INTO inscripciones (matricula, id_grupo)
SELECT e.matricula, g.id_grupo
FROM estudiantes e
CROSS JOIN grupos g
WHERE NOT EXISTS (
    SELECT 1
    FROM inscripciones i
    WHERE i.matricula = e.matricula
      AND i.id_grupo = g.id_grupo
)
LIMIT 1;

-- Verificación tras INSERT (debe devolver 0 filas)
SELECT g.id_grupo,
       g.inscritos,
       COUNT(i.id_inscripcion) AS real
FROM grupos g
LEFT JOIN inscripciones i ON i.id_grupo = g.id_grupo
GROUP BY g.id_grupo, g.inscritos
HAVING g.inscritos <> COUNT(i.id_inscripcion);

-- ============================================================================
-- 2. Cambio de grupo de una inscripción (UPDATE OF id_grupo)
-- ============================================================================
UPDATE inscripciones i
SET id_grupo = (
    SELECT g.id_grupo
    FROM grupos g
    WHERE g.id_grupo <> i.id_grupo
      AND NOT EXISTS (
          SELECT 1
          FROM inscripciones i2
          WHERE i2.matricula = i.matricula
            AND i2.id_grupo = g.id_grupo
      )
    LIMIT 1
)
WHERE i.id_inscripcion = (SELECT MAX(id_inscripcion) FROM inscripciones);

-- Verificación tras UPDATE (debe devolver 0 filas)
SELECT g.id_grupo,
       g.inscritos,
       COUNT(i.id_inscripcion) AS real
FROM grupos g
LEFT JOIN inscripciones i ON i.id_grupo = g.id_grupo
GROUP BY g.id_grupo, g.inscritos
HAVING g.inscritos <> COUNT(i.id_inscripcion);

-- ============================================================================
-- 3. Baja de una inscripción (DELETE)
-- ============================================================================
DELETE FROM inscripciones
WHERE id_inscripcion = (SELECT MAX(id_inscripcion) FROM inscripciones);

-- Verificación tras DELETE (debe devolver 0 filas)
SELECT g.id_grupo,
       g.inscritos,
       COUNT(i.id_inscripcion) AS real
FROM grupos g
LEFT JOIN inscripciones i ON i.id_grupo = g.id_grupo
GROUP BY g.id_grupo, g.inscritos
HAVING g.inscritos <> COUNT(i.id_inscripcion);

-- ============================================================================
-- 4. Experimento d (Práctica 5.1): DELETE en cascada desde estudiantes
-- ============================================================================
DELETE FROM estudiantes WHERE matricula = '2022-001';

-- Verificación tras ON DELETE CASCADE en PostgreSQL (debe devolver 0 filas)
SELECT g.id_grupo,
       g.inscritos,
       COUNT(i.id_inscripcion) AS real
FROM grupos g
LEFT JOIN inscripciones i ON i.id_grupo = g.id_grupo
GROUP BY g.id_grupo, g.inscritos
HAVING g.inscritos <> COUNT(i.id_inscripcion);

-- Aserción programática final
DO $$
DECLARE
    v_desincronizados INTEGER;
BEGIN
    SELECT COUNT(*)
    INTO v_desincronizados
    FROM (
        SELECT g.id_grupo
        FROM grupos g
        LEFT JOIN inscripciones i ON i.id_grupo = g.id_grupo
        GROUP BY g.id_grupo, g.inscritos
        HAVING g.inscritos <> COUNT(i.id_inscripcion)
    ) t;

    IF v_desincronizados <> 0 THEN
        RAISE EXCEPTION 'Se encontraron % grupos con inscritos desincronizados.', v_desincronizados;
    END IF;
END;
$$;

ROLLBACK;
