-- =============================================================================
-- Ejercicio 3.2: Preguntas 21 a 40 de universidad_avanzada (PostgreSQL 16)
-- Esquema y datos revisados 2027-1 (DDL_PostgreSQL.sql y DML_ANSISQL.sql)
-- =============================================================================
\set ON_ERROR_STOP on

-- 21. Lista el nombre completo de todos los profesores con su departamento
SELECT p.nombre || ' ' || p.apellido AS profesor,
       d.nombre AS departamento
FROM profesores p
LEFT JOIN departamentos d ON d.id_departamento = p.id_departamento
ORDER BY p.DNI;

-- 22. ¿Cuántos estudiantes están inscritos en asignaturas del departamento 'Ciencias de la Computación'?
SELECT COUNT(DISTINCT i.matricula_estudiante) AS total_estudiantes
FROM inscripciones i
JOIN grupos g ON g.id_grupo = i.id_grupo
JOIN asignaturas a ON a.codigo = g.codigo_asignatura
JOIN departamentos d ON d.id_departamento = a.id_departamento
WHERE d.nombre = 'Ciencias de la Computación';

-- 23. Muestra todas las asignaturas con sus prerequisitos (nombre de ambas)
SELECT a.nombre AS asignatura,
       pre.nombre AS prerequisito
FROM prerequisitos pr
JOIN asignaturas a ON a.codigo = pr.asignatura
JOIN asignaturas pre ON pre.codigo = pr.prerequisito
ORDER BY a.codigo, pre.codigo;

-- 24. ¿Cuántos profesores de categoría 'TIT' imparten grupos en semestre 2024-1?
SELECT COUNT(DISTINCT p.DNI) AS total_profesores
FROM profesores p
JOIN grupos g ON g.dni_profesor = p.DNI
WHERE p.categoria = 'TIT'
  AND g.semestre = '2024-1';

-- 25. ¿Cuántos estudiantes tienen como tutor a un profesor del departamento 'Matemáticas'?
SELECT COUNT(*) AS total_estudiantes
FROM estudiantes e
JOIN profesores p ON p.DNI = e.tutor_dni
JOIN departamentos d ON d.id_departamento = p.id_departamento
WHERE d.nombre = 'Matemáticas';

-- 26. ¿Cuál es el nombre del profesor con el salario más alto?
SELECT nombre || ' ' || apellido AS profesor,
       salario
FROM profesores
WHERE salario = (SELECT MAX(salario) FROM profesores)
ORDER BY profesor;

-- 27. ¿Cuántos profesores ganan más que el salario promedio?
SELECT COUNT(*) AS total_profesores
FROM profesores
WHERE salario > (SELECT AVG(salario) FROM profesores);

-- 28. ¿Cuál es el nombre del estudiante con el promedio más alto?
SELECT nombre || ' ' || apellido AS estudiante,
       promedio
FROM estudiantes
WHERE promedio = (SELECT MAX(promedio) FROM estudiantes)
ORDER BY estudiante;

-- 29. ¿Cuántas asignaturas tienen más créditos totales (teoría+práctica) que el promedio?
SELECT COUNT(*) AS total_asignaturas
FROM asignaturas
WHERE (creditos_teoria + creditos_practica) > (
    SELECT AVG(creditos_teoria + creditos_practica)
    FROM asignaturas
);

-- 30. ¿Qué departamento tiene el mayor presupuesto? (nombre)
SELECT nombre,
       presupuesto
FROM departamentos
WHERE presupuesto = (SELECT MAX(presupuesto) FROM departamentos)
ORDER BY nombre;

-- 31. ¿Qué departamento tiene más profesores? (nombre y cantidad)
SELECT d.nombre,
       COUNT(p.DNI) AS cantidad_profesores
FROM departamentos d
JOIN profesores p ON p.id_departamento = d.id_departamento
GROUP BY d.id_departamento, d.nombre
HAVING COUNT(p.DNI) = (
    SELECT MAX(total)
    FROM (
        SELECT COUNT(*) AS total
        FROM profesores
        GROUP BY id_departamento
    ) sub
)
ORDER BY d.nombre;

