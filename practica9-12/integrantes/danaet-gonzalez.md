# Prácticas 9–12 — Trabajo Individual por Integrante

* **Integrante:** González Martínez Danaet Montserrath
* **Boleta:** 2025630554
* **Carrera:** Ingeniería en Sistemas Computacionales (Grupo 3CV2)
* **Unidad de Aprendizaje:** Bases de Datos — Escuela Superior de Cómputo (ESCOM - IPN)
* **Proyecto:** Almacén y Centro de Distribución Automotriz "El Pistón" (PostgreSQL 16)
* **Firma de la Alumna:** González Martínez Danaet Montserrath

---

## Parte A — 3 Consultas Propias (con Subconsulta Correlacionada, Expresión Formal y SQL)

### Consulta Individual 1 (Subconsulta Correlacionada con `EXISTS`): Ubicaciones con existencia activa de piezas frágiles

* **Pregunta del dominio:** ¿Qué coordenadas físicas (`ID_Ubicacion`, `Zona` y `Tipo_Almacenaje`) almacenan actualmente al menos una unidad (`Cantidad > 0`) de un producto clasificado como pieza sólida frágil (`Es_Fragil = TRUE`)?
* **Expresión en Cálculo Relacional de Tuplas (TRC):**

$$
\{ u.\text{ID\_Ubicacion}, u.\text{Zona}, u.\text{Tipo\_Almacenaje} \mid \text{UBICACION}(u) \land \exists i \exists ps (\text{INVENTARIO\_FISICO}(i) \land \text{PIEZA\_SOLIDA}(ps) \land i.\text{ID\_Ubicacion} = u.\text{ID\_Ubicacion} \land ps.\text{SKU} = i.\text{SKU} \land ps.\text{Es\_Fragil} = \text{TRUE} \land i.\text{Cantidad} > 0) \}
$$

* **Sentencia SQL (Subconsulta correlacionada con `EXISTS`):**

```sql
SELECT
    u.ID_Ubicacion,
    u.Zona,
    u.Tipo_Almacenaje
FROM UBICACION u
WHERE EXISTS (
    SELECT 1
    FROM INVENTARIO_FISICO i
    JOIN PIEZA_SOLIDA ps ON ps.SKU = i.SKU
    WHERE i.ID_Ubicacion = u.ID_Ubicacion
      AND ps.Es_Fragil = TRUE
      AND i.Cantidad > 0
)
ORDER BY u.Zona ASC, u.ID_Ubicacion ASC;
```

* **Resultado y comprobación:** (Ejecutar en PostgreSQL 16 y registrar el conteo de filas). La subconsulta interna evalúa por cada coordenada `u.ID_Ubicacion` si existe al menos un registro en `INVENTARIO_FISICO` con existencias positivas cuyo `SKU` aparezca en `PIEZA_SOLIDA` con `Es_Fragil = TRUE`, evitando filas duplicadas cuando una misma ubicación resguarda varios artículos frágiles.

---

### Consulta Individual 2 (Subconsulta Correlacionada con `NOT EXISTS` — Cuantificación Universal): Ubicaciones que resguardan todas las piezas frágiles del catálogo

* **Pregunta del dominio:** ¿Qué ubicaciones físicas (`ID_Ubicacion`, `Zona`) mantienen existencia positiva (`Cantidad > 0`) de **todos** los productos catalogados como frágiles (`Es_Fragil = TRUE`)?
* **Expresión en Cálculo Relacional de Tuplas (TRC):**

$$
\{ u.\text{ID\_Ubicacion}, u.\text{Zona} \mid \text{UBICACION}(u) \land \neg \exists ps (\text{PIEZA\_SOLIDA}(ps) \land ps.\text{Es\_Fragil} = \text{TRUE} \land \neg \exists i (\text{INVENTARIO\_FISICO}(i) \land i.\text{ID\_Ubicacion} = u.\text{ID\_Ubicacion} \land i.\text{SKU} = ps.\text{SKU} \land i.\text{Cantidad} > 0)) \}
$$

* **Sentencia SQL (Doble negación con `NOT EXISTS`):**

```sql
SELECT
    u.ID_Ubicacion,
    u.Zona
FROM UBICACION u
WHERE NOT EXISTS (
    SELECT 1
    FROM PIEZA_SOLIDA ps
    WHERE ps.Es_Fragil = TRUE
      AND NOT EXISTS (
          SELECT 1
          FROM INVENTARIO_FISICO i
          WHERE i.ID_Ubicacion = u.ID_Ubicacion
            AND i.SKU = ps.SKU
            AND i.Cantidad > 0
      )
)
ORDER BY u.ID_Ubicacion ASC;
```

* **Resultado y comprobación:** (Ejecutar en PostgreSQL 16 y registrar el resultado; si ninguna ubicación concentra simultáneamente el 100 % de las piezas frágiles, devuelve 0 filas, lo cual se comprueba comparando el conteo de `SKU` frágiles distintos por ubicación contra el total en `PIEZA_SOLIDA WHERE Es_Fragil = TRUE`).

