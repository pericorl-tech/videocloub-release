# Guía de Instalación de VideoCloub

> **Versión cubierta:** VideoCloub `v1.4.x`
> **Plataformas soportadas:** Ubuntu (`22.04` / `24.04` LTS), Debian (`12+`), Raspberry Pi OS (`64-bit`), otras distribuciones Linux (`x86_64` y `ARM64`) y Windows `10` / `11` (`x64`).

Esta guía describe los requisitos de equipo necesarios y los pasos exactos para instalar, verificar, poner en marcha, actualizar y desinstalar **VideoCloub** en tu equipo doméstico o servidor personal.

---

## 1. Requisitos del equipo

VideoCloub está diseñado para funcionar de forma ligera y continua (24/7) incluso en equipos modestos como una Raspberry Pi o un mini PC doméstico, ya que **no recodifica el vídeo en CPU** durante la reproducción HLS (`-c:v copy`).

### 1.1 Requisitos mínimos y recomendados de hardware

| Componente | Mínimo funcional | Recomendado (uso familiar / 24-7) |
|---|---|---|
| **Procesador (CPU)** | 2 núcleos `x86_64` (64 bits) o `ARM64` (`aarch64`, ej. Raspberry Pi 4) | 4 núcleos `x86_64` (Intel N100 / Core i3 / Ryzen) o Raspberry Pi 5 (`ARM64`) |
| **Memoria RAM** | **2 GB** (4 GB en Raspberry Pi con escritorio) | **4 GB – 8 GB** |
| **Espacio en disco (aplicación y base de datos)** | **2 GB libres** para binario, SQLite `WAL`, metadatos y caché HLS | **10 GB+ libres** en SSD/NVMe para caché fluida y copias de seguridad |
| **Almacenamiento multimedia** | Según tamaño de tu biblioteca local (disco interno, USB o NAS) | Disco local dedicado o modo híbrido cifrado con nube personal |
| **Red** | Ethernet o Wi-Fi en red local (LAN) | Ethernet Gigabit (`1 Gbps`) para reproducción simultánea en varios dispositivos |

> [!NOTE]
> **Arquitecturas de 32 bits (`x86` / `armv7` / `armhf`) no están soportadas.** El sistema operativo debe ser de **64 bits** (`amd64` / `x86_64` o `arm64` / `aarch64`).

### 1.2 Sistemas operativos compatibles

| Sistema operativo | Arquitectura | Artefacto oficial | Soporte |
|---|---|---|---|
| **Ubuntu 22.04 LTS / 24.04 LTS** | `x86_64` (`amd64`) / `ARM64` | `videocloud-<ver>-linux-<arch>.tar.gz` | Completo (recomendado) |
| **Debian 12 (Bookworm) / 13** | `x86_64` (`amd64`) / `ARM64` | `videocloud-<ver>-linux-<arch>.tar.gz` | Completo (recomendado) |
| **Raspberry Pi OS (64-bit)** | `ARM64` (`aarch64`) | `videocloud-<ver>-linux-arm64.tar.gz` | Completo (perfil `arm64_sbc`) |
| **Otras distros Linux (Fedora, Arch, Mint, Pop!_OS...)** | `x86_64` / `ARM64` (`glibc >= 2.31`) | `videocloud-<ver>-linux-<arch>.tar.gz` | Compatible |
| **Windows 10 (1903+) / Windows 11** | `x64` (`amd64`) | `videocloud-<ver>-windows-amd64.zip` | Completo (binario nativo `.exe`) |

### 1.3 Dependencias externas del sistema

El paquete oficial de VideoCloub **ya incluye su propio entorno autocontenido** (no necesitas instalar Python ni dependencias pip manualmente). Solo necesitas:

| Dependencia | Obligatoriedad | Para qué sirve |
|---|---|---|
| **`ffmpeg` y `ffprobe`** | **Muy recomendada** (necesaria para reproducción HLS, subtítulos WebVTT e inspección de vídeo) | Sondeo técnico de archivos multimedia, remux HLS sin recodificar vídeo y extracción de muestras de audio para IA |
| **`curl` y `tar`** (Linux) / **PowerShell 5.1+** (Windows) | Requerida para el instalador automático | Descarga y verificación SHA-256 de paquetes oficiales |
| **`openssl`** | Opcional | Verificación manual de la firma criptográfica Ed25519 de las releases |

---

## 2. Instalación en Ubuntu, Debian y Raspberry Pi OS (Linux)

### 2.1 Paso 1: Instalar `ffmpeg` (recomendado)

Abre una terminal e instala `ffmpeg` y `curl` desde los repositorios oficiales:

