-- ============================================================================
-- Exportador a Formato de Grupo de RelaX (Ejercicio 2.1 — Practicas 6, 7 y 8)
-- Proyecto: Almacen y Centro de Distribucion Automotriz "El Piston" (PG 16)
-- ============================================================================

\set ON_ERROR_STOP on

WITH
ord_muestra AS (
    SELECT ID_Orden, Fecha_Emision, Estatus, ID_Empleado
    FROM ORDEN_SALIDA
    ORDER BY ID_Orden
    LIMIT 15
),
det_muestra AS (
    SELECT d.ID_Orden, d.Numero_Linea, d.SKU, d.Cantidad_Pedida
    FROM DETALLE_ORDEN d
    JOIN ord_muestra o ON o.ID_Orden = d.ID_Orden
    ORDER BY d.ID_Orden, d.Numero_Linea
    LIMIT 25
),
inv_muestra AS (
    SELECT i.SKU, i.ID_Inventario, i.ID_Ubicacion, i.Cantidad
    FROM INVENTARIO_FISICO i
    ORDER BY i.SKU, i.ID_Inventario
    LIMIT 20
),
skus_referenciados AS (
    SELECT DISTINCT SKU FROM det_muestra
    UNION
    SELECT DISTINCT SKU FROM inv_muestra
),
prod_muestra AS (
    SELECT p.SKU, p.Nombre, p.Largo_cm, p.Ancho_cm, p.Alto_cm, p.Peso_Kg, p.ID_Categoria
    FROM PRODUCTO p
    JOIN skus_referenciados s ON s.SKU = p.SKU
    ORDER BY p.SKU
    LIMIT 25
),
ps_muestra AS (
    SELECT ps.SKU, ps.Material, ps.Fragil
    FROM PIEZA_SOLIDA ps
    JOIN prod_muestra p ON p.SKU = ps.SKU
    ORDER BY ps.SKU
),
fq_muestra AS (
    SELECT fq.SKU, fq.Volumen_Mililitros, fq.Nivel_Inflamabilidad, fq.Requiere_Refrigeracion
    FROM FLUIDO_QUIMICO fq
    JOIN prod_muestra p ON p.SKU = fq.SKU
    ORDER BY fq.SKU
),
cat_muestra AS (
    SELECT DISTINCT c.ID_Categoria, c.Nombre, c.Nivel_Prioridad
    FROM CATEGORIA c
    JOIN prod_muestra p ON p.ID_Categoria = c.ID_Categoria
    ORDER BY c.ID_Categoria
),
emp_muestra AS (
    SELECT DISTINCT e.ID_Empleado, e.Nombre, e.Turno, e.Certificacion_Montacargas
    FROM EMPLEADO e
    JOIN ord_muestra o ON o.ID_Empleado = e.ID_Empleado
    ORDER BY e.ID_Empleado
),
ubi_muestra AS (
    SELECT DISTINCT u.ID_Ubicacion, u.Zona, u.Pasillo, u.Rack, u.Nivel, u.Tipo_Almacenaje, u.Capacidad_Peso_Kg
    FROM UBICACION u
    JOIN inv_muestra i ON i.ID_Ubicacion = u.ID_Ubicacion
    ORDER BY u.ID_Ubicacion
)
SELECT format(
$fmt$group: El_Piston_Muestra

CATEGORIA = {
  ID_Categoria: number, Nombre: string, Nivel_Prioridad: number
%s
}

EMPLEADO = {
  ID_Empleado: number, Nombre: string, Turno: string, Certificacion_Montacargas: boolean
%s
}

UBICACION = {
  ID_Ubicacion: number, Zona: string, Pasillo: string, Rack: string, Nivel: string, Tipo_Almacenaje: string, Capacidad_Peso_Kg: number
%s
}

PRODUCTO = {
  SKU: string, Nombre: string, Largo_cm: number, Ancho_cm: number, Alto_cm: number, Peso_Kg: number, ID_Categoria: number
%s
}

PIEZA_SOLIDA = {
  SKU: string, Material: string, Fragil: boolean
%s
}

FLUIDO_QUIMICO = {
  SKU: string, Volumen_Mililitros: number, Nivel_Inflamabilidad: number, Requiere_Refrigeracion: boolean
%s
}

ORDEN_SALIDA = {
  ID_Orden: number, Fecha_Emision: string, Estatus: string, ID_Empleado: number
%s
}

DETALLE_ORDEN = {
  ID_Orden: number, Numero_Linea: number, SKU: string, Cantidad_Pedida: number
%s
}

INVENTARIO_FISICO = {
  SKU: string, ID_Inventario: number, ID_Ubicacion: number, Cantidad: number
%s
}
$fmt$,
    COALESCE((SELECT string_agg(format('  %s, %L, %s', ID_Categoria, Nombre, Nivel_Prioridad), E'\n' ORDER BY ID_Categoria) FROM cat_muestra), ''),
    COALESCE((SELECT string_agg(format('  %s, %L, %L, %s', ID_Empleado, Nombre, Turno, CASE WHEN Certificacion_Montacargas THEN 'true' ELSE 'false' END), E'\n' ORDER BY ID_Empleado) FROM emp_muestra), ''),
    COALESCE((SELECT string_agg(format('  %s, %L, %L, %L, %L, %L, %s', ID_Ubicacion, Zona, Pasillo, Rack, Nivel, Tipo_Almacenaje, Capacidad_Peso_Kg), E'\n' ORDER BY ID_Ubicacion) FROM ubi_muestra), ''),
    COALESCE((SELECT string_agg(format('  %L, %L, %s, %s, %s, %s, %s', SKU, Nombre, Largo_cm, Ancho_cm, Alto_cm, Peso_Kg, ID_Categoria), E'\n' ORDER BY SKU) FROM prod_muestra), ''),
    COALESCE((SELECT string_agg(format('  %L, %L, %s', SKU, Material, CASE WHEN Fragil THEN 'true' ELSE 'false' END), E'\n' ORDER BY SKU) FROM ps_muestra), ''),
    COALESCE((SELECT string_agg(format('  %L, %s, %s, %s', SKU, Volumen_Mililitros, Nivel_Inflamabilidad, CASE WHEN Requiere_Refrigeracion THEN 'true' ELSE 'false' END), E'\n' ORDER BY SKU) FROM fq_muestra), ''),
    COALESCE((SELECT string_agg(format('  %s, %L, %L, %s', ID_Orden, to_char(Fecha_Emision, 'YYYY-MM-DD HH24:MI:SS'), Estatus, ID_Empleado), E'\n' ORDER BY ID_Orden) FROM ord_muestra), ''),
    COALESCE((SELECT string_agg(format('  %s, %s, %L, %s', ID_Orden, Numero_Linea, SKU, Cantidad_Pedida), E'\n' ORDER BY ID_Orden, Numero_Linea) FROM det_muestra), ''),
    COALESCE((SELECT string_agg(format('  %L, %s, %s, %s', SKU, ID_Inventario, ID_Ubicacion, Cantidad), E'\n' ORDER BY SKU, ID_Inventario) FROM inv_muestra), '')
);