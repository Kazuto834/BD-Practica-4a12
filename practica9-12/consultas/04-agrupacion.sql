-- Consulta A4.1 (WHERE filtra filas antes de agrupar; HAVING filtra grupos ya agregados): Categorías con peso promedio > 10 kg considerando solo piezas con Peso_Kg > 1
SELECT
    c.ID_Categoria,
    c.Nombre AS categoria,
    COUNT(p.SKU) AS total_piezas_filtradas,
    ROUND(AVG(p.Peso_Kg), 2) AS peso_promedio_kg
FROM CATEGORIA c
JOIN PRODUCTO p ON p.ID_Categoria = c.ID_Categoria
WHERE p.Peso_Kg > 1.0
GROUP BY c.ID_Categoria, c.Nombre
HAVING AVG(p.Peso_Kg) > 10.0
ORDER BY peso_promedio_kg DESC;

-- Consulta A4.2: Zonas y tipos de almacenaje con más de 150 unidades físicas acumuladas en inventario
SELECT
    u.Zona,
    u.Tipo_Almacenaje,
    COUNT(i.ID_Inventario) AS lotes_almacenados,
    SUM(i.Cantidad) AS unidades_totales
FROM UBICACION u
JOIN INVENTARIO_FISICO i ON i.ID_Ubicacion = u.ID_Ubicacion
GROUP BY u.Zona, u.Tipo_Almacenaje
HAVING SUM(i.Cantidad) > 150
ORDER BY unidades_totales DESC;

-- Consulta A4.3: Empleados que han despachado ('Despachado') 8 o más órdenes de salida
SELECT
    e.ID_Empleado,
    e.Nombre,
    e.Turno,
    COUNT(o.ID_Orden) AS total_despachadas
FROM EMPLEADO e
JOIN ORDEN_SALIDA o ON o.ID_Empleado = e.ID_Empleado
WHERE o.Estatus = 'Despachado'
GROUP BY e.ID_Empleado, e.Nombre, e.Turno
HAVING COUNT(o.ID_Orden) >= 8
ORDER BY total_despachadas DESC, e.ID_Empleado ASC;