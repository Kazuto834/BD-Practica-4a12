-- Consulta A3.1 (COUNT, SUM, AVG, MIN, MAX): Resumen estadístico de dimensiones y peso del catálogo de productos
SELECT
    COUNT(*) AS total_productos,
    COUNT(Peso_Kg) AS productos_con_peso_no_nulo,
    SUM(Peso_Kg) AS peso_total_catalogo_kg,
    ROUND(AVG(Peso_Kg), 2) AS peso_promedio_kg,
    MIN(Peso_Kg) AS peso_minimo_kg,
    MAX(Peso_Kg) AS peso_maximo_kg
FROM PRODUCTO;

-- Consulta A3.2 (Comportamiento de funciones agregadas ante NULL en LEFT JOIN): Conteo de filas vs. valores no nulos
SELECT
    COUNT(*) AS filas_totales_join,
    COUNT(o.ID_Orden) AS ordenes_reales_no_nulas,
    MIN(o.Fecha_Emision) AS primera_orden,
    MAX(o.Fecha_Emision) AS ultima_orden
FROM EMPLEADO e
LEFT JOIN ORDEN_SALIDA o
    ON o.ID_Empleado = e.ID_Empleado
   AND o.Estatus = 'Cancelado';