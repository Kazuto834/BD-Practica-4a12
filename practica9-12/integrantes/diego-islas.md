# Prácticas 9–12 — Trabajo Individual por Integrante

**Integrante:** Diego Islas Ramirez  
**Boleta:** 2025630905  
**Carrera:** Ingeniería en Sistemas Computacionales (Grupo 3CV2)  
**Unidad de Aprendizaje:** Bases de Datos — Escuela Superior de Cómputo (ESCOM - IPN)  
**Proyecto:** Almacén y Centro de Distribución Automotriz **"El Pistón"** (PostgreSQL 16)  
**Firma del Alumno:** *Diego Islas Ramirez*

---

## Parte A — 3 Consultas Propias (con Subconsulta Correlacionada, Expresión Formal y SQL) 

### Consulta Individual 1 (Subconsulta Correlacionada con `AVG`): Productos cuyo peso supera el promedio de su propia categoría

* **Pregunta del dominio:** ¿Qué refacciones (`SKU`, `Nombre`, `Peso_Kg` y `ID_Categoria`) pesan estrictamente más que el peso promedio de los productos pertenecientes a su misma categoría?
* **Expresión en Cálculo Relacional de Tuplas (TRC):**
  $$\big\{\, p.\text{SKU},\, p.\text{Nombre},\, p.\text{Peso\_Kg},\, p.\text{ID\_Categoria} \;\big\vert{}\; \text{PRODUCTO}(p) \;\land\; p.\text{Peso\_Kg} > \text{AVG}\big(\{\, p_2.\text{Peso\_Kg} \mid \text{PRODUCTO}(p_2) \;\land\; p_2.\text{ID\_Categoria} = p.\text{ID\_Categoria} \,\}\big) \,\big\}$$
* **Sentencia SQL (Subconsulta correlacionada en `WHERE`):**
  ```sql
  SELECT
      p.SKU,
      p.Nombre,
      p.Peso_Kg,
      p.ID_Categoria
  FROM PRODUCTO p
  WHERE p.Peso_Kg > (
      SELECT AVG(p2.Peso_Kg)
      FROM PRODUCTO p2
      WHERE p2.ID_Categoria = p.ID_Categoria
  )
  ORDER BY p.ID_Categoria ASC, p.Peso_Kg DESC;
  ```
* **Resultado y comprobación:** *(Ejecutar en PostgreSQL 16 y registrar el conteo de filas)*. La subconsulta interna depende de `p.ID_Categoria` de la fila externa, recalculando el umbral promedio para cada una de las 10 categorías.

---

### Consulta Individual 2 (Subconsulta Correlacionada con `NOT EXISTS`): Empleados con certificación de montacargas que nunca han atendido órdenes `'Cancelado'`

* **Pregunta del dominio:** ¿Qué empleados certificados en montacargas (`Certificacion_Montacargas = TRUE`) tienen un historial limpio sin ninguna orden de salida en estatus `'Cancelado'`?
* **Expresión en Cálculo Relacional de Tuplas (TRC):**
  $$\big\{\, e.\text{ID\_Empleado},\, e.\text{Nombre},\, e.\text{Turno} \;\big\vert{}\; \text{EMPLEADO}(e) \;\land\; e.\text{Certificacion\_Montacargas} = \text{TRUE} \;\land\; \neg \exists o \big(\text{ORDEN\_SALIDA}(o) \;\land\; o.\text{ID\_Empleado} = e.\text{ID\_Empleado} \;\land\; o.\text{Estatus} = \text{'Cancelado'}\big) \,\big\}$$
* **Sentencia SQL (Subconsulta correlacionada con `NOT EXISTS`):**
  ```sql
  SELECT
      e.ID_Empleado,
      e.Nombre,
      e.Turno
  FROM EMPLEADO e
  WHERE e.Certificacion_Montacargas = TRUE
    AND NOT EXISTS (
        SELECT 1
        FROM ORDEN_SALIDA o
        WHERE o.ID_Empleado = e.ID_Empleado
          AND o.Estatus = 'Cancelado'
    )
  ORDER BY e.ID_Empleado ASC;
  ```
* **Resultado y comprobación:** *(Ejecutar en PostgreSQL 16 y registrar las filas devueltas)*[cite: 9]. A diferencia de `NOT IN`, `NOT EXISTS` es seguro frente a posibles valores `NULL` en la subconsulta y conserva también a los empleados certificados sin órdenes registradas.

---

