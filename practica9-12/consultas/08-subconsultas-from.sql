-- Consulta B8.1 (Tabla derivada en FROM - doble agregación): Promedio y máximo de unidades pedidas por orden según estatus
SELECT
    ord_tot.Estatus,
    COUNT(*) AS total_ordenes,
    ROUND(AVG(ord_tot.unidades_orden), 2) AS promedio_unidades_por_orden,
    MAX(ord_tot.unidades_orden) AS max_unidades_en_orden
FROM (
    SELECT
        o.ID_Orden,
        o.Estatus,
        SUM(d.Cantidad_Pedida) AS unidades_orden
    FROM ORDEN_SALIDA o
    INNER JOIN DETALLE_ORDEN d ON d.ID_Orden = o.ID_Orden
    GROUP BY o.ID_Orden, o.Estatus
) AS ord_tot
GROUP BY ord_tot.Estatus
ORDER BY ord_tot.Estatus ASC;

-- Consulta B8.2 (Tablas derivadas en FROM - cruce de agregaciones independientes sin producto cartesiano): Categorías con stock físico total menor que su demanda pedida
SELECT
    c.ID_Categoria,
    c.Nombre,
    inv_cat.total_inventario,
    dem_cat.total_pedido,
    (inv_cat.total_inventario - dem_cat.total_pedido) AS diferencia
FROM CATEGORIA c
INNER JOIN (
    SELECT p.ID_Categoria, SUM(i.Cantidad) AS total_inventario
    FROM INVENTARIO_FISICO i
    INNER JOIN PRODUCTO p ON p.SKU = i.SKU
    GROUP BY p.ID_Categoria
) AS inv_cat ON inv_cat.ID_Categoria = c.ID_Categoria
INNER JOIN (
    SELECT p.ID_Categoria, SUM(d.Cantidad_Pedida) AS total_pedido
    FROM DETALLE_ORDEN d
    INNER JOIN PRODUCTO p ON p.SKU = d.SKU
    GROUP BY p.ID_Categoria
) AS dem_cat ON dem_cat.ID_Categoria = c.ID_Categoria
WHERE inv_cat.total_inventario < dem_cat.total_pedido
ORDER BY diferencia ASC, c.ID_Categoria ASC;
