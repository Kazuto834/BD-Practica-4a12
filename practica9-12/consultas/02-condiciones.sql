-- Consulta A2.1 (LIKE + BETWEEN): Aceites o grasas con peso entre 2.0 y 12.0 kg
SELECT SKU, Nombre, Peso_Kg
FROM PRODUCTO
WHERE (Nombre LIKE '%Aceite%' OR Nombre LIKE '%Grasa%')
  AND Peso_Kg BETWEEN 2.0 AND 12.0
ORDER BY Peso_Kg ASC, SKU ASC;

-- Consulta A2.2 (IN): Órdenes en estatus 'Pendiente' o 'En surtido' atendidas por empleados con ID en (1, 3, 4, 10)
SELECT ID_Orden, Fecha_Emision, Estatus, ID_Empleado
FROM ORDEN_SALIDA
WHERE Estatus IN ('Pendiente', 'En surtido')
  AND ID_Empleado IN (1, 3, 4, 10)
ORDER BY Fecha_Emision DESC, ID_Orden ASC;

-- Consulta A2.3 (Manejo correcto de NULL): Lotes en inventario físico sin lote de proveedor registrado (IS NULL) frente a los que sí lo tienen (IS NOT NULL)
SELECT SKU, ID_Inventario, ID_Ubicacion, Cantidad, Lote_Proveedor
FROM INVENTARIO_FISICO
WHERE Lote_Proveedor IS NULL
ORDER BY ID_Inventario ASC;