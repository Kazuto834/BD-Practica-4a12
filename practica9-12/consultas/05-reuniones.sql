-- Consulta A5.1 (Reunión Interna - INNER JOIN): Detalle de productos asociados a su categoría de prioridad 1
SELECT p.SKU, p.Nombre AS producto, p.Peso_Kg, c.Nombre AS categoria
FROM PRODUCTO p
INNER JOIN CATEGORIA c ON c.ID_Categoria = p.ID_Categoria
WHERE c.Nivel_Prioridad = 1
ORDER BY p.SKU ASC;

-- Consulta A5.2 (Reunión Externa - LEFT OUTER JOIN): Todas las ubicaciones de 'Material peligroso' y sus lotes (conserva ubicaciones vacías que un INNER JOIN descartaría)
SELECT
    u.ID_Ubicacion,
    u.Zona,
    u.Pasillo,
    i.ID_Inventario,
    i.SKU,
    COALESCE(i.Cantidad, 0) AS cantidad_en_bahia
FROM UBICACION u
LEFT OUTER JOIN INVENTARIO_FISICO i ON i.ID_Ubicacion = u.ID_Ubicacion
WHERE u.Tipo_Almacenaje = 'Material peligroso'
ORDER BY u.ID_Ubicacion ASC, i.ID_Inventario ASC;

-- Consulta A5.3 (Autorreunión - SELF JOIN): Pares distintos de empleados certificados en montacargas que comparten el mismo turno
SELECT
    e1.Turno,
    e1.ID_Empleado AS id_emp_1,
    e1.Nombre AS empleado_1,
    e2.ID_Empleado AS id_emp_2,
    e2.Nombre AS empleado_2
FROM EMPLEADO e1
INNER JOIN EMPLEADO e2
    ON e1.Turno = e2.Turno
   AND e1.ID_Empleado < e2.ID_Empleado
WHERE e1.Certificacion_Montacargas = TRUE
  AND e2.Certificacion_Montacargas = TRUE
ORDER BY e1.Turno ASC, e1.ID_Empleado ASC, e2.ID_Empleado ASC;

-- Consulta A5.4 (Reunión de 4 tablas): Trazabilidad de órdenes 'Despachado' con empleado responsable, producto y categoría
SELECT
    o.ID_Orden,
    o.Fecha_Emision,
    e.Nombre AS empleado,
    d.Numero_Linea,
    p.SKU,
    p.Nombre AS producto,
    c.Nombre AS categoria,
    d.Cantidad_Pedida
FROM ORDEN_SALIDA o
INNER JOIN EMPLEADO e ON e.ID_Empleado = o.ID_Empleado
INNER JOIN DETALLE_ORDEN d ON d.ID_Orden = o.ID_Orden
INNER JOIN PRODUCTO p ON p.SKU = d.SKU
INNER JOIN CATEGORIA c ON c.ID_Categoria = p.ID_Categoria
WHERE o.Estatus = 'Despachado'
ORDER BY o.ID_Orden ASC, d.Numero_Linea ASC;