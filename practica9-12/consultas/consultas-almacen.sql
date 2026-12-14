-- ============================================================================
-- 3.4.1 Acumulado histórico por dependencia/etapa y ranking anual de inversión
-- Adaptado a: warehouse.fact_obra_mensual + dim_tiempo + dim_obra
-- Nota: Si en tu dim_obra existe una columna de dependencia/rubro (p. ej.
-- dependencia_ejecutora o rubro_obra), cámbiala por do_dim.etapa_nombre.
-- ============================================================================
SELECT
  dt.anio AS anio_ejercicio,
  do_dim.etapa_nombre AS dependencia_o_etapa,
  COUNT(DISTINCT fom.obra_key) AS total_obras,
  SUM(fom.presupuesto_total) AS monto_asignado,
  SUM(SUM(fom.presupuesto_total)) OVER (
    PARTITION BY do_dim.etapa_nombre
    ORDER BY dt.anio
  ) AS acumulado_grupo,
  RANK() OVER (
    PARTITION BY dt.anio
    ORDER BY SUM(fom.presupuesto_total) DESC
  ) AS ranking_anual
FROM warehouse.fact_obra_mensual fom
JOIN warehouse.dim_tiempo dt
  ON fom.tiempo_key = dt.tiempo_key
JOIN warehouse.dim_obra do_dim
  ON fom.obra_key = do_dim.obra_key
WHERE do_dim.es_actual = true
GROUP BY dt.anio, do_dim.etapa_nombre
ORDER BY dt.anio, ranking_anual;

-- ============================================================================
-- 3.4.2 Participación porcentual del monto ejercido por etapa/tipo dentro de región
-- Adaptado a: warehouse.fact_obra_mensual + dim_obra + dim_region
-- Nota: Ajusta dr.comunidad / dr.colonia según cómo nombres el municipio/zona
-- en warehouse.dim_region.
-- ============================================================================
SELECT
  COALESCE(dr.comunidad, dr.colonia, 'Sin región') AS zona_region,
  do_dim.etapa_nombre AS tipo_o_etapa_obra,
  SUM(fom.costo_acumulado) AS ejercido_tipo,
  ROUND(
    100.0 * SUM(fom.costo_acumulado) / NULLIF(
      SUM(SUM(fom.costo_acumulado)) OVER (
        PARTITION BY COALESCE(dr.comunidad, dr.colonia, 'Sin región')
      ),
      0
    ),
    2
  ) AS porcentaje_en_region
FROM warehouse.fact_obra_mensual fom
JOIN warehouse.dim_obra do_dim
  ON fom.obra_key = do_dim.obra_key
LEFT JOIN warehouse.dim_region dr
  ON do_dim.region_key = dr.region_key
WHERE do_dim.es_actual = true
GROUP BY COALESCE(dr.comunidad, dr.colonia, 'Sin región'), do_dim.etapa_nombre
ORDER BY zona_region, ejercido_tipo DESC;

-- ============================================================================
-- 3.4.3 Variación interanual del presupuesto y costo acumulado por etapa/rubro
-- Adaptado a: warehouse.fact_obra_mensual + dim_tiempo + dim_obra
-- ============================================================================
SELECT
  do_dim.etapa_nombre AS rubro_o_etapa,
  dt.anio AS anio_ejercicio,
  SUM(fom.presupuesto_total) AS monto_presupuestado_total,
  SUM(fom.costo_acumulado) AS monto_acumulado_total,
  SUM(fom.costo_acumulado) - LAG(SUM(fom.costo_acumulado)) OVER (
    PARTITION BY do_dim.etapa_nombre
    ORDER BY dt.anio
  ) AS variacion_vs_anio_previo
FROM warehouse.fact_obra_mensual fom
JOIN warehouse.dim_tiempo dt
  ON fom.tiempo_key = dt.tiempo_key
JOIN warehouse.dim_obra do_dim
  ON fom.obra_key = do_dim.obra_key
WHERE do_dim.es_actual = true
GROUP BY do_dim.etapa_nombre, dt.anio
ORDER BY rubro_o_etapa, dt.anio;