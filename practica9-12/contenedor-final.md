# Prácticas 9–12 — Parte 5: Contenedor Final, `compose.yaml`, GitHub Actions y `README.md`

Este archivo reúne en un solo lugar las piezas listas para la **Parte 5** del proyecto **"El Pistón"** (PostgreSQL 16):
1. Script de arranque final dentro del contenedor (`entorno/runner-p9-12.sh`).
2. Archivo de orquestación (`entorno/compose.yaml`) para ejecutar todo con un solo comando.
3. Flujo de GitHub Actions (`.github/workflows/ci-pr.yml`) para validar Pull Requests en PostgreSQL 16.
4. Bloque actualizado del `README.md` (insignia CI, comando único en inglés al inicio y secciones de la Parte 4 y Parte 5).

---

## 1. Script de Arranque Final del Contenedor (`entorno/runner-p9-12.sh`)

Reconstruye la base de datos desde cero aplicando esquema, datos semilla y migraciones, ejecuta las consultas de la Parte 3 y corre las pruebas de la Parte 4 deteniéndose ante cualquier error (`ON_ERROR_STOP=1` y `set -euo pipefail`).

```bash
#!/usr/bin/env bash
set -euo pipefail

export PGPASSWORD="${POSTGRES_PASSWORD:-admin123}"
DB_HOST="${DB_HOST:-postgres}"
DB_PORT="${DB_PORT:-5432}"
DB_NAME="${POSTGRES_DB:-almacen_piston}"
DB_USER="${POSTGRES_USER:-admin}"

echo "=== Esperando a que PostgreSQL 16 esté listo en ${DB_HOST}:${DB_PORT} ==="
until pg_isready -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USER" -d "$DB_NAME" >/dev/null 2>&1; do
  sleep 1
done

psql_cmd() {
  psql -v ON_ERROR_STOP=1 -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USER" -d "$DB_NAME" "$@"
}

echo "=== 1. Reconstruyendo base de datos desde cero ==="
psql_cmd -c "DROP SCHEMA IF EXISTS public CASCADE; CREATE SCHEMA public;"

for f in /workspace/entorno/db/init/*.sql; do
  if [ -f "$f" ]; then
    echo "Aplicando inicialización: $f"
    psql_cmd -f "$f"
  fi
done

for f in /workspace/practica9-12/migraciones/*.sql; do
  if [ -f "$f" ]; then
    echo "Aplicando migración: $f"
    psql_cmd -f "$f"
  fi
done

echo "=== 2. Ejecutando consultas de verificación (Parte 3) ==="
for f in /workspace/practica9-12/consultas/*.sql; do
  if [ -f "$f" ]; then
    echo "--- Consulta: $(basename "$f") ---"
    psql_cmd -f "$f"
  fi
done

echo "=== 3. Ejecutando pruebas de disparadores y procedimientos (Parte 4) ==="
for f in /workspace/practica9-12/pruebas/*.sql; do
  if [ -f "$f" ]; then
    echo "--- Prueba: $(basename "$f") ---"
    psql_cmd -f "$f"
  fi
done

echo "=== Verificación completa exitosa ==="
```

---

## 2. Orquestación Final (`entorno/compose.yaml`)

Levanta PostgreSQL 16 y ejecuta el contenedor verificador (`runner_p9_12`) con un solo comando sin pedir interacción. Si falla alguna consulta o prueba, el contenedor termina con código de error distinto de cero.

```yaml
services:
  postgres:
    image: postgres:16-alpine
    container_name: piston_postgres_ci
    environment:
      POSTGRES_DB: ${POSTGRES_DB:-almacen_piston}
      POSTGRES_USER: ${POSTGRES_USER:-admin}
      POSTGRES_PASSWORD: ${POSTGRES_PASSWORD:-admin123}
    ports:
      - "5433:5432"
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U ${POSTGRES_USER:-admin} -d ${POSTGRES_DB:-almacen_piston}"]
      interval: 3s
      timeout: 3s
      retries: 20

  verificador_p9_12:
    image: postgres:16-alpine
    container_name: piston_verificador_p9_12
    depends_on:
      postgres:
        condition: service_healthy
    environment:
      DB_HOST: postgres
      DB_PORT: "5432"
      POSTGRES_DB: ${POSTGRES_DB:-almacen_piston}
      POSTGRES_USER: ${POSTGRES_USER:-admin}
      POSTGRES_PASSWORD: ${POSTGRES_PASSWORD:-admin123}
    volumes:
      - ../:/workspace:ro
    entrypoint: ["sh", "-c", "chmod +x /workspace/entorno/runner-p9-12.sh && /workspace/entorno/runner-p9-12.sh"]
```

---

## 3. Flujo de GitHub Actions (`.github/workflows/ci-pr.yml`)

Se activa en cada `pull_request` hacia `main` o `master`, levanta PostgreSQL 16, reconstruye la base desde los scripts versionados, carga datos y ejecuta consultas/pruebas con `-v ON_ERROR_STOP=1`.

