-- Consulta A1.1: Combinaciones únicas de Zona y Tipo_Almacenaje ordenadas por Zona ascendente y Tipo_Almacenaje descendente
SELECT DISTINCT Zona, Tipo_Almacenaje
FROM UBICACION
ORDER BY Zona ASC, Tipo_Almacenaje DESC;

-- Consulta A1.2: Combinaciones únicas de Estatus y Turno de atención ordenadas por Turno y Estatus
SELECT DISTINCT e.Turno, o.Estatus
FROM ORDEN_SALIDA o
JOIN EMPLEADO e ON e.ID_Empleado = o.ID_Empleado
ORDER BY e.Turno ASC, o.Estatus ASC;