-- Consulta B10.1 (WITH CTE + RANK() + SUM() OVER): Ranking de empleados por órdenes 'Despachado' y porcentaje sobre el total despachado
WITH despachos_por_empleado AS (
    SELECT
        e.ID_Empleado,
        e.Nombre,
        e.Turno,
        COUNT(o.ID_Orden) AS ordenes_despachadas
    FROM EMPLEADO e
    INNER JOIN ORDEN_SALIDA o ON o.ID_Empleado = e.ID_Empleado
    WHERE o.Estatus = 'Despachado'
    GROUP BY e.ID_Empleado, e.Nombre, e.Turno
)
SELECT
    RANK() OVER (ORDER BY ordenes_despachadas DESC) AS posicion,
    ID_Empleado,
    Nombre,
    Turno,
    ordenes_despachadas,
    ROUND(
        100.0 * ordenes_despachadas / SUM(ordenes_despachadas) OVER (),
        2
    ) AS porcentaje_del_total
FROM despachos_por_empleado
ORDER BY posicion ASC, ID_Empleado ASC;

-- Consulta B10.2 (WITH CTE + ROW_NUMBER() OVER + AVG() OVER): Los 2 productos más pesados de cada categoría junto con el promedio de su categoría
WITH productos_con_ranking AS (
    SELECT
        c.ID_Categoria,
        c.Nombre AS categoria,
        p.SKU,
        p.Nombre AS producto,
        p.Peso_Kg,
        ROUND(AVG(p.Peso_Kg) OVER (PARTITION BY c.ID_Categoria), 2) AS promedio_categoria_kg,
        ROW_NUMBER() OVER (
            PARTITION BY c.ID_Categoria
            ORDER BY p.Peso_Kg DESC, p.SKU ASC
        ) AS rn
    FROM PRODUCTO p
    INNER JOIN CATEGORIA c ON c.ID_Categoria = p.ID_Categoria
)
SELECT
    ID_Categoria,
    categoria,
    rn AS puesto_en_categoria,
    SKU,
    producto,
    Peso_Kg,
    promedio_categoria_kg
FROM productos_con_ranking
WHERE rn <= 2
ORDER BY ID_Categoria ASC, rn ASC;

-- Consulta B10.3 (WITH CTE + SUM() OVER + LAG() OVER): Evolución mensual de órdenes emitidas en 2026 con acumulado y variación mensual
WITH ordenes_mensuales AS (
    SELECT
        TO_CHAR(Fecha_Emision, 'YYYY-MM') AS mes,
        COUNT(*) AS total_ordenes
    FROM ORDEN_SALIDA
    GROUP BY TO_CHAR(Fecha_Emision, 'YYYY-MM')
)
SELECT
    mes,
    total_ordenes,
    SUM(total_ordenes) OVER (ORDER BY mes ASC) AS acumulado_anual,
    LAG(total_ordenes) OVER (ORDER BY mes ASC) AS ordenes_mes_anterior,
    total_ordenes - LAG(total_ordenes) OVER (ORDER BY mes ASC) AS variacion_mensual
FROM ordenes_mensuales
ORDER BY mes ASC;
