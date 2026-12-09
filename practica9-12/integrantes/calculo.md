# Parte 1 — Cálculo Relacional ("El Pistón")

**Responsable:** Diego Islas Ramirez (Boleta: `2025630905`)  
**Base de datos:** `almacen_piston` (PostgreSQL 16)

---

## Ejercicio 1.1 — Cinco consultas en Cálculo Relacional de Tuplas (TRC)

> **Nota sobre seguridad y sintaxis en RelaX (pestaña TRC):** Toda variable de tupla está acotada a su relación mediante un átomo de pertenencia (`RELACION(t)`). Debido a que la versión de RelaX utilizada no admite el cuantificador `forall`, la cuantificación universal ($\forall$) se expresa mediante doble negación (`not exists ... not exists`)[cite: 6].

### Consulta 1.1.1 — Selección y proyección simple: Refacciones pesadas de catálogo
* **Pregunta del dominio:** ¿Qué SKU, nombre y peso en kilogramos tienen los productos del almacén cuyo peso supera los `18.0` kg?
* **Expresión en Cálculo de Tuplas (TRC para RelaX):**
  ```text
  { p.SKU, p.Nombre, p.Peso_Kg | PRODUCTO(p) and p.Peso_Kg > 18 }
  ```
* **Evidencia en RelaX:** `practica9-12/evidencias/trc-consulta-1.png`
* **Consulta SQL equivalente (PostgreSQL 16):**
  ```sql
  SELECT SKU, Nombre, Peso_Kg
  FROM PRODUCTO
  WHERE Peso_Kg > 18;
  ```
* **Comprobación:** Ambas expresiones devuelven exactamente el mismo subconjunto de productos con `Peso_Kg > 18` sin duplicados (al proyectar la llave primaria `SKU`).

---

### Consulta 1.1.2 — Cuantificador existencial ($\exists$): Empleados con al menos una orden `'Cancelado'`
* **Pregunta del dominio:** ¿Qué ID, nombre y turno tienen los empleados que han registrado al menos una orden de salida con estatus `'Cancelado'`?
* **Expresión en Cálculo de Tuplas (TRC para RelaX):**
  ```text
  { e.ID_Empleado, e.Nombre, e.Turno | EMPLEADO(e) and exists o (ORDEN_SALIDA(o) and o.ID_Empleado = e.ID_Empleado and o.Estatus = 'Cancelado') }
  ```
* **Evidencia en RelaX:** `practica9-12/evidencias/trc-consulta-2.png`
* **Consulta SQL equivalente (PostgreSQL 16):**
  ```sql
  SELECT e.ID_Empleado, e.Nombre, e.Turno
  FROM EMPLEADO e
  WHERE EXISTS (
      SELECT 1
      FROM ORDEN_SALIDA o
      WHERE o.ID_Empleado = e.ID_Empleado
        AND o.Estatus = 'Cancelado'
  );
  ```
* **Comprobación:** El cuantificador `exists o (...)` en TRC traduce directamente a `WHERE EXISTS (...)` en SQL y devuelve los mismos empleados que tienen al menos un registro coincidente en `ordenes_salida.csv`.

---

### Consulta 1.1.3 — Negación de existencial ($\neg \exists$): Ubicaciones sin inventario físico asignado
* **Pregunta del dominio:** ¿Qué ubicaciones del almacén (`ID_Ubicacion`, `Zona`, `Pasillo`, `Tipo_Almacenaje`) no tienen actualmente ningún lote guardado en `INVENTARIO_FISICO`?
* **Expresión en Cálculo de Tuplas (TRC para RelaX):**
  ```text
  { u.ID_Ubicacion, u.Zona, u.Pasillo, u.Tipo_Almacenaje | UBICACION(u) and not exists i (INVENTARIO_FISICO(i) and i.ID_Ubicacion = u.ID_Ubicacion) }
  ```
* **Evidencia en RelaX:** `practica9-12/evidencias/trc-consulta-3.png`
* **Consulta SQL equivalente (PostgreSQL 16):**
  ```sql
  SELECT u.ID_Ubicacion, u.Zona, u.Pasillo, u.Tipo_Almacenaje
  FROM UBICACION u
  WHERE NOT EXISTS (
      SELECT 1
      FROM INVENTARIO_FISICO i
      WHERE i.ID_Ubicacion = u.ID_Ubicacion
  );
  ```
* **Comprobación:** Coincide con las ubicaciones de `ubicaciones.csv` cuyo `ID_Ubicacion` nunca aparece como clave foránea en `inventario_fisico.csv`.

---

### Consulta 1.1.4 — Reunión encadenada con $\exists$: Fluidos altamente inflamables almacenados en `ZONA-A`
* **Pregunta del dominio:** ¿Qué SKU y nivel de inflamabilidad tienen los fluidos químicos con `Nivel_Inflamabilidad >= 3` que cuentan con algún lote físico almacenado en una ubicación de `'ZONA-A'`?
* **Expresión en Cálculo de Tuplas (TRC para RelaX):**
  ```text
  { f.SKU, f.Nivel_Inflamabilidad | FLUIDO_QUIMICO(f) and f.Nivel_Inflamabilidad >= 3 and exists i (INVENTARIO_FISICO(i) and i.SKU = f.SKU and exists u (UBICACION(u) and u.ID_Ubicacion = i.ID_Ubicacion and u.Zona = 'ZONA-A')) }
  ```
