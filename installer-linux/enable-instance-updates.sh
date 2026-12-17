#!/usr/bin/env bash
# Autoriza una sola operación de systemd para una instalación binaria de sistema.
set -euo pipefail

fail() { printf '%s\n' "$*" >&2; exit 1; }
[[ $# == 3 || $# == 4 ]] || fail "Uso: $0 /opt/instancia/app/videocloub usuario web.service [broker.service]"
exe=$1
account=$2
web=$3
broker=${4:-}
unit_re='^[a-zA-Z0-9_][a-zA-Z0-9_.-]{0,62}\.service$'
[[ $web =~ $unit_re && ( -z $broker || $broker =~ $unit_re ) && $web != "$broker" ]] || fail "Unidades no válidas."
[[ $exe =~ ^/opt/([a-zA-Z0-9_-]+/)+videocloub$ && -x $exe && $(realpath -- "$exe") == "$exe" ]] || fail "Usa la ruta real de un binario oficial en /opt."
[[ $account =~ ^[a-z_][a-z0-9_-]*$ && $(id -u "$account") -gt 0 ]] || fail "Indica el usuario sin privilegios del servidor."
[[ $EUID == 0 ]] || fail "Ejecuta este instalador como administrador."
bundle=$(dirname "$exe")
parent=$(dirname "$bundle")
[[ -d $bundle/_internal && $bundle != /opt ]] || fail "Falta la carpeta exclusiva del binario."
check=$bundle
while [[ $check != / ]]; do
  [[ $(stat -c %u "$check") == 0 && -z $(find "$check" -maxdepth 0 -perm /022 -print -quit) ]] || fail "Protege la propiedad y permisos de $check."
  check=$(dirname "$check")
done
unsafe=$(find "$bundle" \( ! -user root -o \( ! -type l -perm /022 \) \) -print -quit)
[[ -z $unsafe ]] || fail "El programa debe ser de root y de solo lectura para el servicio."
while IFS= read -r -d '' link; do
  [[ $(realpath -e "$link") == "$bundle/"* ]] || fail "Enlace externo en el paquete."
done < <(find "$bundle" -type l -print0)
for unit in "$web" "$broker"; do
  [[ -n $unit ]] || continue
  [[ $(systemctl show "$unit" -p User --value) == "$account" ]] || fail "El usuario no coincide con $unit."
  pid=$(systemctl show "$unit" -p MainPID --value)
  [[ $pid =~ ^[1-9][0-9]*$ && /proc/$pid/exe -ef $exe ]] || fail "$unit no ejecuta el binario indicado."
done

name="videocloub-update-${web%.service}"
[[ ${#name} -lt 94 ]] || fail "Nombre de socket demasiado largo."
base="/etc/systemd/system/$name"
args=""
if [[ -n $broker ]]; then args=" --broker-unit $broker"; fi
for file in "$base.socket" "$base@.service"; do
  if [[ -e $file || -L $file ]]; then
    [[ -f $file && ! -L $file && $(head -1 "$file") == "# VideoCloub $exe $web" ]] || fail "Ya existe una unidad diferente en $file."
  fi
done
tmp=$(mktemp -d)
trap 'rm -f "$tmp/$name.socket" "$tmp/$name@.service"; rmdir "$tmp"' EXIT
cat > "$tmp/$name.socket" <<EOF
# VideoCloub $exe $web
[Unit]
Description=Solicitud local de actualización de $web

[Socket]
ListenStream=/run/$name.sock
SocketUser=$account
SocketMode=0600
Accept=yes
MaxConnections=1
RemoveOnStop=yes

[Install]
WantedBy=sockets.target
EOF
cat > "$tmp/$name@.service" <<EOF
# VideoCloub $exe $web
[Unit]
Description=Actualizar solo $web desde la distribución oficial

[Service]
Type=oneshot
StandardInput=socket
StandardOutput=journal
StandardError=journal
ExecStart=$exe update --from-release --system --unit $web$args
NoNewPrivileges=yes
ProtectSystem=strict
ProtectHome=yes
ReadWritePaths=$parent
PrivateTmp=yes
TimeoutStartSec=15min
EOF
systemd-analyze verify "$tmp/$name.socket" "$tmp/$name@.service"
install -m 0644 "$tmp/$name.socket" "$base.socket"
install -m 0644 "$tmp/$name@.service" "$base@.service"
systemctl daemon-reload
systemctl enable "$name.socket"
systemctl restart "$name.socket"
echo "Panel habilitado para $web. Para retirarlo: systemctl disable --now $name.socket"
