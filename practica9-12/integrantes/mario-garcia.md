# Prácticas 9–12 — Trabajo Individual por Integrante

**Integrante:** Mario Garcia Castillo  
**Boleta:** 2025630545  
**Carrera:** Ingeniería en Sistemas Computacionales (Grupo 3CV2)  
**Unidad de Aprendizaje:** Bases de Datos — Escuela Superior de Cómputo (ESCOM - IPN)  
**Proyecto:** Almacén y Centro de Distribución Automotriz **"El Pistón"** (PostgreSQL 16)  
**Firma del Alumno:** *Mario Garcia Castillo*

---

## Parte A — 3 Consultas Propias (con Subconsultas Correlacionadas, Expresión Formal y SQL)

### Consulta Individual 1 (Subconsulta Correlacionada con `EXISTS` y `AVG`): Productos con alguna línea de pedido por encima de su propio promedio histórico

* **Pregunta del dominio:** ¿Qué productos (`SKU`, `Nombre`, `Peso_Kg`) tienen al menos una línea en `DETALLE_ORDEN` cuya `Cantidad_Pedida` es estrictamente mayor que el promedio de `Cantidad_Pedida` de ese mismo `SKU` en todas las órdenes?
* **Expresión en Cálculo Relacional de Tuplas (TRC):**
  $$\big\{\, p.\text{SKU},\, p.\text{Nombre},\, p.\text{Peso\_Kg} \;\big\vert{}\; \text{PRODUCTO}(p) \;\land\; \exists d \big(\text{DETALLE\_ORDEN}(d) \;\land\; d.\text{SKU} = p.\text{SKU} \;\land\; d.\text{Cantidad\_Pedida} > \text{AVG}\big(\{\, d_2.\text{Cantidad\_Pedida} \mid \text{DETALLE\_ORDEN}(d_2) \;\land\; d_2.\text{SKU} = p.\text{SKU} \,\}\big)\big) \,\big\}$$
* **Sentencia SQL (PostgreSQL 16):**
  ```sql
  SELECT
      p.SKU,
      p.Nombre,
      p.Peso_Kg
  FROM PRODUCTO p
  WHERE EXISTS (
      SELECT 1
      FROM DETALLE_ORDEN d
      WHERE d.SKU = p.SKU
        AND d.Cantidad_Pedida > (
            SELECT AVG(d2.Cantidad_Pedida)
            FROM DETALLE_ORDEN d2
            WHERE d2.SKU = p.SKU
        )
  )
  ORDER BY p.SKU ASC;
  ```
* **Resultado exacto y verificación:** Verificado contra `practica4/datos/productos.csv` (250 filas) y `practica4/datos/detalle_ordenes.csv`: devuelve exactamente **172 filas**.
  * Primeros 5 registros: `REP-ACC-0010` (*Tapete de Uso Rudo Termoformado Spec-10*, `14.85`), `REP-ACC-0020` (*Kit de Focos LED H4 Ultra Brillantes Spec-20*, `0.85`), `REP-ACC-0030` (*Cubrepolvo de Dirección de Caucho Spec-30*, `15.35`), `REP-ACC-0040` (*Bocina de Aire Tipo Claxon Spec-40*, `1.35`), `REP-ACC-0050` (*Compresor de Aire Portátil 12V Spec-50*, `15.85`).
  * Últimos 5 registros: `REP-TRA-0145` (*Retén de Flecha Salida Spec-145*, `11.1`), `REP-TRA-0155` (*Spec-155*, `25.6`), `REP-TRA-0215` (*Retén de Flecha Salida Spec-215*, `27.1`), `REP-TRA-0235` (*Spec-235*, `27.6`), `REP-TRA-0245` (*Kit de Embrague Reforzado Spec-245*, `13.6`).

---

### Consulta Individual 2 (Subconsulta Correlacionada Universal con doble `NOT EXISTS`): Categorías con cobertura total en inventario físico

