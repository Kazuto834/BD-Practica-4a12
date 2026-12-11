# Ejercicio 3.2 — Cuestionario de `universidad_avanzada` (Preguntas 21 a 40)

**Base de datos:** `universidad_avanzada` (PostgreSQL 16, esquema y datos revisados `2027-1`: `DDL_PostgreSQL.sql` y `DML_ANSISQL.sql`)  
**Script SQL:** [`practica9-12/cuestionario-21-40.sql`](cuestionario-21-40.sql)  
**Volumen de datos verificado:** `departamentos` (7), `profesores` (15), `asignaturas` (21), `prerequisitos` (19), `estudiantes` (15), `grupos` (24), `inscripciones` (31).

---

## Consulta 21
* **Pregunta:** Lista el nombre completo de todos los profesores con su departamento.
* **Sentencia SQL (PostgreSQL 16):**
  ```sql
  SELECT p.nombre || ' ' || p.apellido AS profesor,
         d.nombre AS departamento
  FROM profesores p
  LEFT JOIN departamentos d ON d.id_departamento = p.id_departamento
  ORDER BY p.DNI;
  ```
* **Resultado exacto (15 filas):**

  | profesor | departamento |
  | :--- | :--- |
  | Ana García Martínez | Ciencias de la Computación |
  | Luis Pérez Rodríguez | Ciencias de la Computación |
  | María López Fernández | Matemáticas |
  | Carlos Ruiz Sánchez | Ingeniería de Software |
  | Laura Gómez Torres | Ingeniería de Software |
  | Jorge Martín Díaz | Sistemas de Información |
  | Patricia Hernández Cruz | Inteligencia Artificial |
  | Roberto Silva Moreno | Ciencias de la Computación |
  | Carmen Vega Ramírez | Inteligencia Artificial |
  | Miguel Torres Castillo | Redes y Telecomunicaciones |
  | Elena Jiménez Ortiz | Redes y Telecomunicaciones |
  | Fernando Castro Mora | Seguridad Informática |
  | Isabel Ramos Vargas | Seguridad Informática |
  | Diego Flores Núñez | Matemáticas |
  | Sofía Mendoza Cruz | Sistemas de Información |

* **Verificación:** Coincide con las 15 filas de `profesores` cruzadas por `id_departamento` contra `departamentos`; `LEFT JOIN` protege ante posibles profesores sin departamento asignado.

---

## Consulta 22
* **Pregunta:** ¿Cuántos estudiantes están inscritos en asignaturas del departamento `'Ciencias de la Computación'`?
* **Sentencia SQL (PostgreSQL 16):**
  ```sql
  SELECT COUNT(DISTINCT i.matricula_estudiante) AS total_estudiantes
  FROM inscripciones i
  JOIN grupos g ON g.id_grupo = i.id_grupo
  JOIN asignaturas a ON a.codigo = g.codigo_asignatura
  JOIN departamentos d ON d.id_departamento = a.id_departamento
  WHERE d.nombre = 'Ciencias de la Computación';
  ```
* **Resultado exacto (1 fila):**

  | total_estudiantes |
  | :---: |
  | 7 |

* **Verificación:** Existen 9 inscripciones en asignaturas de `'Ciencias de la Computación'` (`CS101`, `CS102`, `CS201`, `CS202`), correspondientes a **7 estudiantes distintos** (`2024-001`, `2024-002`, `2023-001`, `2023-002`, `2023-003`, `2022-002`, `2022-004`). `COUNT(DISTINCT i.matricula_estudiante)` evita contar doble a quienes cursan dos materias del departamento (`2023-001` y `2023-002`).

---

## Consulta 23
* **Pregunta:** Muestra todas las asignaturas con sus prerequisitos (nombre de ambas).
* **Sentencia SQL (PostgreSQL 16):**
  ```sql
  SELECT a.nombre AS asignatura,
         pre.nombre AS prerequisito
  FROM prerequisitos pr
  JOIN asignaturas a ON a.codigo = pr.asignatura
  JOIN asignaturas pre ON pre.codigo = pr.prerequisito
  ORDER BY a.codigo, pre.codigo;
  ```
