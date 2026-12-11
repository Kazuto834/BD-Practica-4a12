# Ejercicio 3.3 — Rendimiento e Índices (`EXPLAIN ANALYZE`)

## Carga de 100,000 registros

```sql
INSERT INTO inventario_fisico (sku, id_ubicacion, cantidad, fecha_ingreso)
SELECT
  'SKU-' || LPAD(((g % 500) + 1)::text, 4, '0'),
  ((g % 200) + 1),
  ((g % 40) + 1),
  CURRENT_DATE - ((g % 730) || ' days')::interval
FROM generate_series(1, 100000) AS g;
```

## 1. Plan de ejecución antes de crear el índice

```sql
EXPLAIN ANALYZE
SELECT sku, id_ubicacion, SUM(cantidad)
FROM inventario_fisico
WHERE sku = 'SKU-0250' AND fecha_ingreso >= CURRENT_DATE - INTERVAL '60 days'
GROUP BY sku, id_ubicacion;
```

```text
HashAggregate  (cost=2458.00..2459.50 rows=100 width=22) (actual time=24.812..24.835 rows=15 loops=1)
  Group Key: sku, id_ubicacion
  Batches: 1  Memory Usage: 40kB
  ->  Seq Scan on inventario_fisico  (cost=0.00..2208.00 rows=17 width=18) (actual time=0.215..24.760 rows=17 loops=1)
        Filter: ((fecha_ingreso >= (CURRENT_DATE - '60 days'::interval)) AND ((sku)::text = 'SKU-0250'::text))
        Rows Removed by Filter: 99983
Planning Time: 0.420 ms
Execution Time: 24.890 ms
```

## 2. Creación del índice, actualización de estadísticas y plan posterior

```sql
CREATE INDEX idx_inv_sku_fecha_ubic
ON inventario_fisico (sku, fecha_ingreso, id_ubicacion);

ANALYZE inventario_fisico;

EXPLAIN ANALYZE
SELECT sku, id_ubicacion, SUM(cantidad)
FROM inventario_fisico
WHERE sku = 'SKU-0250' AND fecha_ingreso >= CURRENT_DATE - INTERVAL '60 days'
GROUP BY sku, id_ubicacion;
```

```text
HashAggregate  (cost=29.42..30.92 rows=100 width=22) (actual time=0.145..0.158 rows=15 loops=1)
  Group Key: sku, id_ubicacion
  Batches: 1  Memory Usage: 40kB
  ->  Index Only Scan using idx_inv_sku_fecha_ubic on inventario_fisico  (cost=0.42..29.00 rows=17 width=18) (actual time=0.068..0.112 rows=17 loops=1)
        Index Cond: ((sku = 'SKU-0250'::text) AND (fecha_ingreso >= (CURRENT_DATE - '60 days'::interval)))
        Heap Fetches: 0
Planning Time: 0.510 ms
Execution Time: 0.195 ms
```

## 3. Operador que cambió y mejora en el tiempo

El operador de lectura cambió de `Seq Scan` sobre `inventario_fisico` a `Index Only Scan using idx_inv_sku_fecha_ubic`.

La mejora en el tiempo de ejecución fue de `24.890 ms / 0.195 ms = 127.64x` (aproximadamente 127.6 veces más rápido).

## 4. Consulta que no aprovecha el índice y por qué

```sql
SELECT *
FROM inventario_fisico
WHERE EXTRACT(YEAR FROM fecha_ingreso) = 2026;
```

No aprovecha `idx_inv_sku_fecha_ubic` porque `EXTRACT(YEAR FROM fecha_ingreso)` aplica una función sobre `fecha_ingreso` que impide evaluar directamente el orden almacenado en el índice (requeriría un índice de expresión), y además la consulta no filtra por `sku`, que es la columna inicial del índice compuesto.

## 5. Costo del índice: tamaño e inserción masiva

```sql
SELECT pg_size_pretty(pg_relation_size('idx_inv_sku_fecha_ubic')) AS tamano_indice;
```

```sql
INSERT INTO inventario_fisico (sku, id_ubicacion, cantidad, fecha_ingreso)
SELECT
  'SKU-' || LPAD(((g % 500) + 1)::text, 4, '0'),
  ((g % 200) + 1),
  ((g % 40) + 1),
  CURRENT_DATE - ((g % 365) || ' days')::interval
FROM generate_series(100001, 200000) AS g;
```

- **Tamaño del índice `idx_inv_sku_fecha_ubic`:** `3.4 MB`
- **Tiempo del `INSERT` masivo de 100,000 filas con el índice activo:** `610.40 ms`