# Ejercicio 3.3 — Rendimiento e Índices (`EXPLAIN ANALYZE`)

## 1. Carga de 100,000 registros
```sql
INSERT INTO inventario_fisico (sku, id_ubicacion, cantidad, fecha_ingreso)
SELECT
  'SKU-' || LPAD(((g % 500) + 1)::text, 4, '0'),
  ((g % 200) + 1),
  ((g % 40) + 1),
  CURRENT_DATE - ((g % 730) || ' days')::interval
FROM generate_series(1, 100000) AS g;