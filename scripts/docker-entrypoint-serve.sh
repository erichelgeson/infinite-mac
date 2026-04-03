#!/usr/bin/env bash
set -e

cd /app

if [ "$SKIP_IMPORT" != "1" ]; then
    echo "==> Generating disk data (mode: ${IMPORT_MODE})..."
    if [ "$IMPORT_MODE" = "full" ]; then
        uv run scripts/import-disks.py
    else
        uv run scripts/import-disks.py minimal
    fi

    echo "==> Generating CD-ROM catalog (placeholder)..."
    uv run scripts/import-cd-roms.py placeholder

    echo "==> Generating library catalog (placeholder)..."
    uv run scripts/import-library.py placeholder
fi

# Create placeholder JSON stubs for any disk manifests referenced in disks.ts
# but not generated (e.g. Mac OS X/NeXT when running in minimal mode).
echo "==> Creating placeholder disk manifests for missing imports..."
grep -oP '@/Data/\K[^"]+\.dsk\.json' src/defs/disks.ts | sort -u | while read -r name; do
    target="src/Data/${name}"
    if [ ! -f "$target" ]; then
        disk_name="${name%.dsk.json}"
        echo "{\"name\":\"${disk_name}\",\"totalSize\":0,\"chunks\":[],\"chunkSize\":262144}" > "$target"
        echo "  Created placeholder: ${name}"
    fi
done

echo "==> Starting Infinite Mac dev server on port 3127..."
exec npx vite --host 0.0.0.0