* **Evidencia en RelaX:** `practica9-12/evidencias/trc-consulta-4.png`
* **Consulta SQL equivalente (PostgreSQL 16):**
  ```sql
  SELECT f.SKU, f.Nivel_Inflamabilidad
  FROM FLUIDO_QUIMICO f
  WHERE f.Nivel_Inflamabilidad >= 3
    AND EXISTS (
        SELECT 1
        FROM INVENTARIO_FISICO i
        JOIN UBICACION u ON u.ID_Ubicacion = i.ID_Ubicacion
        WHERE i.SKU = f.SKU
          AND u.Zona = 'ZONA-A'
    );
  ```
* **Comprobación:** Al proyectar sobre la clave primaria `f.SKU`, `EXISTS` evita los duplicados que produciría un `INNER JOIN` si un mismo fluido tuviera más de un lote en `ZONA-A`, devolviendo exactamente las mismas filas en RelaX y PostgreSQL.

---

### Consulta 1.1.5 — Cuantificación universal ($\forall$ como $\neg \exists \neg \exists$): Empleados que atendieron todas las categorías de prioridad 4
* **Pregunta del dominio:** ¿Qué empleados (`ID_Empleado`, `Nombre`, `Turno`) han atendido órdenes de salida que cubren **todas** las categorías automotrices con `Nivel_Prioridad = 4`?
* **Expresión en Cálculo de Tuplas (TRC para RelaX):**
  ```text
  { e.ID_Empleado, e.Nombre, e.Turno | EMPLEADO(e) and not exists c (CATEGORIA(c) and c.Nivel_Prioridad = 4 and not exists o (ORDEN_SALIDA(o) and o.ID_Empleado = e.ID_Empleado and exists d (DETALLE_ORDEN(d) and d.ID_Orden = o.ID_Orden and exists p (PRODUCTO(p) and p.SKU = d.SKU and p.ID_Categoria = c.ID_Categoria)))) }
  ```
* **Evidencia en RelaX:** `practica9-12/evidencias/trc-consulta-5.png`
* **Consulta SQL equivalente (PostgreSQL 16):**
  ```sql
  SELECT e.ID_Empleado, e.Nombre, e.Turno
  FROM EMPLEADO e
  WHERE NOT EXISTS (
      SELECT 1
      FROM CATEGORIA c
      WHERE c.Nivel_Prioridad = 4
        AND NOT EXISTS (
            SELECT 1
            FROM ORDEN_SALIDA o
            JOIN DETALLE_ORDEN d ON d.ID_Orden = o.ID_Orden
            JOIN PRODUCTO p ON p.SKU = d.SKU
            WHERE o.ID_Empleado = e.ID_Empleado
              AND p.ID_Categoria = c.ID_Categoria
        )
  )
  ORDER BY e.ID_Empleado;
  ```
* **Comprobación:** Devuelve exactamente los 4 empleados verificados en el dataset (`ID_Empleado` = 3, 10, 13 y 20) que atendieron productos tanto de la categoría 9 como de la categoría 10.

---

## Ejercicio 1.2 — Consulta en Cálculo Relacional de Dominios (DRC) y comparación contra Tuplas

Tomamos la **Consulta 1.1.2** (*"ID, nombre y turno de los empleados que han registrado al menos una orden con estatus `'Cancelado'`"*):

### 1. Expresión en Cálculo Relacional de Dominios (DRC)
En el cálculo de dominios las variables no representan filas completas, sino **valores escalares individuales** de cada columna del esquema:

* Esquema de `EMPLEADO`: `(id_e, nom, tur, cert)`
* Esquema de `ORDEN_SALIDA`: `(id_o, fec, est, id_emp_o)`

$$\big\{\, \langle id\_e,\, nom,\, tur \rangle \;\big\vert{}\; \exists cert \big(\text{EMPLEADO}(id\_e, nom, tur, cert) \;\land\; \exists id\_o,\, fec,\, est \big(\text{ORDEN\_SALIDA}(id\_o, fec, est, id\_e) \;\land\; est = \text{'Cancelado'}\big)\big) \,\big\}$$

### 2. Comparación entre Cálculo de Tuplas (TRC) y Cálculo de Dominios (DRC)

