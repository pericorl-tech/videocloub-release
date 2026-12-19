#!/usr/bin/env bash
# ============================================================================
# VideoCloub · Instalador interactivo para Ubuntu, Debian, Raspberry Pi OS y Linux
#
# Características:
#   - Autodetecta arquitectura (amd64 / arm64) y entorno (Escritorio vs Servidor).
#   - Asistente interactivo claro y configurable (o modo desatendido con --yes).
#   - Verificación criptográfica SHA-256 obligatoria de la release oficial.
#   - Modo Escritorio: crea lanzador de aplicación (.desktop + icono) para abrir
#     VideoCloub en su propia ventana de aplicación (`videocloub desktop`).
#   - Configuración opcional de servicio systemd (24/7), puerto, acceso LAN,
#     cortafuegos UFW e instalación de ffmpeg.
#
# Uso:
#   bash deploy/install-linux.sh
#   bash deploy/install-linux.sh --yes --desktop --port 8765
#   sudo bash deploy/install-linux.sh --yes --system --server --host 0.0.0.0
# ============================================================================

set -euo pipefail

REPO="${VIDEOCLOUB_RELEASE_REPO:-pericorl-tech/videocloub-release}"
VERSION=""
NON_INTERACTIVE=0

# Valores que el asistente puede ajustar o recibir por flags
INSTALL_SCOPE=""      # user | system
PROFILE=""            # desktop | server
BIND_HOST=""          # 0.0.0.0 | 127.0.0.1
PORT=""               # 8765
ENABLE_SYSTEMD=""     # yes | no
ENABLE_LINGER=""      # yes | no
INSTALL_APP_MENU=""   # yes | no
CREATE_DESKTOP_ICON="" # yes | no
INSTALL_FFMPEG="yes"  # yes | no
CONFIGURE_UFW=""      # yes | no

usage() {
  cat <<'EOF'
Instalador oficial de VideoCloub para Linux (Ubuntu / Debian / Raspberry Pi OS)

Opciones:
  --version <vX.Y.Z>    Instalar una versión específica (por defecto: última release)
  --user                Instalar en modo usuario (~/.local/opt/videocloub, sin sudo)
  --system              Instalar en modo sistema (/opt/videocloub, requiere sudo/root)
  --desktop             Perfil Escritorio (crea ventana de aplicación y lanzador .desktop)
  --server              Perfil Servidor / Headless (sin lanzador gráfico)
  --host <ip>           Interfaz HTTP de escucha (por defecto: 0.0.0.0)
  --port <puerto>       Puerto HTTP (por defecto: 8765)
  --with-systemd        Activar servicio automático systemd
  --no-systemd          No configurar servicio systemd
  --no-ffmpeg           Omitir la instalación automática de FFmpeg y FFprobe
  --desktop-icon        Crear también acceso directo en el Escritorio (modo --desktop)
  --yes, -y             Modo no interactivo (acepta opciones detectadas/indicadas)
  -h, --help            Muestra esta ayuda
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --version) VERSION="${2:?Falta valor para --version}"; shift 2 ;;
    --user) INSTALL_SCOPE="user"; shift ;;
    --system) INSTALL_SCOPE="system"; shift ;;
    --desktop) PROFILE="desktop"; shift ;;
    --server) PROFILE="server"; shift ;;
    --host) BIND_HOST="${2:?Falta valor para --host}"; shift 2 ;;
    --port) PORT="${2:?Falta valor para --port}"; shift 2 ;;
    --with-systemd) ENABLE_SYSTEMD="yes"; shift ;;
    --no-systemd) ENABLE_SYSTEMD="no"; shift ;;
    --no-ffmpeg) INSTALL_FFMPEG="no"; shift ;;
    --desktop-icon) CREATE_DESKTOP_ICON="yes"; shift ;;
    --yes|-y) NON_INTERACTIVE=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Opción desconocida: $1" >&2; usage >&2; exit 2 ;;
  esac
done

# ---------------------------------------------------------------------------
# Utilidades de terminal y autodetección
# ---------------------------------------------------------------------------
has_tty() {
  [[ -t 0 ]]
}

