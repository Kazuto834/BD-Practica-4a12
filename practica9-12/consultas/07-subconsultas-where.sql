-- Consulta B7.1 (Subconsulta escalar de una fila): Ubicaciones con capacidad de peso estrictamente mayor al promedio del almacén
SELECT ID_Ubicacion, Zona, Pasillo, Rack, Nivel, Capacidad_Peso_Kg
FROM UBICACION
WHERE Capacidad_Peso_Kg > (
    SELECT AVG(Capacidad_Peso_Kg)
    FROM UBICACION
)
ORDER BY Capacidad_Peso_Kg DESC, ID_Ubicacion ASC;

-- Consulta B7.2 (Subconsulta multifila con IN): Órdenes de salida atendidas por empleados del turno 'Matutino' certificados en montacargas
SELECT ID_Orden, Fecha_Emision, Estatus, ID_Empleado
FROM ORDEN_SALIDA
WHERE ID_Empleado IN (
    SELECT ID_Empleado
    FROM EMPLEADO
    WHERE Turno = 'Matutino'
      AND Certificacion_Montacargas = TRUE
)
ORDER BY ID_Orden ASC;

-- Consulta B7.3 (Subconsulta multifila con ALL): Productos cuyo peso supera al de todos los productos de la categoría 'Accesorios e Iluminación'
SELECT SKU, Nombre, Peso_Kg, ID_Categoria
FROM PRODUCTO
WHERE Peso_Kg > ALL (
    SELECT p2.Peso_Kg
    FROM PRODUCTO p2
    INNER JOIN CATEGORIA c ON c.ID_Categoria = p2.ID_Categoria
    WHERE c.Nombre = 'Accesorios e Iluminación'
)
ORDER BY Peso_Kg DESC, SKU ASC;