* **Resultado exacto (19 filas):**

  | asignatura | prerequisito |
  | :--- | :--- |
  | Estructuras de Datos | Introducción a la Programación |
  | Algoritmos Avanzados | Estructuras de Datos |
  | Bases de Datos | Estructuras de Datos |
  | Inteligencia Artificial | Algoritmos Avanzados |
  | Inteligencia Artificial | Álgebra Lineal |
  | Aprendizaje Automático | Inteligencia Artificial |
  | Aprendizaje Automático | Matemáticas Discretas |
  | Deep Learning | Aprendizaje Automático |
  | Cálculo II | Cálculo I |
  | Álgebra Lineal | Cálculo II |
  | Matemáticas Discretas | Álgebra Lineal |
  | Redes Avanzadas | Redes de Computadoras |
  | Ingeniería de Software II | Ingeniería de Software I |
  | Arquitectura de Software | Ingeniería de Software II |
  | Criptografía | Matemáticas Discretas |
  | Criptografía | Fundamentos de Seguridad |
  | Ethical Hacking | Criptografía |
  | Business Intelligence | Bases de Datos |
  | Business Intelligence | Sistemas de Información |

* **Verificación:** Doble reunión de `prerequisitos` con `asignaturas` (`a` para la materia destino y `pre` para el prerrequisito); devuelve los 19 pares definidos en `prerequisitos`.

---

## Consulta 24
* **Pregunta:** ¿Cuántos profesores de categoría `'TIT'` imparten grupos en semestre `2024-1`?
* **Sentencia SQL (PostgreSQL 16):**
  ```sql
  SELECT COUNT(DISTINCT p.DNI) AS total_profesores
  FROM profesores p
  JOIN grupos g ON g.dni_profesor = p.DNI
  WHERE p.categoria = 'TIT'
    AND g.semestre = '2024-1';
  ```
* **Resultado exacto (1 fila):**

  | total_profesores |
  | :---: |
  | 6 |

* **Verificación:** Los 6 profesores titulares (`TIT`) con grupos en `2024-1` son `P001`, `P003`, `P005`, `P007`, `P010` y `P012`. `COUNT(DISTINCT p.DNI)` evita contar múltiples veces a quienes imparten más de un grupo.

---

## Consulta 25
* **Pregunta:** ¿Cuántos estudiantes tienen como tutor a un profesor del departamento `'Matemáticas'`?
* **Sentencia SQL (PostgreSQL 16):**
  ```sql
  SELECT COUNT(*) AS total_estudiantes
  FROM estudiantes e
  JOIN profesores p ON p.DNI = e.tutor_dni
  JOIN departamentos d ON d.id_departamento = p.id_departamento
  WHERE d.nombre = 'Matemáticas';
  ```
* **Resultado exacto (1 fila):**

  | total_estudiantes |
  | :---: |
  | 2 |

* **Verificación:** En `'Matemáticas'` (`id_departamento = 2`) están `P003` y `P014`; únicamente `P003` tiene estudiantes tutorados (`2023-004` y `2023-005`).

---

## Consulta 26
* **Pregunta:** ¿Cuál es el nombre del profesor con el salario más alto?
* **Sentencia SQL (PostgreSQL 16):**
  ```sql
  SELECT nombre || ' ' || apellido AS profesor,
         salario
  FROM profesores
  WHERE salario = (SELECT MAX(salario) FROM profesores)
  ORDER BY profesor;
  ```
* **Resultado exacto (1 fila):**

  | profesor | salario |
  | :--- | :---: |
  | Patricia Hernández Cruz | 60000.00 |

* **Verificación:** El salario máximo en `profesores` es `60000.00` (`P007`). La comparación con `SELECT MAX(salario)` preserva todos los registros en caso de empate.

---

## Consulta 27
* **Pregunta:** ¿Cuántos profesores ganan más que el salario promedio?
* **Sentencia SQL (PostgreSQL 16):**
  ```sql
  SELECT COUNT(*) AS total_profesores
  FROM profesores
  WHERE salario > (SELECT AVG(salario) FROM profesores);
  ```
* **Resultado exacto (1 fila):**

  | total_profesores |
  | :---: |
  | 6 |

* **Verificación:** El salario promedio de los 15 profesores es `46266.67`; exactamente 6 profesores (`P001`, `P003`, `P005`, `P007`, `P010`, `P012`) superan ese monto.

---

## Consulta 28
* **Pregunta:** ¿Cuál es el nombre del estudiante con el promedio más alto?
* **Sentencia SQL (PostgreSQL 16):**
  ```sql
  SELECT nombre || ' ' || apellido AS estudiante,
         promedio
  FROM estudiantes
  WHERE promedio = (SELECT MAX(promedio) FROM estudiantes)
  ORDER BY estudiante;
  ```
* **Resultado exacto (1 fila):**

  | estudiante | promedio |
  | :--- | :---: |
  | Carmen Flores Vega | 9.50 |

* **Verificación:** El máximo de `estudiantes.promedio` es `9.50` (`2022-001`). La subconsulta con `MAX(promedio)` funciona correctamente ante posibles empates.

---

