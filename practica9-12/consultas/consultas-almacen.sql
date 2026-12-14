-- 3.4.1 Acumulado histórico por constructora y ranking anual de presupuesto total
-- Adaptado a warehouse.fact_obra_mensual, warehouse.dim_tiempo y warehouse.dim_constructora
SELECT
  dt.anio AS anio_ejercicio,
  COALESCE(dc.nombre_constructora, 'Sin constructora') AS constructora,
  COUNT(DISTINCT fom.obra_key) AS total_obras,
  SUM(fom.presupuesto_total) AS monto_anual,
  SUM(SUM(fom.presupuesto_total)) OVER (
    PARTITION BY COALESCE(dc.nombre_constructora, 'Sin constructora')
    ORDER BY dt.anio
  ) AS acumulado_constructora,
  RANK() OVER (
    PARTITION BY dt.anio
    ORDER BY SUM(fom.presupuesto_total) DESC
  ) AS ranking_anual
FROM warehouse.fact_obra_mensual fom
JOIN warehouse.dim_tiempo dt
  ON fom.tiempo_key = dt.tiempo_key
JOIN warehouse.dim_obra do_dim
  ON fom.obra_key = do_dim.obra_key
LEFT JOIN warehouse.dim_constructora dc
  ON do_dim.constructora_key = dc.constructora_key
WHERE do_dim.es_actual = true
GROUP BY
  dt.anio,
  COALESCE(dc.nombre_constructora, 'Sin constructora')
ORDER BY
  anio_ejercicio,
  ranking_anual;

-- 3.4.2 Participación porcentual del costo acumulado por etapa dentro de cada comunidad/región
-- Adaptado a warehouse.fact_obra_mensual, warehouse.dim_obra y warehouse.dim_region
SELECT
  COALESCE(dr.comunidad, 'Sin comunidad') AS comunidad,
  COALESCE(do_dim.etapa_nombre, 'Sin etapa') AS etapa_obra,
  SUM(fom.costo_acumulado) AS ejercido_etapa,
  ROUND(
    100.0 * SUM(fom.costo_acumulado) / NULLIF(
      SUM(SUM(fom.costo_acumulado)) OVER (
        PARTITION BY COALESCE(dr.comunidad, 'Sin comunidad')
      ),
      0
    ),
    2
  ) AS porcentaje_en_comunidad
FROM warehouse.fact_obra_mensual fom
JOIN warehouse.dim_obra do_dim
  ON fom.obra_key = do_dim.obra_key
LEFT JOIN warehouse.dim_region dr
  ON do_dim.region_key = dr.region_key
WHERE do_dim.es_actual = true
GROUP BY
  COALESCE(dr.comunidad, 'Sin comunidad'),
  COALESCE(do_dim.etapa_nombre, 'Sin etapa')
ORDER BY
  comunidad,
  ejercido_etapa DESC;

-- 3.4.3 Variación interanual del saldo presupuestario por etapa de obra
-- Adaptado a warehouse.fact_obra_mensual, warehouse.dim_obra y warehouse.dim_tiempo
SELECT
  COALESCE(do_dim.etapa_nombre, 'Sin etapa') AS etapa_obra,
  dt.anio AS anio_ejercicio,
  SUM(fom.presupuesto_total) AS presupuesto_total_anual,
  SUM(fom.saldo_presupuesto) AS saldo_presupuesto_anual,
  SUM(fom.saldo_presupuesto) - LAG(SUM(fom.saldo_presupuesto)) OVER (
    PARTITION BY COALESCE(do_dim.etapa_nombre, 'Sin etapa')
    ORDER BY dt.anio
  ) AS variacion_vs_anio_previo
FROM warehouse.fact_obra_mensual fom
JOIN warehouse.dim_obra do_dim
  ON fom.obra_key = do_dim.obra_key
JOIN warehouse.dim_tiempo dt
  ON fom.tiempo_key = dt.tiempo_key
WHERE do_dim.es_actual = true
GROUP BY
  COALESCE(do_dim.etapa_nombre, 'Sin etapa'),
  dt.anio
ORDER BY
  etapa_obra,
  anio_ejercicio;