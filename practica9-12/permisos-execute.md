# Ejercicio 4.4: Permisos `EXECUTE` sobre Procedimientos y Actualización de Matriz de P4

---

## Paso 1 — Revocar Escritura Directa (`INSERT`, `UPDATE`, `DELETE`) al Rol de Aplicación

Para evitar que el rol de aplicación (`rol_app`) modifique directamente las tablas operativas sin pasar por las reglas de negocio ni por los bloqueos transaccionales del almacén, primero se revocan los permisos de escritura directa sobre `INVENTARIO_FISICO` y `DETALLE_ORDEN`.

```sql
REVOKE INSERT, UPDATE, DELETE ON TABLE INVENTARIO_FISICO, DETALLE_ORDEN FROM rol_app;
```

* **¿Por qué se hace este paso?** Aunque existan restricciones `CHECK` o `FOREIGN KEY`, permitir `UPDATE` o `INSERT` directos desde la capa de aplicación abre la puerta a descontar existencias sin registrar el detalle de la orden o a alterar cantidades sin validar la existencia previa.

---

## Paso 2 — Configurar `SECURITY DEFINER` y Fijar `search_path = public`

En PostgreSQL, al marcar un procedimiento almacenado con `SECURITY DEFINER`, este se ejecuta con los privilegios del **propietario** del procedimiento (quien sí tiene permisos de escritura sobre `INVENTARIO_FISICO` y `DETALLE_ORDEN`), aunque quien invoque `CALL` sea `rol_app`. Además, fijar `SET search_path = public` previene ataques o resoluciones ambiguas de objetos por rutas de esquemas manipuladas.

```sql
ALTER PROCEDURE sp_registrar_surtido_orden(INT, VARCHAR(30), INT, INT)
    SECURITY DEFINER
    SET search_path = public;

ALTER PROCEDURE sp_ajustar_stock_ubicacion(VARCHAR(30), INT, INT)
    SECURITY DEFINER
    SET search_path = public;
```

---

## Paso 3 — Conceder Permiso `EXECUTE` sobre los Procedimientos a `rol_app`

Una vez restringida la escritura directa y blindado el contexto de ejecución del procedimiento, se otorga únicamente el permiso `EXECUTE` sobre los procedimientos almacenados al rol de aplicación (`rol_app`).

```sql
GRANT EXECUTE ON PROCEDURE sp_registrar_surtido_orden(INT, VARCHAR(30), INT, INT) TO rol_app;
GRANT EXECUTE ON PROCEDURE sp_ajustar_stock_ubicacion(VARCHAR(30), INT, INT) TO rol_app;
```

---

## Paso 4 — Pruebas de Comprobación (Falla en Escritura Directa vs. Éxito con `CALL`)

Se cambia temporalmente el rol de sesión a `rol_app` para comprobar dos escenarios:
1. Un `UPDATE` directo sobre `INVENTARIO_FISICO` es **rechazado** por PostgreSQL (`permission denied for table inventario_fisico`).
2. Una llamada `CALL` al procedimiento almacenado **se ejecuta con éxito**, aplicando las validaciones internas y actualizando el inventario de forma controlada.

```sql
SET ROLE rol_app;

-- 1. Debe fallar: rol_app ya no tiene permiso de escritura directa sobre la tabla
UPDATE INVENTARIO_FISICO
SET Cantidad = Cantidad - 1
WHERE SKU = 'SKU-0001' AND ID_Ubicacion = 1;

-- 2. Debe tener éxito: rol_app opera mediante el procedimiento autorizado
CALL sp_ajustar_stock_ubicacion('SKU-0001', 1, -1);

RESET ROLE;
```

---

## Paso 5 — Matriz de Permisos Actualizada (Práctica 4 -> Práctica 12)

Esta tabla actualiza la matriz de control de acceso de la Práctica 4 incorporando la restricción de mutaciones directas en tablas críticas y la delegación controlada mediante `EXECUTE` sobre procedimientos `SECURITY DEFINER`:

| Objeto / Recurso | `rol_lectura` | `rol_app` | `rol_admin` | Observación de Seguridad y Operación |
| :--- | :--- | :--- | :--- | :--- |
| `PRODUCTO` / `PIEZA_SOLIDA` / `FLUIDO_QUIMICO` | `SELECT` | `SELECT` | `SELECT, INSERT, UPDATE, DELETE` | Catálogo de refacciones y fluidos del almacén |
| `UBICACION` | `SELECT` | `SELECT` | `SELECT, INSERT, UPDATE, DELETE` | Coordenadas y capacidades físicas de racks |
| `INVENTARIO_FISICO` | `SELECT` | `SELECT` *(sin `INSERT`/`UPDATE`/`DELETE` directos)* | `SELECT, INSERT, UPDATE, DELETE` | Cambios de existencia canalizados por procedimientos |
| `ORDEN_SALIDA` | `SELECT` | `SELECT` | `SELECT, INSERT, UPDATE, DELETE` | Trazabilidad de órdenes de despacho |
| `DETALLE_ORDEN` | `SELECT` | `SELECT` *(sin `INSERT`/`UPDATE`/`DELETE` directos)* | `SELECT, INSERT, UPDATE, DELETE` | Evita inserciones sin validar orden ni stock |
| `sp_registrar_surtido_orden(...)` | Sin acceso | `EXECUTE` | `EXECUTE` | `SECURITY DEFINER`, `SET search_path = public`, valida stock y orden |
| `sp_ajustar_stock_ubicacion(...)` | Sin acceso | `EXECUTE` | `EXECUTE` | `SECURITY DEFINER`, `SET search_path = public`, evita stock negativo |