* **Pregunta del dominio:** ¿Qué categorías (`ID_Categoria`, `Nombre`) cumplen que **todos** sus productos registrados en el catálogo tienen al menos un lote en `INVENTARIO_FISICO`?
* **Expresión en Cálculo Relacional de Tuplas (TRC):**
  $$\big\{\, c.\text{ID\_Categoria},\, c.\text{Nombre} \;\big\vert{}\; \text{CATEGORIA}(c) \;\land\; \neg \exists p \big(\text{PRODUCTO}(p) \;\land\; p.\text{ID\_Categoria} = c.\text{ID\_Categoria} \;\land\; \neg \exists i \big(\text{INVENTARIO\_FISICO}(i) \;\land\; i.\text{SKU} = p.\text{SKU}\big)\big) \,\big\}$$
* **Sentencia SQL (PostgreSQL 16 — Doble `NOT EXISTS`):**
  ```sql
  SELECT
      c.ID_Categoria,
      c.Nombre
  FROM CATEGORIA c
  WHERE NOT EXISTS (
      SELECT 1
      FROM PRODUCTO p
      WHERE p.ID_Categoria = c.ID_Categoria
        AND NOT EXISTS (
            SELECT 1
            FROM INVENTARIO_FISICO i
            WHERE i.SKU = p.SKU
        )
  )
  ORDER BY c.ID_Categoria ASC;
  ```
* **Resultado exacto y verificación:** Verificado contra `practica4/datos/categorias.csv` (10 filas), `practica4/datos/productos.csv` (250 SKUs) e `practica4/datos/inventario_fisico.csv` (300 lotes que cubren los 250 SKUs distintos): al no existir ningún producto huérfano de inventario, la consulta universal devuelve exactamente **10 filas** (las 10 categorías de la `1` a la `10`, cada una con 25 productos cubiertos):
  1. `1` — *Sistemas de Frenos*
  2. `2` — *Motor y Distribución*
  3. `3` — *Suspensión y Dirección*
  4. `4` — *Sistema Eléctrico y Encendido*
  5. `5` — *Transmisión y Embrague*
  6. `6` — *Lubricantes y Químicos*
  7. `7` — *Sistema de Enfriamiento*
  8. `8` — *Escape y Control de Emisiones*
  9. `9` — *Carrocería y Cerrajería*
  10. `10` — *Accesorios e Iluminación*

---

### Consulta Individual 3 (Álgebra Relacional $\bowtie$, $\sigma$, $\pi$ y SQL): Piezas sólidas frágiles en órdenes `'En picking'` con stock en `'ZONA-A'`

* **Pregunta del dominio:** ¿Qué productos de `PIEZA_SOLIDA` con `Fragil = TRUE` han sido solicitados en órdenes con estatus `'En picking'` y tienen stock disponible (`Cantidad > 0`) en `'ZONA-A'`, mostrando `SKU`, `Nombre`, `Material_Fabricacion` y `Cantidad` en bahía?
* **Expresión en Álgebra Relacional:**
  $$P_{\text{frágil}} \leftarrow \sigma_{\text{Fragil}=\text{TRUE}}(\text{PIEZA\_SOLIDA})$$
  $$O_{\text{picking}} \leftarrow \sigma_{\text{Estatus}=\text{'En picking'}}(\text{ORDEN\_SALIDA}) \bowtie \text{DETALLE\_ORDEN}$$
  $$I_{\text{zonaA}} \leftarrow \sigma_{\text{Zona}=\text{'ZONA-A'} \land \text{Cantidad}>0}(\text{INVENTARIO\_FISICO} \bowtie \text{UBICACION})$$
  $$\text{Resultado}_3 \leftarrow \pi_{\text{SKU}, \text{Nombre}, \text{Material\_Fabricacion}, \text{Cantidad}}\big(\text{PRODUCTO} \bowtie P_{\text{frágil}} \bowtie \pi_{\text{SKU}}(O_{\text{picking}}) \bowtie I_{\text{zonaA}}\big)$$