```yaml
name: CI - Validación PostgreSQL 16 (PR)

on:
  pull_request:
    branches: [ main, master ]

jobs:
  verificar-bd:
    runs-on: ubuntu-latest
    services:
      postgres:
        image: postgres:16-alpine
        env:
          POSTGRES_DB: almacen_piston
          POSTGRES_USER: admin
          POSTGRES_PASSWORD: admin123
        ports:
          - 5432:5432
        options: >-
          --health-cmd pg_isready
          --health-interval 5s
          --health-timeout 3s
          --health-retries 20

    steps:
      - name: Checkout del repositorio
        uses: actions/checkout@v4

      - name: Instalar cliente psql
        run: sudo apt-get update && sudo apt-get install -y postgresql-client

      - name: Reconstruir esquema, cargar datos y validar consultas/pruebas
        env:
          PGPASSWORD: admin123
        run: |
          psql -v ON_ERROR_STOP=1 -h localhost -p 5432 -U admin -d almacen_piston -c "DROP SCHEMA IF EXISTS public CASCADE; CREATE SCHEMA public;"

          for f in entorno/db/init/*.sql; do
            [ -f "$f" ] && psql -v ON_ERROR_STOP=1 -h localhost -p 5432 -U admin -d almacen_piston -f "$f"
          done

          for f in practica9-12/migraciones/*.sql; do
            [ -f "$f" ] && psql -v ON_ERROR_STOP=1 -h localhost -p 5432 -U admin -d almacen_piston -f "$f"
          done

          for f in practica9-12/consultas/*.sql; do
            [ -f "$f" ] && psql -v ON_ERROR_STOP=1 -h localhost -p 5432 -U admin -d almacen_piston -f "$f"
          done

          for f in practica9-12/pruebas/*.sql; do
            [ -f "$f" ] && psql -v ON_ERROR_STOP=1 -h localhost -p 5432 -U admin -d almacen_piston -f "$f"
          done
```

---

## 4. Secciones Actualizadas para el `README.md` (Raíz del Repositorio)

### Encabezado y comando único al inicio del `README.md`

```markdown
![CI Status](https://github.com/Kazuto834/BD-Practica-4a12/actions/workflows/ci-pr.yml/badge.svg)

## Quick Start (Single-Command Execution)

```bash
cd entorno && docker compose up --build --abort-on-container-exit
```
```

### Partes 4 y 5 dentro del índice de Prácticas 9–12

```markdown
#### Parte 4. Disparadores y procedimientos almacenados
- **Ejercicio 4.1: El dato derivado de la Práctica 5.1 (`grupos.inscritos` en `universidad_avanzada`):** Documentación en [ejercicio-4-1-universidad.md](practica9-12/ejercicio-4-1-universidad.md), migración en [006-triggers-universidad.sql](practica9-12/migraciones/006-triggers-universidad.sql) y pruebas en [prueba-triggers-universidad.sql](practica9-12/pruebas/prueba-triggers-universidad.sql)
- **Ejercicio 4.2: Disparadores del proyecto propio ("El Pistón"):** Documentación en [disparadores.md](practica9-12/disparadores.md), migración en [007-triggers-piston.sql](practica9-12/migraciones/007-triggers-piston.sql) y pruebas en [prueba-triggers-piston.sql](practica9-12/pruebas/prueba-triggers-piston.sql)
- **Ejercicio 4.3: Procedimientos almacenados con validación y pruebas:** Definición en PL/pgSQL, validación de datos, reversión ante errores y pruebas de ejecución en [procedimientos.md](practica9-12/procedimientos.md)
- **Ejercicio 4.4: Permisos `EXECUTE` y actualización de matriz de P4:** Revocación de escritura directa, uso de `SECURITY DEFINER`, concesión de `EXECUTE` y matriz de permisos actualizada en [ejercicio-4-4-permisos.md](practica9-12/ejercicio-4-4-permisos.md) y en [permisos.md](practica4/permisos.md)

#### Parte 5. Contenedor e integración continua (CI/CD)
- **Orquestación de contenedores (un solo comando):** Reconstrucción automática de la base de datos, ejecución de consultas y validación de pruebas en [compose.yaml](entorno/compose.yaml) y [runner-p9-12.sh](entorno/runner-p9-12.sh)
- **Flujo de GitHub Actions (Pull Requests):** Validación automatizada de esquema, carga de datos y consultas en PostgreSQL 16 mediante [ci-pr.yml](.github/workflows/ci-pr.yml)
  - **Estado del flujo:** ![CI - Validación SQL](https://github.com/Kazuto834/BD-Practica-4a12/actions/workflows/ci-pr.yml/badge.svg)
  - **Evidencia de Pull Requests:** *(Pega aquí el enlace al PR que falló y el enlace al PR que pasó tras la corrección)*