```bash
sudo apt update
sudo apt install -y ffmpeg curl
```

Comprueba que ambos comandos están disponibles:

```bash
ffmpeg -version | head -n 1
ffprobe -version | head -n 1
```

### 2.2 Paso 2: Ejecutar el instalador oficial

Descarga y ejecuta el instalador oficial de [`videocloud-release`](https://github.com/pericorl-tech/videocloud-release). El script detecta automáticamente tu arquitectura (`amd64` o `arm64`), descarga la última versión, verifica su huella `SHA-256` y valida el binario:

#### Opción A — Instalación de usuario (recomendada en PC/escritorio, sin `sudo`)

Instala en `~/.local/opt/videocloud` y crea el comando en `~/.local/bin/videocloud`:

```bash
curl -fsSL https://raw.githubusercontent.com/pericorl-tech/videocloud-release/main/installer-linux/install.sh | bash
```

Si `~/.local/bin` aún no está en tu `PATH`, añádelo a `~/.bashrc` o `~/.profile`:

```bash
export PATH="$HOME/.local/bin:$PATH"
```

#### Opción B — Instalación de sistema (recomendada en servidores y Raspberry Pi)

Instala en `/opt/videocloud` y crea el enlace en `/usr/local/bin/videocloud`:

```bash
curl -fsSL https://raw.githubusercontent.com/pericorl-tech/videocloud-release/main/installer-linux/install.sh | sudo bash -s -- --system
```

> [!TIP]
> Si deseas instalar una versión específica en lugar de la última, añade `--version v1.4.1` al comando del instalador (por ejemplo: `bash installer-linux/install.sh --version v1.4.1`).

### 2.3 Paso 3: Comprobar e iniciar VideoCloub

Verifica la versión instalada:

```bash
videocloud --version
```

Arranca el servidor en modo interactivo para una primera prueba:

```bash
videocloud serve --component server --host 0.0.0.0 --port 8765
```

Abre tu navegador en:
- Desde el mismo equipo: `http://127.0.0.1:8765`
- Desde otro dispositivo en tu red local (móvil, tablet, Smart TV): `http://<IP-DE-TU-EQUIPO>:8765`

### 2.4 Paso 4: Configurar inicio automático con `systemd` (24/7)

Para que VideoCloub arranque automáticamente al encender el equipo y se recupere ante fallos:

#### Servicio de usuario (`systemd --user`, sin `root`)

1. Crea la unidad `~/.config/systemd/user/videocloud.service`:

```ini
[Unit]
Description=VideoCloub Personal Media Server
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
ExecStart=%h/.local/bin/videocloud serve --component server --host 0.0.0.0 --port 8765
Restart=on-failure
RestartSec=5
Environment=PATH=%h/.local/bin:/usr/local/bin:/usr/bin:/bin

[Install]
WantedBy=default.target
```

2. Activa e inicia el servicio:

```bash
systemctl --user daemon-reload
systemctl --user enable --now videocloud.service
systemctl --user status videocloud.service
```

3. *(Opcional, para servidores sin sesión gráfica)* Permite que el servicio siga activo aunque cierres sesión:

```bash
sudo loginctl enable-linger "$USER"
```

#### Servicio de sistema (`--system`)

El paquete `.tar.gz` incluye plantillas `systemd` endurecidas en `/opt/videocloud/deploy/systemd/`. También puedes configurar una unidad de sistema `/etc/systemd/system/videocloud-server.service` apuntando a `/usr/local/bin/videocloud serve --component server --host 0.0.0.0 --port 8765` y activarla con:

```bash
sudo systemctl daemon-reload
sudo systemctl enable --now videocloud-server.service
```

### 2.5 Abrir el puerto en el cortafuegos (UFW en Ubuntu)

Si usas `ufw` en Ubuntu y quieres acceder desde otros dispositivos de tu red local:

```bash
sudo ufw allow from 192.168.0.0/16 to any port 8765 proto tcp comment "VideoCloub LAN"
```

*(Ajusta `192.168.0.0/16` al rango de tu red doméstica si utilizas `10.0.0.0/8` o Tailscale `100.64.0.0/10`.)*

---

## 3. Instalación en Windows 10 / 11 (`x64`)

### 3.1 Paso 1: Instalar `ffmpeg` (recomendado)

Abre **PowerShell** o **Terminal de Windows** e instala `ffmpeg` con `winget`:

```powershell
winget install --id Gyan.FFmpeg -e
```

Cierra y vuelve a abrir la terminal para que Windows actualice el `PATH`, y comprueba:

```powershell
ffmpeg -version
```

### 3.2 Paso 2: Ejecutar el instalador oficial de Windows

Descarga `installer-windows/install.ps1` desde [`videocloud-release`](https://github.com/pericorl-tech/videocloud-release) o ejecuta directamente desde PowerShell:

```powershell
Invoke-WebRequest -UseBasicParsing -Uri "https://raw.githubusercontent.com/pericorl-tech/videocloud-release/main/installer-windows/install.ps1" -OutFile "$env:TEMP\install-videocloud.ps1"
powershell -ExecutionPolicy Bypass -File "$env:TEMP\install-videocloud.ps1"
```

El instalador:
1. Descarga `SHA256SUMS.txt` y el paquete `videocloud-<versión>-windows-amd64.zip`.
2. Verifica la integridad criptográfica `SHA-256`.
3. Instala la aplicación en `%LOCALAPPDATA%\VideoCloub` (puedes cambiar la ruta pasando `-InstallDir "C:\VideoCloub"`).
4. Comprueba que `videocloud.exe --version` responde correctamente.

> [!TIP]
> Para instalar una versión concreta: `powershell -ExecutionPolicy Bypass -File .\install.ps1 -Version v1.4.1`.

### 3.3 Paso 3: Arrancar VideoCloub en Windows

Ejecuta en PowerShell:

```powershell
& "$env:LOCALAPPDATA\VideoCloub\videocloud.exe" serve --component server --host 0.0.0.0 --port 8765
```

La primera vez, **Windows Defender Firewall** puede preguntarte si deseas permitir el acceso de red: marca **Redes privadas** para poder acceder desde móviles, tablets o televisores de tu casa.

Abre tu navegador en `http://127.0.0.1:8765`.

### 3.4 Paso 4: Añadir `videocloud.exe` al `PATH` y arranque automático (opcional)

- **Añadir al `PATH` del usuario** (para escribir `videocloud` en cualquier terminal):

```powershell
$vcDir = "$env:LOCALAPPDATA\VideoCloub"
$currentPath = [Environment]::GetEnvironmentVariable("Path", "User")
if ($currentPath -notlike "*$vcDir*") {
    [Environment]::SetEnvironmentVariable("Path", "$currentPath;$vcDir", "User")
}
```

- **Arranque automático al iniciar sesión**:
  1. Pulsa `Win + R`, escribe `shell:startup` y pulsa **Enter**.
  2. Crea un acceso directo apuntando a:
     `"%LOCALAPPDATA%\VideoCloub\videocloud.exe" serve --component server --host 0.0.0.0 --port 8765`
  3. *(Opcional)* En Propiedades del acceso directo, selecciona **Ejecutar: Minimizada**.

---

## 4. Verificación manual de integridad y firma (Ed25519 + SHA-256)

Si prefieres descargar los archivos manualmente desde [Releases](https://github.com/pericorl-tech/videocloud-release/releases), puedes verificar su autenticidad criptográfica usando la clave pública `release-public.key` incluida en `videocloud-release`:

### En Linux

```bash
# 1. Verificar firma Ed25519 del manifiesto de checksums
openssl pkeyutl -verify -pubin -inkey release-public.key -rawin \
  -in SHA256SUMS.txt -sigfile <(base64 -d SHA256SUMS.txt.sig)

# 2. Verificar la huella SHA-256 del paquete descargado
sha256sum -c SHA256SUMS.txt --ignore-missing
```

### En Windows (PowerShell)

```powershell
Get-FileHash .\videocloud-*-windows-amd64.zip -Algorithm SHA256
# Compara el hash resultante con el publicado en SHA256SUMS.txt
```

---

## 5. Ubicación de datos, puertos y variables de entorno

### 5.1 Directorios de estado

VideoCloub separa siempre el **programa** de tus **datos y archivos multimedia**:

| Recurso | Linux (modo usuario) | Linux (modo sistema) | Windows |
|---|---|---|---|
| **Programa** | `~/.local/opt/videocloud` | `/opt/videocloud` | `%LOCALAPPDATA%\VideoCloub` |
| **Datos y BD SQLite** | `~/.local/share/videocloud` | `/var/lib/videocloud` | `%USERPROFILE%\.local\share\videocloud` (configurable vía `VIDEOCLOUD_DATA_DIR`) |
| **Secretos y credenciales** | `${data_dir}/secrets/` (`0700`) | `/var/lib/videocloud/secrets/` (`0700`) | `${data_dir}\secrets\` |
| **Plugins instalados (`.vcp`)** | `${data_dir}/plugins/` | `/var/lib/videocloud/plugins/` | `${data_dir}\plugins\` |
| **Caché HLS temporal** | `~/.cache/videocloud/hls` | `/var/cache/videocloud/hls` | `%USERPROFILE%\.cache\videocloud\hls` |

> [!TIP]
> Puedes cambiar la ubicación de datos en cualquier plataforma definiendo la variable de entorno `VIDEOCLOUD_DATA_DIR` (por ejemplo, `VIDEOCLOUD_DATA_DIR=D:\VideoCloudData` en Windows o `VIDEOCLOUD_DATA_DIR=/srv/videocloud` en Linux).

### 5.2 Puertos de red

| Puerto / Canal | Protocolo | Uso |
|---|---|---|
| **`8765`** (por defecto) | HTTP/TCP | Interfaz web SPA, API `/api/v1/*` y streaming directo/HLS |
| **SSDP `1900`** (opcional) | UDP (LAN) | Descubrimiento DLNA para Smart TVs en la red local |

---

## 6. Actualización y desinstalación

### 6.1 Cómo actualizar

Las actualizaciones oficiales se publican en el repositorio público **`pericorl-tech/videocloud-release`**.

- **Comprobar desde la interfaz web:** ve a **Ajustes → Opciones avanzadas → Estado y mantenimiento** y pulsa **Comprobar actualizaciones**.
- **Comprobar o actualizar desde la terminal (Linux):**
  ```bash
  # Solo comprobar si hay una versión nueva
  videocloud update --from-release --check

  # Descargar, verificar SHA-256 y actualizar el binario (añade --system si instalaste en /opt/videocloud)
  videocloud update --from-release
  systemctl --user restart videocloud.service
  ```
- **O bien volver a ejecutar el instalador oficial** (Linux y Windows):
  1. *(Recomendado)* Crea una copia de seguridad rápida desde **Ajustes → Copias de seguridad** o con `videocloud backup create --label pre-update`.
  2. Detén el servicio (`systemctl --user stop videocloud.service` en Linux o cierra la ventana en Windows).
  3. Ejecuta de nuevo `install.sh` (Linux) o `install.ps1` (Windows): sustituirá únicamente el binario manteniendo intactos tu base de datos, ajustes, plugins y biblioteca.
  4. Vuelve a iniciar VideoCloub. Las migraciones de base de datos se aplican automáticamente al arrancar.

### 6.2 Cómo desinstalar

- **Linux (usuario):**
  ```bash
  systemctl --user disable --now videocloud.service 2>/dev/null || true
  rm -rf ~/.local/opt/videocloud ~/.local/bin/videocloud ~/.config/systemd/user/videocloud.service
  ```
- **Windows:**
  ```powershell
  Remove-Item -Recurse -Force "$env:LOCALAPPDATA\VideoCloub"
  ```

> [!IMPORTANT]
> Desinstalar el binario **nunca elimina tus películas, series ni tu base de datos**. Si además deseas borrar la configuración y la base de datos de VideoCloub, elimina manualmente el directorio `${data_dir}` (tus carpetas multimedia permanecerán intactas).

---

## 7. Solución de problemas frecuentes en la instalación

| Síntoma | Causa probable | Solución |
|---|---|---|
| `ffmpeg` aparece como *degradado* o no reproduce MKV/AC3 | `ffmpeg`/`ffprobe` no está instalado o no está en el `PATH` del servicio | Instala `ffmpeg` y en `systemd --user` asegúrate de incluir `Environment=PATH=...` con la ruta donde está `ffmpeg` |
| No puedo acceder desde el móvil u otro PC | VideoCloub escucha solo en `127.0.0.1`, el firewall bloquea `8765` o la IP no está en redes de confianza | Arranca con `--host 0.0.0.0`, abre el puerto `8765/tcp` en el firewall y revisa `Redes de confianza` en **Ajustes → Opciones avanzadas** |
| Error `403 UNTRUSTED_ORIGIN` al acceder por Tailscale/VPN | El rango CGNAT de Tailscale no está autorizado | Añade `100.64.0.0/10` en **Ajustes → Opciones avanzadas → Redes de confianza** |
| El puerto `8765` ya está ocupado | Otro servicio utiliza ese puerto | Arranca con otro puerto, por ejemplo: `videocloud serve --port 8766` |

---

## Siguientes pasos

- Consulta el **[Manual de Usuario](manual-usuario.md)** para configurar tu biblioteca, control parental, nube cifrada y plugins.
- Si eres desarrollador y quieres crear extensiones para VideoCloub, consulta la **[Guía Técnica de Desarrollo de Plugins (`.vcp`)](desarrollo-plugins.md)**.