-- 32. ¿Qué profesor imparte más grupos en semestre 2024-1? (nombre completo)
SELECT p.nombre || ' ' || p.apellido AS profesor,
       COUNT(g.id_grupo) AS total_grupos
FROM profesores p
JOIN grupos g ON g.dni_profesor = p.DNI
WHERE g.semestre = '2024-1'
GROUP BY p.DNI, p.nombre, p.apellido
HAVING COUNT(g.id_grupo) = (
    SELECT MAX(total)
    FROM (
        SELECT COUNT(*) AS total
        FROM grupos
        WHERE semestre = '2024-1'
        GROUP BY dni_profesor
    ) sub
)
ORDER BY profesor;

-- 33. ¿Cuántos estudiantes tiene cada tutor? (solo tutores con más de 2 estudiantes)
SELECT p.nombre || ' ' || p.apellido AS tutor,
       COUNT(e.matricula) AS total_estudiantes
FROM profesores p
JOIN estudiantes e ON e.tutor_dni = p.DNI
GROUP BY p.DNI, p.nombre, p.apellido
HAVING COUNT(e.matricula) > 2
ORDER BY total_estudiantes DESC, tutor;

-- 34. ¿Cuál es el promedio de calificaciones finales de estudiantes aprobados?
SELECT ROUND(AVG(calificacion_final), 2) AS promedio_aprobados
FROM inscripciones
WHERE estado = 'Aprobado'
  AND calificacion_final IS NOT NULL;

-- 35. ¿Cuántas asignaturas hay por cada nivel? (Básico, Intermedio, Avanzado, Especialización)
SELECT nivel,
       COUNT(*) AS total_asignaturas
FROM asignaturas
GROUP BY nivel
ORDER BY total_asignaturas DESC, nivel;

-- 36. ¿Cuántos grupos están al límite o sobrecupo (inscritos >= cupo)?
SELECT COUNT(*) AS grupos_limite_o_sobrecupo
FROM grupos
WHERE inscritos >= cupo;

-- 37. ¿Cuántas asignaturas NO tienen prerequisitos?
SELECT COUNT(*) AS asignaturas_sin_prerequisitos
FROM asignaturas a
WHERE NOT EXISTS (
    SELECT 1
    FROM prerequisitos p
    WHERE p.asignatura = a.codigo
);

-- 38. ¿Cuántos profesores NO imparten grupos en el semestre 2024-1?
SELECT COUNT(*) AS profesores_sin_grupos
FROM profesores p
WHERE NOT EXISTS (
    SELECT 1
    FROM grupos g
    WHERE g.dni_profesor = p.DNI
      AND g.semestre = '2024-1'
);

-- 39. ¿Cuántos estudiantes tienen promedio superior al promedio general?
SELECT COUNT(*) AS total_estudiantes
FROM estudiantes
WHERE promedio > (SELECT AVG(promedio) FROM estudiantes);

-- 40. ¿Cuál es la asignatura más popular (más inscripciones) en semestre 2024-1?
SELECT a.codigo,
       a.nombre,
       COUNT(i.id_inscripcion) AS total_inscripciones
FROM asignaturas a
JOIN grupos g ON g.codigo_asignatura = a.codigo
JOIN inscripciones i ON i.id_grupo = g.id_grupo
WHERE g.semestre = '2024-1'
GROUP BY a.codigo, a.nombre
HAVING COUNT(i.id_inscripcion) = (
    SELECT MAX(total)
    FROM (
        SELECT COUNT(i2.id_inscripcion) AS total
        FROM grupos g2
        JOIN inscripciones i2 ON i2.id_grupo = g2.id_grupo
        WHERE g2.semestre = '2024-1'
        GROUP BY g2.codigo_asignatura
    ) sub
)
ORDER BY a.codigo;
