-- ============================================================================
-- Consultas en Algebra Relacional y SQL — Bloque B (Reuniones / JOIN)
-- Proyecto: Almacen y Centro de Distribucion Automotriz "El Piston" (PG 16)
-- ============================================================================

\set ON_ERROR_STOP on
\pset pager off

-- B1: Reunión natural / theta-join de PRODUCTO con CATEGORIA
\echo ''
\echo '=== B1 ==='
\echo 'Pregunta: Obtener el SKU, nombre del producto, peso y nombre de categoría de cada producto.'
\echo 'Algebra relacional: π sku, nombre, peso_kg, nombre_categoria (producto ⋈ producto.id_categoria = categoria.id_categoria categoria)'
SELECT
    p.sku,
    p.nombre AS nombre_producto,
    p.peso_kg,
    c.nombre AS nombre_categoria
FROM producto p
JOIN categoria c ON c.id_categoria = p.id_categoria
ORDER BY p.sku;

-- B2: Reunión de ORDEN_SALIDA con EMPLEADO
\echo ''
\echo '=== B2 ==='
\echo 'Pregunta: Listar las órdenes de salida junto con el nombre y turno del empleado asignado.'
\echo 'Algebra relacional: π id_orden, fecha_emision, estatus, nombre_empleado, turno (orden_salida ⋈ orden_salida.id_empleado = empleado.id_empleado empleado)'
SELECT
    o.id_orden,
    o.fecha_emision,
    o.estatus,
    e.nombre AS nombre_empleado,
    e.turno
FROM orden_salida o
JOIN empleado e ON e.id_empleado = o.id_empleado
ORDER BY o.id_orden;

-- B3: Reunión multi-tabla de DETALLE_ORDEN, ORDEN_SALIDA y PRODUCTO
\echo ''
\echo '=== B3 ==='
\echo 'Pregunta: Mostrar el detalle de cada orden con la fecha de emisión, estatus, SKU, nombre del producto y cantidad pedida.'
\echo 'Algebra relacional: π id_orden, fecha_emision, estatus, sku, nombre_producto, cantidad_pedida ((detalle_orden ⋈ id_orden orden_salida) ⋈ sku producto)'
SELECT
    d.id_orden,
    o.fecha_emision,
    o.estatus,
    d.sku,
    p.nombre AS nombre_producto,
    d.cantidad_pedida
FROM detalle_orden d
JOIN orden_salida o ON o.id_orden = d.id_orden
JOIN producto p ON p.sku = d.sku
ORDER BY d.id_orden, d.numero_linea;

-- B4: Reunión de INVENTARIO_FISICO con PRODUCTO y UBICACION filtrada por zona
\echo ''
\echo '=== B4 ==='
\echo 'Pregunta: Consultar el inventario físico en ZONA-A mostrando SKU, nombre del producto, ubicación y cantidad.'
\echo 'Algebra relacional: π sku, nombre_producto, zona, pasillo, rack, cantidad (σ zona = "ZONA-A" ((inventario_fisico ⋈ sku producto) ⋈ id_ubicacion ubicacion))'
SELECT
    inv.sku,
    p.nombre AS nombre_producto,
    u.zona,
    u.pasillo,
    u.rack,
    inv.cantidad
FROM inventario_fisico inv
JOIN producto p ON p.sku = inv.sku
JOIN ubicacion u ON u.id_ubicacion = inv.id_ubicacion
WHERE u.zona = 'ZONA-A'
ORDER BY inv.sku, u.id_ubicacion;

-- B5: Reunión sobre tablas normalizadas de despacho (detalle + orden + categoría)
\echo ''
\echo '=== B5 ==='
\echo 'Pregunta: Obtener las líneas de despacho normalizadas con el estatus de la orden, categoría y cantidad pedida.'
\echo 'Algebra relacional: π id_orden, numero_linea, estatus, nombre_categoria, cantidad_pedida (((despacho_detalle_norm ⋈ id_orden despacho_orden_norm) ⋈ sku despacho_producto_norm) ⋈ id_categoria despacho_categoria_norm)'
SELECT
    dd.id_orden,
    dd.numero_linea,
    ord.estatus,
    dc.nombre_categoria,
    dd.cantidad_pedida
FROM despacho_detalle_norm dd
JOIN despacho_orden_norm ord ON ord.id_orden = dd.id_orden
JOIN despacho_producto_norm dp ON dp.sku = dd.sku
JOIN despacho_categoria_norm dc ON dc.id_categoria = dp.id_categoria
ORDER BY dd.id_orden, dd.numero_linea;