## Consulta 29
* **Pregunta:** ¿Cuántas asignaturas tienen más créditos totales (teoría+práctica) que el promedio?
* **Sentencia SQL (PostgreSQL 16):**
  ```sql
  SELECT COUNT(*) AS total_asignaturas
  FROM asignaturas
  WHERE (creditos_teoria + creditos_practica) > (
      SELECT AVG(creditos_teoria + creditos_practica)
      FROM asignaturas
  );
  ```
* **Resultado exacto (1 fila):**

  | total_asignaturas |
  | :---: |
  | 6 |

* **Verificación:** El promedio de `creditos_teoria + creditos_practica` sobre las 21 asignaturas es `6.2857`; las 6 asignaturas con `7.0` créditos (`CS202`, `CS302`, `SE202`, `NET201`, `SEC301`, `SEC401`) superan dicho promedio.

---

## Consulta 30
* **Pregunta:** ¿Qué departamento tiene el mayor presupuesto? (nombre)
* **Sentencia SQL (PostgreSQL 16):**
  ```sql
  SELECT nombre,
         presupuesto
  FROM departamentos
  WHERE presupuesto = (SELECT MAX(presupuesto) FROM departamentos)
  ORDER BY nombre;
  ```
* **Resultado exacto (1 fila):**

  | nombre | presupuesto |
  | :--- | :---: |
  | Inteligencia Artificial | 600000.00 |

* **Verificación:** El presupuesto máximo en `departamentos` es `600000.00`, correspondiente a `'Inteligencia Artificial'`. La subconsulta escalar soporta empates sin usar `LIMIT 1`.

---

## Consulta 31
* **Pregunta:** ¿Qué departamento tiene más profesores? (nombre y cantidad)
* **Sentencia SQL (PostgreSQL 16):**
  ```sql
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
  ```
* **Resultado exacto (1 fila):**

  | nombre | cantidad_profesores |
  | :--- | :---: |
  | Ciencias de la Computación | 3 |

* **Verificación:** `'Ciencias de la Computación'` cuenta con 3 profesores (`P001`, `P002`, `P008`), mientras que los demás 6 departamentos tienen 2 profesores cada uno. El filtro `HAVING COUNT(p.DNI) = (SELECT MAX(...))` maneja empates.

---

## Consulta 32
* **Pregunta:** ¿Qué profesor imparte más grupos en semestre `2024-1`? (nombre completo)
* **Sentencia SQL (PostgreSQL 16):**
  ```sql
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
  ```
* **Resultado exacto (1 fila):**

  | profesor | total_grupos |
  | :--- | :---: |
  | Ana García Martínez | 4 |

* **Verificación:** `P001` (`Ana García Martínez`) imparte 4 grupos en `2024-1` (`id_grupo` 1, 3, 4 y 6), superando a `P003` (3 grupos) y al resto. El uso de `HAVING COUNT(g.id_grupo) = (SELECT MAX(...))` garantiza compatibilidad con empates.

---

## Consulta 33
* **Pregunta:** ¿Cuántos estudiantes tiene cada tutor? (solo tutores con más de 2 estudiantes)
* **Sentencia SQL (PostgreSQL 16):**
  ```sql
  SELECT p.nombre || ' ' || p.apellido AS tutor,
         COUNT(e.matricula) AS total_estudiantes
  FROM profesores p
  JOIN estudiantes e ON e.tutor_dni = p.DNI
  GROUP BY p.DNI, p.nombre, p.apellido
  HAVING COUNT(e.matricula) > 2
  ORDER BY total_estudiantes DESC, tutor;
  ```
* **Resultado exacto (1 fila):**

  | tutor | total_estudiantes |
  | :--- | :---: |
  | Ana García Martínez | 3 |

* **Verificación:** `P001` (`Ana García Martínez`) es tutora de 3 estudiantes (`2023-001`, `2023-002`, `2021-003`); el resto de tutores tienen 2 o menos estudiantes.

---

## Consulta 34
* **Pregunta:** ¿Cuál es el promedio de calificaciones finales de estudiantes aprobados?
* **Sentencia SQL (PostgreSQL 16):**
  ```sql
  SELECT ROUND(AVG(calificacion_final), 2) AS promedio_aprobados
  FROM inscripciones
  WHERE estado = 'Aprobado'
    AND calificacion_final IS NOT NULL;
  ```
* **Resultado exacto (1 fila):**

  | promedio_aprobados |
  | :---: |
  | 8.88 |

* **Verificación:** Sobre las 14 inscripciones con `estado = 'Aprobado'` y `calificacion_final` no nula, la media exacta es `8.8842857...`, que redondeada a 2 decimales resulta `8.88`.