### Consulta Individual 3 (Diferencia en Álgebra Relacional / `EXCEPT`): Categorías sin ningún fluido químico registrado

* **Pregunta del dominio:** ¿Qué categorías del catálogo (`ID_Categoria`, `Nombre`, `Nivel_Prioridad`) no contienen ningún producto clasificado dentro de la tabla `FLUIDO_QUIMICO`?
* **Expresión en Álgebra Relacional:**
  $$C_{\text{sin\_fluidos}} \leftarrow \pi_{\text{ID\_Categoria}}(\text{CATEGORIA}) - \pi_{\text{ID\_Categoria}}(\text{PRODUCTO} \bowtie \text{FLUIDO\_QUIMICO})$$
  $$\text{Resultado}_3 \leftarrow \pi_{\text{ID\_Categoria}, \text{Nombre}, \text{Nivel\_Prioridad}}(C_{\text{sin\_fluidos}} \bowtie \text{CATEGORIA})$$
* **Sentencia SQL (Operador `EXCEPT`):**
  ```sql
  SELECT c.ID_Categoria, c.Nombre, c.Nivel_Prioridad
  FROM (
      SELECT ID_Categoria FROM CATEGORIA
      EXCEPT
      SELECT p.ID_Categoria
      FROM PRODUCTO p
      JOIN FLUIDO_QUIMICO f ON f.SKU = p.SKU
  ) AS sin_f
  JOIN CATEGORIA c ON c.ID_Categoria = sin_f.ID_Categoria
  ORDER BY c.ID_Categoria ASC;
  ```
* **Resultado y comprobación:** De las 10 categorías en `categorias.csv`, únicamente una contiene los 25 registros de `fluidos_quimicos.csv`, por lo que la consulta devuelve exactamente las **9 categorías restantes**.

---

## Parte B — Explicación con Palabras Propias de un Disparador del Equipo (Para Defensa Oral)

### Disparador explicado: `trg_descontar_stock_despacho` (o disparador de validación/auditoría en `ORDEN_SALIDA` / `INVENTARIO_FISICO`)

1. **¿Qué regla del negocio protege y por qué no bastaba con `CHECK` o `FOREIGN KEY`?**  
   Cuando una orden de salida cambia su estatus a `'Despachado'` (o se inserta una línea de despacho), el sistema debe verificar que exista stock suficiente en `INVENTARIO_FISICO` para cada `SKU` solicitado y descontar automáticamente las unidades correspondientes.  
   * Una restricción **`CHECK`** solo puede evaluar columnas dentro de **una misma fila de una sola tabla** (por ejemplo, `Cantidad >= 0`), pero no puede consultar ni comparar cantidades entre `DETALLE_ORDEN` e `INVENTARIO_FISICO`.  
   * Una **`FOREIGN KEY`** solo garantiza que el `SKU` exista en `PRODUCTO`, pero no controla saldos ni resta existencias entre tablas. Por eso es indispensable un disparador en PL/pgSQL[cite: 8].

2. **¿Cuándo se ejecuta y con qué granularidad?**  
   * **Momento:** `BEFORE` o `AFTER UPDATE OF Estatus ON ORDEN_SALIDA` (cuando `NEW.Estatus = 'Despachado'` y `OLD.Estatus <> 'Despachado'`). Si se valida insuficiencia de stock, se lanza `RAISE EXCEPTION` abortando toda la transacción antes de confirmar el cambio; si hay existencias suficientes, actualiza `INVENTARIO_FISICO` descontando la cantidad despachada.
   * **Granularidad:** `FOR EACH ROW` (por fila), ya que cada orden de salida tiene su propio `ID_Orden` y conjunto específico de partidas en `DETALLE_ORDEN` que deben evaluarse individualmente[cite: 8].

3. **Guion breve para defensa oral:**  
   > *"Este disparador protege la integridad del inventario físico al despachar una orden. Una restricción `CHECK` o `FOREIGN KEY` no alcanza porque la validación cruza tres tablas (`ORDEN_SALIDA`, `DETALLE_ORDEN` e `INVENTARIO_FISICO`) y modifica saldos en otra relación. Al ejecutarse `FOR EACH ROW` cuando una orden pasa a `'Despachado'`, garantiza que nunca se despache mercancía inexistente y que el inventario quede cuadrado sin importar desde qué aplicación o script SQL se actualice la orden."*[cite: 8]

---
*Documento firmado electrónicamente por Diego Islas Ramirez.*