* **Sentencia SQL (PostgreSQL 16):**
  ```sql
  SELECT DISTINCT
      p.SKU,
      p.Nombre,
      ps.Material_Fabricacion,
      i.Cantidad AS cantidad_en_bahia
  FROM PRODUCTO p
  INNER JOIN PIEZA_SOLIDA ps ON ps.SKU = p.SKU
  INNER JOIN DETALLE_ORDEN d ON d.SKU = p.SKU
  INNER JOIN ORDEN_SALIDA o ON o.ID_Orden = d.ID_Orden
  INNER JOIN INVENTARIO_FISICO i ON i.SKU = p.SKU
  INNER JOIN UBICACION u ON u.ID_Ubicacion = i.ID_Ubicacion
  WHERE ps.Fragil = TRUE
    AND o.Estatus = 'En picking'
    AND u.Zona = 'ZONA-A'
    AND i.Cantidad > 0
  ORDER BY p.SKU ASC, i.Cantidad DESC;
  ```
* **Resultado exacto y verificación:** Verificado contra `productos.csv`, `piezas_solidas.csv`, `detalle_ordenes.csv`, `ordenes_salida.csv`, `inventario_fisico.csv` y `ubicaciones.csv`: devuelve exactamente **2 filas**:

| `SKU` | `Nombre` | `Material_Fabricacion` | `cantidad_en_bahia` |
| :--- | :--- | :--- | :---: |
| `REP-MOT-0012` | Árbol de Levas Deportivo Spec-12 | Cobre electrolítico | `5` |
| `REP-MOT-0192` | Junta de Culata Multilámina Spec-192 | Polímero ABS de alto impacto | `4` |

---

## Parte B — Explicación con Palabras Propias de un Disparador del Equipo (Para Defensa Oral)

### Disparador explicado: `trg_validar_stock_detalle_orden` (Ejercicio 4.2 — `BEFORE INSERT OR UPDATE` sobre `DETALLE_ORDEN`)

1. **¿Qué regla del negocio protege y por qué no bastaba con `CHECK`, `UNIQUE` o `FOREIGN KEY`?**  
   Protege la integridad de las órdenes de salida frente a la disponibilidad real del almacén: impide registrar o modificar una partida en `DETALLE_ORDEN` cuando la `Cantidad_Pedida` supera el stock total disponible de ese `SKU` en `INVENTARIO_FISICO` (y valida que la cantidad pedida sea mayor a cero), evitando sobreventa o compromisos de surtido imposibles de cumplir.
   * Una restricción **`CHECK`** únicamente puede inspeccionar columnas dentro de **una sola fila de la misma tabla** (`DETALLE_ORDEN`), por lo que es incapaz de consultar o sumar existencias en `INVENTARIO_FISICO`.
   * Una **`UNIQUE`** solo evita duplicados de clave o combinaciones de columnas, y una **`FOREIGN KEY`** únicamente garantiza que el `SKU` exista en `PRODUCTO` y el `ID_Orden` en `ORDEN_SALIDA`, sin comparar saldos ni cantidades agregadas entre tablas.

2. **¿Cuándo se ejecuta y con qué granularidad?**  
   * **Momento (`BEFORE INSERT OR UPDATE`):** Se dispara *antes* de que PostgreSQL persista la inserción o actualización en `DETALLE_ORDEN`. Si la suma de existencias disponibles para `NEW.SKU` es menor que `NEW.Cantidad_Pedida`, la función asociada lanza `RAISE EXCEPTION` y aborta la operación limpiamente sin dejar filas inválidas.
   * **Granularidad (`FOR EACH ROW`):** Se ejecuta una vez por cada fila afectada, ya que cada línea del detalle (`ID_Orden`, `Numero_Linea`) especifica un `SKU` y una `Cantidad_Pedida` propios que deben validarse individualmente contra el inventario.

3. **Guion breve para defensa oral (30 segundos):**  
   > *"El disparador `trg_validar_stock_detalle_orden` protege la regla de negocio que impide comprometer mercancía inexistente en una orden de salida. No se puede resolver con `CHECK`, `UNIQUE` ni `FOREIGN KEY` porque validar el stock exige consultar y sumar las existencias de `INVENTARIO_FISICO`, es decir, cruzar otra tabla con una agregación. Al ejecutarse `BEFORE INSERT OR UPDATE` y `FOR EACH ROW` sobre `DETALLE_ORDEN`, verifica cada partida antes de guardarla y, si la cantidad pedida rebasa el stock disponible, lanza una excepción que aborta la transacción."*

---
*Documento firmado electrónicamente por Mario Garcia Castillo.*
