-- Consulta B9.1 (EXISTS correlacionada): Ubicaciones que almacenan al menos un lote de inventario de una categoría de prioridad 1
SELECT
    u.ID_Ubicacion,
    u.Zona,
    u.Pasillo,
    u.Rack,
    u.Nivel,
    u.Tipo_Almacenaje
FROM UBICACION u
WHERE EXISTS (
    SELECT 1
    FROM INVENTARIO_FISICO i
    INNER JOIN PRODUCTO p ON p.SKU = i.SKU
    INNER JOIN CATEGORIA c ON c.ID_Categoria = p.ID_Categoria
    WHERE i.ID_Ubicacion = u.ID_Ubicacion
      AND c.Nivel_Prioridad = 1
)
ORDER BY u.ID_Ubicacion ASC;

-- Consulta B9.2 (NOT EXISTS correlacionada): Empleados que no tienen ninguna orden de salida asignada en estatus 'Pendiente'
SELECT
    e.ID_Empleado,
    e.Nombre,
    e.Turno
FROM EMPLEADO e
WHERE NOT EXISTS (
    SELECT 1
    FROM ORDEN_SALIDA o
    WHERE o.ID_Empleado = e.ID_Empleado
      AND o.Estatus = 'Pendiente'
)
ORDER BY e.ID_Empleado ASC;

-- Consulta B9.3 (Consulta universal "todos" con doble NOT EXISTS): Categorías con existencias físicas registradas en todas las zonas del almacén
SELECT
    c.ID_Categoria,
    c.Nombre
FROM CATEGORIA c
WHERE NOT EXISTS (
    SELECT 1
    FROM (SELECT DISTINCT Zona FROM UBICACION) AS z
    WHERE NOT EXISTS (
        SELECT 1
        FROM INVENTARIO_FISICO i
        INNER JOIN PRODUCTO p ON p.SKU = i.SKU
        INNER JOIN UBICACION u ON u.ID_Ubicacion = i.ID_Ubicacion
        WHERE p.ID_Categoria = c.ID_Categoria
          AND u.Zona = z.Zona
    )
)
ORDER BY c.ID_Categoria ASC;
