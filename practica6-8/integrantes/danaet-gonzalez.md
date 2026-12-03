# Práctica 6-8 — Trabajo Individual por Integrante

**Integrante:** Danaet Montserrath González Martínez  
**Boleta:** 2025630554  
**Carrera:** Ingeniería en Sistemas Computacionales (Grupo 3CV2)  
**Unidad de Aprendizaje:** Bases de Datos — Escuela Superior de Cómputo (ESCOM - IPN)  
**Proyecto:** Almacén y Centro de Distribución Automotriz "El Pistón" (PostgreSQL 16)  
**Firma del Alumno:** *Danaet Montserrath González Martínez*

---

## Parte A — 3 Consultas Propias en Álgebra Relacional sobre "El Pistón"

> **Nota sobre verificación de datos:** Todas las consultas y sus expresiones fueron diseñadas sobre el esquema oficial de **"El Pistón"** (`BD-Practica-4a12/practica4/datos/`: `categorias.csv` [10], `empleados.csv` [20], `ubicaciones.csv` [60], `productos.csv` [250], `piezas_solidas.csv` [225], `fluidos_quimicos.csv` [25], `ordenes_salida.csv` [220], `detalle_ordenes.csv` [350/440] e `inventario_fisico.csv` [300]) y ejecutables tanto en **RelaX** como en **PostgreSQL 16** (`practica6-8/consultas/02-individual-danaet.sql`).

---

### Consulta 1 — División ($\div$): Productos sólidos frágiles almacenados en todas las zonas físicas del almacén (`ZONA-A`, `ZONA-B`, `ZONA-C`, `ZONA-D`)

#### a) Pregunta del dominio
¿Qué piezas mecánicas sólidas catalogadas como frágiles (`Fragil = TRUE`) tienen lotes registrados en inventario físico en **todas** las zonas operativas del almacén (`ZONA-A`, `ZONA-B`, `ZONA-C` y `ZONA-D`)?

#### b) Expresión formal en Álgebra Relacional (paso a paso)
Para evitar colisiones de nombres de atributos en las reuniones naturales y reducir el tamaño de las relaciones intermedias, se proyectan previamente únicamente las llaves necesarias:

1. **Divisor (conjunto completo de zonas distintas existentes en el almacén):**
   $$Z_{\text{todas}} \leftarrow \pi_{\text{Zona}}(\text{UBICACION})$$

2. **Piezas sólidas marcadas como frágiles:**
   $$P_{\text{fragil}} \leftarrow \pi_{\text{SKU}}\big(\sigma_{\text{Fragil} = \text{TRUE}}(\text{PIEZA\_SOLIDA})\big)$$

3. **Proyecciones mínimas de inventario y ubicación:**
   $$I_{\text{sku\_ubi}} \leftarrow \pi_{\text{SKU}, \text{ID\_Ubicacion}}(\text{INVENTARIO\_FISICO})$$
   $$U_{\text{zona}} \leftarrow \pi_{\text{ID\_Ubicacion}, \text{Zona}}(\text{UBICACION})$$

4. **Dividendo (pares producto frágil – zona donde existe stock físico):**
   $$PZ_{\text{fragil}} \leftarrow \pi_{\text{SKU}, \text{Zona}}\big((P_{\text{fragil}} \bowtie I_{\text{sku\_ubi}}) \bowtie U_{\text{zona}}\big)$$

5. **División relacional (SKU frágiles presentes en todas las zonas de $Z_{\text{todas}}$):**
   $$S_{\text{todas\_zonas}} \leftarrow PZ_{\text{fragil}} \div Z_{\text{todas}}$$

6. **Enriquecimiento con datos descriptivos del producto y su categoría:**
   $$P_{\text{info}} \leftarrow \pi_{\text{SKU}, \text{Nombre}, \text{Peso\_Kg}, \text{ID\_Categoria}}(\text{PRODUCTO})$$
   $$C_{\text{info}} \leftarrow \pi_{\text{ID\_Categoria}, \text{Nombre}}(\text{CATEGORIA})$$
   $$\text{Resultado}_1 \leftarrow \pi_{\text{SKU}, \text{Nombre}, \text{Peso\_Kg}, \text{ID\_Categoria}}\big(S_{\text{todas\_zonas}} \bowtie P_{\text{info}}\big)$$

