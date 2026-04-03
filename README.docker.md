# Infinite Mac — Docker

Run Infinite Mac locally in a Docker container.

## Quick Start

```bash
docker build -f Dockerfile.serve -t infinite-mac-serve .
mkdir -p .cache
docker run -p 3127:3127 -v ./.cache:/root/.infinite-mac-cache infinite-mac-serve
```

Open http://localhost:3127. The first run takes a few minutes to download
Mac OS disk images (~2GB) and generate chunk data. The `.cache` directory
persists downloads between container restarts.

## Build

```bash
docker build -f Dockerfile.serve -t infinite-mac-serve .
```

The image includes the frontend source, Node/Python dependencies, and
pre-compiled emulator WASM binaries. Emulator submodule source code is
excluded to keep the image small.

## Run

```bash
docker run -p 3127:3127 [options] infinite-mac-serve
```

### Environment Variables

| Variable | Default | Description |
|---|---|---|
| `IMPORT_MODE` | `minimal` | `minimal` includes System 1 through Mac OS 9.2.2. `full` adds Mac OS X, NeXTStep, and OPENSTEP (downloads ~10GB+). |
| `SKIP_IMPORT` | `0` | Set to `1` to skip disk data generation entirely (useful with bind-mounted pre-built data). |

### Bind Mounts

| Mount Point | Purpose |
|---|---|
| `/root/.infinite-mac-cache` | Caches downloaded OS disk images between runs. Without this, images are re-downloaded on every container start. |
| `/app/Images/build` | Pre-built disk chunk data. Bind-mount this to skip the import step entirely (use with `SKIP_IMPORT=1`). |

## Examples

### Default (System 1 through Mac OS 9)

```bash
mkdir -p .cache
docker run -p 3127:3127 \
  -v ./.cache:/root/.infinite-mac-cache \
  infinite-mac-serve
```

### Full OS library

```bash
mkdir -p .cache
docker run -p 3127:3127 \
  -v ./.cache:/root/.infinite-mac-cache \
  -e IMPORT_MODE=full \
  infinite-mac-serve
```

Includes all operating systems: System 1 through Mac OS 9.2.2, Mac OS X
10.0–10.4, NeXTStep, and OPENSTEP. Downloads are large (~10GB+) but
cached in the bind mount.

### Pre-built disk data

If you've already run `npm run import-disks` on the host:

```bash
docker run -p 3127:3127 \
  -v ./Images/build:/app/Images/build \
  -e SKIP_IMPORT=1 \
  infinite-mac-serve
```

### Detached mode

```bash
mkdir -p .cache
docker run -d -p 3127:3127 \
  -v ./.cache:/root/.infinite-mac-cache \
  --name infinite-mac \
  infinite-mac-serve

# View logs
docker logs -f infinite-mac

# Stop
docker stop infinite-mac
```

## Architecture

The container entrypoint:

1. Runs `import-disks` to generate disk chunk data and JSON manifests
   (unless `SKIP_IMPORT=1`)
2. Generates placeholder CD-ROM and library catalogs
3. Creates placeholder manifests for any OS versions not included in the
   current import mode (so Vite can resolve all imports)
4. Starts the Vite dev server on port 3127

Disk images are split into 256KB chunks identified by hash. The Vite dev
server (via the Cloudflare worker plugin) handles `/Disk/<hash>.chunk`
requests by redirecting to files in `/app/Images/build/`.
