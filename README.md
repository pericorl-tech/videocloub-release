# VideoCloud · Distribución Oficial

Distribución binaria pública de **VideoCloud**, plataforma autónoma de mediateca personal y doméstica.

Este repositorio contiene únicamente **artefactos compilados** (en [Releases](https://github.com/pericorl-tech/videocloud-release/releases)), manifiestos de integridad (`SHA256SUMS.txt`, `manifest-latest.json`) e **instaladores verificados** para Unix (Linux) y Windows. El código fuente permanece en el repositorio privado.

## Plataformas soportadas

| Plataforma | Arquitectura | Artefacto |
|---|---|---|
| Linux (Debian 12+, Ubuntu 22.04/24.04, Raspberry Pi OS) | `x86_64` (`amd64`) | `videocloud-<versión>-linux-amd64.tar.gz` |
| Linux (Raspberry Pi 4/5, servidores ARM64) | `aarch64` (`arm64`) | `videocloud-<versión>-linux-arm64.tar.gz` |
| Windows 10 / 11 | `x64` (`amd64`) | `videocloud-<versión>-windows-amd64.zip` |

## Instalación rápida

### Linux (`amd64` y `arm64`)

```bash
bash installer-linux/install.sh
```

El instalador detecta la arquitectura (`amd64` o `arm64`), descarga el paquete y `SHA256SUMS.txt` desde el último Release, verifica la firma SHA-256 e instala el binario en `~/.local/opt/videocloud` con enlace simbólico en `~/.local/bin/videocloud` (o en `/opt/videocloud` y `/usr/local/bin/videocloud` si se ejecuta con `--system` como `root`).

### Windows (`x64`)

```powershell
powershell -ExecutionPolicy Bypass -File .\installer-windows\install.ps1
```

Descarga el paquete `.zip` y `SHA256SUMS.txt` del último Release, verifica el hash SHA-256 e instala `videocloud.exe` en `%LOCALAPPDATA%\VideoCloud`.

## Verificación manual de integridad y firma Ed25519

```bash
# 1. Verificar firma Ed25519 de SHA256SUMS.txt con release-public.key
openssl pkeyutl -verify -pubin -inkey release-public.key -rawin \
  -in SHA256SUMS.txt -sigfile <(base64 -d SHA256SUMS.txt.sig)

# 2. Verificar hash SHA-256 del paquete descargado
sha256sum -c SHA256SUMS.txt --ignore-missing
```

## Plugins oficiales

Los paquetes `.vcp` y binarios del sidecar P2P se distribuyen en el repositorio público [`videocloud-plugin-release`](https://github.com/pericorl-tech/videocloud-plugin-release/releases).
