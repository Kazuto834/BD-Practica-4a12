# Práctica 6-8 — Ejercicio 1.4: El Almacén Asignado frente a las Formas Normales

**Proyecto Asignado:** Almacén de Datos de Obra Pública Municipal (Esquema Dimensional)  
**Proyecto Propio:** Almacén y Centro de Distribución Automotriz "El Pistón" (PostgreSQL 16)  
**Responsable (Integrante 2):** Danaet Montserrath González Martínez

---

## 1. Formas Normales de las Dimensiones y Dependencias Transitivas Conservadas

El almacén dimensional del proyecto asignado (Obra Pública Municipal) utiliza un esquema estrella desnormalizado a propósito para responder consultas analíticas sobre montos, avances y recursos de obra sin penalizar el rendimiento con múltiples uniones:

* **Dimensiones con jerarquías o catálogos aplanados (`DIM_OBRA`, `DIM_UBICACION` / `DIM_MUNICIPIO`, `DIM_CONTRATISTA` / `DIM_PARTIDA`):** Se encuentran en **2FN** (y en **1FN** si algún atributo descriptivo integra códigos compuestos), porque todos sus atributos dependen de la llave subrogada o clave primaria de la dimensión, pero conservan intencionalmente **dependencias transitivas** entre atributos no primos, por ejemplo:
  * $\text{ID\_Obra} \to \text{Clave\_Programa} \to (\text{Nombre\_Programa}, \text{Fondo\_Presupuestal})$
  * $\text{ID\_Ubicacion\_Obra} \to \text{Clave\_Municipio} \to (\text{Nombre\_Municipio}, \text{Region\_Estatal})$
* **Dimensiones de grano simple (`DIM_TIEMPO` / `DIM_ESTATUS`):** Aunque el tiempo tiene jerarquías naturales ($\text{Fecha} \to \text{Mes} \to \text{Trimestre} \to \text{Anio}$), se mantiene aplanada en **2FN** para filtrar directamente por año, trimestre o mes sin unir tablas auxiliares.

---

## 2. Qué Gana el Almacén al Conservarlas

1. **Reducción drástica de `JOIN` en consultas analíticas:** Los reportes gerenciales y agregaciones (`SUM`, `COUNT`, `GROUP BY`) acceden directamente a la tabla de hechos unida con un solo salto a cada dimensión, evitando esquemas copo de nieve profundos.
2. **Mayor velocidad de lectura y planes de ejecución más simples:** Al tener los atributos descriptivos pre-unidos en la dimensión, el optimizador realiza barridos e indexaciones más predecibles sobre grandes volúmenes históricos.
3. **Preservación del contexto histórico:** Cuando se carga un hecho con la descripción vigente en ese corte ETL, los indicadores históricos mantienen la clasificación con la que fueron reportados.

---

## 3. Cuándo Conviene Desnormalizar y Qué Vigilar en el Proyecto Propio

Conviene desnormalizar de manera controlada cuando la carga de trabajo es predominantemente analítica (OLAP), las consultas requieren agregaciones masivas con baja latencia y la integridad transaccional ya está protegida en la base operativa origen o en el flujo ETL. Si aplicara este criterio en mi proyecto propio (*Almacén y Centro de Distribución Automotriz "El Pistón"*), tendría que vigilar que las tablas operativas centrales (`CATEGORIA`, `PRODUCTO`, `PIEZA_SOLIDA`, `FLUIDO_QUIMICO`, `EMPLEADO`, `UBICACION`, `ORDEN_SALIDA`, `DETALLE_ORDEN` e `INVENTARIO_FISICO`) permanezcan en **3FN / BCNF** para evitar anomalías de inserción, actualización y borrado, controlar cualquier tabla resumen o vista materializada con reglas estrictas de refresco para que no diverja de los datos reales, y verificar que las redundancias analíticas no provoquen dobles conteos al sumar pesos o cantidades de inventario.