| Aspecto | Cálculo de Tuplas (TRC) | Cálculo de Dominios (DRC) |
| :--- | :--- | :--- |
| **Variables empleadas** | Dos variables de tupla (`e` sobre `EMPLEADO` y `o` sobre `ORDEN_SALIDA`). | Siete variables escalares (`id_e, nom, tur, cert` para `EMPLEADO`; `id_o, fec, est` para `ORDEN_SALIDA`). |
| **Forma de unir relaciones** | Igualdad explícita de atributos (`o.ID_Empleado = e.ID_Empleado`). | Repetición posicional de la misma variable de dominio (`id_e`) en el cuarto argumento de ambos predicados. |
| **Legibilidad y claridad** | **Más clara y mantenible:** al referenciar columnas por nombre (`e.Nombre`, `o.Estatus`), el código es autodocumentado y sirve como base directa para el lenguaje SQL. | **Más propensa a errores posicionales:** si una tabla tiene muchas columnas (como `PRODUCTO` o `UBICACION`), es obligatorio recordar el orden exacto de cada atributo y cuantificar con $\exists$ todas las columnas no proyectadas (`cert`, `id_o`, `fec`). |

---

## Ejercicio 1.3 — Una pregunta en tres lenguajes (División de Prácticas 6–8)

**Pregunta del dominio:** ¿Qué empleados (`ID_Empleado`, `Nombre`, `Turno`) han atendido órdenes de salida que en conjunto incluyen productos de **todas** las categorías automotrices con `Nivel_Prioridad = 4`?

### 1. Álgebra Relacional (Procedural)
$$C_4 \leftarrow \pi_{\text{ID\_Categoria}}\big(\sigma_{\text{Nivel\_Prioridad} = 4}(\text{CATEGORIA})\big)$$
$$EC \leftarrow \pi_{\text{ID\_Empleado}, \text{ID\_Categoria}}\Big(\pi_{\text{ID\_Orden}, \text{ID\_Empleado}}(\text{ORDEN\_SALIDA}) \bowtie \pi_{\text{ID\_Orden}, \text{SKU}}(\text{DETALLE\_ORDEN}) \bowtie \pi_{\text{SKU}, \text{ID\_Categoria}}(\text{PRODUCTO})\Big)$$
$$\text{Resultado} \leftarrow \pi_{\text{ID\_Empleado}, \text{Nombre}, \text{Turno}}\big((EC \div C_4) \bowtie \text{EMPLEADO}\big)$$

### 2. Cálculo Relacional de Tuplas (Declarativo)
$$\begin{aligned} \big\{\, e.\text{ID\_Empleado},\, e.\text{Nombre},\, e.\text{Turno} \;\big\vert{}\; &\text{EMPLEADO}(e) \;\land\; \neg \exists c \big(\text{CATEGORIA}(c) \;\land\; c.\text{Nivel\_Prioridad} = 4 \;\land \\ &\neg \exists o \big(\text{ORDEN\_SALIDA}(o) \;\land\; o.\text{ID\_Empleado} = e.\text{ID\_Empleado} \;\land \\ &\exists d \big(\text{DETALLE\_ORDEN}(d) \;\land\; d.\text{ID\_Orden} = o.\text{ID\_Orden} \;\land \\ &\exists p \big(\text{PRODUCTO}(p) \;\land\; p.\text{SKU} = d.\text{SKU} \;\land\; p.\text{ID\_Categoria} = c.\text{ID\_Categoria}\big)\big)\big)\big) \,\big\} \end{aligned}$$

### 3. SQL en PostgreSQL 16 (Declarativo)
```sql
SELECT e.ID_Empleado, e.Nombre, e.Turno
FROM EMPLEADO e
WHERE NOT EXISTS (
    SELECT 1
    FROM CATEGORIA c
    WHERE c.Nivel_Prioridad = 4
      AND NOT EXISTS (
          SELECT 1
          FROM ORDEN_SALIDA o
          JOIN DETALLE_ORDEN d ON d.ID_Orden = o.ID_Orden
          JOIN PRODUCTO p ON p.SKU = d.SKU
          WHERE o.ID_Empleado = e.ID_Empleado
            AND p.ID_Categoria = c.ID_Categoria
      )
)
ORDER BY e.ID_Empleado;
```

### 4. Análisis: ¿Cuál dice *cómo* y cuáles dicen *qué*? Comprobación
* **Lenguaje procedural (*cómo* obtener el resultado):** El **Álgebra Relacional** especifica una secuencia paso a paso de operaciones (`σ` filtrar, `π` proyectar, `⋈` reunir, `÷` dividir) que define un plan de ejecución concreto[cite: 6].
* **Lenguajes declarativos (*qué* resultado se desea):** Tanto el **Cálculo Relacional de Tuplas** como **SQL** describen únicamente las propiedades lógicas que deben satisfacer las tuplas resultantes (mediante cuantificadores $\neg \exists \dots \neg \exists$ / `NOT EXISTS`), dejando al optimizador de consultas de PostgreSQL decidir el orden físico de ejecución (`Hash Join`, `Nested Loop` o `Anti Join`)[cite: 6].
* **Comprobación de equivalencia:** Los tres lenguajes devuelven exactamente las mismas **4 filas** (`ID_Empleado`: `3` Diego Islas Ramirez, `10` Fernando Morales Ruiz, `13` Gabriela Romero Soto y `20` Hugo Ramirez Luna)[cite: 6].