-- ============================================================================
-- Consultas en Algebra Relacional — Bloque A (Ejercicio 2.2)
-- Proyecto: Almacen y Centro de Distribucion Automotriz "El Piston" (PG 16)
-- Responsable: Danaet Montserrath Gonzalez Martinez
-- ============================================================================

\set ON_ERROR_STOP on

-- A1: Seleccion y proyeccion -> productos con Peso_Kg >= 15.00
SELECT
    SKU,
    Nombre,
    Peso_Kg,
    ID_Categoria
FROM PRODUCTO
WHERE Peso_Kg >= 15.00
ORDER BY SKU;

-- A2: Seleccion y proyeccion -> ordenes en estatus 'Pendiente' o 'En picking'
SELECT
    ID_Orden,
    Fecha_Emision,
    Estatus,
    ID_Empleado
FROM ORDEN_SALIDA
WHERE Estatus IN ('Pendiente', 'En picking')
ORDER BY ID_Orden;

-- A3: Seleccion y proyeccion -> ubicaciones de 'Material peligroso'
SELECT
    ID_Ubicacion,
    Zona,
    Pasillo,
    Rack,
    Nivel,
    Capacidad_Peso_Kg
FROM UBICACION
WHERE Tipo_Almacenaje = 'Material peligroso'
ORDER BY ID_Ubicacion;

-- A4: Union -> SKU en INVENTARIO_FISICO o en DETALLE_ORDEN
SELECT SKU FROM INVENTARIO_FISICO
UNION
SELECT SKU FROM DETALLE_ORDEN
ORDER BY SKU;

-- A5: Interseccion -> SKU presentes tanto en INVENTARIO_FISICO como en DETALLE_ORDEN
SELECT SKU FROM INVENTARIO_FISICO
INTERSECT
SELECT SKU FROM DETALLE_ORDEN
ORDER BY SKU;

-- A6: Diferencia -> SKU en PRODUCTO sin lotes en INVENTARIO_FISICO
SELECT SKU FROM PRODUCTO
EXCEPT
SELECT SKU FROM INVENTARIO_FISICO
ORDER BY SKU;

-- A7: Producto cartesiano -> EMPLEADO x CATEGORIA
SELECT
    e.ID_Empleado,
    e.Nombre AS Nombre_Emp,
    c.ID_Categoria,
    c.Nombre AS Nombre_Cat
FROM EMPLEADO e
CROSS JOIN CATEGORIA c
ORDER BY e.ID_Empleado, c.ID_Categoria;