if [[ ! -t 0 ]] && [[ "$NON_INTERACTIVE" -eq 0 ]]; then
  echo "Aviso: stdin no es un terminal (ejecución por tubería o no interactiva); se usarán los valores autodetectados (--yes)." >&2
  echo "       Para usar el asistente interactivo, descarga el script y ejecútalo con bash, o usa: bash <(curl -fsSL ...)" >&2
  NON_INTERACTIVE=1
fi

read_prompt() {
  local prompt="$1"
  local var=""
  if [[ -t 0 ]]; then
    read -r -p "$prompt" var || true
  fi
  printf '%s' "$var"
}

ask_yes_no() {
  local question="$1"
  local default_ans="$2" # yes | no
  if [[ "$NON_INTERACTIVE" -eq 1 ]] || ! has_tty; then
    printf '%s' "$default_ans"
    return 0
  fi
  local hint="[S/n]"
  [[ "$default_ans" == "no" ]] && hint="[s/N]"
  while true; do
    local ans
    ans="$(read_prompt "  ${question} ${hint}: ")"
    ans="${ans,,}"
    if [[ -z "$ans" ]]; then
      printf '%s' "$default_ans"
      return 0
    fi
    case "$ans" in
      s|si|sí|y|yes) printf 'yes'; return 0 ;;
      n|no) printf 'no'; return 0 ;;
      *) echo "    Responde 's' (sí) o 'n' (no)." >&2 ;;
    esac
  done
}

ask_value() {
  local question="$1"
  local default_val="$2"
  if [[ "$NON_INTERACTIVE" -eq 1 ]] || ! has_tty; then
    printf '%s' "$default_val"
    return 0
  fi
  local ans
  ans="$(read_prompt "  ${question} [${default_val}]: ")"
  if [[ -z "$ans" ]]; then
    printf '%s' "$default_val"
  else
    printf '%s' "$ans"
  fi
}

detect_arch() {
  local machine
  machine="$(uname -m)"
  case "$machine" in
    x86_64|amd64) echo "amd64" ;;
    aarch64|arm64) echo "arm64" ;;
    *)
      echo "Error: arquitectura no soportada ($machine). Se requiere amd64 o arm64 (64 bits)." >&2
      exit 1
      ;;
  esac
}

detect_desktop_env() {
  # Devuelve "desktop" si detecta entorno gráfico local, o "server" en caso contrario
  local is_ssh=0
  [[ -n "${SSH_CONNECTION:-}" || -n "${SSH_TTY:-}" ]] && is_ssh=1

  if [[ -n "${WAYLAND_DISPLAY:-}" || -n "${DISPLAY:-}" ]]; then
    echo "desktop"
    return 0
  fi
  if [[ -n "${XDG_CURRENT_DESKTOP:-}" || -n "${DESKTOP_SESSION:-}" ]] && [[ "$is_ssh" -eq 0 ]]; then
    echo "desktop"
    return 0
  fi
  if [[ "$is_ssh" -eq 0 ]]; then
    for wm in gnome-shell plasmashell xfce4-session cinnamon mate-session sway hyprland; do
      if command -v "$wm" >/dev/null 2>&1; then
        echo "desktop"
        return 0
      fi
    done
  fi
  echo "server"
}

run_as_root() {
  if [[ "$(id -u)" -eq 0 ]]; then
    "$@"
  elif command -v sudo >/dev/null 2>&1; then
    sudo "$@"
  else
    echo "Error: se necesitan permisos de administrador (root/sudo) para: $*" >&2
    exit 1
  fi
}

