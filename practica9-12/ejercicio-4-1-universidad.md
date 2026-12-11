# Ejercicio 4.1 — El dato derivado de la Práctica 5.1 (`grupos.inscritos`)

**Base de datos:** `universidad_avanzada` (PostgreSQL 16, cargada con `DDL_PostgreSQL.sql` y `DML_ANSISQL.sql`)  
**Migración:** [`practica9-12/migraciones/006-triggers-universidad.sql`](migraciones/006-triggers-universidad.sql)  
**Pruebas:** [`practica9-12/pruebas/prueba-triggers-universidad.sql`](pruebas/prueba-triggers-universidad.sql)

---

## 1. Recálculo inicial de `grupos.inscritos`

Antes de activar el disparador sobre `inscripciones`, es indispensable asegurar que el atributo derivado `grupos.inscritos` parta de un estado consistente con los registros existentes en `inscripciones`. Para ello, la migración ejecuta primero un recálculo completo:

```sql
UPDATE grupos g
SET inscritos = (
    SELECT COUNT(*)
    FROM inscripciones i
    WHERE i.id_grupo = g.id_grupo
);
```

De este modo, incluso los grupos sin inscripciones quedan inicializados en `0` y el contador almacenado coincide exactamente con el conteo real.

---

## 2. Implementación del trigger en PL/pgSQL

Se definió la función `fn_mantener_inscritos_grupo()` y el trigger `trg_mantener_inscritos_grupo` (`AFTER INSERT OR DELETE OR UPDATE OF id_grupo ON inscripciones FOR EACH ROW`) para mantener `grupos.inscritos` actualizado de forma incremental ante los tres eventos posibles:

1. **Alta de inscripción (`INSERT`):** incrementa en `1` el campo `inscritos` del grupo `NEW.id_grupo`.
2. **Baja de inscripción (`DELETE`):** decrementa en `1` el campo `inscritos` del grupo `OLD.id_grupo`.
3. **Cambio de grupo (`UPDATE OF id_grupo`):** si `OLD.id_grupo IS DISTINCT FROM NEW.id_grupo`, decrementa en `1` al grupo anterior (`OLD.id_grupo`) e incrementa en `1` al nuevo grupo (`NEW.id_grupo`).

```sql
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
```

Restringir el evento de actualización con `UPDATE OF id_grupo` evita ejecuciones innecesarias del trigger cuando se modifican otras columnas de `inscripciones` (por ejemplo, calificaciones o estatus).

---

## 3. Pruebas transaccionales y consulta de verificación

Todas las pruebas se ejecutan dentro de una transacción controlada (`BEGIN; ... ROLLBACK;`) en [`prueba-triggers-universidad.sql`](pruebas/prueba-triggers-universidad.sql) para no alterar los datos de `universidad_avanzada`.

Después de cada operación se ejecuta la consulta de verificación de consistencia:

```sql
SELECT g.id_grupo,
       g.inscritos,
       COUNT(i.id_inscripcion) AS real
FROM grupos g
LEFT JOIN inscripciones i ON i.id_grupo = g.id_grupo
GROUP BY g.id_grupo, g.inscritos
HAVING g.inscritos <> COUNT(i.id_inscripcion);
```

### Operaciones probadas
1. **Alta (`INSERT` en `inscripciones`):** Inserta una nueva inscripción válida `(matricula, id_grupo)` que no exista previamente. La consulta de verificación devuelve **0 filas** (sin desfases).
2. **Cambio de grupo (`UPDATE inscripciones SET id_grupo = ...`):** Cambia la inscripción recién creada a otro grupo disponible para ese estudiante. La consulta de verificación devuelve **0 filas**.
3. **Baja (`DELETE FROM inscripciones`):** Elimina la inscripción de prueba. La consulta de verificación devuelve **0 filas**.

---

## 4. Experimento *d* de la Práctica 5.1 (`ON DELETE CASCADE`)

En el script de pruebas se reproduce el experimento *d* de la Práctica 5.1:

```sql
DELETE FROM estudiantes WHERE matricula = '2022-001';
```

Al ejecutar nuevamente la consulta de verificación tras este `DELETE`, PostgreSQL devuelve **0 grupos desincronizados** (`0` filas).

### ¿Por qué funciona en PostgreSQL a diferencia de MySQL/MariaDB?

* **En PostgreSQL:** Las acciones referenciales `ON DELETE CASCADE` (y `ON UPDATE CASCADE`) se implementan ejecutando operaciones DML internas a nivel de fila sobre la tabla hija (`inscripciones`). Como consecuencia, **sí disparan los triggers `AFTER DELETE FOR EACH ROW`** registrados en `inscripciones`. Cada fila eliminada en cascada invoca `trg_mantener_inscritos_grupo`, manteniendo `grupos.inscritos` exactamente igual al conteo real.
* **En MySQL / MariaDB (InnoDB):** El motor maneja `ON DELETE CASCADE` y `ON UPDATE CASCADE` internamente dentro del almacenamiento InnoDB sin pasar por la capa SQL de triggers de la tabla hija. Por ello, en MySQL/MariaDB una eliminación en cascada desde `estudiantes` borra las filas de `inscripciones` **sin disparar** el trigger `AFTER DELETE`, provocando que `grupos.inscritos` quede desincronizado.
