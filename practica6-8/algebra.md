# Práctica 6-8 — Ejercicio 2.2: Consultas en Álgebra Relacional (Bloque A)

**Proyecto:** Almacén y Centro de Distribución Automotriz "El Pistón" (PostgreSQL 16)  
**Responsable Bloque A (Integrante 2):** Danaet Montserrath González Martínez

> **Nota sobre verificación de datos:** Todas las consultas de este bloque fueron verificadas sobre el esquema oficial de **"El Pistón"** (`CATEGORIA`, `EMPLEADO`, `UBICACION`, `PRODUCTO`, `PIEZA_SOLIDA`, `FLUIDO_QUIMICO`, `ORDEN_SALIDA`, `DETALLE_ORDEN`, `INVENTARIO_FISICO`) y cuentan con su script ejecutable en `practica6-8/consultas/01-bloque-a.sql`.

---

## 1. Selección y Proyección (3 consultas)

### Consulta A1 — Selección y proyección de refacciones pesadas ($\text{Peso\_Kg} \ge 15$)
#### a) Pregunta del dominio
¿Cuáles son el `SKU`, `Nombre`, `Peso_Kg` e `ID_Categoria` de los productos del catálogo cuyo peso es mayor o igual a $15.00\text{ kg}$?

#### b) Expresión formal en Álgebra Relacional
$$\text{Prod\_Pesados} \leftarrow \sigma_{\text{Peso\_Kg} \ge 15}(\text{PRODUCTO})$$
$$\text{Resultado}_{A1} \leftarrow \pi_{\text{SKU}, \text{Nombre}, \text{Peso\_Kg}, \text{ID\_Categoria}}(\text{Prod\_Pesados})$$

#### c) Representación en RelaX
```text
Prod_Pesados = sigma Peso_Kg >= 15 (PRODUCTO)
pi SKU, Nombre, Peso_Kg, ID_Categoria (Prod_Pesados)
```
> `[Insertar aquí la captura de RelaX mostrando el árbol de operadores y el resultado de Consulta A1]`

#### d) Consulta SQL equivalente en PostgreSQL 16
```sql
SELECT
    SKU,
    Nombre,
    Peso_Kg,
    ID_Categoria
FROM PRODUCTO
WHERE Peso_Kg >= 15.00
ORDER BY SKU;
```

---

### Consulta A2 — Selección y proyección de órdenes activas en almacén (`'Pendiente'` o `'En picking'`)
#### a) Pregunta del dominio
¿Qué órdenes de salida (`ID_Orden`, `Fecha_Emision`, `Estatus`, `ID_Empleado`) se encuentran actualmente en estatus `'Pendiente'` o `'En picking'`?

#### b) Expresión formal en Álgebra Relacional
$$\text{Ordenes\_Activas} \leftarrow \sigma_{\text{Estatus} = \text{'Pendiente'} \lor \text{Estatus} = \text{'En picking'}}(\text{ORDEN\_SALIDA})$$
$$\text{Resultado}_{A2} \leftarrow \pi_{\text{ID\_Orden}, \text{Fecha\_Emision}, \text{Estatus}, \text{ID\_Empleado}}(\text{Ordenes\_Activas})$$

#### c) Representación en RelaX
```text
Ordenes_Activas = sigma Estatus = 'Pendiente' or Estatus = 'En picking' (ORDEN_SALIDA)
pi ID_Orden, Fecha_Emision, Estatus, ID_Empleado (Ordenes_Activas)
```
> `[Insertar aquí la captura de RelaX mostrando el árbol de operadores y el resultado de Consulta A2]`

#### d) Consulta SQL equivalente en PostgreSQL 16
```sql
SELECT
    ID_Orden,
    Fecha_Emision,
    Estatus,
    ID_Empleado
FROM ORDEN_SALIDA
WHERE Estatus IN ('Pendiente', 'En picking')
ORDER BY ID_Orden;
```

---