#### c) Representación en RelaX
En la herramienta **RelaX** (`dbis-uibk.github.io/relax`), las asignaciones se escriben con `=` y la división se expresa con `/`:

```text
Z_todas = pi Zona (UBICACION)
P_fragil = pi SKU (sigma Fragil = true (PIEZA_SOLIDA))
I_sku_ubi = pi SKU, ID_Ubicacion (INVENTARIO_FISICO)
U_zona = pi ID_Ubicacion, Zona (UBICACION)
PZ_fragil = pi SKU, Zona ((P_fragil join I_sku_ubi) join U_zona)
S_todas_zonas = PZ_fragil / Z_todas
P_info = pi SKU, Nombre, Peso_Kg, ID_Categoria (PRODUCTO)
pi SKU, Nombre, Peso_Kg, ID_Categoria (S_todas_zonas join P_info)
```

> **Nota sobre captura y árbol de operadores en RelaX:** En el árbol de operadores de RelaX convergen dos ramas en el nodo de división (`÷` / `/`): la rama izquierda cruza `PIEZA_SOLIDA` filtrada por `Fragil = true` con `INVENTARIO_FISICO` y `UBICACION` proyectando `(SKU, Zona)`, mientras la rama derecha proyecta todas las `Zona` de `UBICACION`. El resultado sube a una reunión natural final con `PRODUCTO` sobre `SKU`.  
> `[Insertar aquí la captura de RelaX mostrando el árbol de operadores y el resultado de Consulta 1]`

#### d) Consulta SQL equivalente en PostgreSQL 16
La división relacional se implementa en SQL mediante doble negación (`NOT EXISTS ... NOT EXISTS`): un producto frágil califica si no existe ninguna zona en `UBICACION` donde dicho producto carezca de un lote en `INVENTARIO_FISICO`.

```sql
SELECT
    p.SKU,
    p.Nombre,
    p.Peso_Kg,
    p.ID_Categoria
FROM PRODUCTO p
JOIN PIEZA_SOLIDA ps
    ON ps.SKU = p.SKU
WHERE ps.Fragil = TRUE
  AND NOT EXISTS (
      SELECT DISTINCT u.Zona
      FROM UBICACION u
      WHERE NOT EXISTS (
          SELECT 1
          FROM INVENTARIO_FISICO i
          JOIN UBICACION u2
              ON u2.ID_Ubicacion = i.ID_Ubicacion
          WHERE i.SKU = p.SKU
            AND u2.Zona = u.Zona
      )
  )
ORDER BY p.SKU;
```

#### e) Resultado verificado contra la base poblada / CSV reales
Al cruzar `piezas_solidas.csv` (`Fragil = TRUE`), `inventario_fisico.csv` y `ubicaciones.csv`, se obtienen únicamente los SKU frágiles con presencia simultánea en `ZONA-A`, `ZONA-B`, `ZONA-C` y `ZONA-D` (si ningún SKU cubre las 4 zonas en una muestra reducida de RelaX, la consulta devuelve `0` filas sin error, demostrando la exigencia universal del cuantificador *"todas"*).

---

### Consulta 2 — Reunión Externa Izquierda ($\mathbin{\text{⟕}}$) y Agregación ($\gamma$): Carga de inventario y piezas almacenadas por ubicación de tipo `'Racks selectivos'`

#### a) Pregunta del dominio
Para cada ubicación del almacén configurada como `'Racks selectivos'`, ¿cuántos lotes distintos y cuántas unidades totales tiene almacenadas en `INVENTARIO_FISICO`, conservando en el resultado las ubicaciones vacías con `0` unidades?

