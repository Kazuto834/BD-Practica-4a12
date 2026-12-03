# Práctica 6–8: Pautas de Diseño, Dependencias Funcionales y Normalización

**Proyecto:** Sistema de Gestión de Almacén y Centro de Distribución Automotriz **"El Pistón"**  
**Motor:** PostgreSQL 16  
**Carrera / Grupo:** Ingeniería en Sistemas Computacionales (Plan 2020) — 3CV2 (ESCOM - IPN)  
**Equipo:**
* Garcia Castillo Mario
* González Martínez Danaet Montserrath
* Islas Ramirez Diego

**Fuentes de esquema analizadas (solo lectura):**
* [`01-esquema.sql`](file:///c:/Users/mario/OneDrive/Escritorio/IPN/escom/BD%20hurtado/BD-Practica-4a12/entorno/db/init/01-esquema.sql)
* [`001-dominios.sql`](file:///c:/Users/mario/OneDrive/Escritorio/IPN/escom/BD%20hurtado/BD-Practica-4a12/practica4/migraciones/001-dominios.sql)
* [`002-referencias.sql`](file:///c:/Users/mario/OneDrive/Escritorio/IPN/escom/BD%20hurtado/BD-Practica-4a12/practica5/migraciones/002-referencias.sql)

---

## Ejercicio 1.1. Pautas de Diseño Relacional

En el diseño relacional formal (Elmasri & Navathe, 2016; Silberschatz et al., 2020), existen **cuatro pautas informales** para evaluar la calidad estructural de un esquema antes y después de aplicar la teoría de normalización:

1. **Pauta 1 — Semántica clara de los atributos:** Cada tabla debe representar un único concepto (entidad o relación) de modo que el significado de cada tupla y cada columna pueda enunciarse de forma directa mediante la frase *«Cada fila es…»* sin mezclar atributos de entidades ajenas.
2. **Pauta 2 — Reducción de redundancia y eliminación de anomalías:** El diseño no debe provocar anomalías de **inserción** (no poder registrar un concepto independiente sin fabricar otro), **actualización** (tener que editar múltiples filas por un solo dato maestro con riesgo de inconsistencia) ni **borrado** (perder información de una entidad al eliminar la última ocurrencia de otra).
3. **Pauta 3 — Mínimo de valores nulos (`NULL`):** Deben evitarse columnas que solo apliquen a un subconjunto de tuplas y queden en `NULL` en la mayoría de los registros, separando especializaciones o atributos opcionales cuando sea necesario.
4. **Pauta 4 — Ausencia de tuplas espurias:** Toda descomposición debe poder reconstruirse mediante reuniones naturales (`JOIN`) sobre claves primarias o candidatas ligadas a claves foráneas, sin generar filas fantasma que no existían en la realidad del dominio.

### Revisión tabla por tabla (las 9 relaciones de «El Pistón»)

#### 1. `CATEGORIA(ID_Categoria, Nombre, Nivel_Prioridad)`
* **«Cada fila es…»** una familia o categoría maestra de refacciones automotrices en el catálogo del centro de distribución, con su nombre comercial irrepetible y su nivel de prioridad logística (1 a 5).
* **Pauta 1 (Semántica clara):** **Cumple.** Todos los atributos describen exclusivamente a la categoría.
* **Pauta 2 (Sin anomalías):** **Cumple.** Pueden insertarse, actualizarse o borrarse categorías (respetando `ON DELETE RESTRICT` si tienen productos) sin duplicar datos ni alterar otras entidades; `uq_categoria_nombre` impide sinónimos duplicados.
* **Pauta 3 (Pocos nulos):** **Cumple.** Las 3 columnas son `NOT NULL`.
* **Pauta 4 (Sin tuplas espurias):** **Cumple.** Es entidad fuerte referenciada por `PRODUCTO(ID_Categoria)` mediante llave primaria.

#### 2. `EMPLEADO(ID_Empleado, Nombre, Turno, Certificacion_Montacargas)`
* **«Cada fila es…»** un trabajador operativo del almacén identificado por su número de nómina único, con su nombre completo, turno laboral oficial y certificación STPS de montacargas.
* **Pauta 1 (Semántica clara):** **Cumple.** Representa únicamente al personal operativo.
* **Pauta 2 (Sin anomalías):** **Cumple.** Cambiar el turno o la certificación de un empleado toca exactamente una fila.
* **Pauta 3 (Pocos nulos):** **Cumple.** Todas las columnas son `NOT NULL`.
* **Pauta 4 (Sin tuplas espurias):** **Cumple.** Se enlaza mediante `ID_Empleado` (PK) hacia `ORDEN_SALIDA(ID_Empleado)`.
* **Detalle menor:** No posee un identificador gubernamental único adicional (p. ej. CURP/RFC) separado de `ID_Empleado`; se asume por regla de negocio que `ID_Empleado` es el folio único de nómina emitido por Recursos Humanos.

#### 3. `UBICACION(ID_Ubicacion, Zona, Pasillo, Rack, Nivel, Capacidad_Peso_Kg, Tipo_Almacenaje)`
* **«Cada fila es…»** una celda o bahía física irrepetible dentro del almacén definida por su coordenada espacial `(Zona, Pasillo, Rack, Nivel)`, junto con su límite estructural de carga en kg y su modalidad de estiba.
* **Pauta 1 (Semántica clara):** **Cumple.** Describe exclusivamente un espacio físico de almacenaje.
* **Pauta 2 (Sin anomalías):** **Cumple.** Gracias a `uq_ubicacion_posicion_espacial` en `001-dominios.sql`, no pueden darse de alta dos `ID_Ubicacion` distintos para la misma coordenada física, evitando inconsistencias de capacidad en el trigger `fn_validar_capacidad_ubicacion`.
* **Pauta 3 (Pocos nulos):** **Cumple.** Las 7 columnas son `NOT NULL`.
* **Pauta 4 (Sin tuplas espurias):** **Cumple.** Su clave primaria `ID_Ubicacion` y su clave natural única `(Zona, Pasillo, Rack, Nivel)` garantizan reuniones exactas.
* **Detalle de diseño:** Si por regla operativa toda una `Zona` estuviera restringida a un único `Tipo_Almacenaje`, existiría dependencia transitiva `Zona -> Tipo_Almacenaje`; sin embargo, en el dominio de «El Pistón» una misma zona (p. ej. `ZONA-A`) alberga estantería pesada, racks selectivos y material peligroso, por lo que `Tipo_Almacenaje` depende de la celda completa y no solo de `Zona`.

#### 4. `PRODUCTO(SKU, Nombre, Largo_cm, Ancho_cm, Alto_cm, Peso_Kg, ID_Categoria)`
* **«Cada fila es…»** un artículo distinto del catálogo maestro de refacciones automotrices (supertipo), identificado por su código `SKU`, con sus dimensiones físicas, masa neta y la categoría a la que pertenece.
* **Pauta 1 (Semántica clara):** **Cumple.** Agrupa únicamente los atributos comunes a toda refacción o fluido.
* **Pauta 2 (Sin anomalías):** **Cumple.** El catálogo maestro está desacoplado de las órdenes y del inventario físico.
* **Pauta 3 (Pocos nulos):** **Cumple** en cuanto a sus columnas (`NOT NULL`), precisamente gracias a haber extraído los atributos específicos a `PIEZA_SOLIDA` y `FLUIDO_QUIMICO`.
* **Pauta 4 (Sin tuplas espurias):** **Cumple.**
* **Riesgo estructural (Herencia disjunta sin discriminante):** En `01-esquema.sql`, la especialización `PRODUCTO` $\to$ {`PIEZA_SOLIDA`, `FLUIDO_QUIMICO`} se implementó sin columna discriminante (p. ej., `Tipo_Producto`) ni restricción cruzada en PostgreSQL que imponga **disjunción** y **completitud**. En consecuencia, a nivel puro de DDL nada impide insertar el mismo `SKU` simultáneamente en `PIEZA_SOLIDA` y en `FLUIDO_QUIMICO` (solapamiento inválido), o dejar un `PRODUCTO` sin fila en ninguno de los dos subtipos (especialización incompleta). Además, consultar el catálogo consolidado exige `LEFT JOIN` hacia ambos subtipos, introduciendo `NULL` temporales en la vista de lectura (aunque las tablas físicas base no almacenan nulos).

#### 5. `PIEZA_SOLIDA(SKU, Material_Fabricacion, Fragil)`
* **«Cada fila es…»** la especialización física de un producto sólido del catálogo que detalla su material de fabricación y si requiere empaque especial por fragilidad.
* **Pauta 1 (Semántica clara):** **Cumple.** Contiene solo propiedades inherentes a piezas sólidas.
* **Pauta 2 (Sin anomalías):** **Cumple.** Su PK/FK `SKU` sincroniza borrados y actualizaciones con `PRODUCTO` (`ON DELETE CASCADE ON UPDATE CASCADE`).
* **Pauta 3 (Pocos nulos):** **Cumple.** Evita que `Material_Fabricacion` y `Fragil` existan como nulos en lubricantes/químicos.
* **Pauta 4 (Sin tuplas espurias):** **Cumple.** Relación 1:1 parcial con `PRODUCTO` vía PK `SKU`.
* **Riesgo:** Comparte la ausencia de verificación de disjunción mutua con `FLUIDO_QUIMICO` señalada arriba.

#### 6. `FLUIDO_QUIMICO(SKU, Volumen_Mililitros, Nivel_Inflamabilidad, Requiere_Refrigeracion)`
* **«Cada fila es…»** la especialización técnica de un producto líquido o químico del catálogo con su volumen neto en mililitros, clasificación NFPA 704 (0–4) y requerimiento de refrigeración.
* **Pauta 1 (Semántica clara):** **Cumple.** Modela exclusivamente propiedades químicas/volumétricas.
* **Pauta 2 (Sin anomalías):** **Cumple.** PK/FK `SKU` con `ON DELETE CASCADE ON UPDATE CASCADE`.
* **Pauta 3 (Pocos nulos):** **Cumple.** Evita nulos en piezas sólidas.
* **Pauta 4 (Sin tuplas espurias):** **Cumple.** Relación 1:1 parcial con `PRODUCTO` vía PK `SKU`.
* **Riesgo:** Mismo riesgo de falta de discriminante/disjunción frente a `PIEZA_SOLIDA`.

#### 7. `ORDEN_SALIDA(ID_Orden, Fecha_Emision, Estatus, ID_Empleado)`
* **«Cada fila es…»** una cabecera de orden de surtimiento y despacho emitida en una fecha y hora determinada, con su estatus operativo vigente y el empleado responsable de prepararla.
* **Pauta 1 (Semántica clara):** **Cumple.** Separa limpiamente la cabecera de la orden respecto a sus renglones de detalle.
* **Pauta 2 (Sin anomalías):** **Cumple.** Los datos del empleado (`Nombre`, `Turno`) no se replican aquí, sino que se referencian vía `ID_Empleado`.
* **Pauta 3 (Pocos nulos):** **Cumple.** Todas las columnas son `NOT NULL`.
* **Pauta 4 (Sin tuplas espurias):** **Cumple.**
* **Detalle menor de consistencia entre capas:** `001-dominios.sql` define los valores de `Estatus` como `('Pendiente', 'En picking', 'Empacado', 'Despachado', 'Cancelado')` (coherentes con `ordenes_salida.csv`), mientras que el script posterior `03-triggers.sql` usa `('Pendiente', 'En Proceso', 'Completada', 'Cancelada')`. No afecta las pautas relacionales, pero debe homologarse en la capa de triggers.

#### 8. `DETALLE_ORDEN(ID_Orden, Numero_Linea, SKU, Cantidad_Pedida)`
* **«Cada fila es…»** un renglón específico (`Numero_Linea`) dentro de una orden de salida que especifica un único producto (`SKU`) y la cantidad de unidades solicitadas (`Cantidad_Pedida`).
* **Pauta 1 (Semántica clara):** **Cumple.** Modela la relación M:N con atributos (`Cantidad_Pedida`, `Numero_Linea`) entre `ORDEN_SALIDA` y `PRODUCTO`.
* **Pauta 2 (Sin anomalías):** **Cumple.** No almacena `Nombre` ni `Peso_Kg` del producto ni `Fecha_Emision` de la orden.
* **Pauta 3 (Pocos nulos):** **Cumple.** Todas las columnas son `NOT NULL`.
* **Pauta 4 (Sin tuplas espurias):** **Cumple.** Tanto `(ID_Orden, Numero_Linea)` como `(ID_Orden, SKU)` (`uq_detalle_orden_producto`) identifican de forma única cada renglón.
* **Detalle operativo:** La secuencia de `Numero_Linea` solo valida `Numero_Linea >= 1` (`chk_detalle_linea_positiva`), sin forzar continuidad sin huecos (1, 2, 3…), y la regla `uq_detalle_orden_producto` exige acumular cantidades en una sola línea por `SKU` dentro de la misma orden.

#### 9. `INVENTARIO_FISICO(SKU, ID_Ubicacion, ID_Inventario, Cantidad, Fecha_Ingreso)`
* **«Cada fila es…»** un lote o partida física (`ID_Inventario`) de un producto (`SKU`) recibida en una `Fecha_Ingreso` específica y resguardada en una bahía (`ID_Ubicacion`) con su existencia actual (`Cantidad`).
* **Pauta 1 (Semántica clara):** **Cumple con observación de granularidad.** Modela existencias físicas por lote de entrada en una ubicación.
* **Pauta 2 (Sin anomalías):** **Cumple con observación.** En `01-esquema.sql` la FK `fk_inventario_producto` tenía `ON DELETE CASCADE` (riesgo de borrar existencias activas al eliminar un SKU), pero fue corregida a `ON DELETE RESTRICT` en `002-referencias.sql`.
* **Pauta 3 (Pocos nulos):** **Cumple.** Las 5 columnas son `NOT NULL`.
* **Pauta 4 (Sin tuplas espurias):** **Cumple**, pues `(SKU, ID_Inventario)` es PK y las reuniones hacia `PRODUCTO` y `UBICACION` se efectúan por sus claves primarias.
* **Riesgo / detalle de diseño (`(SKU, ID_Inventario)` vs `(SKU, ID_Ubicacion)` vs `ID_Inventario` global):**
  1. Si la regla del negocio concibe `ID_Inventario` como un **número de lote parcial por producto** (entidad débil bajo `PRODUCTO`: lote 1, 2, 3 de cada `SKU`), la clave compuesta `(SKU, ID_Inventario)` es correcta y ventajosa frente a `(SKU, ID_Ubicacion)`, porque permite alojar **múltiples lotes con distinta `Fecha_Ingreso`** del mismo `SKU` en la misma ubicación (trazabilidad PEPS/FIFO).
  2. Sin embargo, si `ID_Inventario` se generara como **folio secuencial global único** (como ocurre en el generador de prueba `inventario_fisico.csv`, donde `ID_Inventario` corre de `1` a `300`), entonces en los datos `ID_Inventario` bastaría por sí solo como clave, haciendo redundante a `SKU` dentro de la PK `(SKU, ID_Inventario)`. En ese escenario convendría o bien usar `ID_Inventario` como PK única (con `UNIQUE (SKU, ID_Ubicacion, Fecha_Ingreso)` si aplica), o bien reiniciar `ID_Inventario` por `SKU` (`1, 2, ...` por producto) para que la clave débil compuesta sea estrictamente minimal también en los datos.
  3. Además, permitir múltiples filas con el mismo `(SKU, ID_Ubicacion)` obliga al trigger `fn_validar_capacidad_ubicacion` a sumar todos los lotes de esa ubicación en cada movimiento.

### Matriz resumen de cumplimiento de las 4 pautas

| Tabla | Pauta 1: Semántica | Pauta 2: Sin anomalías | Pauta 3: Pocos nulos | Pauta 4: Sin espurias | Detalle / Riesgo principal |
| :--- | :---: | :---: | :---: | :---: | :--- |
| `CATEGORIA` | Cumple | Cumple | Cumple | Cumple | Dos claves candidatas (`ID_Categoria` y `Nombre`). |
| `EMPLEADO` | Cumple | Cumple | Cumple | Cumple | Sin identificador laboral externo separado de `ID_Empleado`. |
| `UBICACION` | Cumple | Cumple | Cumple | Cumple | Clave natural `(Zona, Pasillo, Rack, Nivel)` asegurada con `UNIQUE`. |
| `PRODUCTO` | Cumple | Cumple | Cumple | Cumple | **Riesgo:** herencia disjunta sin columna discriminante. |
| `PIEZA_SOLIDA` | Cumple | Cumple | Cumple | Cumple | **Riesgo:** no hay constraint cruzada de disjunción con `FLUIDO_QUIMICO`. |
| `FLUIDO_QUIMICO` | Cumple | Cumple | Cumple | Cumple | **Riesgo:** no hay constraint cruzada de disjunción con `PIEZA_SOLIDA`. |
| `ORDEN_SALIDA` | Cumple | Cumple | Cumple | Cumple | Diferencia de catálogo `Estatus` entre `001-dominios.sql` y `03-triggers.sql`. |
| `DETALLE_ORDEN` | Cumple | Cumple | Cumple | Cumple | Dos claves candidatas: `(ID_Orden, Numero_Linea)` y `(ID_Orden, SKU)`. |
| `INVENTARIO_FISICO` | Cumple* | Cumple* | Cumple | Cumple | **Detalle:** granularidad `(SKU, ID_Inventario)` como lote parcial vs `(SKU, ID_Ubicacion)` o folio global. |

---

## Ejercicio 1.2. Las Dependencias Funcionales

### 1.2.1 Conjunto $F$ de dependencias funcionales del esquema (derivado de reglas de negocio)

**Desambiguación de atributos homónimos:** En el esquema existen tres columnas llamadas `Nombre` en tablas distintas (`CATEGORIA`, `EMPLEADO`, `PRODUCTO`). Para formular un conjunto global consistente $F$ sin colisiones semánticas ni transitividades falsas, denotamos:
* `Nombre_Cat` $\equiv$ `CATEGORIA.Nombre`
* `Nombre_Emp` $\equiv$ `EMPLEADO.Nombre`
* `Nombre_Prod` $\equiv$ `PRODUCTO.Nombre`

El universo de atributos del esquema es $U$ (35 atributos):
$$U = \{\text{ID\_Categoria}, \text{Nombre\_Cat}, \text{Nivel\_Prioridad}, \text{ID\_Empleado}, \text{Nombre\_Emp}, \text{Turno}, \text{Certificacion\_Montacargas},$$
$$\text{ID\_Ubicacion}, \text{Zona}, \text{Pasillo}, \text{Rack}, \text{Nivel}, \text{Capacidad\_Peso\_Kg}, \text{Tipo\_Almacenaje},$$
$$\text{SKU}, \text{Nombre\_Prod}, \text{Largo\_cm}, \text{Ancho\_cm}, \text{Alto\_cm}, \text{Peso\_Kg}, \text{Material\_Fabricacion}, \text{Fragil},$$
$$\text{Volumen\_Mililitros}, \text{Nivel\_Inflamabilidad}, \text{Requiere\_Refrigeracion}, \text{ID\_Orden}, \text{Fecha\_Emision}, \text{Estatus},$$
$$\text{Numero\_Linea}, \text{Cantidad\_Pedida}, \text{ID\_Inventario}, \text{Cantidad}, \text{Fecha\_Ingreso}\}$$

*(Nota técnica sobre subtipos: las dependencias $f_7$ y $f_8$ aplican respectivamente sobre las relaciones de especialización `PIEZA_SOLIDA` y `FLUIDO_QUIMICO`, ambas indexadas por `SKU`.)*

A partir exclusivamente de las **reglas del negocio** y restricciones declaradas en `01-esquema.sql` y `001-dominios.sql` (nunca deducidas de filas de ejemplo), se obtiene el conjunto $F$:

| ID | Dependencia Funcional | Tabla(s) | Regla de Negocio que la Justifica |
| :--- | :--- | :--- | :--- |
| $f_1$ | $\text{ID\_Categoria} \to \text{Nombre\_Cat}, \text{Nivel\_Prioridad}$ | `CATEGORIA` | Cada código de categoría identifica una única familia comercial de refacciones y su prioridad operativa de reabastecimiento (1 a 5). |
| $f_2$ | $\text{Nombre\_Cat} \to \text{ID\_Categoria}, \text{Nivel\_Prioridad}$ | `CATEGORIA` | Por política de catálogo (`uq_categoria_nombre`), no existen dos categorías con el mismo nombre; el nombre determina unívocamente su identificador y prioridad. |
| $f_3$ | $\text{ID\_Empleado} \to \text{Nombre\_Emp}, \text{Turno}, \text{Certificacion\_Montacargas}$ | `EMPLEADO` | Cada número de nómina único asigna un único trabajador con su nombre, turno contractual y certificación STPS. |
| $f_4$ | $\text{ID\_Ubicacion} \to \text{Zona}, \text{Pasillo}, \text{Rack}, \text{Nivel}, \text{Capacidad\_Peso\_Kg}, \text{Tipo\_Almacenaje}$ | `UBICACION` | Cada identificador de celda determina sus cuatro coordenadas físicas, su capacidad máxima estructural y su modalidad de estiba. |
| $f_5$ | $\text{Zona}, \text{Pasillo}, \text{Rack}, \text{Nivel} \to \text{ID\_Ubicacion}, \text{Capacidad\_Peso\_Kg}, \text{Tipo\_Almacenaje}$ | `UBICACION` | En la geometría tridimensional del almacén (`uq_ubicacion_posicion_espacial`), una coordenada física es irrepetible e identifica una única bahía con su capacidad y tipo. |
| $f_6$ | $\text{SKU} \to \text{Nombre\_Prod}, \text{Largo\_cm}, \text{Ancho\_cm}, \text{Alto\_cm}, \text{Peso\_Kg}, \text{ID\_Categoria}$ | `PRODUCTO` | Todo código SKU automotriz identifica un único producto maestro, sus dimensiones físicas, su masa neta y la categoría a la que pertenece. |
| $f_7$ | $\text{SKU} \to \text{Material\_Fabricacion}, \text{Fragil}$ | `PIEZA_SOLIDA` | Todo producto clasificado como pieza sólida posee un único material de fabricación registrado y una bandera fija de fragilidad. |
| $f_8$ | $\text{SKU} \to \text{Volumen\_Mililitros}, \text{Nivel\_Inflamabilidad}, \text{Requiere\_Refrigeracion}$ | `FLUIDO_QUIMICO` | Todo producto clasificado como fluido químico posee un volumen nominal de envase, una clase NFPA 704 y una condición fija de refrigeración. |
| $f_9$ | $\text{ID\_Orden} \to \text{Fecha\_Emision}, \text{Estatus}, \text{ID\_Empleado}$ | `ORDEN_SALIDA` | Cada folio de orden de salida se emite en una sola marca temporal, mantiene un único estado vigente y está asignado a un único operador responsable. |
| $f_{10}$ | $\text{ID\_Orden}, \text{Numero\_Linea} \to \text{SKU}, \text{Cantidad\_Pedida}$ | `DETALLE_ORDEN` | Dentro de una orden, cada número de línea señala exactamente un artículo solicitado y la cantidad requerida en ese renglón. |
| $f_{11}$ | $\text{ID\_Orden}, \text{SKU} \to \text{Numero\_Linea}, \text{Cantidad\_Pedida}$ | `DETALLE_ORDEN` | Por regla de consolidación (`uq_detalle_orden_producto`), un SKU solo puede aparecer una vez por orden, determinando su línea y cantidad pedida. |
| $f_{12}$ | $\text{SKU}, \text{ID\_Inventario} \to \text{ID\_Ubicacion}, \text{Cantidad}, \text{Fecha\_Ingreso}$ | `INVENTARIO_FISICO` | Cada partida o lote (`ID_Inventario`) de un producto (`SKU`) reside en una ubicación física concreta, con una existencia contada y una fecha de recepción. |
| $f_{13}$ | $\text{ID\_Orden}, \text{Numero\_Linea} \to \text{ID\_Empleado}$ | `DETALLE_ORDEN` + `ORDEN_SALIDA` | Regla documental operativa: cada renglón de despacho hereda al único empleado responsable asignado a la cabecera de su orden. |
| $f_{14}$ | $\text{SKU}, \text{ID\_Inventario} \to \text{ID\_Categoria}$ | `INVENTARIO_FISICO` + `PRODUCTO` | Regla logística operativa: cada lote físico de un SKU queda clasificado en la categoría maestra de dicho SKU. |

**¿Por qué NO se incluyen otras dependencias que podrían parecer ciertas en los datos de ejemplo?**
* $\text{Nombre\_Emp} \not\to \text{ID\_Empleado}$: Dos trabajadores distintos pueden ser homónimos.
* $\text{Nombre\_Prod} \not\to \text{SKU}$: Dos SKUs distintos o presentaciones equivalentes podrían compartir descripción comercial (no hay `UNIQUE(Nombre)` en `PRODUCTO`).
* $\text{Zona} \not\to \text{Tipo\_Almacenaje}$: Dentro de una misma zona coexisten racks selectivos, estantería pesada y material peligroso.
* $\text{ID\_Inventario} \not\to \text{SKU}$: Por regla del esquema (`PRIMARY KEY (SKU, ID_Inventario)`), `ID_Inventario` es la clave parcial del lote respecto al `SKU` (dos SKUs distintos pueden tener ambos su lote `1`), aunque un script de semillas haya usado consecutivos `1..300`.
* $\text{SKU}, \text{ID\_Ubicacion} \not\to \text{ID\_Inventario}, \text{Fecha\_Ingreso}$: Un mismo `SKU` puede almacenarse en la misma `ID_Ubicacion` en dos lotes recibidos en fechas distintas.

---

### 1.2.2 Cálculo paso a paso del cierre de atributos ($X^+$) y claves candidatas de cada tabla

Aplicaremos la clasificación sistemática de atributos sobre las DFs proyectadas en cada tabla:
* **L (Solo izquierda):** aparece únicamente en determinantes $\implies$ **debe pertenecer a toda clave candidata**.
* **M (Ambos lados):** aparece tanto en determinantes como en dependientes $\implies$ puede o no formar parte de una clave candidata.
* **R (Solo derecha):** aparece únicamente como dependiente $\implies$ **nunca forma parte de ninguna clave candidata** (salvo si no hubiera DFs no triviales).

#### 1. `CATEGORIA(ID_Categoria, Nombre_Cat, Nivel_Prioridad)`
DFs internas: $\text{ID\_Categoria} \to \text{Nombre\_Cat}, \text{Nivel\_Prioridad}$ y $\text{Nombre\_Cat} \to \text{ID\_Categoria}, \text{Nivel\_Prioridad}$.
* Clasificación: `L` = $\emptyset$; `M` = $\{\text{ID\_Categoria}, \text{Nombre\_Cat}\}$; `R` = $\{\text{Nivel\_Prioridad}\}$.
* Prueba sobre atributos de `M`:
  1. $X = \{\text{ID\_Categoria}\}$:
     * Iteración 0: $X^{(0)} = \{\text{ID\_Categoria}\}$
     * Iteración 1 (por $f_1$): $X^{(1)} = \{\text{ID\_Categoria}, \text{Nombre\_Cat}, \text{Nivel\_Prioridad}\} = R_{\text{CATEGORIA}}$.
     * Subconjuntos propios: solo $\emptyset$. Minimal. $\implies$ **$CK_1 = \{\text{ID\_Categoria}\}$**.
  2. $X = \{\text{Nombre\_Cat}\}$:
     * Iteración 0: $X^{(0)} = \{\text{Nombre\_Cat}\}$
     * Iteración 1 (por $f_2$): $X^{(1)} = \{\text{Nombre\_Cat}, \text{ID\_Categoria}, \text{Nivel\_Prioridad}\} = R_{\text{CATEGORIA}}$.
     * Subconjuntos propios: solo $\emptyset$. Minimal. $\implies$ **$CK_2 = \{\text{Nombre\_Cat}\}$**.
* **Claves candidatas (2):** $\{\text{ID\_Categoria}\}$ (PK) y $\{\text{Nombre\_Cat}\}$.

#### 2. `EMPLEADO(ID_Empleado, Nombre_Emp, Turno, Certificacion_Montacargas)`
DF interna: $\text{ID\_Empleado} \to \text{Nombre\_Emp}, \text{Turno}, \text{Certificacion\_Montacargas}$.
* Clasificación: `L` = $\{\text{ID\_Empleado}\}$; `M` = $\emptyset$; `R` = $\{\text{Nombre\_Emp}, \text{Turno}, \text{Certificacion\_Montacargas}\}$.
* Prueba del núcleo obligatorio `L`:
  * Iteración 0: $\{\text{ID\_Empleado}\}^+ = \{\text{ID\_Empleado}\}$
  * Iteración 1 (por $f_3$): $\{\text{ID\_Empleado}, \text{Nombre\_Emp}, \text{Turno}, \text{Certificacion\_Montacargas}\} = R_{\text{EMPLEADO}}$.
* **Clave candidata única:** $\{\text{ID\_Empleado}\}$ (PK).

#### 3. `UBICACION(ID_Ubicacion, Zona, Pasillo, Rack, Nivel, Capacidad_Peso_Kg, Tipo_Almacenaje)`
DFs internas: $f_4$ ($\text{ID\_Ubicacion} \to \text{todo}$) y $f_5$ ($\text{Zona}, \text{Pasillo}, \text{Rack}, \text{Nivel} \to \text{ID\_Ubicacion}, \text{Capacidad\_Peso\_Kg}, \text{Tipo\_Almacenaje}$).
* Clasificación: `L` = $\emptyset$; `M` = $\{\text{ID\_Ubicacion}, \text{Zona}, \text{Pasillo}, \text{Rack}, \text{Nivel}\}$; `R` = $\{\text{Capacidad\_Peso\_Kg}, \text{Tipo\_Almacenaje}\}$.
* Prueba de candidatos:
  1. $X = \{\text{ID\_Ubicacion}\}$:
     * Iteración 0: $\{\text{ID\_Ubicacion}\}$
     * Iteración 1 (por $f_4$): $\{\text{ID\_Ubicacion}, \text{Zona}, \text{Pasillo}, \text{Rack}, \text{Nivel}, \text{Capacidad\_Peso\_Kg}, \text{Tipo\_Almacenaje}\} = R_{\text{UBICACION}}$.
     * Tamaño 1 $\implies$ minimal. **$CK_1 = \{\text{ID\_Ubicacion}\}$**.
  2. Subconjuntos sin `ID_Ubicacion`:
     * $\{\text{Zona}, \text{Pasillo}, \text{Rack}\}^+ = \{\text{Zona}, \text{Pasillo}, \text{Rack}\} \neq R_{\text{UBICACION}}$ (ninguna DF aplica). Lo mismo ocurre con cualquier subconjunto de tamaño 1, 2 o 3 de las coordenadas.
     * $X = \{\text{Zona}, \text{Pasillo}, \text{Rack}, \text{Nivel}\}$:
       * Iteración 0: $\{\text{Zona}, \text{Pasillo}, \text{Rack}, \text{Nivel}\}$
       * Iteración 1 (por $f_5$): agrega $\text{ID\_Ubicacion}, \text{Capacidad\_Peso\_Kg}, \text{Tipo\_Almacenaje} \implies R_{\text{UBICACION}}$.
       * Ningún subconjunto propio de tamaño 3 cierra todo $R_{\text{UBICACION}}$, por tanto es minimal. **$CK_2 = \{\text{Zona}, \text{Pasillo}, \text{Rack}, \text{Nivel}\}$**.
  3. Todo conjunto que mezcle `ID_Ubicacion` con alguna coordenada es superclave no minimal.
* **Claves candidatas (2):** $\{\text{ID\_Ubicacion}\}$ (PK) y $\{\text{Zona}, \text{Pasillo}, \text{Rack}, \text{Nivel}\}$.

#### 4. `PRODUCTO(SKU, Nombre_Prod, Largo_cm, Ancho_cm, Alto_cm, Peso_Kg, ID_Categoria)`
DF interna: $f_6$ ($\text{SKU} \to \text{Nombre\_Prod}, \text{Largo\_cm}, \text{Ancho\_cm}, \text{Alto\_cm}, \text{Peso\_Kg}, \text{ID\_Categoria}$).
* Clasificación: `L` = $\{\text{SKU}\}$; `M` = $\emptyset$; `R` = $\{\text{Nombre\_Prod}, \text{Largo\_cm}, \text{Ancho\_cm}, \text{Alto\_cm}, \text{Peso\_Kg}, \text{ID\_Categoria}\}$.
* Cierre: $\{\text{SKU}\}^+_{\text{PRODUCTO}} = \{\text{SKU}, \text{Nombre\_Prod}, \text{Largo\_cm}, \text{Ancho\_cm}, \text{Alto\_cm}, \text{Peso\_Kg}, \text{ID\_Categoria}\} = R_{\text{PRODUCTO}}$.
* **Clave candidata única:** $\{\text{SKU}\}$ (PK).

#### 5. `PIEZA_SOLIDA(SKU, Material_Fabricacion, Fragil)`
DF interna: $f_7$ ($\text{SKU} \to \text{Material\_Fabricacion}, \text{Fragil}$).
* Clasificación: `L` = $\{\text{SKU}\}$; `M` = $\emptyset$; `R` = $\{\text{Material\_Fabricacion}, \text{Fragil}\}$.
* Cierre: $\{\text{SKU}\}^+_{\text{PIEZA\_SOLIDA}} = \{\text{SKU}, \text{Material\_Fabricacion}, \text{Fragil}\} = R_{\text{PIEZA\_SOLIDA}}$.
* **Clave candidata única:** $\{\text{SKU}\}$ (PK).

#### 6. `FLUIDO_QUIMICO(SKU, Volumen_Mililitros, Nivel_Inflamabilidad, Requiere_Refrigeracion)`
DF interna: $f_8$ ($\text{SKU} \to \text{Volumen\_Mililitros}, \text{Nivel\_Inflamabilidad}, \text{Requiere\_Refrigeracion}$).
* Clasificación: `L` = $\{\text{SKU}\}$; `M` = $\emptyset$; `R` = $\{\text{Volumen\_Mililitros}, \text{Nivel\_Inflamabilidad}, \text{Requiere\_Refrigeracion}\}$.
* Cierre: $\{\text{SKU}\}^+_{\text{FLUIDO\_QUIMICO}} = \{\text{SKU}, \text{Volumen\_Mililitros}, \text{Nivel\_Inflamabilidad}, \text{Requiere\_Refrigeracion}\} = R_{\text{FLUIDO\_QUIMICO}}$.
* **Clave candidata única:** $\{\text{SKU}\}$ (PK).

#### 7. `ORDEN_SALIDA(ID_Orden, Fecha_Emision, Estatus, ID_Empleado)`
DF interna: $f_9$ ($\text{ID\_Orden} \to \text{Fecha\_Emision}, \text{Estatus}, \text{ID\_Empleado}$).
* Clasificación: `L` = $\{\text{ID\_Orden}\}$; `M` = $\emptyset$; `R` = $\{\text{Fecha\_Emision}, \text{Estatus}, \text{ID\_Empleado}\}$.
* Cierre: $\{\text{ID\_Orden}\}^+_{\text{ORDEN\_SALIDA}} = \{\text{ID\_Orden}, \text{Fecha\_Emision}, \text{Estatus}, \text{ID\_Empleado}\} = R_{\text{ORDEN\_SALIDA}}$.
* **Clave candidata única:** $\{\text{ID\_Orden}\}$ (PK).

#### 8. `DETALLE_ORDEN(ID_Orden, Numero_Linea, SKU, Cantidad_Pedida)`
DFs internas: $f_{10}$ ($\text{ID\_Orden}, \text{Numero\_Linea} \to \text{SKU}, \text{Cantidad\_Pedida}$) y $f_{11}$ ($\text{ID\_Orden}, \text{SKU} \to \text{Numero\_Linea}, \text{Cantidad\_Pedida}$).
* Clasificación: `L` = $\{\text{ID\_Orden}\}$; `M` = $\{\text{Numero\_Linea}, \text{SKU}\}$; `R` = $\{\text{Cantidad\_Pedida}\}$.
* Paso 1 — Probar el núcleo obligatorio `L`:
  * $\{\text{ID\_Orden}\}^+_{\text{DETALLE}} = \{\text{ID\_Orden}\} \neq R_{\text{DETALLE}}$ (faltan 3 atributos). Se requiere ampliar con atributos de `M`.
* Paso 2 — Ampliar `L` con un elemento de `M`:
  1. $X = \{\text{ID\_Orden}, \text{Numero\_Linea}\}$:
     * Iteración 0: $\{\text{ID\_Orden}, \text{Numero\_Linea}\}$
     * Iteración 1 (por $f_{10}$): agrega $\text{SKU}, \text{Cantidad\_Pedida} \implies \{\text{ID\_Orden}, \text{Numero\_Linea}, \text{SKU}, \text{Cantidad\_Pedida}\} = R_{\text{DETALLE}}$.
     * Prueba de minimalidad: $\{\text{ID\_Orden}\}^+ = \{\text{ID\_Orden}\}$ y $\{\text{Numero\_Linea}\}^+ = \{\text{Numero\_Linea}\}$. Ninguno es superclave $\implies$ **$CK_1 = \{\text{ID\_Orden}, \text{Numero\_Linea}\}$**.
  2. $X = \{\text{ID\_Orden}, \text{SKU}\}$:
     * Iteración 0: $\{\text{ID\_Orden}, \text{SKU}\}$
     * Iteración 1 (por $f_{11}$): agrega $\text{Numero\_Linea}, \text{Cantidad\_Pedida} \implies \{\text{ID\_Orden}, \text{SKU}, \text{Numero\_Linea}, \text{Cantidad\_Pedida}\} = R_{\text{DETALLE}}$.
     * Prueba de minimalidad: $\{\text{ID\_Orden}\}^+ = \{\text{ID\_Orden}\}$ y $\{\text{SKU}\}^+_{\text{DETALLE}} = \{\text{SKU}\}$. Ninguno es superclave $\implies$ **$CK_2 = \{\text{ID\_Orden}, \text{SKU}\}$**.
  3. El conjunto $\{\text{ID\_Orden}, \text{Numero\_Linea}, \text{SKU}\}$ es superclave no minimal.
* **Claves candidatas (2):** $\{\text{ID\_Orden}, \text{Numero\_Linea}\}$ (PK) y $\{\text{ID\_Orden}, \text{SKU}\}$.

#### 9. `INVENTARIO_FISICO(SKU, ID_Ubicacion, ID_Inventario, Cantidad, Fecha_Ingreso)`
DF interna: $f_{12}$ ($\text{SKU}, \text{ID\_Inventario} \to \text{ID\_Ubicacion}, \text{Cantidad}, \text{Fecha\_Ingreso}$).
* Clasificación: `L` = $\{\text{SKU}, \text{ID\_Inventario}\}$; `M` = $\emptyset$; `R` = $\{\text{ID\_Ubicacion}, \text{Cantidad}, \text{Fecha\_Ingreso}\}$.
* Prueba del núcleo `L`:
  * Subconjuntos propios: $\{\text{SKU}\}^+_{\text{INV}} = \{\text{SKU}\}$ y $\{\text{ID\_Inventario}\}^+_{\text{INV}} = \{\text{ID\_Inventario}\}$ (ninguno es superclave).
  * $X = \{\text{SKU}, \text{ID\_Inventario}\}$:
    * Iteración 0: $\{\text{SKU}, \text{ID\_Inventario}\}$
    * Iteración 1 (por $f_{12}$): agrega $\text{ID\_Ubicacion}, \text{Cantidad}, \text{Fecha\_Ingreso} \implies R_{\text{INVENTARIO\_FISICO}}$.
* **Clave candidata única (bajo regla de lote parcial por SKU):** $\{\text{SKU}, \text{ID\_Inventario}\}$ (PK).

---

### 1.2.3 Reducción de $F$ a un conjunto mínimo ($F_{min}$)

Aplicamos el algoritmo estándar de cobertura mínima en 3 pasos sobre $F = \{f_1, \dots, f_{14}\}$:

#### Paso 1: Lados derechos simples (Descomposición por axioma de Armstrong)
Separamos cada DF $X \to A_1, A_2, \dots, A_k$ en $k$ dependencias unitarias $X \to A_i$, obteniendo $F_1$ (39 DFs):

1. `ID_Categoria -> Nombre_Cat`
2. `ID_Categoria -> Nivel_Prioridad`
3. `Nombre_Cat -> ID_Categoria`
4. `Nombre_Cat -> Nivel_Prioridad`
5. `ID_Empleado -> Nombre_Emp`
6. `ID_Empleado -> Turno`
7. `ID_Empleado -> Certificacion_Montacargas`
8. `ID_Ubicacion -> Zona`
9. `ID_Ubicacion -> Pasillo`
10. `ID_Ubicacion -> Rack`
11. `ID_Ubicacion -> Nivel`
12. `ID_Ubicacion -> Capacidad_Peso_Kg`
13. `ID_Ubicacion -> Tipo_Almacenaje`
14. `Zona, Pasillo, Rack, Nivel -> ID_Ubicacion`
15. `Zona, Pasillo, Rack, Nivel -> Capacidad_Peso_Kg`
16. `Zona, Pasillo, Rack, Nivel -> Tipo_Almacenaje`
17. `SKU -> Nombre_Prod`
18. `SKU -> Largo_cm`
19. `SKU -> Ancho_cm`
20. `SKU -> Alto_cm`
21. `SKU -> Peso_Kg`
22. `SKU -> ID_Categoria`
23. `SKU -> Material_Fabricacion`
24. `SKU -> Fragil`
25. `SKU -> Volumen_Mililitros`
26. `SKU -> Nivel_Inflamabilidad`
27. `SKU -> Requiere_Refrigeracion`
28. `ID_Orden -> Fecha_Emision`
29. `ID_Orden -> Estatus`
30. `ID_Orden -> ID_Empleado`
31. `ID_Orden, Numero_Linea -> SKU`
32. `ID_Orden, Numero_Linea -> Cantidad_Pedida`
33. `ID_Orden, SKU -> Numero_Linea`
34. `ID_Orden, SKU -> Cantidad_Pedida`
35. `SKU, ID_Inventario -> ID_Ubicacion`
36. `SKU, ID_Inventario -> Cantidad`
37. `SKU, ID_Inventario -> Fecha_Ingreso`
38. `ID_Orden, Numero_Linea -> ID_Empleado` *(de $f_{13}$)*
39. `SKU, ID_Inventario -> ID_Categoria` *(de $f_{14}$)*

#### Paso 2: Eliminar atributos sobrantes (extraños) del lado izquierdo
Para cada DF $X \to A$ en $F_1$ con $|X| \ge 2$, verificamos para cada $B \in X$ si $A \in (X \setminus \{B\})^+_{F_1}$:

* **En (14)–(16) `Zona, Pasillo, Rack, Nivel -> {ID_Ubicacion | Capacidad_Peso_Kg | Tipo_Almacenaje}`:**
  * Quitando `Zona`: $\{\text{Pasillo}, \text{Rack}, \text{Nivel}\}^+_{F_1} = \{\text{Pasillo}, \text{Rack}, \text{Nivel}\}$ (no dispara ninguna DF). No es sobrante.
  * Análogamente, $\{\text{Zona}, \text{Rack}, \text{Nivel}\}^+$, $\{\text{Zona}, \text{Pasillo}, \text{Nivel}\}^+$ y $\{\text{Zona}, \text{Pasillo}, \text{Rack}\}^+$ son iguales a sí mismos. **Ningún atributo es sobrante.**
* **En (31)–(32) `ID_Orden, Numero_Linea -> {SKU | Cantidad_Pedida}`:**
  * Quitando `Numero_Linea`: $\{\text{ID\_Orden}\}^+_{F_1} = \{\text{ID\_Orden}, \text{Fecha\_Emision}, \text{Estatus}, \text{ID\_Empleado}, \text{Nombre\_Emp}, \text{Turno}, \text{Certificacion\_Montacargas}\}$. No contiene `SKU` ni `Cantidad_Pedida`.
  * Quitando `ID_Orden`: $\{\text{Numero\_Linea}\}^+_{F_1} = \{\text{Numero\_Linea}\}$. No contiene `SKU` ni `Cantidad_Pedida`. **Ninguno es sobrante.**
* **En (33)–(34) `ID_Orden, SKU -> {Numero_Linea | Cantidad_Pedida}`:**
  * Quitando `SKU`: $\{\text{ID\_Orden}\}^+_{F_1}$ no contiene `Numero_Linea` ni `Cantidad_Pedida`.
  * Quitando `ID_Orden`: $\{\text{SKU}\}^+_{F_1} = \{\text{SKU}, \text{Nombre\_Prod}, \text{Largo\_cm}, \text{Ancho\_cm}, \text{Alto\_cm}, \text{Peso\_Kg}, \text{ID\_Categoria}, \text{Nombre\_Cat}, \text{Nivel\_Prioridad}, \text{Material\_Fabricacion}, \text{Fragil}, \text{Volumen\_Mililitros}, \text{Nivel\_Inflamabilidad}, \text{Requiere\_Refrigeracion}\}$. No contiene `Numero_Linea` ni `Cantidad_Pedida`. **Ninguno es sobrante.**
* **En (35)–(37) `SKU, ID_Inventario -> {ID_Ubicacion | Cantidad | Fecha_Ingreso}`:**
  * Quitando `ID_Inventario`: $\{\text{SKU}\}^+_{F_1}$ (calculado arriba) no contiene `ID_Ubicacion`, `Cantidad` ni `Fecha_Ingreso`.
  * Quitando `SKU`: $\{\text{ID\_Inventario}\}^+_{F_1} = \{\text{ID\_Inventario}\}$. **Ninguno es sobrante.**
* **En (38) `ID_Orden, Numero_Linea -> ID_Empleado`:**
  * Probamos quitar `Numero_Linea`: calculamos $\{\text{ID\_Orden}\}^+_{F_1}$.
    * Iteración 0: $\{\text{ID\_Orden}\}$
    * Iteración 1 (por 28, 29, 30): $\{\text{ID\_Orden}, \text{Fecha\_Emision}, \text{Estatus}, \text{ID\_Empleado}\}$ $\ni \text{ID\_Empleado}$.
  * **¡`Numero_Linea` es sobrante!** Se reduce (38) a `ID_Orden -> ID_Empleado`, la cual coincide con (30) y se fusiona eliminando el duplicado.
* **En (39) `SKU, ID_Inventario -> ID_Categoria`:**
  * Probamos quitar `ID_Inventario`: calculamos $\{\text{SKU}\}^+_{F_1}$.
    * Iteración 0: $\{\text{SKU}\}$
    * Iteración 1 (por 22): $\{\text{SKU}, \dots, \text{ID\_Categoria}\}$ $\ni \text{ID\_Categoria}$.
  * **¡`ID_Inventario` es sobrante!** Se reduce (39) a `SKU -> ID_Categoria`, la cual coincide con (22) y se fusiona eliminando el duplicado.

Tras el Paso 2 obtenemos $F_2$ con **37 dependencias funcionales** (numeradas del 1 al 37).

#### Paso 3: Eliminar dependencias redundantes
Una DF $d = (X \to A) \in F_2$ es redundante si $A \in X^+_{F_2 \setminus \{d\}}$. Analizamos las candidatas:

1. **Prueba sobre (4) `Nombre_Cat -> Nivel_Prioridad`:**
   * Calculamos $\{\text{Nombre\_Cat}\}^+$ bajo $F_2 \setminus \{4\}$:
     * Iteración 0: $\{\text{Nombre\_Cat}\}$
     * Iteración 1 (por regla 3: `Nombre_Cat -> ID_Categoria`): $\{\text{Nombre\_Cat}, \text{ID\_Categoria}\}$
     * Iteración 2 (por regla 2: `ID_Categoria -> Nivel_Prioridad`): $\{\text{Nombre\_Cat}, \text{ID\_Categoria}, \text{Nivel\_Prioridad}\}$ $\ni \text{Nivel\_Prioridad}$.
   * **Conclusión:** (4) es **redundante** y se elimina.

2. **Prueba sobre (15) `Zona, Pasillo, Rack, Nivel -> Capacidad_Peso_Kg`:**
   * Calculamos $\{\text{Zona}, \text{Pasillo}, \text{Rack}, \text{Nivel}\}^+$ bajo $(F_2 \setminus \{4, 15\})$:
     * Iteración 0: $\{\text{Zona}, \text{Pasillo}, \text{Rack}, \text{Nivel}\}$
     * Iteración 1 (por regla 14: `Zona, Pasillo, Rack, Nivel -> ID_Ubicacion`): agrega $\text{ID\_Ubicacion}$
     * Iteración 2 (por regla 12: `ID_Ubicacion -> Capacidad_Peso_Kg`): agrega $\text{Capacidad\_Peso\_Kg}$.
   * **Conclusión:** (15) es **redundante** y se elimina.

3. **Prueba sobre (16) `Zona, Pasillo, Rack, Nivel -> Tipo_Almacenaje`:**
   * Calculamos $\{\text{Zona}, \text{Pasillo}, \text{Rack}, \text{Nivel}\}^+$ bajo $(F_2 \setminus \{4, 15, 16\})$:
     * Por regla 14 alcanza $\text{ID\_Ubicacion}$ y por regla 13 (`ID_Ubicacion -> Tipo_Almacenaje`) alcanza $\text{Tipo\_Almacenaje}$.
   * **Conclusión:** (16) es **redundante** y se elimina.

4. **Prueba sobre (34) `ID_Orden, SKU -> Cantidad_Pedida`:**
   * Calculamos $\{\text{ID\_Orden}, \text{SKU}\}^+$ bajo $(F_2 \setminus \{4, 15, 16, 34\})$:
     * Iteración 0: $\{\text{ID\_Orden}, \text{SKU}\}$
     * Iteración 1 (por regla 33: `ID_Orden, SKU -> Numero_Linea`): agrega $\text{Numero\_Linea}$
     * Iteración 2 (por regla 32: `ID_Orden, Numero_Linea -> Cantidad_Pedida`): agrega $\text{Cantidad\_Pedida}$.
   * **Conclusión:** (34) es **redundante** y se elimina (de modo equivalente, habría sido válida conservar (34) y eliminar (32); se conserva (32) por estar ligada a la PK).

**Verificación de no-redundancia del conjunto resultante (33 DFs):**
* Si eliminamos (1) `ID_Categoria -> Nombre_Cat`, $\{\text{ID\_Categoria}\}^+ = \{\text{ID\_Categoria}, \text{Nivel\_Prioridad}\} \not\ni \text{Nombre\_Cat}$.
* Si eliminamos (3) `Nombre_Cat -> ID_Categoria`, $\{\text{Nombre\_Cat}\}^+ = \{\text{Nombre\_Cat}\} \not\ni \text{ID\_Categoria}$.
* Si eliminamos cualquiera de (8)–(11) (p. ej. `ID_Ubicacion -> Zona`), $\{\text{ID\_Ubicacion}\}^+$ pierde `Zona`, de modo que no puede disparar (14) `Zona, Pasillo, Rack, Nivel -> ID_Ubicacion`, ni recuperar `Zona`.
* Si eliminamos (14) `Zona, Pasillo, Rack, Nivel -> ID_Ubicacion`, $\{\text{Zona}, \text{Pasillo}, \text{Rack}, \text{Nivel}\}^+$ queda igual a sí mismo.
* Si eliminamos (31) `ID_Orden, Numero_Linea -> SKU`, $\{\text{ID\_Orden}, \text{Numero\_Linea}\}^+$ solo obtiene cabecera de orden, empleado y `Cantidad_Pedida`, sin `SKU`.
* Si eliminamos (32) `ID_Orden, Numero_Linea -> Cantidad_Pedida`, $\{\text{ID\_Orden}, \text{Numero\_Linea}\}^+$ obtiene `SKU` y atributos de producto, pero nunca `Cantidad_Pedida` (ya que (34) fue eliminada).
* Si eliminamos (33) `ID_Orden, SKU -> Numero_Linea`, $\{\text{ID\_Orden}, \text{SKU}\}^+$ nunca obtiene `Numero_Linea`.
* Ninguna de las demás DFs tiene caminos alternos hacia su atributo derecho.

**Conjunto Mínimo Final $F_{min}$ (33 DFs irreducibles):**
$$F_{min} = \left\{\begin{array}{l}
\text{ID\_Categoria} \to \text{Nombre\_Cat},\quad \text{ID\_Categoria} \to \text{Nivel\_Prioridad},\quad \text{Nombre\_Cat} \to \text{ID\_Categoria}, \\
\text{ID\_Empleado} \to \text{Nombre\_Emp},\quad \text{ID\_Empleado} \to \text{Turno},\quad \text{ID\_Empleado} \to \text{Certificacion\_Montacargas}, \\
\text{ID\_Ubicacion} \to \text{Zona},\quad \text{ID\_Ubicacion} \to \text{Pasillo},\quad \text{ID\_Ubicacion} \to \text{Rack}, \\
\text{ID\_Ubicacion} \to \text{Nivel},\quad \text{ID\_Ubicacion} \to \text{Capacidad\_Peso\_Kg},\quad \text{ID\_Ubicacion} \to \text{Tipo\_Almacenaje}, \\
\text{Zona}, \text{Pasillo}, \text{Rack}, \text{Nivel} \to \text{ID\_Ubicacion}, \\
\text{SKU} \to \text{Nombre\_Prod},\quad \text{SKU} \to \text{Largo\_cm},\quad \text{SKU} \to \text{Ancho\_cm},\quad \text{SKU} \to \text{Alto\_cm},\quad \text{SKU} \to \text{Peso\_Kg}, \\
\text{SKU} \to \text{ID\_Categoria},\quad \text{SKU} \to \text{Material\_Fabricacion},\quad \text{SKU} \to \text{Fragil}, \\
\text{SKU} \to \text{Volumen\_Mililitros},\quad \text{SKU} \to \text{Nivel\_Inflamabilidad},\quad \text{SKU} \to \text{Requiere\_Refrigeracion}, \\
\text{ID\_Orden} \to \text{Fecha\_Emision},\quad \text{ID\_Orden} \to \text{Estatus},\quad \text{ID\_Orden} \to \text{ID\_Empleado}, \\
\text{ID\_Orden}, \text{Numero\_Linea} \to \text{SKU},\quad \text{ID\_Orden}, \text{Numero\_Linea} \to \text{Cantidad\_Pedida}, \\
\text{ID\_Orden}, \text{SKU} \to \text{Numero\_Linea}, \\
\text{SKU}, \text{ID\_Inventario} \to \text{ID\_Ubicacion},\quad \text{SKU}, \text{ID\_Inventario} \to \text{Cantidad},\quad \text{SKU}, \text{ID\_Inventario} \to \text{Fecha\_Ingreso}
\end{array}\right\}$$

---

### 1.2.4 Intercambio con equipo par (Equipo 2 — Refaccionaria y Centro Logístico "El Eje"): demostración formal de equivalencia $F \equiv G$

Al intercambiar conjuntos de dependencias funcionales sobre el mismo dominio logístico refaccionario con **Equipo 2 (Refaccionaria "El Eje")**, dicho equipo redactó su conjunto $G$ utilizando **agrupamientos de atributos**, **claves naturales/alternas como determinantes principales** (`Nombre_Cat`, `(Zona, Pasillo, Rack, Nivel)` y `(ID_Orden, SKU)`) y una **regla operativa agrupada en órdenes (`Turno`)**:

$$G = \begin{cases}
g_1: \text{Nombre\_Cat} \to \text{ID\_Categoria}, \text{Nivel\_Prioridad} \\
g_2: \text{ID\_Categoria} \to \text{Nombre\_Cat} \\
g_3: \text{ID\_Empleado} \to \text{Nombre\_Emp}, \text{Turno}, \text{Certificacion\_Montacargas} \\
g_4: \text{Zona}, \text{Pasillo}, \text{Rack}, \text{Nivel} \to \text{ID\_Ubicacion}, \text{Capacidad\_Peso\_Kg}, \text{Tipo\_Almacenaje} \\
g_5: \text{ID\_Ubicacion} \to \text{Zona}, \text{Pasillo}, \text{Rack}, \text{Nivel} \\
g_6: \text{SKU} \to \text{Nombre\_Prod}, \text{Largo\_cm}, \text{Ancho\_cm}, \text{Alto\_cm}, \text{Peso\_Kg}, \text{ID\_Categoria}, \\
\qquad\qquad \text{Material\_Fabricacion}, \text{Fragil}, \text{Volumen\_Mililitros}, \text{Nivel\_Inflamabilidad}, \text{Requiere\_Refrigeracion} \\
g_7: \text{ID\_Orden} \to \text{Fecha\_Emision}, \text{Estatus}, \text{ID\_Empleado}, \text{Turno} \\
g_8: \text{ID\_Orden}, \text{SKU} \to \text{Numero\_Linea}, \text{Cantidad\_Pedida} \\
g_9: \text{ID\_Orden}, \text{Numero\_Linea} \to \text{SKU} \\
g_{10}: \text{SKU}, \text{ID\_Inventario} \to \text{ID\_Ubicacion}, \text{Cantidad}, \text{Fecha\_Ingreso}
\end{cases}$$

Para demostrar si $F$ y $G$ son equivalentes ($F^+ = G^+$), dado que ya probamos $F \equiv F_{min}$, basta comprobar ambos sentidos de inclusión: **$F_{min} \subseteq G^+$** y **$G \subseteq F_{min}^+$**.

#### Parte A: Demostración de $F_{min} \subseteq G^+$ (cada DF de $F_{min}$ se deduce de $G$)

1. **Determinante $\{\text{ID\_Categoria}\}$:**
   * $\{\text{ID\_Categoria}\}^+_G$:
     * Paso 1 ($g_2$): $\{\text{ID\_Categoria}, \text{Nombre\_Cat}\}$
     * Paso 2 ($g_1$): $\{\text{ID\_Categoria}, \text{Nombre\_Cat}, \text{Nivel\_Prioridad}\}$.
   * Contiene `Nombre_Cat` y `Nivel_Prioridad` $\implies \text{ID\_Categoria} \to \text{Nombre\_Cat} \in G^+$ y $\text{ID\_Categoria} \to \text{Nivel\_Prioridad} \in G^+$.
2. **Determinante $\{\text{Nombre\_Cat}\}$:**
   * $\{\text{Nombre\_Cat}\}^+_G$ por $g_1$: $\{\text{Nombre\_Cat}, \text{ID\_Categoria}, \text{Nivel\_Prioridad}\} \ni \text{ID\_Categoria}$.
3. **Determinante $\{\text{ID\_Empleado}\}$:**
   * $\{\text{ID\_Empleado}\}^+_G$ por $g_3$: $\{\text{ID\_Empleado}, \text{Nombre\_Emp}, \text{Turno}, \text{Certificacion\_Montacargas}\}$ (cubre las 3 DFs de `EMPLEADO`).
4. **Determinante $\{\text{ID\_Ubicacion}\}$:**
   * $\{\text{ID\_Ubicacion}\}^+_G$:
     * Paso 1 ($g_5$): $\{\text{ID\_Ubicacion}, \text{Zona}, \text{Pasillo}, \text{Rack}, \text{Nivel}\}$
     * Paso 2 ($g_4$): agrega $\text{Capacidad\_Peso\_Kg}, \text{Tipo\_Almacenaje}$.
   * Cubre las 6 DFs de `ID_Ubicacion` en $F_{min}$.
5. **Determinante $\{\text{Zona}, \text{Pasillo}, \text{Rack}, \text{Nivel}\}$:**
   * $\{\text{Zona}, \text{Pasillo}, \text{Rack}, \text{Nivel}\}^+_G$ por $g_4$ contiene $\text{ID\_Ubicacion}$.
6. **Determinante $\{\text{SKU}\}$:**
   * $\{\text{SKU}\}^+_G$ por $g_6$ contiene directamente los 11 atributos dependientes de `SKU` en $F_{min}$ (más `Nombre_Cat` y `Nivel_Prioridad` vía $g_2, g_1$).
7. **Determinante $\{\text{ID\_Orden}\}$:**
   * $\{\text{ID\_Orden}\}^+_G$ por $g_7$ contiene `Fecha_Emision`, `Estatus`, `ID_Empleado`.
8. **Determinante $\{\text{ID\_Orden}, \text{Numero\_Linea}\}$:**
   * $\{\text{ID\_Orden}, \text{Numero\_Linea}\}^+_G$:
     * Paso 1 ($g_9$): $\{\text{ID\_Orden}, \text{Numero\_Linea}, \text{SKU}\}$
     * Paso 2 ($g_8$): agrega $\text{Cantidad\_Pedida}$ (además de $g_7, g_6, \dots$).
   * Contiene `SKU` y `Cantidad_Pedida`.
9. **Determinante $\{\text{ID\_Orden}, \text{SKU}\}$:**
   * $\{\text{ID\_Orden}, \text{SKU}\}^+_G$ por $g_8$ contiene `Numero_Linea`.
10. **Determinante $\{\text{SKU}, \text{ID\_Inventario}\}$:**
    * $\{\text{SKU}, \text{ID\_Inventario}\}^+_G$ por $g_{10}$ contiene `ID_Ubicacion`, `Cantidad`, `Fecha_Ingreso`.

**Resultado A:** Todas las 33 DFs de $F_{min}$ están en $G^+$; por tanto **$F \subseteq G^+$**.

#### Parte B: Demostración de $G \subseteq F_{min}^+$ (cada DF de $G$ se deduce de $F_{min}$)

1. **$g_1: \text{Nombre\_Cat} \to \text{ID\_Categoria}, \text{Nivel\_Prioridad}$:**
   * $\{\text{Nombre\_Cat}\}^+_{F_{min}} \xrightarrow{\text{Nombre\_Cat}\to\text{ID\_Categoria}} \{\text{Nombre\_Cat}, \text{ID\_Categoria}\} \xrightarrow{\text{ID\_Categoria}\to\text{Nivel\_Prioridad}} \{\text{Nombre\_Cat}, \text{ID\_Categoria}, \text{Nivel\_Prioridad}\}$. **Se cumple.**
2. **$g_2, g_3, g_5, g_6, g_9, g_{10}$:**
   * Cada una resulta directamente por la regla de la unión de Armstrong aplicada a las DFs individuales equivalentes en $F_{min}$. **Se cumplen.**
3. **$g_4: \text{Zona}, \text{Pasillo}, \text{Rack}, \text{Nivel} \to \text{ID\_Ubicacion}, \text{Capacidad\_Peso\_Kg}, \text{Tipo\_Almacenaje}$:**
   * $\{\text{Zona}, \text{Pasillo}, \text{Rack}, \text{Nivel}\}^+_{F_{min}} \to \{\text{Zona}, \text{Pasillo}, \text{Rack}, \text{Nivel}, \text{ID\_Ubicacion}\} \to \{\dots, \text{Capacidad\_Peso\_Kg}, \text{Tipo\_Almacenaje}\}$. **Se cumple.**
4. **$g_7: \text{ID\_Orden} \to \text{Fecha\_Emision}, \text{Estatus}, \text{ID\_Empleado}, \text{Turno}$:**
   * $\{\text{ID\_Orden}\}^+_{F_{min}} \to \{\text{ID\_Orden}, \text{Fecha\_Emision}, \text{Estatus}, \text{ID\_Empleado}\} \xrightarrow{\text{ID\_Empleado}\to\text{Turno}} \{\dots, \text{Nombre\_Emp}, \text{Turno}, \text{Certificacion\_Montacargas}\}$. Contiene los 4 atributos de $g_7$. **Se cumple.**
5. **$g_8: \text{ID\_Orden}, \text{SKU} \to \text{Numero\_Linea}, \text{Cantidad\_Pedida}$:**
   * $\{\text{ID\_Orden}, \text{SKU}\}^+_{F_{min}} \xrightarrow{\text{ID\_Orden},\text{SKU}\to\text{Numero\_Linea}} \{\text{ID\_Orden}, \text{SKU}, \text{Numero\_Linea}\} \xrightarrow{\text{ID\_Orden},\text{Numero\_Linea}\to\text{Cantidad\_Pedida}} \{\dots, \text{Cantidad\_Pedida}\}$. **Se cumple.**

**Conclusión formal:** Dado que $F_{min} \subseteq G^+$ y $G \subseteq F_{min}^+$, entonces $F^+ = G^+$; es decir, **$F$ y $G$ son equivalentes ($F \equiv G$)** y representan exactamente las mismas restricciones semánticas de negocio pese a estar expresadas con diferentes claves primarias/alternas y agrupamientos. *(Nota comparativa: si Equipo 2 hubiera incluido adicionalmente una regla restrictiva como $\text{Zona} \to \text{Tipo\_Almacenaje}$, entonces $\{\text{Zona}\}^+_{F_{min}} = \{\text{Zona}\} \not\ni \text{Tipo\_Almacenaje}$, fallaría $G \subseteq F_{min}^+$ y los conjuntos dejarían de ser equivalentes.)*

---

## Ejercicio 1.3. Las Formas Normales

### 1.3.1 Determinación de la Forma Normal de las 9 tablas actuales

Recordemos las definiciones formales progresivas sobre una relación $R$:
* **1FN:** Todos los atributos toman valores atómicos (sin multivaluados, compuestos ni grupos repetitivos) y existe clave primaria.
* **2FN:** $R \in \text{1FN}$ y ningún atributo no primo depende funcionalmente de un subconjunto propio de **ninguna** clave candidata de $R$.
* **3FN:** $R \in \text{2FN}$ y para toda DF no trivial $X \to A$ válida en $R$, $X$ es superclave de $R$ **o** $A$ es atributo primo (pertenece a alguna clave candidata).
* **BCNF (Forma Normal de Boyce-Codd):** $R \in \text{1FN}$ y para toda DF no trivial $X \to A$ válida en $R$, **$X$ es obligatoriamente superclave** de $R$ (toda tabla en BCNF está automáticamente en 3FN, 2FN y 1FN).

| Tabla | Claves Candidatas ($CK$) | DFs No Triviales Proyectadas en $R$ | ¿Todo determinante es superclave? | Forma Normal |
| :--- | :--- | :--- | :--- | :---: |
| **`CATEGORIA`** | $\{\text{ID\_Categoria}\}$, $\{\text{Nombre\_Cat}\}$ | $\text{ID\_Categoria} \to \text{Nombre\_Cat}, \text{Nivel\_Prioridad}$<br>$\text{Nombre\_Cat} \to \text{ID\_Categoria}, \text{Nivel\_Prioridad}$ | Sí: ambos determinantes son claves candidatas (superclaves). | **BCNF** |
| **`EMPLEADO`** | $\{\text{ID\_Empleado}\}$ | $\text{ID\_Empleado} \to \text{Nombre\_Emp}, \text{Turno}, \text{Certificacion\_Montacargas}$ | Sí: el único determinante es la PK. | **BCNF** |
| **`UBICACION`** | $\{\text{ID\_Ubicacion}\}$, $\{\text{Zona}, \text{Pasillo}, \text{Rack}, \text{Nivel}\}$ | $\text{ID\_Ubicacion} \to \text{todo}$<br>$\text{Zona}, \text{Pasillo}, \text{Rack}, \text{Nivel} \to \text{todo}$ | Sí: ambos determinantes son claves candidatas. Ningún subconjunto propio de la coordenada determina atributo alguno. | **BCNF** |
| **`PRODUCTO`** | $\{\text{SKU}\}$ | $\text{SKU} \to \text{Nombre\_Prod}, \text{Largo\_cm}, \text{Ancho\_cm}, \text{Alto\_cm}, \text{Peso\_Kg}, \text{ID\_Categoria}$ | Sí: el único determinante es `SKU` (clave simple, sin parcialidades ni transitividades). | **BCNF** |
| **`PIEZA_SOLIDA`** | $\{\text{SKU}\}$ | $\text{SKU} \to \text{Material\_Fabricacion}, \text{Fragil}$ | Sí: el único determinante es `SKU`. | **BCNF** |
| **`FLUIDO_QUIMICO`** | $\{\text{SKU}\}$ | $\text{SKU} \to \text{Volumen\_Mililitros}, \text{Nivel\_Inflamabilidad}, \text{Requiere\_Refrigeracion}$ | Sí: el único determinante es `SKU`. | **BCNF** |
| **`ORDEN_SALIDA`** | $\{\text{ID\_Orden}\}$ | $\text{ID\_Orden} \to \text{Fecha\_Emision}, \text{Estatus}, \text{ID\_Empleado}$ | Sí: el único determinante es `ID_Orden`. | **BCNF** |
| **`DETALLE_ORDEN`** | $\{\text{ID\_Orden}, \text{Numero\_Linea}\}$, $\{\text{ID\_Orden}, \text{SKU}\}$ | $\text{ID\_Orden}, \text{Numero\_Linea} \to \text{SKU}, \text{Cantidad\_Pedida}$<br>$\text{ID\_Orden}, \text{SKU} \to \text{Numero\_Linea}, \text{Cantidad\_Pedida}$ | Sí: aunque hay dos claves candidatas traslapadas, los únicos determinantes no triviales son precisamente ambas claves candidatas (superclaves). | **BCNF** |
| **`INVENTARIO_FISICO`** | $\{\text{SKU}, \text{ID\_Inventario}\}$ | $\text{SKU}, \text{ID\_Inventario} \to \text{ID\_Ubicacion}, \text{Cantidad}, \text{Fecha\_Ingreso}$ | Sí: $\{\text{SKU}\}^+_{\text{INV}} = \{\text{SKU}\}$ y $\{\text{ID\_Inventario}\}^+_{\text{INV}} = \{\text{ID\_Inventario}\}$; el único determinante es la PK compuesta. | **BCNF** |

**Conclusión:** Las **9 tablas del esquema actual están en BCNF** (y por consiguiente en 3FN, 2FN y 1FN).

---

### 1.3.2 Construcción de tabla desnormalizada (`HOJA_DESPACHO_DENORMALIZADA`) y normalización paso a paso (0FN $\to$ 1FN $\to$ 2FN $\to$ 3FN $\to$ BCNF)

Como el esquema base ya está en BCNF, construimos intencionalmente una relación universal desnormalizada que representa una hoja impresa de surtimiento/despacho del almacén:

$$\text{HOJA\_DESPACHO\_DENORMALIZADA}\big(\underline{\text{ID\_Orden}}, \text{Fecha\_Emision}, \text{Estatus}, \text{ID\_Empleado}, \text{Nombre\_Empleado}, \text{Turno},$$
$$\underline{\text{Numero\_Linea}}, \text{SKU}, \text{Nombre\_Producto}, \text{Peso\_Kg}, \text{ID\_Categoria}, \text{Nombre\_Categoria}, \text{Cantidad\_Pedida}, \text{Etiquetas\_Riesgo}\big)$$

En esta tabla confluyen **violaciones explícitas de 1FN, 2FN y 3FN**:
* **Violación de 1FN:** `Etiquetas_Riesgo` almacena listas multivaluadas separadas por coma (p. ej. `'CARGA_PESADA,FRAGIL'`, `'GRAN_VOLUMEN,INFLAMABLE'`).
* **Dependencias funcionales proyectadas ($F_{hoja}$) y multivaluada ($MVD$):**
  1. $d_1: \text{ID\_Orden}, \text{Numero\_Linea} \to \text{SKU}, \text{Cantidad\_Pedida}$
  2. $d_2: \text{ID\_Orden}, \text{SKU} \to \text{Numero\_Linea}, \text{Cantidad\_Pedida}$
  3. $d_3: \text{ID\_Orden} \to \text{Fecha\_Emision}, \text{Estatus}, \text{ID\_Empleado}, \text{Nombre\_Empleado}, \text{Turno}$
  4. $d_4: \text{ID\_Empleado} \to \text{Nombre\_Empleado}, \text{Turno}$
  5. $d_5: \text{SKU} \to \text{Nombre\_Producto}, \text{Peso\_Kg}, \text{ID\_Categoria}, \text{Nombre\_Categoria}$
  6. $d_6: \text{ID\_Categoria} \to \text{Nombre\_Categoria}$ y $\text{Nombre\_Categoria} \to \text{ID\_Categoria}$
  7. $\text{MVD}: \text{SKU} \twoheadrightarrow \text{Etiqueta\_Riesgo}$ *(cada producto posee un conjunto de etiquetas de riesgo independiente de las órdenes donde se pida).*
* **Anomalías presentes en `HOJA_DESPACHO_DENORMALIZADA`:**
  * *Inserción:* No se puede dar de alta una categoría, producto o empleado nuevo sin inventar una orden (`ID_Orden`, `Numero_Linea` en PK).
  * *Actualización:* Cambiar `Nombre_Categoria` o `Turno` de un empleado exige modificar decenas de filas repetidas; si se omite una fila se corrompe la consistencia.
  * *Borrado:* Eliminar la última orden donde participó un empleado o producto destruye por completo los datos maestros de ese empleado, producto o categoría.

#### Paso 1: De 0FN a 1FN (Eliminar atributo multivaluado `Etiquetas_Riesgo`)
* **Problema eliminado:** Atributo no atómico `Etiquetas_Riesgo` (y la dependencia multivaluada $\text{SKU} \twoheadrightarrow \text{Etiqueta\_Riesgo}$ incrustada como cadena CSV).
* **Acción:** Explotamos `Etiquetas_Riesgo` mediante `unnest(string_to_array(Etiquetas_Riesgo, ','))`. Si se aplanara en una sola tabla, la clave sería $(\text{ID\_Orden}, \text{Numero\_Linea}, \text{Etiqueta\_Riesgo})$ y `Etiqueta_Riesgo` dependería solo de `SKU`; siguiendo el procedimiento formal de normalización de atributos multivaluados, se extrae la relación atómica:
  1. **`DESPACHO_ETIQUETA_RIESGO_NORM`**$(\underline{\text{SKU}}, \underline{\text{Etiqueta\_Riesgo}})$ *(ya en BCNF y 4FN, pues toda la tupla es clave).*
  2. **$R_{1a}$**$(\underline{\text{ID\_Orden}}, \underline{\text{Numero\_Linea}}, \text{Fecha\_Emision}, \text{Estatus}, \text{ID\_Empleado}, \text{Nombre\_Empleado}, \text{Turno}, \text{SKU}, \text{Nombre\_Producto}, \text{Peso\_Kg}, \text{ID\_Categoria}, \text{Nombre\_Categoria}, \text{Cantidad\_Pedida})$
* **Resultado:** Todos los atributos son estrictamente atómicos (**1FN alcanzada**). Claves candidatas de $R_{1a}$: $CK_1 = \{\text{ID\_Orden}, \text{Numero\_Linea}\}$ y $CK_2 = \{\text{ID\_Orden}, \text{SKU}\}$.

#### Paso 2: De 1FN a 2FN (Eliminar dependencias parciales)
* **Dependencias parciales detectadas en $R_{1a}$:**
  1. **$d_3$ ($\text{ID\_Orden} \to \text{Fecha\_Emision}, \text{Estatus}, \text{ID\_Empleado}, \text{Nombre\_Empleado}, \text{Turno}$):** `ID_Orden` es subconjunto propio de $CK_1$ y de $CK_2$! Todos esos atributos no primos dependen parcialmente de `ID_Orden`.
  2. **$d_5$ ($\text{SKU} \to \text{Nombre\_Producto}, \text{Peso\_Kg}, \text{ID\_Categoria}, \text{Nombre\_Categoria}$):** `SKU` es subconjunto propio de $CK_2 = \{\text{ID\_Orden}, \text{SKU}\}$! Según la definición formal de 2FN, ningún atributo no primo puede depender parcialmente de **ninguna** clave candidata.
* **Descomposición en dos pasos binarios:**
  1. Separamos los atributos dependientes de `ID_Orden` hacia $R_{2\_orden}$ y dejamos $R_{temp1}$:
     * **$R_{2\_orden}$**$(\underline{\text{ID\_Orden}}, \text{Fecha\_Emision}, \text{Estatus}, \text{ID\_Empleado}, \text{Nombre\_Empleado}, \text{Turno})$
     * **$R_{temp1}$**$(\underline{\text{ID\_Orden}}, \underline{\text{Numero\_Linea}}, \text{SKU}, \text{Nombre\_Producto}, \text{Peso\_Kg}, \text{ID\_Categoria}, \text{Nombre\_Categoria}, \text{Cantidad\_Pedida})$
  2. Separamos de $R_{temp1}$ los atributos dependientes de `SKU` hacia $R_{2\_producto}$:
     * **$R_{2\_producto}$**$(\underline{\text{SKU}}, \text{Nombre\_Producto}, \text{Peso\_Kg}, \text{ID\_Categoria}, \text{Nombre\_Categoria})$
     * **`DESPACHO_DETALLE_NORM`**$(\underline{\text{ID\_Orden}}, \underline{\text{Numero\_Linea}}, \text{SKU}, \text{Cantidad\_Pedida})$ con `UNIQUE (ID_Orden, SKU)`.
* **Resultado:** En $R_{2\_orden}$, $R_{2\_producto}$ y `DESPACHO_DETALLE_NORM` ya no queda ninguna dependencia parcial (**2FN alcanzada**). `DESPACHO_DETALLE_NORM` queda además inmediatamente en **BCNF**.

#### Paso 3: De 2FN a 3FN (Eliminar dependencias transitivas)
* **Dependencias transitivas detectadas:**
  1. En $R_{2\_orden}$: $\text{ID\_Orden} \to \text{ID\_Empleado}$ y **$d_4$: $\text{ID\_Empleado} \to \text{Nombre\_Empleado}, \text{Turno}$** (donde `ID_Empleado` no es superclave y `Nombre_Empleado`, `Turno` son no primos).
  2. En $R_{2\_producto}$: $\text{SKU} \to \text{ID\_Categoria}$ y **$d_6$: $\text{ID\_Categoria} \to \text{Nombre\_Categoria}$** (y $\text{Nombre\_Categoria} \to \text{ID\_Categoria}$, donde ninguno es superclave de $R_{2\_producto}$).
* **Descomposición:**
  1. Descomposición de $R_{2\_orden}$ (eliminando $d_4$ transitiva):
     * **`DESPACHO_EMPLEADO_NORM`**$(\underline{\text{ID\_Empleado}}, \text{Nombre\_Empleado}, \text{Turno})$
     * **`DESPACHO_ORDEN_NORM`**$(\underline{\text{ID\_Orden}}, \text{Fecha\_Emision}, \text{Estatus}, \text{ID\_Empleado})$
  2. Descomposición de $R_{2\_producto}$ (eliminando $d_6$ transitiva):
     * **`DESPACHO_CATEGORIA_NORM`**$(\underline{\text{ID\_Categoria}}, \text{Nombre\_Categoria})$ con `UNIQUE (Nombre_Categoria)`
     * **`DESPACHO_PRODUCTO_NORM`**$(\underline{\text{SKU}}, \text{Nombre\_Producto}, \text{Peso\_Kg}, \text{ID\_Categoria})$
* **Resultado:** Se obtienen las **6 tablas normalizadas en 3FN** implementadas en [`004-normalizacion-3fn.sql`](file:///c:/Users/mario/OneDrive/Escritorio/IPN/escom/BD%20hurtado/practica6-8/migraciones/004-normalizacion-3fn.sql).

#### Paso 4: Verificación hacia BCNF (3FN $\to$ BCNF)
Revisamos cada una de las 6 tablas resultantes bajo el criterio estricto de BCNF ($\forall X \to Y$ no trivial válida en la tabla, $X$ debe ser **superclave**):

1. `DESPACHO_CATEGORIA_NORM`: DFs $\text{ID\_Categoria} \to \text{Nombre\_Categoria}$ y $\text{Nombre\_Categoria} \to \text{ID\_Categoria}$. Ambos determinantes son claves candidatas $\implies$ **en BCNF**.
2. `DESPACHO_EMPLEADO_NORM`: único determinante $\{\text{ID\_Empleado}\}$ (PK) $\implies$ **en BCNF**.
3. `DESPACHO_ORDEN_NORM`: único determinante $\{\text{ID\_Orden}\}$ (PK) $\implies$ **en BCNF**.
4. `DESPACHO_PRODUCTO_NORM`: único determinante $\{\text{SKU}\}$ (PK) $\implies$ **en BCNF**.
5. `DESPACHO_DETALLE_NORM`: aunque tiene dos claves candidatas traslapadas $\{\text{ID\_Orden}, \text{Numero\_Linea}\}$ y $\{\text{ID\_Orden}, \text{SKU}\}$, los **únicos** determinantes de sus DFs internas son precisamente esas dos claves candidatas $\implies$ **en BCNF**.
6. `DESPACHO_ETIQUETA_RIESGO_NORM`: clave total $(\text{SKU}, \text{Etiqueta\_Riesgo})$, sin DFs no triviales $\implies$ **en BCNF** (y **4FN**).

> **Nota teórica (¿Cuándo diferirían 3FN y BCNF en este dominio?):**  
> Si en una tabla auxiliar de asignaciones $(\text{ID\_Orden}, \text{Zona\_Despacho}, \text{ID\_Empleado})$ existiera la regla adicional de que cada empleado opera **en una sola zona** ($\text{ID\_Empleado} \to \text{Zona\_Despacho}$) mientras una orden en una zona tiene un solo empleado ($\text{ID\_Orden}, \text{Zona\_Despacho} \to \text{ID\_Empleado}$), dicha relación estaría en **3FN** (porque $\text{Zona\_Despacho}$ es atributo primo al pertenecer a $CK_1 = \{\text{ID\_Orden}, \text{Zona\_Despacho}\}$), pero **violaría BCNF** porque el determinante $\text{ID\_Empleado}$ no es superclave. Para llevarla a BCNF habría que descomponerla en $(\underline{\text{ID\_Empleado}}, \text{Zona\_Despacho})$ y $(\underline{\text{ID\_Orden}}, \underline{\text{ID\_Empleado}})$. En las 6 tablas de `HOJA_DESPACHO_DENORMALIZADA` no existe un determinante no superclave, por lo que al alcanzar 3FN quedan directamente en **BCNF**.

---

### 1.3.3 Comprobación formal de Reunión Sin Pérdida y Preservación de Dependencias

#### Prueba 1: Reunión Sin Pérdida (Criterio de los atributos comunes)
Una descomposición binaria de $R$ en $R_1$ y $R_2$ tiene reunión sin pérdida (*lossless-join*) respecto a $F$ si y solo si:
$$(R_1 \cap R_2) \to R_1 \in F^+ \qquad \text{o} \qquad (R_1 \cap R_2) \to R_2 \in F^+$$
Y para descomposiciones con dependencias multivaluadas (Criterio de Fagin para 4FN/1FN), $R_1 \bowtie R_2 = R$ si $(R_1 \cap R_2) \twoheadrightarrow (R_1 \setminus R_2)$ o $(R_1 \cap R_2) \twoheadrightarrow (R_2 \setminus R_1)$.

Comprobamos **cada paso** de nuestra descomposición:

1. **Paso 0FN $\to$ 1FN ($R_0 \to \{R_{1a}, \text{DESPACHO\_ETIQUETA\_RIESGO\_NORM}\}$):**
   * Intersección: $R_{1a} \cap \text{DESPACHO\_ETIQUETA\_RIESGO\_NORM} = \{\text{SKU}\}$.
   * Sobre el dominio de producto, rige la dependencia multivaluada $\text{SKU} \twoheadrightarrow \text{Etiqueta\_Riesgo}$ (las etiquetas de riesgo dependen únicamente del `SKU` y son ortogonales a la orden y la línea).
   * Por el Teorema de Fagin, $\{\text{SKU}\} \twoheadrightarrow \{\text{Etiqueta\_Riesgo}\}$ garantiza **reunión sin pérdida** (cero tuplas perdidas y cero tuplas espurias al hacer `JOIN` sobre `SKU`).
2. **Paso 1FN $\to$ 2FN (Descomposición 2a: $R_{1a} \to \{R_{2\_orden}, R_{temp1}\}$):**
   * Intersección: $R_{2\_orden} \cap R_{temp1} = \{\text{ID\_Orden}\}$.
   * Cierre: $\{\text{ID\_Orden}\}^+ \supseteq \{\text{ID\_Orden}, \text{Fecha\_Emision}, \text{Estatus}, \text{ID\_Empleado}, \text{Nombre\_Empleado}, \text{Turno}\} = R_{2\_orden}$.
   * Por tanto, **$(R_{2\_orden} \cap R_{temp1}) \to R_{2\_orden} \in F^+$**. **Reunión sin pérdida demostrada.**
3. **Paso 1FN $\to$ 2FN (Descomposición 2b: $R_{temp1} \to \{R_{2\_producto}, \text{DESPACHO\_DETALLE\_NORM}\}$):**
   * Intersección: $R_{2\_producto} \cap \text{DESPACHO\_DETALLE\_NORM} = \{\text{SKU}\}$.
   * Cierre: $\{\text{SKU}\}^+ \supseteq \{\text{SKU}, \text{Nombre\_Producto}, \text{Peso\_Kg}, \text{ID\_Categoria}, \text{Nombre\_Categoria}\} = R_{2\_producto}$.
   * Por tanto, **$(R_{2\_producto} \cap \text{DESPACHO\_DETALLE\_NORM}) \to R_{2\_producto} \in F^+$**. **Reunión sin pérdida demostrada.**
4. **Paso 2FN $\to$ 3FN (Descomposición 3a: $R_{2\_orden} \to \{\text{DESPACHO\_ORDEN\_NORM}, \text{DESPACHO\_EMPLEADO\_NORM}\}$):**
   * Intersección: $\text{DESPACHO\_ORDEN\_NORM} \cap \text{DESPACHO\_EMPLEADO\_NORM} = \{\text{ID\_Empleado}\}$.
   * Cierre: $\{\text{ID\_Empleado}\}^+ \supseteq \{\text{ID\_Empleado}, \text{Nombre\_Empleado}, \text{Turno}\} = \text{DESPACHO\_EMPLEADO\_NORM}$.
   * Por tanto, **$(R_1 \cap R_2) \to \text{DESPACHO\_EMPLEADO\_NORM} \in F^+$**. **Reunión sin pérdida demostrada.**
5. **Paso 2FN $\to$ 3FN (Descomposición 3b: $R_{2\_producto} \to \{\text{DESPACHO\_PRODUCTO\_NORM}, \text{DESPACHO\_CATEGORIA\_NORM}\}$):**
   * Intersección: $\text{DESPACHO\_PRODUCTO\_NORM} \cap \text{DESPACHO\_CATEGORIA\_NORM} = \{\text{ID\_Categoria}\}$.
   * Cierre: $\{\text{ID\_Categoria}\}^+ \supseteq \{\text{ID\_Categoria}, \text{Nombre\_Categoria}\} = \text{DESPACHO\_CATEGORIA\_NORM}$.
   * Por tanto, **$(R_1 \cap R_2) \to \text{DESPACHO\_CATEGORIA\_NORM} \in F^+$**. **Reunión sin pérdida demostrada.**

Por transitividad de las descomposiciones binarias sin pérdida, el `JOIN` natural de las 6 tablas reconstruye exactamente las filas originales sin tuplas espurias.

#### Prueba 2: Preservación de Dependencias
Sea $F_{hoja}$ el conjunto de dependencias funcionales proyectadas sobre $R_{1a}$:
* En `DESPACHO_ORDEN_NORM`: $F_{\text{ORDEN}} = \{\text{ID\_Orden} \to \text{Fecha\_Emision}, \text{Estatus}, \text{ID\_Empleado}\}$ ($d_3$ reducida).
* En `DESPACHO_EMPLEADO_NORM`: $F_{\text{EMPLEADO}} = \{\text{ID\_Empleado} \to \text{Nombre\_Empleado}, \text{Turno}\}$ ($d_4$).
* En `DESPACHO_PRODUCTO_NORM`: $F_{\text{PRODUCTO}} = \{\text{SKU} \to \text{Nombre\_Producto}, \text{Peso\_Kg}, \text{ID\_Categoria}\}$ ($d_5$ reducida).
* En `DESPACHO_CATEGORIA_NORM`: $F_{\text{CATEGORIA}} = \{\text{ID\_Categoria} \to \text{Nombre\_Categoria},\; \text{Nombre\_Categoria} \to \text{ID\_Categoria}\}$ ($d_6$).
* En `DESPACHO_DETALLE_NORM`: $F_{\text{DETALLE}} = \{\text{ID\_Orden}, \text{Numero\_Linea} \to \text{SKU}, \text{Cantidad\_Pedida},\; \text{ID\_Orden}, \text{SKU} \to \text{Numero\_Linea}\}$ ($d_1, d_2$).

Verificamos $F_{hoja} \subseteq (F_{\text{ORDEN}} \cup F_{\text{EMPLEADO}} \cup F_{\text{PRODUCTO}} \cup F_{\text{CATEGORIA}} \cup F_{\text{DETALLE}})^+$:
* $d_3$ completa ($\text{ID\_Orden} \to \dots, \text{Nombre\_Empleado}, \text{Turno}$) se recupera por transitividad combinando $F_{\text{ORDEN}}$ y $F_{\text{EMPLEADO}}$.
* $d_5$ completa ($\text{SKU} \to \dots, \text{Nombre\_Categoria}$) se recupera por transitividad combinando $F_{\text{PRODUCTO}}$ y $F_{\text{CATEGORIA}}$.
* $d_1, d_2, d_4, d_6$ están literalmente contenidas dentro de una única relación cada una (verificables localmente por `PRIMARY KEY` / `UNIQUE` sin necesidad de `JOIN`).

**Conclusión:** $(F_{\text{ORDEN}} \cup F_{\text{EMPLEADO}} \cup F_{\text{PRODUCTO}} \cup F_{\text{CATEGORIA}} \cup F_{\text{DETALLE}})^+ = F_{hoja}^+$. La descomposición es **100 % preservadora de dependencias**, **100 % reunión sin pérdida** y **BCNF**.

---

### 1.3.4 Documentación de la Migración sobre la Base Poblada (`INSERT INTO ... SELECT`)

Toda la transición desde la tabla desnormalizada hacia el esquema normalizado en BCNF se implementó mediante tres scripts SQL idempotentes y transaccionales en `practica6-8/migraciones/` sin recargar manualmente datos desde CSV:

1. **[`003-tabla-desnormalizada.sql`](file:///c:/Users/mario/OneDrive/Escritorio/IPN/escom/BD%20hurtado/practica6-8/migraciones/003-tabla-desnormalizada.sql)**
   * Crea `HOJA_DESPACHO_DENORMALIZADA` (si no existe) con las 14 columnas denormalizadas y PK `(ID_Orden, Numero_Linea)`.
   * Puebla la tabla automáticamente mediante `INSERT INTO HOJA_DESPACHO_DENORMALIZADA SELECT ... ON CONFLICT DO NOTHING` leyendo de `DETALLE_ORDEN`, `ORDEN_SALIDA`, `EMPLEADO`, `PRODUCTO`, `CATEGORIA`, `PIEZA_SOLIDA` y `FLUIDO_QUIMICO`.
   * Construye el atributo multivaluado `Etiquetas_Riesgo` usando `CONCAT_WS(',', ...)` en orden alfabético canónico (`CARGA_PESADA`, `FRAGIL`, `GRAN_VOLUMEN`, `INFLAMABLE`; o `'ESTANDAR'` si ninguna aplica).
   * Con base en los CSV del repositorio (`practica4/datos/*.csv`), los datos de origen representan **440 filas** (correspondientes a 220 órdenes, 250 SKUs, 20 empleados y 10 categorías).

2. **[`004-normalizacion-3fn.sql`](file:///c:/Users/mario/OneDrive/Escritorio/IPN/escom/BD%20hurtado/practica6-8/migraciones/004-normalizacion-3fn.sql)**
   * Se ejecuta de forma atómica dentro de `BEGIN; ... COMMIT;`.
   * Crea en orden topológico las 6 tablas normalizadas con sus `PRIMARY KEY`, `UNIQUE`, `CHECK` y `FOREIGN KEY` (`ON DELETE RESTRICT` para proteger entidades maestras y `ON DELETE CASCADE` en detalle de orden y etiquetas del producto):
     * `DESPACHO_CATEGORIA_NORM`
     * `DESPACHO_PRODUCTO_NORM`
     * `DESPACHO_EMPLEADO_NORM`
     * `DESPACHO_ORDEN_NORM`
     * `DESPACHO_DETALLE_NORM`
     * `DESPACHO_ETIQUETA_RIESGO_NORM`
   * Migra automáticamente los renglones desde `HOJA_DESPACHO_DENORMALIZADA` con `INSERT INTO ... SELECT DISTINCT ... ON CONFLICT DO NOTHING`, explotando las etiquetas multivaluadas mediante `CROSS JOIN LATERAL unnest(string_to_array(h.Etiquetas_Riesgo, ','))`.
   * Sobre los datos derivados del conjunto CSV, las etiquetas multivaluadas de los 250 SKUs se descomponen en **284 filas atómicas** en `DESPACHO_ETIQUETA_RIESGO_NORM` (216 SKUs con 1 etiqueta y 34 SKUs con 2 etiquetas).
   * Archiva de manera idempotente la tabla original renombrándola a `HOJA_DESPACHO_DENORMALIZADA_ARCHIVO` (si se re-ejecuta el script por segunda vez consecutiva, detecta que ya fue migrada y archivada y finaliza sin errores ni duplicados).

3. **[`005-pruebas-normalizacion.sql`](file:///c:/Users/mario/OneDrive/Escritorio/IPN/escom/BD%20hurtado/practica6-8/migraciones/005-pruebas-normalizacion.sql)**
   * Verifica conteos por tabla, atomicidad en `DESPACHO_ETIQUETA_RIESGO_NORM` (`Etiqueta_Riesgo NOT LIKE '%,%'`) y 0 registros huérfanos.
   * Ejecuta la prueba empírica de **reunión sin pérdida** reconstruyendo las 14 columnas originales mediante `JOIN` de las 6 tablas (reagrupando `Etiquetas_Riesgo` con `string_agg(..., ',' ORDER BY Etiqueta_Riesgo)`) y comparando mediante `EXCEPT` bidireccional tanto contra `HOJA_DESPACHO_DENORMALIZADA_ARCHIVO` como contra las tablas base originales (aseverando **0 filas de diferencia**).
   * Comprueba mediante `SAVEPOINT` y `ROLLBACK` la eliminación total de las anomalías de **inserción** (alta de categoría/producto/empleado sin orden ficticia y rechazo FK ante SKU inexistente), **actualización** (edición de una sola fila propagada sin divergencias) y **borrado** (borrar una orden conserva empleado/producto/categoría y `ON DELETE RESTRICT` protege el historial).

#### Secuencia de ejecución en PostgreSQL 16 (sobre la base poblada)

```bash
# 1. Crear y poblar la tabla desnormalizada desde las tablas base ya cargadas
psql -h localhost -p 5433 -U admin -d almacen_piston -f practica6-8/migraciones/003-tabla-desnormalizada.sql

# 2. (Opcional) Verificar idempotencia ejecutando 003 una segunda vez
psql -h localhost -p 5433 -U admin -d almacen_piston -f practica6-8/migraciones/003-tabla-desnormalizada.sql

# 3. Normalizar en transacción moviendo renglones con INSERT INTO ... SELECT DISTINCT
psql -h localhost -p 5433 -U admin -d almacen_piston -f practica6-8/migraciones/004-normalizacion-3fn.sql

# 4. (Opcional) Verificar idempotencia ejecutando 004 una segunda vez
psql -h localhost -p 5433 -U admin -d almacen_piston -f practica6-8/migraciones/004-normalizacion-3fn.sql

# 5. Ejecutar batería de pruebas (conteos, JOIN + EXCEPT lossless-join y cero anomalías)
psql -h localhost -p 5433 -U admin -d almacen_piston -f practica6-8/migraciones/005-pruebas-normalizacion.sql
```

---

## Bibliografía

* Codd, E. F. (1970). A relational model of data for large shared data banks. *Communications of the ACM*, 13(6), 377–387.
* Date, C. J. (2004). *An Introduction to Database Systems* (8th ed.). Addison-Wesley.
* Elmasri, R., & Navathe, S. B. (2016). *Fundamentals of Database Systems* (7th ed.). Pearson.
* Fagin, R. (1977). Multivalued dependencies and a new normal form for relational databases. *ACM Transactions on Database Systems*, 2(3), 262–278.
* Silberschatz, A., Korth, H. F., & Sudarshan, S. (2020). *Database System Concepts* (7th ed.). McGraw-Hill.
