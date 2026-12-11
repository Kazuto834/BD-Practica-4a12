#!/usr/bin/env python3
"""
Regenera el grupo de relaciones para RelaX directamente desde PostgreSQL.
"""

import json
import os
import subprocess
import sys
from pathlib import Path


def run_psql_json(sql: str) -> list[dict]:
    """Ejecuta una consulta en psql y devuelve filas como lista de dicts."""
    env = os.environ.copy()
    cmd = [
        "psql",
        "-v",
        "ON_ERROR_STOP=1",
        "-t",
        "-A",
        "-c",
        f"SELECT COALESCE(json_agg(t), '[]'::json) FROM ({sql}) t;",
    ]
    proc = subprocess.run(cmd, env=env, capture_output=True, text=True, check=True)
    raw = proc.stdout.strip()
    return json.loads(raw) if raw else []


def format_relax_val(val) -> str:
    if val is None:
        return "null"
    if isinstance(val, bool):
        return "true" if val else "false"
    if isinstance(val, (int, float)):
        return str(val)
    text = str(val).replace("'", "''")
    return f"'{text}'"


def main() -> int:
    out_dir = Path("/work/relax")
    out_dir.mkdir(parents=True, exist_ok=True)

    # Obtener tablas base del esquema public (excluyendo tabla interna de migraciones)
    tables_rows = run_psql_json(
        """
        SELECT table_name
        FROM information_schema.tables
        WHERE table_schema = 'public'
          AND table_type = 'BASE TABLE'
          AND table_name <> 'schema_migrations_p6_8'
        ORDER BY table_name
        """
    )
    tables = [r["table_name"] for r in tables_rows]

    if not tables:
        print("No se encontraron tablas en el esquema public.", file=sys.stderr)
        return 1

    relax_blocks: list[str] = [
        "// Grupo de relaciones generado automáticamente desde PostgreSQL (RelaX)",
        f"// Relaciones incluidas: {', '.join(tables)}",
        "",
    ]
    export_payload: dict[str, list[dict]] = {}

    for tbl in tables:
        cols_rows = run_psql_json(
            f"""
            SELECT column_name
            FROM information_schema.columns
            WHERE table_schema = 'public' AND table_name = '{tbl}'
            ORDER BY ordinal_position
            """
        )
        cols = [c["column_name"] for c in cols_rows]
        rows = run_psql_json(f'SELECT * FROM "{tbl}"')
        export_payload[tbl] = rows

        header = f"{tbl} = {{"
        col_line = "  " + ", ".join(cols)
        tuple_lines: list[str] = []
        for r in rows:
            vals = ", ".join(format_relax_val(r.get(c)) for c in cols)
            tuple_lines.append(f"  {vals}")

        if tuple_lines:
            block = f"{header}\n{col_line}\n" + ",\n".join(tuple_lines) + "\n}"
        else:
            block = f"{header}\n{col_line}\n}}"
        relax_blocks.append(block)
        relax_blocks.append("")

    txt_path = out_dir / "grupo_relax.txt"
    json_path = out_dir / "grupo_relax.json"

    txt_path.write_text("\n".join(relax_blocks).strip() + "\n", encoding="utf-8")
    json_path.write_text(json.dumps(export_payload, indent=2, ensure_ascii=False), encoding="utf-8")

    print(f"Generados {txt_path} y {json_path} con {len(tables)} relaciones.")
    return 0


if __name__ == "__main__":
    sys.exit(main())