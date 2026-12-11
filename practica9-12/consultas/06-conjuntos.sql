-- Consulta B6.1 (UNION): Productos con requerimiento de manejo especial por ser pieza sólida frágil o fluido químico con inflamabilidad >= 3
SELECT p.SKU, p.Nombre, 'Pieza frágil' AS motivo_manejo_especial
FROM PRODUCTO p
INNER JOIN PIEZA_SOLIDA ps ON ps.SKU = p.SKU
WHERE ps.Fragil = TRUE
UNION
SELECT p.SKU, p.Nombre, 'Fluido inflamable (>=3)' AS motivo_manejo_especial
FROM PRODUCTO p
INNER JOIN FLUIDO_QUIMICO fq ON fq.SKU = p.SKU
WHERE fq.Nivel_Inflamabilidad >= 3
ORDER BY SKU ASC;

-- Consulta B6.2 (INTERSECT): Productos (SKU) almacenados actualmente en ZONA-A que además aparecen en al menos una orden con estatus 'Despachado'
SELECT i.SKU
FROM INVENTARIO_FISICO i
INNER JOIN UBICACION u ON u.ID_Ubicacion = i.ID_Ubicacion
WHERE u.Zona = 'ZONA-A'
INTERSECT
SELECT d.SKU
FROM DETALLE_ORDEN d
INNER JOIN ORDEN_SALIDA o ON o.ID_Orden = d.ID_Orden
WHERE o.Estatus = 'Despachado'
ORDER BY SKU ASC;