---

### Consulta Individual 3 (Subconsulta Correlacionada con `SUM` vs. Capacidad Máxima): Ubicaciones cuya carga física supera el 80 % de su capacidad máxima

* **Pregunta del dominio:** ¿Qué ubicaciones (`ID_Ubicacion`, `Zona`, `Capacidad_Max_Kg`) soportan actualmente un peso acumulado superior al 80 % de su `Capacidad_Max_Kg` considerando las unidades almacenadas en `INVENTARIO_FISICO` y el `Peso_Kg` de cada producto?
* **Expresión en Álgebra Relacional:**

$$
\text{Carga} \leftarrow \gamma_{\text{ID\_Ubicacion}, \text{SUM}(\text{Cantidad} \times \text{Peso\_Kg}) \rightarrow \text{Peso\_Total}}(\text{INVENTARIO\_FISICO} \bowtie \text{PRODUCTO})
$$

$$
\text{Resultado}_3 \leftarrow \pi_{\text{ID\_Ubicacion}, \text{Zona}, \text{Capacidad\_Max\_Kg}}\big(\sigma_{\text{Peso\_Total} > 0.80 \times \text{Capacidad\_Max\_Kg}}(\text{UBICACION} \bowtie \text{Carga})\big)
$$

* **Sentencia SQL (Subconsulta correlacionada en `WHERE`):**

```sql
SELECT
    u.ID_Ubicacion,
    u.Zona,
    u.Capacidad_Max_Kg
FROM UBICACION u
WHERE (
    SELECT COALESCE(SUM(i.Cantidad * p.Peso_Kg), 0)
    FROM INVENTARIO_FISICO i
    JOIN PRODUCTO p ON p.SKU = i.SKU
    WHERE i.ID_Ubicacion = u.ID_Ubicacion
) > (u.Capacidad_Max_Kg * 0.80)
ORDER BY u.Zona ASC, u.ID_Ubicacion ASC;
```

* **Resultado y comprobación:** (Ejecutar en PostgreSQL 16 y verificar manualmente multiplicando `Cantidad * Peso_Kg` para cada ubicación devuelta). El uso de `COALESCE(..., 0)` garantiza que las ubicaciones vacías evalúen `0` en lugar de `NULL`.

---

## Parte B — Explicación con Palabras Propias de un Disparador del Equipo (Para Defensa Oral)

**Disparador explicado:** `trg_validar_capacidad_ubicacion` (o disparador de validación de capacidad máxima en `INVENTARIO_FISICO`)

1. **¿Qué regla del negocio protege y por qué no bastaba con `CHECK` o `FOREIGN KEY`?**
   Cada coordenada en `UBICACION` tiene un límite estructural definido en `Capacidad_Max_Kg`. Al registrar una entrada de mercancía o incrementar existencias en `INVENTARIO_FISICO`, la suma del peso de todos los productos almacenados en esa misma ubicación (`SUM(Cantidad * Peso_Kg)`) no puede rebasar `Capacidad_Max_Kg`.
   * Una restricción `CHECK` solo valida valores dentro de la misma fila insertada o actualizada (por ejemplo, `Cantidad > 0`), pero no puede sumar filas existentes de `INVENTARIO_FISICO` ni consultar `Peso_Kg` en `PRODUCTO` y `Capacidad_Max_Kg` en `UBICACION`.
   * Una `FOREIGN KEY` únicamente asegura que el `SKU` y el `ID_Ubicacion` existan en sus tablas padre, pero desconoce pesos y límites estructurales. Por ello se requiere un disparador en PL/pgSQL.

2. **¿Cuándo se ejecuta y con qué granularidad?**
   * **Momento:** `BEFORE INSERT OR UPDATE OF Cantidad, ID_Ubicacion, SKU ON INVENTARIO_FISICO`. Antes de escribir el cambio en disco, calcula el peso acumulado actual de la ubicación destino más el peso de las nuevas unidades (`NEW.Cantidad * Peso_Kg`); si excede `Capacidad_Max_Kg`, lanza `RAISE EXCEPTION` y cancela la operación.
   * **Granularidad:** `FOR EACH ROW` (por fila), porque cada movimiento de inventario afecta a un par específico `(SKU, ID_Ubicacion)` y debe evaluarse contra la capacidad disponible de esa coordenada en particular.

3. **Guion breve para defensa oral:**
   > "Este disparador evita el sobrepeso estructural en los racks del almacén. Una restricción declarativa como `CHECK` o `FOREIGN KEY` no basta porque la regla exige sumar el peso de todas las partidas de una misma coordenada cruzando tres tablas (`INVENTARIO_FISICO`, `PRODUCTO` y `UBICACION`). Al dispararse `BEFORE INSERT OR UPDATE` con granularidad `FOR EACH ROW`, bloquea cualquier entrada que supere `Capacidad_Max_Kg` sin importar si el movimiento viene de la interfaz web o de una inserción directa en SQL."

Documento firmado electrónicamente por González Martínez Danaet Montserrath.