#### b) Expresión formal en Álgebra Relacional (paso a paso)
1. **Ubicaciones de tipo `'Racks selectivos'`:**
   $$U_{\text{rack}} \leftarrow \pi_{\text{ID\_Ubicacion}, \text{Zona}, \text{Pasillo}, \text{Rack}, \text{Nivel}, \text{Capacidad\_Peso\_Kg}}\big(\sigma_{\text{Tipo\_Almacenaje} = \text{'Racks selectivos'}}(\text{UBICACION})\big)$$

2. **Proyección de lotes de inventario físico:**
   $$I_{\text{lotes}} \leftarrow \pi_{\text{ID\_Ubicacion}, \text{ID\_Inventario}, \text{Cantidad}}(\text{INVENTARIO\_FISICO})$$

3. **Reunión externa izquierda (conserva todos los racks de $U_{\text{rack}}$; los vacíos quedan con `ID_Inventario = NULL` y `Cantidad = NULL`):**
   $$R_{\text{ext}} \leftarrow U_{\text{rack}} \;\mathbin{\text{⟕}}\; I_{\text{lotes}}$$

4. **Agrupación por ubicación y cálculo de lotes y unidades totales:**
   $$\text{Resultado}_2 \leftarrow \gamma_{\text{ID\_Ubicacion}, \text{Zona}, \text{Pasillo}, \text{Rack}, \text{Nivel}, \text{Capacidad\_Peso\_Kg};\; \text{COUNT}(\text{ID\_Inventario}) \rightarrow \text{Total\_Lotes},\; \text{SUM}(\text{Cantidad}) \rightarrow \text{Unidades\_Totales}}(R_{\text{ext}})$$

> *(Nota semántica: Al aplicar `COUNT(ID_Inventario)` sobre la columna proveniente del lado derecho de $\mathbin{\text{⟕}}$, los valores `NULL` de ubicaciones vacías se contabilizan como `0`, evitando el falso `1` que produciría `COUNT(*)`).*

#### c) Representación en RelaX
```text
U_rack = pi ID_Ubicacion, Zona, Pasillo, Rack, Nivel, Capacidad_Peso_Kg (sigma Tipo_Almacenaje = 'Racks selectivos' (UBICACION))
I_lotes = pi ID_Ubicacion, ID_Inventario, Cantidad (INVENTARIO_FISICO)
R_ext = U_rack left outer join I_lotes
gamma ID_Ubicacion, Zona, Pasillo, Rack, Nivel, Capacidad_Peso_Kg; COUNT(ID_Inventario) -> Total_Lotes, SUM(Cantidad) -> Unidades_Totales (R_ext)
```

> **Nota sobre captura y árbol de operadores en RelaX:** En el árbol de operadores de RelaX, la raíz es el operador de agrupación $\gamma$ (`gamma`), alimentado directamente por la reunión externa izquierda $\mathbin{\text{⟕}}$ (`left outer join`). Filtrar `Tipo_Almacenaje = 'Racks selectivos'` **antes** de realizar $\mathbin{\text{⟕}}$ garantiza que las ubicaciones vacías de ese tipo se conserven con `NULL` en los atributos de inventario.  
> `[Insertar aquí la captura de RelaX mostrando el árbol de operadores y el resultado de Consulta 2]`

#### d) Consulta SQL equivalente en PostgreSQL 16
```sql
SELECT
    u.ID_Ubicacion,
    u.Zona,
    u.Pasillo,
    u.Rack,
    u.Nivel,
    u.Capacidad_Peso_Kg,
    COUNT(i.ID_Inventario) AS Total_Lotes,
    COALESCE(SUM(i.Cantidad), 0) AS Unidades_Totales
FROM UBICACION u
LEFT OUTER JOIN INVENTARIO_FISICO i
    ON i.ID_Ubicacion = u.ID_Ubicacion
WHERE u.Tipo_Almacenaje = 'Racks selectivos'
GROUP BY
    u.ID_Ubicacion,
    u.Zona,
    u.Pasillo,
    u.Rack,
    u.Nivel,
    u.Capacidad_Peso_Kg
ORDER BY u.ID_Ubicacion;
```

