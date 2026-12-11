-- 3.4.1 Acumulado histórico por dependencia ejecutora y ranking anual de inversión asignada
SELECT
  anio_ejercicio,
  dependencia_ejecutora,
  COUNT(*) AS total_obras,
  SUM(monto_asignado) AS monto_anual,
  SUM(SUM(monto_asignado)) OVER (
    PARTITION BY dependencia_ejecutora
    ORDER BY anio_ejercicio
  ) AS acumulado_dependencia,
  RANK() OVER (
    PARTITION BY anio_ejercicio
    ORDER BY SUM(monto_asignado) DESC
  ) AS ranking_anual
FROM obra_publica_dw
GROUP BY anio_ejercicio, dependencia_ejecutora
ORDER BY anio_ejercicio, ranking_anual;

-- 3.4.2 Participación porcentual del monto ejercido por tipo de obra dentro de cada municipio
SELECT
  municipio,
  tipo_obra,
  SUM(monto_ejercido) AS ejercido_tipo,
  ROUND(
    100.0 * SUM(monto_ejercido) / NULLIF(SUM(SUM(monto_ejercido)) OVER (PARTITION BY municipio), 0),
    2
  ) AS porcentaje_en_municipio
FROM obra_publica_dw
GROUP BY municipio, tipo_obra
ORDER BY municipio, ejercido_tipo DESC;

-- 3.4.3 Variación interanual del monto modificado por rubro de obra
SELECT
  rubro_obra,
  anio_ejercicio,
  SUM(monto_original) AS monto_original_total,
  SUM(monto_modificado) AS monto_modificado_total,
  SUM(monto_modificado) - LAG(SUM(monto_modificado)) OVER (
    PARTITION BY rubro_obra
    ORDER BY anio_ejercicio
  ) AS variacion_vs_anio_previo
FROM obra_publica_dw
GROUP BY rubro_obra, anio_ejercicio
ORDER BY rubro_obra, anio_ejercicio;