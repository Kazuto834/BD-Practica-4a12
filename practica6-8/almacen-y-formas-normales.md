# Almacén de Datos y Formas Normales — Proyecto Asignado (Obra Pública Municipal)

## 1. Descripción general del modelo asignado
* **Dominio:** Gestión y seguimiento de obra pública municipal (`obras_publicas` / `Fork-PublicMunicipalWorks_IJCOPI`).
* **Entidades principales:** Obras / proyectos, contratistas, ubicaciones o zonas, presupuestos / partidas y avances o pagos.

## 2. Evaluación de Formas Normales (1FN – BCNF)

| Tabla / Entidad | 1FN | 2FN | 3FN | BCNF | Observaciones y dependencias funcionales |
| :--- | :---: | :---: | :---: | :---: | :--- |
| `obra_publica` | Sí | Sí | Sí | Sí | Todos los atributos dependen únicamente de la clave primaria (`id_obra`). |
| `contratista` | Sí | Sí | Sí | Sí | Sin grupos repetitivos ni dependencias transitivas. |
| `asignacion_presupuesto` | Sí | Sí | Sí / No | Sí / No | Verificar si el monto o estatus depende de un catálogo externo (posible dependencia transitiva). |

## 3. Normalización OLTP vs. Diseño de Almacén (DWH / Star Schema)
* **En el esquema operativo (OLTP):** Se mantiene la normalización hasta **3FN / BCNF** para evitar anomalías de inserción, actualización y borrado al registrar contratos, montos y avances.
* **En la capa analítica / almacén:** Si se construyen vistas o tablas de hechos (`fact_inversion_obra`) y dimensiones (`dim_tiempo`, `dim_contratista`, `dim_ubicacion`), se admite desnormalización controlada en las dimensiones (dejándolas en **2FN**) para reducir `JOIN`s en consultas de agregación y reportes.

## 4. Sentencias SQL de verificación
```sql
-- Ejemplo de consulta analítica sobre el esquema del proyecto asignado
SELECT
    c.razon_social AS contratista,
    COUNT(o.id_obra) AS total_obras,
    SUM(o.monto_asignado) AS inversion_total
FROM obra_publica o
JOIN contratista c ON o.id_contratista = c.id_contratista
GROUP BY c.razon_social
ORDER BY inversion_total DESC;