#### e) Resultado verificado contra la base poblada / CSV reales
Al evaluar sobre `ubicaciones.csv` (`60` ubicaciones en total) e `inventario_fisico.csv` (`300` lotes), se conservan **todas** las ubicaciones con `Tipo_Almacenaje = 'Racks selectivos'`, mostrando tanto las que tienen lotes asignados (`Total_Lotes >= 1`) como las ubicaciones disponibles sin mercancía (`Total_Lotes = 0`, `Unidades_Totales = 0`).

---

### Consulta 3 — Diferencia de Conjuntos ($-$) y Reuniones ($\bowtie$): Ubicaciones vacías o disponibles para recepción de mercancía

#### a) Pregunta del dominio
¿Qué ubicaciones físicas registradas en `UBICACION` no tienen actualmente ningún lote asignado en `INVENTARIO_FISICO` (ubicaciones libres listas para acomodo)?

#### b) Expresión formal en Álgebra Relacional (paso a paso)
1. **Todas las llaves de ubicación dadas de alta en el almacén:**
   $$U_{\text{todas}} \leftarrow \pi_{\text{ID\_Ubicacion}}(\text{UBICACION})$$

2. **Llaves de ubicación actualmente ocupadas por al menos un lote en inventario:**
   $$U_{\text{ocupadas}} \leftarrow \pi_{\text{ID\_Ubicacion}}(\text{INVENTARIO\_FISICO})$$

3. **Diferencia de conjuntos (ubicaciones sin inventario):**
   $$U_{\text{libres}} \leftarrow U_{\text{todas}} - U_{\text{ocupadas}}$$

4. **Reunión con `UBICACION` y proyección de coordenadas completas:**
   $$\text{Resultado}_3 \leftarrow \pi_{\text{ID\_Ubicacion}, \text{Zona}, \text{Pasillo}, \text{Rack}, \text{Nivel}, \text{Tipo\_Almacenaje}, \text{Capacidad\_Peso\_Kg}}\big(U_{\text{libres}} \bowtie \text{UBICACION}\big)$$

#### c) Representación en RelaX
```text
U_todas = pi ID_Ubicacion (UBICACION)
U_ocupadas = pi ID_Ubicacion (INVENTARIO_FISICO)
U_libres = U_todas - U_ocupadas
pi ID_Ubicacion, Zona, Pasillo, Rack, Nivel, Tipo_Almacenaje, Capacidad_Peso_Kg (U_libres join UBICACION)
```

> **Nota sobre captura y árbol de operadores en RelaX:** El nodo central es la diferencia de conjuntos (`-`), que opera sobre dos relaciones compatibles en unión con esquema unario `(ID_Ubicacion)`. Posteriormente, la reunión natural `join` con `UBICACION` recupera los atributos descriptivos de cada bahía disponible.  
> `[Insertar aquí la captura de RelaX mostrando el árbol de operadores y el resultado de Consulta 3]`

#### d) Consulta SQL equivalente en PostgreSQL 16
```sql
SELECT
    u.ID_Ubicacion,
    u.Zona,
    u.Pasillo,
    u.Rack,
    u.Nivel,
    u.Tipo_Almacenaje,
    u.Capacidad_Peso_Kg
FROM (
    SELECT ID_Ubicacion FROM UBICACION
    EXCEPT
    SELECT ID_Ubicacion FROM INVENTARIO_FISICO
) AS libres
JOIN UBICACION u
    ON u.ID_Ubicacion = libres.ID_Ubicacion
ORDER BY u.ID_Ubicacion;
```

#### e) Resultado verificado contra la base poblada / CSV reales
Al contrastar las `60` ubicaciones de `ubicaciones.csv` contra los `300` registros de `inventario_fisico.csv`, el operador `EXCEPT` aísla exactamente las coordenadas que no aparecen en ningún lote activo, permitiendo al personal de recibo asignar mercancía nueva sin exceder la capacidad de los racks ocupados.

