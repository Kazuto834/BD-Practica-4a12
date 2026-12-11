-- ============================================================================
-- Consultas Individuales — Danaet Montserrath Gonzalez Martinez (Boleta: 2025630554)
-- Proyecto: Almacen y Centro de Distribucion Automotriz "El Piston" (PG 16)
-- ============================================================================

\set ON_ERROR_STOP on

-- ----------------------------------------------------------------------------
-- Consulta 1 — Division: Productos solidos fragiles almacenados en TODAS las zonas
-- ----------------------------------------------------------------------------
SELECT
    p.SKU,
    p.Nombre,
    p.Peso_Kg,
    p.ID_Categoria
FROM PRODUCTO p
JOIN PIEZA_SOLIDA ps
    ON ps.SKU = p.SKU
WHERE ps.Fragil = TRUE
  AND NOT EXISTS (
      SELECT DISTINCT u.Zona
      FROM UBICACION u
      WHERE NOT EXISTS (
          SELECT 1
          FROM INVENTARIO_FISICO i
          JOIN UBICACION u2
              ON u2.ID_Ubicacion = i.ID_Ubicacion
          WHERE i.SKU = p.SKU
            AND u2.Zona = u.Zona
      )
  )
ORDER BY p.SKU;

-- ----------------------------------------------------------------------------
-- Consulta 2 — Reunion Externa Izquierda y Agregacion: Carga en 'Racks selectivos'
-- ----------------------------------------------------------------------------
SELECT
    u.ID_Ubicacion,
    u.Zona,
    u.Pasillo,
    u.Rack,
    u.Nivel,
    u.Capacidad_Peso_Kg,
    COUNT(i.ID_Inventario) AS Total_Lotes,
    COALESCE(SUM(i.Cantidad), 0) AS Unidades_Totales
FROM UBICACION u
LEFT OUTER JOIN INVENTARIO_FISICO i
    ON i.ID_Ubicacion = u.ID_Ubicacion
WHERE u.Tipo_Almacenaje = 'Racks selectivos'
GROUP BY
    u.ID_Ubicacion,
    u.Zona,
    u.Pasillo,
    u.Rack,
    u.Nivel,
    u.Capacidad_Peso_Kg
ORDER BY u.ID_Ubicacion;

-- ----------------------------------------------------------------------------
-- Consulta 3 — Diferencia de Conjuntos: Ubicaciones vacias disponibles
-- ----------------------------------------------------------------------------
SELECT
    u.ID_Ubicacion,
    u.Zona,
    u.Pasillo,
    u.Rack,
    u.Nivel,
    u.Tipo_Almacenaje,
    u.Capacidad_Peso_Kg
FROM (
    SELECT ID_Ubicacion FROM UBICACION
    EXCEPT
    SELECT ID_Ubicacion FROM INVENTARIO_FISICO
) AS libres
JOIN UBICACION u
    ON u.ID_Ubicacion = libres.ID_Ubicacion
ORDER BY u.ID_Ubicacion;