### Consulta A3 — Selección y proyección de ubicaciones certificadas para material peligroso
#### a) Pregunta del dominio
¿Cuáles son las coordenadas (`ID_Ubicacion`, `Zona`, `Pasillo`, `Rack`, `Nivel`) y la `Capacidad_Peso_Kg` de las ubicaciones destinadas a `'Material peligroso'`?

#### b) Expresión formal en Álgebra Relacional
$$\text{Ubi\_Peligrosas} \leftarrow \sigma_{\text{Tipo\_Almacenaje} = \text{'Material peligroso'}}(\text{UBICACION})$$
$$\text{Resultado}_{A3} \leftarrow \pi_{\text{ID\_Ubicacion}, \text{Zona}, \text{Pasillo}, \text{Rack}, \text{Nivel}, \text{Capacidad\_Peso\_Kg}}(\text{Ubi\_Peligrosas})$$

#### c) Representación en RelaX
```text
Ubi_Peligrosas = sigma Tipo_Almacenaje = 'Material peligroso' (UBICACION)
pi ID_Ubicacion, Zona, Pasillo, Rack, Nivel, Capacidad_Peso_Kg (Ubi_Peligrosas)
```
> `[Insertar aquí la captura de RelaX mostrando el árbol de operadores y el resultado de Consulta A3]`

#### d) Consulta SQL equivalente en PostgreSQL 16
```sql
SELECT
    ID_Ubicacion,
    Zona,
    Pasillo,
    Rack,
    Nivel,
    Capacidad_Peso_Kg
FROM UBICACION
WHERE Tipo_Almacenaje = 'Material peligroso'
ORDER BY ID_Ubicacion;
```

---

## 2. Unión, Diferencia e Intersección (3 consultas)

### Consulta A4 — Unión ($\cup$): Códigos `SKU` presentes en inventario físico o solicitados en órdenes de salida
#### a) Pregunta del dominio
¿Qué códigos `SKU` tienen existencia física en `INVENTARIO_FISICO` o aparecen solicitados en alguna línea de `DETALLE_ORDEN`?

#### b) Expresión formal en Álgebra Relacional
$$\text{SKU\_Inv} \leftarrow \pi_{\text{SKU}}(\text{INVENTARIO\_FISICO})$$
$$\text{SKU\_Ord} \leftarrow \pi_{\text{SKU}}(\text{DETALLE\_ORDEN})$$
$$\text{Resultado}_{A4} \leftarrow \text{SKU\_Inv} \cup \text{SKU\_Ord}$$

#### c) Representación en RelaX
```text
SKU_Inv = pi SKU (INVENTARIO_FISICO)
SKU_Ord = pi SKU (DETALLE_ORDEN)
SKU_Inv union SKU_Ord
```
> `[Insertar aquí la captura de RelaX mostrando el árbol de operadores y el resultado de Consulta A4]`

#### d) Consulta SQL equivalente en PostgreSQL 16
```sql
SELECT SKU FROM INVENTARIO_FISICO
UNION
SELECT SKU FROM DETALLE_ORDEN
ORDER BY SKU;
```

---

### Consulta A5 — Intersección ($\cap$): Códigos `SKU` que están tanto en inventario físico como en detalle de órdenes
#### a) Pregunta del dominio
¿Qué códigos `SKU` cuentan con lotes físicos registrados en `INVENTARIO_FISICO` y al mismo tiempo forman parte de alguna línea de `DETALLE_ORDEN`?

#### b) Expresión formal en Álgebra Relacional
$$\text{SKU\_Inv} \leftarrow \pi_{\text{SKU}}(\text{INVENTARIO\_FISICO})$$
$$\text{SKU\_Ord} \leftarrow \pi_{\text{SKU}}(\text{DETALLE\_ORDEN})$$
$$\text{Resultado}_{A5} \leftarrow \text{SKU\_Inv} \cap \text{SKU\_Ord}$$

#### c) Representación en RelaX
```text
SKU_Inv = pi SKU (INVENTARIO_FISICO)
SKU_Ord = pi SKU (DETALLE_ORDEN)
SKU_Inv intersect SKU_Ord
```
> `[Insertar aquí la captura de RelaX mostrando el árbol de operadores y el resultado de Consulta A5]`