---

## Consulta 35
* **Pregunta:** ¿Cuántas asignaturas hay por cada nivel? (`Básico`, `Intermedio`, `Avanzado`, `Especialización`)
* **Sentencia SQL (PostgreSQL 16):**
  ```sql
  SELECT nivel,
         COUNT(*) AS total_asignaturas
  FROM asignaturas
  GROUP BY nivel
  ORDER BY total_asignaturas DESC, nivel;
  ```
* **Resultado exacto (4 filas):**

  | nivel | total_asignaturas |
  | :--- | :---: |
  | Intermedio | 8 |
  | Avanzado | 7 |
  | Básico | 4 |
  | Especialización | 2 |

* **Verificación:** La suma de conteos (`8 + 7 + 4 + 2 = 21`) coincide con el total de registros en `asignaturas`.

---

## Consulta 36
* **Pregunta:** ¿Cuántos grupos están al límite o sobrecupo (`inscritos >= cupo`)?
* **Sentencia SQL (PostgreSQL 16):**
  ```sql
  SELECT COUNT(*) AS grupos_limite_o_sobrecupo
  FROM grupos
  WHERE inscritos >= cupo;
  ```
* **Resultado exacto (1 fila):**

  | grupos_limite_o_sobrecupo |
  | :---: |
  | 2 |

* **Verificación:** Usando la cifra oficial `grupos.inscritos`, exactamente 2 grupos cumplen `inscritos >= cupo`: `id_grupo = 2` (`CS101` grupo `B`, `40 >= 40`) e `id_grupo = 11` (`MA101` grupo `B`, `46 >= 45`).

---

## Consulta 37
* **Pregunta:** ¿Cuántas asignaturas NO tienen prerequisitos?
* **Sentencia SQL (PostgreSQL 16):**
  ```sql
  SELECT COUNT(*) AS asignaturas_sin_prerequisitos
  FROM asignaturas a
  WHERE NOT EXISTS (
      SELECT 1
      FROM prerequisitos p
      WHERE p.asignatura = a.codigo
  );
  ```
* **Resultado exacto (1 fila):**

  | asignaturas_sin_prerequisitos |
  | :---: |
  | 6 |

* **Verificación:** De las 21 asignaturas, 15 aparecen como `prerequisitos.asignatura` y 6 no tienen ningún prerrequisito (`CS101`, `MA101`, `SE201`, `SI201`, `NET201`, `SEC201`).

---

## Consulta 38
* **Pregunta:** ¿Cuántos profesores NO imparten grupos en el semestre `2024-1`?
* **Sentencia SQL (PostgreSQL 16):**
  ```sql
  SELECT COUNT(*) AS profesores_sin_grupos
  FROM profesores p
  WHERE NOT EXISTS (
      SELECT 1
      FROM grupos g
      WHERE g.dni_profesor = p.DNI
        AND g.semestre = '2024-1'
  );
  ```
* **Resultado exacto (1 fila):**

  | profesores_sin_grupos |
  | :---: |
  | 1 |

* **Verificación:** De los 15 profesores, 14 tienen al menos un grupo asignado en `2024-1`; únicamente `P008` (`Roberto Silva Moreno`) no imparte grupos en ese semestre.

---

## Consulta 39
* **Pregunta:** ¿Cuántos estudiantes tienen promedio superior al promedio general?
* **Sentencia SQL (PostgreSQL 16):**
  ```sql
  SELECT COUNT(*) AS total_estudiantes
  FROM estudiantes
  WHERE promedio > (SELECT AVG(promedio) FROM estudiantes);
  ```
* **Resultado exacto (1 fila):**

  | total_estudiantes |
  | :---: |
  | 8 |

* **Verificación:** El promedio general de los 15 estudiantes es `8.6933`; exactamente 8 estudiantes (`2023-002`, `2023-004`, `2022-001`, `2022-002`, `2022-003`, `2022-005`, `2021-001`, `2021-002`) tienen un promedio estrictamente mayor.

---

## Consulta 40
* **Pregunta:** ¿Cuál es la asignatura más popular (más inscripciones) en semestre `2024-1`?
* **Sentencia SQL (PostgreSQL 16):**
  ```sql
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
  ```
* **Resultado exacto (1 fila):**

  | codigo | nombre | total_inscripciones |
  | :--- | :--- | :---: |
  | CS102 | Estructuras de Datos | 3 |

* **Verificación:** `CS102` suma 3 inscripciones en `2024-1` (2 en `id_grupo = 3` y 1 en `id_grupo = 4`), superando al resto de asignaturas (máximo 2 inscripciones). La subconsulta en `HAVING` conserva empates si existieran.