# El servicio integrado sólo puede ejecutar los dos binarios del sistema.
# Una copia en el PATH del instalador no basta para Landlock o Bubblewrap.
media_tools_ready() {
  local tool mode owner
  for tool in /usr/bin/ffmpeg /usr/bin/ffprobe; do
    [[ -f "$tool" && -x "$tool" && ! -L "$tool" ]] || return 1
    read -r owner mode < <(stat -c '%u %a' "$tool") || return 1
    [[ "$owner" == 0 ]] && (( (8#$mode & 06022) == 0 && (8#$mode & 0001) != 0 )) || return 1
    env -i PATH=/usr/bin:/bin LANG=C "$tool" -version </dev/null >/dev/null 2>&1 || return 1
  done
}

ensure_media_tools() {
  media_tools_ready && return 0
  echo "-> Preparando FFmpeg y FFprobe para el servicio integrado..."
  if [[ ! -x /usr/bin/apt-get ]]; then
    echo "Falta el paquete ffmpeg del sistema. Instálalo con el gestor de tu distribución y vuelve a ejecutar el instalador." >&2
    return 1
  fi
  # --reinstall también repara un paquete registrado con un binario ausente.
  # Usar el índice local cuando esté disponible. Actualizarlo sólo si falla.
  local -a install=(env DEBIAN_FRONTEND=noninteractive /usr/bin/apt-get install -y --no-install-recommends --no-remove --reinstall ffmpeg)
  if ! run_as_root "${install[@]}"; then
    run_as_root /usr/bin/apt-get update -qq && run_as_root "${install[@]}" || return 1
  fi
  media_tools_ready
}

# ---------------------------------------------------------------------------
# Comprobación de requisitos básicos
# ---------------------------------------------------------------------------
for tool in curl tar sha256sum; do
  if ! command -v "$tool" >/dev/null 2>&1; then
    echo "Error: falta la herramienta requerida '$tool'. Instálala con: sudo apt update && sudo apt install -y curl tar coreutils" >&2
    exit 1
  fi
done

ARCH="$(detect_arch)"
DETECTED_PROFILE="$(detect_desktop_env)"
HAS_FFMPEG=0
media_tools_ready && HAS_FFMPEG=1
HAS_SYSTEMD=0
command -v systemctl >/dev/null 2>&1 && [[ -d /run/systemd/system ]] && HAS_SYSTEMD=1
HAS_UFW=0
if command -v ufw >/dev/null 2>&1; then
  if ufw status 2>/dev/null | grep -qi "Status: active"; then
    HAS_UFW=1
  fi
fi

echo ""
echo "=================================================================="
echo "  VideoCloub · Instalador para Linux (${ARCH})"
echo "=================================================================="
echo "  Entorno detectado : $([[ "$DETECTED_PROFILE" == "desktop" ]] && echo "Escritorio (${XDG_CURRENT_DESKTOP:-GUI})" || echo "Servidor / Headless")"
echo "  FFmpeg y FFprobe  : $([[ "$HAS_FFMPEG" -eq 1 ]] && echo "Disponibles" || echo "Faltan o requieren reparación")"
echo "  systemd           : $([[ "$HAS_SYSTEMD" -eq 1 ]] && echo "Disponible" || echo "No disponible")"
echo "=================================================================="
echo ""

# ---------------------------------------------------------------------------
# Asistente interactivo de configuración
# ---------------------------------------------------------------------------
if [[ -z "$PROFILE" ]]; then
  if [[ "$NON_INTERACTIVE" -eq 1 ]] || ! has_tty; then
    PROFILE="$DETECTED_PROFILE"
  else
    echo "1) Tipo de equipo / experiencia:"
    echo "   [1] Escritorio (añade icono en Menú de Aplicaciones y abre en ventana propia)"
    echo "   [2] Servidor / Headless (solo servicio web en red, sin lanzador gráfico)"
    default_choice="$([[ "$DETECTED_PROFILE" == "desktop" ]] && echo "1" || echo "2")"
    choice="$(ask_value "Elige perfil (1 o 2)" "$default_choice")"
    if [[ "$choice" == "1" ]]; then
      PROFILE="desktop"
    else
      PROFILE="server"
    fi
    echo ""
  fi
fi

if [[ -z "$INSTALL_SCOPE" ]]; then
  default_scope="$([[ "$(id -u)" -eq 0 ]] && echo "system" || echo "user")"
  if [[ "$NON_INTERACTIVE" -eq 1 ]] || ! has_tty; then
    INSTALL_SCOPE="$default_scope"
  else
    echo "2) Ámbito de instalación:"
    echo "   [1] Usuario actual (~/.local/opt/videocloub, sin sudo — recomendado en escritorio)"
    echo "   [2] Sistema (/opt/videocloub, para todos los usuarios — recomendado en servidores)"
    default_scope_num="$([[ "$default_scope" == "system" ]] && echo "2" || echo "1")"
    scope_choice="$(ask_value "Elige ámbito (1 o 2)" "$default_scope_num")"
    if [[ "$scope_choice" == "2" ]]; then
      INSTALL_SCOPE="system"
    else
      INSTALL_SCOPE="user"
    fi
    echo ""
  fi
fi

if [[ -z "$PORT" ]]; then
  PORT="$(ask_value "3) Puerto HTTP de VideoCloub" "8765")"
fi
if ! [[ "$PORT" =~ ^[0-9]+$ ]] || (( PORT < 1 || PORT > 65535 )); then
  echo "Error: puerto inválido '$PORT' (debe estar entre 1 y 65535)." >&2
  exit 2
fi

if ! [[ "$REPO" =~ ^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$ ]]; then
  echo "Error: repositorio de releases inválido '$REPO'." >&2
  exit 2
fi
if [[ -n "$VERSION" ]] && ! [[ "$VERSION" =~ ^v?[0-9]+\.[0-9]+\.[0-9]+(-[A-Za-z0-9.]+)?$ ]]; then
  echo "Error: versión inválida '$VERSION' (esperado p. ej. v1.7.17)." >&2
  exit 2
fi

if [[ -z "$BIND_HOST" ]]; then
  lan_access="$(ask_yes_no "¿Permitir acceso desde otros dispositivos de tu red local (móvil, TV, tablet)?" "yes")"
  if [[ "$lan_access" == "yes" ]]; then
    BIND_HOST="0.0.0.0"
  else
    BIND_HOST="127.0.0.1"
  fi
fi
if ! [[ "$BIND_HOST" =~ ^([0-9]{1,3}(\.[0-9]{1,3}){3}|localhost|::|::1|[0-9A-Fa-f:]+)$ ]]; then
  echo "Error: dirección --host inválida '$BIND_HOST' (usa una IP válida o localhost)." >&2
  exit 2
fi

if [[ -z "$ENABLE_SYSTEMD" ]]; then
  if [[ "$HAS_SYSTEMD" -eq 1 ]]; then
    ENABLE_SYSTEMD="$(ask_yes_no "¿Configurar inicio automático en segundo plano con systemd?" "yes")"
  else
    ENABLE_SYSTEMD="no"
  fi
fi

if [[ "$ENABLE_SYSTEMD" == "yes" && "$INSTALL_SCOPE" == "user" && -z "$ENABLE_LINGER" ]]; then
  default_linger="$([[ "$PROFILE" == "server" ]] && echo "yes" || echo "no")"
  ENABLE_LINGER="$(ask_yes_no "¿Mantener el servidor activo 24/7 aunque cierres sesión (loginctl enable-linger)?" "$default_linger")"
fi

if [[ "$PROFILE" == "desktop" ]]; then
  if [[ -z "$INSTALL_APP_MENU" ]]; then
    INSTALL_APP_MENU="$(ask_yes_no "¿Crear lanzador en el Menú de Aplicaciones para abrir VideoCloub como ventana de app?" "yes")"
  fi
  if [[ "$INSTALL_APP_MENU" == "yes" && "$INSTALL_SCOPE" == "user" && -z "$CREATE_DESKTOP_ICON" ]]; then
    CREATE_DESKTOP_ICON="$(ask_yes_no "¿Crear también un acceso directo en el Escritorio?" "yes")"
  fi
else
  INSTALL_APP_MENU="no"
  CREATE_DESKTOP_ICON="no"
fi

if [[ "$HAS_UFW" -eq 1 && "$BIND_HOST" == "0.0.0.0" && -z "$CONFIGURE_UFW" ]]; then
  CONFIGURE_UFW="$(ask_yes_no "Se detectó el cortafuegos UFW activo. ¿Abrir el puerto ${PORT}/tcp para tu red local?" "yes")"
fi

echo ""
echo "Resumen de instalación:"
echo "  - Perfil           : ${PROFILE}"
echo "  - Ámbito           : ${INSTALL_SCOPE}"
echo "  - Dirección/Puerto : ${BIND_HOST}:${PORT}"
echo "  - Inicio systemd   : ${ENABLE_SYSTEMD}"
if [[ "$PROFILE" == "desktop" ]]; then
  echo "  - Ventana de app   : Menú=${INSTALL_APP_MENU}, Escritorio=${CREATE_DESKTOP_ICON:-no}"
fi
echo ""

# ---------------------------------------------------------------------------
# Preparar las herramientas antes de reemplazar una instalación existente.
if [[ "$INSTALL_FFMPEG" == "yes" ]] && ! ensure_media_tools; then
  echo "No se pudieron preparar FFmpeg y FFprobe. Comprueba los permisos y la conexión y vuelve a ejecutar el instalador." >&2
  if [[ "$INSTALL_SCOPE" == "system" ]]; then
    echo "Se conserva la instalación anterior. Para continuar sin audio usa --no-ffmpeg." >&2
    exit 1
  fi
  echo "La instalación de usuario continuará sin verificación de audio integrada." >&2
fi

# ---------------------------------------------------------------------------
# Descarga y verificación SHA-256 del paquete oficial
# ---------------------------------------------------------------------------
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

if [[ -z "$VERSION" ]]; then
  echo "-> Consultando última versión disponible en ${REPO}..."
  MANIFEST_URL="https://github.com/${REPO}/releases/latest/download/manifest-latest.json"
  curl --proto '=https' --tlsv1.2 -fsSL "$MANIFEST_URL" -o "${TMP_DIR}/manifest.json"
  VERSION="$(grep -oE '"tag"[[:space:]]*:[[:space:]]*"[^"]+"' "${TMP_DIR}/manifest.json" | head -n 1 | cut -d'"' -f4)"
  if [[ -z "$VERSION" ]] || ! [[ "$VERSION" =~ ^v?[0-9]+\.[0-9]+\.[0-9]+(-[A-Za-z0-9.]+)?$ ]]; then
    echo "Error: no se pudo determinar una versión válida desde ${MANIFEST_URL}." >&2
    exit 1
  fi
fi

BASE_URL="https://github.com/${REPO}/releases/download/${VERSION}"
VER_NO_V="${VERSION#v}"
ARCHIVE_NAME="videocloub-${VER_NO_V}-linux-${ARCH}.tar.gz"

echo "-> Descargando SHA256SUMS.txt y ${ARCHIVE_NAME} (${VERSION})..."
curl --proto '=https' --tlsv1.2 -fsSL "${BASE_URL}/SHA256SUMS.txt" -o "${TMP_DIR}/SHA256SUMS.txt"
curl --proto '=https' --tlsv1.2 -fL --progress-bar "${BASE_URL}/${ARCHIVE_NAME}" -o "${TMP_DIR}/${ARCHIVE_NAME}"

echo "-> Verificando integridad criptográfica SHA-256..."
(
  cd "$TMP_DIR"
  grep -F "  ${ARCHIVE_NAME}" SHA256SUMS.txt | sha256sum -c -
)

# ---------------------------------------------------------------------------
# Extracción e instalación del binario
# ---------------------------------------------------------------------------
if [[ "$INSTALL_SCOPE" == "system" ]]; then
  INSTALL_DIR="/opt/videocloub"
  BIN_LINK="/usr/local/bin/videocloub"
  echo "-> Instalando en ${INSTALL_DIR}..."
  run_as_root rm -rf "$INSTALL_DIR"
  run_as_root mkdir -p "$INSTALL_DIR"
  run_as_root tar --no-same-owner --no-same-permissions -xzf "${TMP_DIR}/${ARCHIVE_NAME}" -C "$INSTALL_DIR" --strip-components=1
  run_as_root chmod 755 "${INSTALL_DIR}/videocloub"
  run_as_root ln -sf "${INSTALL_DIR}/videocloub" "$BIN_LINK"
else
  INSTALL_DIR="${HOME}/.local/opt/videocloub"
  BIN_DIR="${HOME}/.local/bin"
  BIN_LINK="${BIN_DIR}/videocloub"
  echo "-> Instalando en ${INSTALL_DIR}..."
  rm -rf "$INSTALL_DIR"
  mkdir -p "$INSTALL_DIR" "$BIN_DIR"
  tar --no-same-owner --no-same-permissions -xzf "${TMP_DIR}/${ARCHIVE_NAME}" -C "$INSTALL_DIR" --strip-components=1
  chmod 755 "${INSTALL_DIR}/videocloub"
  ln -sf "${INSTALL_DIR}/videocloub" "$BIN_LINK"
fi

echo "-> Validando binario instalado..."
"$BIN_LINK" --version

# ---------------------------------------------------------------------------
# Servicio systemd opcional
# ---------------------------------------------------------------------------
if [[ "$ENABLE_SYSTEMD" == "yes" ]]; then
  if [[ "$INSTALL_SCOPE" == "system" ]]; then
    UNIT_PATH="/etc/systemd/system/videocloub-server.service"
    if [[ -f "$UNIT_PATH" ]] && ! run_as_root grep -q '^User=' "$UNIT_PATH" && run_as_root test -d /root/.local/share/videocloub; then
      echo "Se conserva la unidad antigua con su biblioteca. El servicio integrado necesita una cuenta sin privilegios."
    else
      SERVICE_USER="videocloub"
      DATA_DIR="/var/lib/videocloub"
      # El instalador de fuentes también puede reservar un UID alto para el servicio.
      is_service_user() {
        local login_shell
        login_shell="$(getent passwd "$1" | cut -d: -f7)" || return 1
        [[ "$(id -u "$1")" != 0 && "$(id -Gn "$1")" == "$1" ]] || return 1
        [[ "$login_shell" == */nologin || "$login_shell" == */false ]]
      }
      if id -u "$SERVICE_USER" >/dev/null 2>&1 && ! is_service_user "$SERVICE_USER"; then
        SERVICE_USER="videocloub-core"
      fi
      if ! id -u "$SERVICE_USER" >/dev/null 2>&1; then
        echo "-> Creando usuario de sistema sin privilegios '${SERVICE_USER}'..."
        run_as_root useradd --system --home-dir "$DATA_DIR" --shell /usr/sbin/nologin --user-group "$SERVICE_USER"
      fi
      if ! is_service_user "$SERVICE_USER"; then
        echo "La cuenta $SERVICE_USER no es una cuenta de sistema sin privilegios." >&2
        exit 1
      fi
      run_as_root mkdir -p "$DATA_DIR"
      run_as_root chown -R "${SERVICE_USER}:${SERVICE_USER}" "$DATA_DIR"
      run_as_root chmod 750 "$DATA_DIR"

      echo "-> Configurando servicio systemd de sistema (${UNIT_PATH})..."
      cat <<EOF | run_as_root tee "$UNIT_PATH" >/dev/null
[Unit]
Description=VideoCloub Personal Media Server
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
User=${SERVICE_USER}
Group=${SERVICE_USER}
ExecStart=${BIN_LINK} serve --component server --host ${BIND_HOST} --port ${PORT}
Restart=on-failure
RestartSec=5
NoNewPrivileges=yes
PrivateTmp=yes
ProtectSystem=strict
ProtectHome=read-only
ReadWritePaths=${DATA_DIR}
Environment=PATH=/usr/local/bin:/usr/bin:/bin
Environment=VIDEOCLOUB_DATA_DIR=${DATA_DIR}

[Install]
WantedBy=multi-user.target
EOF
    fi
    run_as_root systemctl daemon-reload
    # Un servicio ya activo debe volver a detectar las herramientas al crear el aislamiento.
    run_as_root systemctl enable videocloub-server.service
    run_as_root systemctl restart videocloub-server.service
  else
    UNIT_DIR="${HOME}/.config/systemd/user"
    UNIT_PATH="${UNIT_DIR}/videocloub.service"
    echo "-> Configurando servicio systemd de usuario (${UNIT_PATH})..."
    mkdir -p "$UNIT_DIR"
    cat <<EOF >"$UNIT_PATH"
[Unit]
Description=VideoCloub Personal Media Server
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
ExecStart=${BIN_LINK} serve --component server --host ${BIND_HOST} --port ${PORT}
Restart=on-failure
RestartSec=5
Environment=PATH=${HOME}/.local/bin:/usr/local/bin:/usr/bin:/bin

[Install]
WantedBy=default.target
EOF
    systemctl --user daemon-reload
    systemctl --user enable videocloub.service
    systemctl --user restart videocloub.service
    if [[ "${ENABLE_LINGER:-no}" == "yes" ]] && command -v loginctl >/dev/null 2>&1; then
      run_as_root loginctl enable-linger "$USER" || true
    fi
  fi
fi

# ---------------------------------------------------------------------------
# Lanzador de ventana de aplicación (.desktop) en modo Escritorio
# ---------------------------------------------------------------------------
if [[ "$INSTALL_APP_MENU" == "yes" ]]; then
  echo "-> Instalando lanzador de aplicación de escritorio..."
  DESKTOP_ARGS=(desktop --install-shortcut --host "$BIND_HOST" --port "$PORT")
  [[ "$CREATE_DESKTOP_ICON" == "yes" ]] && DESKTOP_ARGS+=(--desktop-icon)
  if [[ "$INSTALL_SCOPE" == "system" ]]; then
    DESKTOP_ARGS+=(--system)
    run_as_root "$BIN_LINK" "${DESKTOP_ARGS[@]}" >/dev/null
  else
    "$BIN_LINK" "${DESKTOP_ARGS[@]}" >/dev/null
  fi
  if command -v update-desktop-database >/dev/null 2>&1; then
    if [[ "$INSTALL_SCOPE" == "system" ]]; then
      run_as_root update-desktop-database /usr/share/applications >/dev/null 2>&1 || true
    else
      update-desktop-database "${HOME}/.local/share/applications" >/dev/null 2>&1 || true
    fi
  fi
fi

# ---------------------------------------------------------------------------
# Regla de cortafuegos UFW opcional
# ---------------------------------------------------------------------------
if [[ "${CONFIGURE_UFW:-no}" == "yes" ]]; then
  echo "-> Abriendo puerto ${PORT}/tcp en UFW para redes locales privadas..."
  run_as_root ufw allow from 192.168.0.0/16 to any port "$PORT" proto tcp comment "VideoCloub LAN" >/dev/null || true
  run_as_root ufw allow from 10.0.0.0/8 to any port "$PORT" proto tcp comment "VideoCloub LAN" >/dev/null || true
fi

# ---------------------------------------------------------------------------
# Resumen final
# ---------------------------------------------------------------------------
LAN_IP="$(hostname -I 2>/dev/null | awk '{print $1}' || true)"

echo ""
echo "=================================================================="
echo "  ¡VideoCloub ${VERSION} instalado correctamente!"
echo "=================================================================="
echo "  Acceso local     : http://127.0.0.1:${PORT}"
if [[ "$BIND_HOST" == "0.0.0.0" && -n "$LAN_IP" ]]; then
  echo "  Acceso red local : https://${LAN_IP}:${PORT}"
fi
if [[ "$INSTALL_APP_MENU" == "yes" ]]; then
  echo "  Modo aplicación  : Busca 'VideoCloub' en tu Menú de Aplicaciones"
  echo "                     o ejecuta: ${BIN_LINK} desktop"
fi
if [[ "$INSTALL_SCOPE" == "user" ]] && [[ ":${PATH}:" != *":${HOME}/.local/bin:"* ]]; then
  echo ""
  echo "  Nota: añade ~/.local/bin a tu PATH para escribir 'videocloub' directamente:"
  echo "    echo 'export PATH=\"\$HOME/.local/bin:\$PATH\"' >> ~/.bashrc"
fi
echo "=================================================================="
