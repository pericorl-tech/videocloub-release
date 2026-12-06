#!/usr/bin/env bash
set -euo pipefail

REPO="pericorl-tech/videocloud-release"
MODE="user"
VERSION="latest"

while [ "$#" -gt 0 ]; do
  case "$1" in
    --system) MODE="system"; shift ;;
    --user) MODE="user"; shift ;;
    --version) VERSION="${2:?falta versión}"; shift 2 ;;
    -h|--help)
      echo "Uso: $0 [--user|--system] [--version vX.Y.Z]"
      exit 0
      ;;
    *) echo "Opción desconocida: $1" >&2; exit 2 ;;
  esac
done

case "$(uname -m)" in
  x86_64|amd64) ARCH="amd64" ;;
  aarch64|arm64) ARCH="arm64" ;;
  *) echo "Arquitectura no soportada: $(uname -m)" >&2; exit 1 ;;
esac

if [ "${MODE}" = "system" ]; then
  if [ "$(id -u)" -ne 0 ]; then
    echo "El modo --system requiere ejecutarse como root (sudo)." >&2
    exit 1
  fi
  INSTALL_DIR="/opt/videocloud"
  BIN_LINK="/usr/local/bin/videocloud"
else
  INSTALL_DIR="${HOME}/.local/opt/videocloud"
  BIN_LINK="${HOME}/.local/bin/videocloud"
fi

if [ "${VERSION}" = "latest" ]; then
  BASE_URL="https://github.com/${REPO}/releases/latest/download"
else
  BASE_URL="https://github.com/${REPO}/releases/download/${VERSION}"
fi

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "${TMP_DIR}"' EXIT

echo "Descargando manifiesto y checksums desde ${BASE_URL}..."
curl -fsSL "${BASE_URL}/SHA256SUMS.txt" -o "${TMP_DIR}/SHA256SUMS.txt"

FILENAME="$(awk "/linux-${ARCH}\\.tar\\.gz$/ {print \$2; exit}" "${TMP_DIR}/SHA256SUMS.txt")"
if [ -z "${FILENAME}" ]; then
  echo "No se encontró paquete linux-${ARCH} en SHA256SUMS.txt" >&2
  exit 1
fi
case "${FILENAME}" in
  *[!A-Za-z0-9._-]*|*/*|*..*)
    echo "Nombre de archivo inválido en SHA256SUMS.txt: ${FILENAME}" >&2
    exit 1
    ;;
esac

echo "Descargando ${FILENAME}..."
curl -fsSL "${BASE_URL}/${FILENAME}" -o "${TMP_DIR}/${FILENAME}"

echo "Verificando SHA-256..."
(
  cd "${TMP_DIR}"
  grep -F "  ${FILENAME}" SHA256SUMS.txt | sha256sum -c -
)

echo "Instalando en ${INSTALL_DIR}..."
rm -rf "${INSTALL_DIR}.new"
mkdir -p "${INSTALL_DIR}.new" "$(dirname "${BIN_LINK}")"
tar -xzf "${TMP_DIR}/${FILENAME}" -C "${INSTALL_DIR}.new" --strip-components=1
rm -rf "${INSTALL_DIR}"
mv "${INSTALL_DIR}.new" "${INSTALL_DIR}"
ln -sfn "${INSTALL_DIR}/videocloud" "${BIN_LINK}"

echo "Verificando binario instalado:"
"${BIN_LINK}" --version
echo "Instalación completada: ${BIN_LINK}"