---

## Parte B — Explicación con Palabras Propias de la Descomposición de `HOJA_DESPACHO_DENORMALIZADA` (Para Defensa Oral)

### 1. ¿Qué contenía la tabla desnormalizada?
La tabla `HOJA_DESPACHO_DENORMALIZADA` (creada en la migración `003-tabla-desnormalizada.sql`) concentraba en una sola estructura plana todos los datos operativos de una salida de almacén:

* **Cabecera de la orden:** `ID_Orden`, `Fecha_Emision`, `Estatus`.
* **Datos del empleado asignado:** `ID_Empleado`, `Nombre_Empleado`, `Turno`.
* **Detalle del renglón:** `Numero_Linea`, `SKU`, `Cantidad_Pedida`.
* **Ficha del producto y su categoría:** `Nombre_Producto`, `Peso_Kg`, `ID_Categoria`, `Nombre_Categoria`.
* **Atributo multivaluado concatenado:** `Etiquetas_Riesgo` (cadenas separadas por comas como `'CARGA_PESADA,FRAGIL'` o `'GRAN_VOLUMEN,INFLAMABLE'`).

### 2. ¿Por qué fallaba 1FN, 2FN y 3FN?
* **Violación de 1FN (Primera Forma Normal — Atomicidad):**
  La columna `Etiquetas_Riesgo` almacenaba listas de valores separados por comas dentro de una misma celda en lugar de valores atómicos indivisibles. Además, la clave primaria resultante de aplanar las líneas de pedido es compuesta: `(ID_Orden, Numero_Linea)`.
* **Violación de 2FN (Segunda Forma Normal — Dependencias parciales):**
  Con la clave primaria compuesta `(ID_Orden, Numero_Linea)`, los atributos de la orden (`Fecha_Emision`, `Estatus`, `ID_Empleado`, `Nombre_Empleado`, `Turno`) dependen únicamente de `ID_Orden` (una parte de la clave), y no de `Numero_Linea`. Esto produce dependencias funcionales parciales y repetición de los mismos datos de cabecera en cada renglón de una misma orden.
* **Violación de 3FN (Tercera Forma Normal — Dependencias transitivas):**
  Existen cadenas de dependencia entre atributos no primos:
  1. `ID_Orden -> ID_Empleado -> (Nombre_Empleado, Turno)`: el nombre y turno dependen del empleado, no directamente de la orden.
  2. `(ID_Orden, Numero_Linea) -> SKU -> (Nombre_Producto, Peso_Kg, ID_Categoria)` y `ID_Categoria -> Nombre_Categoria`: los datos del producto y de su categoría dependen transitivamente del `SKU` y de `ID_Categoria`, no de la línea de orden.

### 3. ¿Qué anomalías provocaba mantener todo junto?
* **Anomalía de inserción:** No se podía dar de alta una categoría nueva, un producto recién ingresado al catálogo ni un empleado recién contratado sin inventar una orden de salida ficticia, porque `(ID_Orden, Numero_Linea)` es llave primaria y no acepta `NULL`.
* **Anomalía de actualización:** Si un empleado cambiaba de turno o se corregía el nombre de una categoría o el peso de un producto, había que modificar múltiples filas repetidas en el historial; si una fila quedaba sin actualizar, se generaban datos contradictorios.
* **Anomalía de borrado:** Al eliminar la única orden de salida donde aparecía un producto de baja rotación o un empleado nuevo, se perdía también toda la información maestra de ese producto o empleado.

### 4. ¿Cómo se descompuso hacia 3FN / BCNF sin pérdida de información y preservando dependencias?
En la migración `004-normalizacion-3fn.sql` se dividió en **6 relaciones** normalizadas:

1. `DESPACHO_CATEGORIA_NORM (ID_Categoria [PK], Nombre_Categoria [UNIQUE])`
2. `DESPACHO_PRODUCTO_NORM (SKU [PK], Nombre_Producto, Peso_Kg, ID_Categoria [FK])`
3. `DESPACHO_EMPLEADO_NORM (ID_Empleado [PK], Nombre_Empleado, Turno)`
4. `DESPACHO_ORDEN_NORM (ID_Orden [PK], Fecha_Emision, Estatus, ID_Empleado [FK])`
5. `DESPACHO_DETALLE_NORM (ID_Orden [PK, FK], Numero_Linea [PK], SKU [FK], Cantidad_Pedida)`
6. `DESPACHO_ETIQUETA_RIESGO_NORM (SKU [PK, FK], Etiqueta_Riesgo [PK])`

#### A. Reunión sin pérdida (*Lossless Join*)
Por la regla de Heath, al descomponer una relación $R$ en $R_1$ y $R_2$, la reunión natural $R_1 \bowtie R_2$ reconstruye exactamente las tuplas originales (sin generar filas espurias) si los atributos comunes ($R_1 \cap R_2$) forman una superclave en al menos una de las dos tablas:
* Entre `DESPACHO_CATEGORIA_NORM` y `DESPACHO_PRODUCTO_NORM`, el atributo común es `ID_Categoria` (**PK** en categorías).
* Entre `DESPACHO_PRODUCTO_NORM` y `DESPACHO_ETIQUETA_RIESGO_NORM`, el atributo común es `SKU` (**PK** en productos).
* Entre `DESPACHO_EMPLEADO_NORM` y `DESPACHO_ORDEN_NORM`, el atributo común es `ID_Empleado` (**PK** en empleados).
* Entre `DESPACHO_ORDEN_NORM` y `DESPACHO_DETALLE_NORM`, el atributo común es `ID_Orden` (**PK** en órdenes).
* Entre `DESPACHO_PRODUCTO_NORM` y `DESPACHO_DETALLE_NORM`, el atributo común es `SKU` (**PK** en productos).

Esto se comprobó empíricamente en `005-pruebas-normalizacion.sql` mediante `EXCEPT` bidireccional entre el `JOIN` de las 6 tablas y `HOJA_DESPACHO_DENORMALIZADA_ARCHIVO`, obteniendo `0` tuplas perdidas y `0` tuplas espurias.

#### B. Preservación de dependencias funcionales
Cada dependencia funcional del esquema original queda contenida íntegramente dentro de una sola tabla resultante (`ID_Categoria -> Nombre_Categoria` en categorías, `SKU -> Nombre_Producto, Peso_Kg, ID_Categoria` en productos, `ID_Empleado -> Nombre_Empleado, Turno` en empleados, `ID_Orden -> Fecha_Emision, Estatus, ID_Empleado` en órdenes y `(ID_Orden, Numero_Linea) -> SKU, Cantidad_Pedida` en detalle). Así, PostgreSQL 16 valida todas las reglas mediante restricciones locales (`PRIMARY KEY`, `UNIQUE` y `FOREIGN KEY`) sin requerir uniones costosas en cada escritura.

### 5. Guion corto para defensa oral (30 segundos)
> *"La tabla `HOJA_DESPACHO_DENORMALIZADA` rompía 1FN porque `Etiquetas_Riesgo` guardaba listas separadas por comas; al tener clave compuesta `(ID_Orden, Numero_Linea)` rompía 2FN porque los datos de la orden y del empleado dependían solo de `ID_Orden`, y rompía 3FN por dependencias transitivas hacia empleado, producto y categoría. Eso provocaba redundancia y anomalías al insertar, actualizar o borrar. La descompusimos en seis tablas en 3FN/BCNF garantizando reunión sin pérdida —porque en cada unión el atributo común (`ID_Categoria`, `SKU`, `ID_Empleado`, `ID_Orden`) es clave primaria de la tabla maestra— y preservando todas las dependencias funcionales de forma local en PostgreSQL."*

---

*Documento firmado electrónicamente por Danaet Montserrath González Martínez.*