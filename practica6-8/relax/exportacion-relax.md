#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OUT_FILE="${1:-$SCRIPT_DIR/grupo.txt}"

PGHOST="${PGHOST:-localhost}"
PGPORT="${PGPORT:-5432}"
PGDATABASE="${PGDATABASE:-practica_almacen}"
PGUSER="${PGUSER:-usr_consulta}"

PGPASSWORD="${PGPASSWORD:-ConsultaPiston2026!}" psql \
  -h "$PGHOST" \
  -p "$PGPORT" \
  -U "$PGUSER" \
  -d "$PGDATABASE" \
  -v ON_ERROR_STOP=1 \
  --tuples-only \
  --no-align \
  -f "$SCRIPT_DIR/exportar-grupo.sql" > "$OUT_FILE"

echo "Grupo de RelaX regenerado en: $OUT_FILE"