#### d) Consulta SQL equivalente en PostgreSQL 16
```sql
SELECT SKU FROM INVENTARIO_FISICO
INTERSECT
SELECT SKU FROM DETALLE_ORDEN
ORDER BY SKU;
```

---

### Consulta A6 — Diferencia ($-$): Productos del catálogo sin lotes registrados en inventario físico
#### a) Pregunta del dominio
¿Qué códigos `SKU` están dados de alta en el catálogo `PRODUCTO` pero no tienen ningún lote almacenado en `INVENTARIO_FISICO`?

#### b) Expresión formal en Álgebra Relacional
$$\text{SKU\_Prod} \leftarrow \pi_{\text{SKU}}(\text{PRODUCTO})$$
$$\text{SKU\_Inv} \leftarrow \pi_{\text{SKU}}(\text{INVENTARIO\_FISICO})$$
$$\text{Resultado}_{A6} \leftarrow \text{SKU\_Prod} - \text{SKU\_Inv}$$

#### c) Representación en RelaX
```text
SKU_Prod = pi SKU (PRODUCTO)
SKU_Inv = pi SKU (INVENTARIO_FISICO)
SKU_Prod - SKU_Inv
```
> `[Insertar aquí la captura de RelaX mostrando el árbol de operadores y el resultado de Consulta A6]`

#### d) Consulta SQL equivalente en PostgreSQL 16
```sql
SELECT SKU FROM PRODUCTO
EXCEPT
SELECT SKU FROM INVENTARIO_FISICO
ORDER BY SKU;
```

---

## 3. Producto Cartesiano (1 consulta)

### Consulta A7 — Producto Cartesiano ($\times$): Combinación total de empleados y categorías del almacén
#### a) Pregunta del dominio
¿Cuál es el conjunto completo de pares posibles entre cada empleado (`ID_Empleado`, `Nombre_Emp`) y cada categoría automotriz (`ID_Categoria`, `Nombre_Cat`)?

#### b) Expresión formal en Álgebra Relacional
$$\text{Emp\_Proy} \leftarrow \rho_{\text{Nombre\_Emp} \leftarrow \text{Nombre}}\big(\pi_{\text{ID\_Empleado}, \text{Nombre}}(\text{EMPLEADO})\big)$$
$$\text{Cat\_Proy} \leftarrow \rho_{\text{Nombre\_Cat} \leftarrow \text{Nombre}}\big(\pi_{\text{ID\_Categoria}, \text{Nombre}}(\text{CATEGORIA})\big)$$
$$\text{Resultado}_{A7} \leftarrow \text{Emp\_Proy} \times \text{Cat\_Proy}$$

> **¿Por qué casi nunca se usa solo?** El producto cartesiano empareja indiscriminadamente cada tupla de la primera relación con todas las tuplas de la segunda ($|R| \times |S|$ filas, por ejemplo $20 \times 10 = 200$ combinaciones en el catálogo completo), sin verificar si existe un vínculo real de negocio. En la práctica casi siempre se acompaña de una selección ($\sigma$) o se reemplaza por una reunión ($\bowtie$).

#### c) Representación en RelaX
```text
Emp_Proy = rho Nombre_Emp <- Nombre (pi ID_Empleado, Nombre (EMPLEADO))
Cat_Proy = rho Nombre_Cat <- Nombre (pi ID_Categoria, Nombre (CATEGORIA))
Emp_Proy cross join Cat_Proy
```
> `[Insertar aquí la captura de RelaX mostrando el árbol de operadores y el resultado de Consulta A7]`

#### d) Consulta SQL equivalente en PostgreSQL 16
```sql
SELECT
    e.ID_Empleado,
    e.Nombre AS Nombre_Emp,
    c.ID_Categoria,
    c.Nombre AS Nombre_Cat
FROM EMPLEADO e
CROSS JOIN CATEGORIA c
ORDER BY e.ID_Empleado, c.ID_Categoria;
```