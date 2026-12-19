# Guía de Instalación de VideoCloub

> **Versión cubierta:** VideoCloub `v1.4.x`
> **Plataformas soportadas:** Ubuntu (`22.04` / `24.04` LTS), Debian (`12+`), Raspberry Pi OS (`64-bit`), otras distribuciones Linux (`x86_64` y `ARM64`) y Windows `10` / `11` (`x64`).

Esta guía describe los requisitos de equipo necesarios y los pasos exactos para instalar, verificar, poner en marcha, actualizar y desinstalar **VideoCloub** en tu equipo doméstico o servidor personal.

---

> **Idioma del audio desde VideoCloub 1.17.4.** Si aún no has elegido un detector, reserva unos 490 MB para los modelos de la [biblioteca](manual-usuario.md#verificar-el-idioma-de-archivos-de-la-biblioteca). Al arrancar, el servidor reutiliza los modelos compatibles y descarga los que falten en segundo plano desde GitHub y Hugging Face. Puedes cambiar al detector básico o desactivarlo en **Ajustes → IA → IA local de la biblioteca**. Los [plugins compatibles](manual-usuario.md#detección-automática-de-idioma-en-el-equipo) se configuran por separado.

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
| **Ubuntu 22.04 LTS / 24.04 LTS** | `x86_64` (`amd64`) / `ARM64` | `videocloub-<ver>-linux-<arch>.tar.gz` | Completo (recomendado) |
| **Debian 12 (Bookworm) / 13** | `x86_64` (`amd64`) / `ARM64` | `videocloub-<ver>-linux-<arch>.tar.gz` | Completo (recomendado) |
| **Raspberry Pi OS (64-bit)** | `ARM64` (`aarch64`) | `videocloub-<ver>-linux-arm64.tar.gz` | Completo (perfil `arm64_sbc`) |
| **Otras distros Linux (Fedora, Arch, Mint, Pop!_OS...)** | `x86_64` / `ARM64` (`glibc >= 2.31`) | `videocloub-<ver>-linux-<arch>.tar.gz` | Compatible |
| **Windows 10 (1903+) / Windows 11** | `x64` (`amd64`) | `VideoCloub-Setup-<ver>-windows-amd64.exe` (instalador gráfico) y `videocloub-<ver>-windows-amd64.zip` (portable) | Completo (instalador + ventana de app) |

### 1.3 Dependencias externas del sistema

El paquete oficial de VideoCloub **ya incluye su propio entorno autocontenido** (no necesitas instalar Python ni dependencias pip manualmente). Solo necesitas:

| Dependencia | Obligatoriedad | Para qué sirve |
|---|---|---|
| **`ffmpeg` y `ffprobe`** | **Muy recomendada** (necesaria para reproducción HLS, subtítulos WebVTT e inspección de vídeo) | Sondeo técnico de archivos multimedia, remux HLS sin recodificar vídeo y extracción de muestras de audio para IA |
| **`curl` y `tar`** (Linux) / **PowerShell 5.1+** (Windows) | Requerida para el instalador automático | Descarga y verificación SHA-256 de paquetes oficiales |
| **`openssl`** | Opcional | Comprobar la huella del certificado HTTPS de la red local |
| **Python 3 y libseccomp2** (Linux) | Para plugins con código Python | El proceso aislado usa `/usr/bin/python3` y `libseccomp.so.2` |

---

## 2. Instalación en Ubuntu, Debian y Raspberry Pi OS (Linux)

### 2.1 Preparación automática del audio

En Ubuntu, Debian y Raspberry Pi OS, el instalador comprueba `/usr/bin/ffmpeg` y `/usr/bin/ffprobe`. Si falta alguno o no funciona, instala o repara el paquete `ffmpeg` con APT y verifica ambos ejecutables antes de sustituir la aplicación. La instalación de sistema ya utiliza permisos de administrador. En modo usuario, el sistema puede pedir autorización para instalar el paquete.

Usa `--no-ffmpeg` para omitir la instalación del paquete. Sin estas herramientas el servicio integrado no puede analizar las pistas. Para reintentarlo, ejecuta de nuevo el instalador sin esa opción. Se mantienen los datos de la aplicación.

### 2.2 Ejecutar el instalador oficial interactivo

Descarga y ejecuta el instalador oficial (`installer-linux/install.sh` o el publicado en [`videocloub-release`](https://github.com/pericorl-tech/videocloub-release)). El asistente **detecta automáticamente** tu arquitectura (`amd64` o `arm64`) y si estás en **Ubuntu Escritorio** o en un **Servidor sin entorno gráfico**, y te guía con opciones claras y sencillas:

- **Perfil Escritorio vs Servidor**: en Escritorio crea el icono en el Menú de Aplicaciones (y opcionalmente en el Escritorio) para abrir `localhost` como **ventana de aplicación dedicada** (`videocloub desktop`) sin barra de direcciones ni pestañas.
- **Ámbito de instalación**: Usuario (`~/.local/opt/videocloub`, sin `sudo`) o Sistema (`/opt/videocloub`, con `sudo`).
- **Red y puerto**: puerto personalizable (`8765` por defecto), acceso en red local (`0.0.0.0`) o solo local (`127.0.0.1`), y apertura opcional del puerto en `ufw`.
- **Inicio automático con `systemd`** y preparación automática de FFmpeg y FFprobe.

```bash
bash installer-linux/install.sh
```

*(O en modo desatendido con valores personalizados: `bash installer-linux/install.sh --yes --desktop --port 8765` o `sudo bash installer-linux/install.sh --yes --system --server --host 0.0.0.0`.)*

Si prefieres la **instalación rápida automática** directa desde `videocloub-release` (detecta automáticamente Escritorio/Servidor, puerto `8765`, acceso LAN y `systemd` sin preguntas interactivas):

#### Opción A — Instalación de usuario (recomendada en PC/escritorio, sin `sudo`)

Instala en `~/.local/opt/videocloub` y crea el comando en `~/.local/bin/videocloub`:

```bash
curl -fsSL https://raw.githubusercontent.com/pericorl-tech/videocloub-release/main/installer-linux/install.sh | bash
```

Si `~/.local/bin` aún no está en tu `PATH`, añádelo a `~/.bashrc` o `~/.profile`:

```bash
export PATH="$HOME/.local/bin:$PATH"
```

#### Opción B — Instalación de sistema (recomendada en servidores y Raspberry Pi)

Instala en `/opt/videocloub`, crea el enlace en `/usr/local/bin/videocloub` y configura el servicio `systemd`:

```bash
curl -fsSL https://raw.githubusercontent.com/pericorl-tech/videocloub-release/main/installer-linux/install.sh | sudo bash -s -- --yes --system
```

#### Opción C — Asistente interactivo (para personalizar puerto, red o servicio paso a paso)

Si prefieres responder al asistente interactivo en lugar de usar los valores autodetectados, descarga el script y ejecútalo desde tu terminal (o usa sustitución de proceso):

```bash
curl -fsSL https://raw.githubusercontent.com/pericorl-tech/videocloub-release/main/installer-linux/install.sh -o /tmp/install-videocloub.sh
bash /tmp/install-videocloub.sh
# O en modo sistema: sudo bash /tmp/install-videocloub.sh --system
```

> [!TIP]
> En Ubuntu Escritorio puedes crear o regenerar el acceso directo en ventana de aplicación en cualquier momento ejecutando:
> `videocloub desktop --install-shortcut --desktop-icon`
> Y abrir la ventana de aplicación directamente con `videocloub desktop`.

### 2.3 Paso 3: Comprobar e iniciar VideoCloub

Verifica la versión instalada:

```bash
videocloub --version
```

Arranca el servidor en modo interactivo para una primera prueba:

```bash
videocloub serve --component server --host 0.0.0.0 --port 8765
```

Abre tu navegador en:
- Desde el mismo equipo: `http://127.0.0.1:8765`
- Desde otro dispositivo en tu red local (móvil, tablet, Smart TV): `https://<IP-DE-TU-EQUIPO>:8765`

#### Certificado para la red local

VideoCloub exige HTTPS con TLS 1.2 o superior para acceder por la red. Actualiza los marcadores de los dispositivos. El servidor rechaza HTTP en la LAN sin redirigir las peticiones. El navegador de escritorio y las comprobaciones del propio equipo siguen usando HTTP en `127.0.0.1`.

En el primer arranque con acceso LAN, el servidor crea un certificado autofirmado en `${data_dir}/secrets/lan.crt` y una clave privada en `${data_dir}/secrets/lan.key`. **No compartas la clave privada.** Comprueba la huella SHA-256 desde el servidor antes de confiar en el certificado en otro dispositivo. Puedes consultarla con `openssl x509 -in /ruta/a/lan.crt -noout -fingerprint -sha256`. Se renueva al arrancar si quedan siete días o menos de validez o cambian las direcciones que debe cubrir. Verifica de nuevo la huella tras una renovación.

Para usar un certificado de confianza, define en el entorno del servicio `VIDEOCLOUB_TLS_CERT` (cadena PEM) y `VIDEOCLOUB_TLS_KEY` (clave privada PEM sin contraseña, legible sólo por el servicio) y reinicia. Si falta uno o son inválidos, el servidor no arranca. Para un nombre DNS personalizado, inclúyelo también en `VIDEOCLOUB_ALLOWED_HOSTS`. Algunos televisores y clientes DLNA o MSX requieren una cadena de confianza reconocida o solo admiten HTTP. Estos últimos no podrán conectarse por la LAN.

### 2.4 Paso 4: Configurar inicio automático con `systemd` (24/7)

Para que VideoCloub arranque automáticamente al encender el equipo y se recupere ante fallos:

#### Servicio de usuario (`systemd --user`, sin `root`)

1. Crea la unidad `~/.config/systemd/user/videocloub.service`:

```ini
[Unit]
Description=VideoCloub Personal Media Server
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
ExecStart=%h/.local/bin/videocloub serve --component server --host 0.0.0.0 --port 8765
Restart=on-failure
RestartSec=5
Environment=PATH=%h/.local/bin:/usr/local/bin:/usr/bin:/bin

[Install]
WantedBy=default.target
```

2. Activa e inicia el servicio:

```bash
systemctl --user daemon-reload
systemctl --user enable --now videocloub.service
systemctl --user status videocloub.service
```

3. *(Opcional, para servidores sin sesión gráfica)* Permite que el servicio siga activo aunque cierres sesión:

```bash
sudo loginctl enable-linger "$USER"
```

#### Servicio de sistema (`--system`)

El paquete `.tar.gz` incluye plantillas `systemd` endurecidas en `/opt/videocloub/deploy/systemd/`. También puedes configurar una unidad de sistema `/etc/systemd/system/videocloub-server.service` apuntando a `/usr/local/bin/videocloub serve --component server --host 0.0.0.0 --port 8765` y activarla con:

```bash
sudo systemctl daemon-reload
sudo systemctl enable --now videocloub-server.service
```

### 2.5 Abrir el puerto en el cortafuegos (UFW en Ubuntu)

Si usas `ufw` en Ubuntu y quieres acceder desde otros dispositivos de tu red local:

```bash
sudo ufw allow from 192.168.0.0/16 to any port 8765 proto tcp comment "VideoCloub LAN"
```

*(Ajusta `192.168.0.0/16` al rango de tu red doméstica si utilizas `10.0.0.0/8` o Tailscale `100.64.0.0/10`.)*

---

## 3. Instalación en Windows 10 / 11 (`x64`)

### 3.1 Opción A (Recomendada) — Instalador gráfico `.exe` sin comandos

1. Descarga **`VideoCloub-Setup-<versión>-windows-amd64.exe`** desde la sección [Releases](https://github.com/pericorl-tech/videocloub-release/releases).
2. Haz doble clic en el instalador y sigue el asistente en español (**Siguiente → Instalar**). El asistente permite elegir con casillas:
   - Crear acceso directo en el **Escritorio** y **Menú Inicio**.
   - Iniciar el servidor **automáticamente en segundo plano** al encender Windows (sin ventana negra de consola).
   - Comprobar e instalar **`ffmpeg`** automáticamente mediante `winget` si falta.
   - Añadir `videocloub` al `PATH` del usuario (opcional).
3. Al finalizar, VideoCloub se abrirá directamente en su propia **ventana de aplicación** (sin barra de direcciones ni pestañas del navegador). También dispones de la entrada *VideoCloub (abrir en navegador web)* en el Menú Inicio si prefieres usarlo como pestaña normal.

> [!NOTE]
> **Aviso en Windows (SmartScreen):** VideoCloub es un proyecto independiente en sus comienzos y todavía no utiliza un certificado comercial de firma de Windows (Microsoft exige certificados de pago para eliminar el aviso). Si aparece la pantalla *«Windows protegió su PC»*, pulsa **Más información → Ejecutar de todas formas**. Todas las descargas incluyen huella **SHA-256** y firma **Ed25519** verificables.

### 3.2 Opción B (Avanzada / Portable) — Instalación por PowerShell

#### Paso 1: Instalar `ffmpeg` (recomendado)

Abre **PowerShell** o **Terminal de Windows** e instala `ffmpeg` con `winget`:

```powershell
winget install --id Gyan.FFmpeg -e
```

Cierra y vuelve a abrir la terminal para que Windows actualice el `PATH`, y comprueba:

```powershell
ffmpeg -version
```

### 3.2 Paso 2: Ejecutar el instalador oficial de Windows

Descarga `installer-windows/install.ps1` desde [`videocloub-release`](https://github.com/pericorl-tech/videocloub-release) o ejecuta directamente desde PowerShell:

```powershell
Invoke-WebRequest -UseBasicParsing -Uri "https://raw.githubusercontent.com/pericorl-tech/videocloub-release/main/installer-windows/install.ps1" -OutFile "$env:TEMP\install-videocloub.ps1"
powershell -ExecutionPolicy Bypass -File "$env:TEMP\install-videocloub.ps1"
```

El instalador:
1. Descarga `SHA256SUMS.txt` y el paquete `videocloub-<versión>-windows-amd64.zip`.
2. Verifica la integridad criptográfica `SHA-256`.
3. Instala la aplicación en `%LOCALAPPDATA%\VideoCloub` (puedes cambiar la ruta pasando `-InstallDir "C:\VideoCloub"`).
4. Comprueba que `videocloub.exe --version` responde correctamente.

> [!TIP]
> Para instalar una versión concreta: `powershell -ExecutionPolicy Bypass -File .\install.ps1 -Version v1.4.1`.

### 3.3 Paso 3: Arrancar VideoCloub en Windows

Ejecuta en PowerShell:

```powershell
& "$env:LOCALAPPDATA\VideoCloub\videocloub.exe" serve --component server --host 0.0.0.0 --port 8765
```

La primera vez, **Windows Defender Firewall** puede preguntarte si deseas permitir el acceso de red: marca **Redes privadas** para poder acceder desde móviles, tablets o televisores de tu casa.

Abre tu navegador en `http://127.0.0.1:8765`.

### Comprobar la bóveda de IA y el almacenamiento en Windows

VideoCloub inicia ambos servicios con la aplicación. La comunicación se realiza mediante canalizaciones locales de Windows y no requiere reglas de firewall adicionales. El instalador incluye las dependencias. Si trabajas desde el código fuente, instala `requirements-videocloub.txt` para disponer de `pywin32`.

Para una comprobación independiente, ejecuta estas órdenes desde PowerShell con el servidor detenido y la misma cuenta que usas para arrancarlo.

```powershell
$vc = "$env:LOCALAPPDATA\VideoCloub\videocloub.exe"
& $vc serve --check --json
& $vc storage status --via-socket --json
```

En la primera respuesta busca `ai_vault` y `storage_broker` en `data.componentes`. Ambos deben indicar `status` igual a `ok`. En la segunda, comprueba que `data.running` vale `true`. Las rutas terminadas en `.sock` identifican la instalación y el servicio. Windows no crea esos archivos. Los procesos que comparten la cuenta de Windows pueden acceder a estos canales. Usa una cuenta dedicada cuando el equipo sea compartido.

### 3.4 Paso 4: Añadir `videocloub.exe` al `PATH` y arranque automático (opcional)

- **Añadir al `PATH` del usuario** (para escribir `videocloub` en cualquier terminal):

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
     `"%LOCALAPPDATA%\VideoCloub\videocloub.exe" serve --component server --host 0.0.0.0 --port 8765`
  3. *(Opcional)* En Propiedades del acceso directo, selecciona **Ejecutar: Minimizada**.

---

## 4. Comprobar la integridad de la descarga

Descarga `SHA256SUMS.txt` y el paquete de la misma [versión oficial](https://github.com/pericorl-tech/videocloub-release/releases). Comprueba que coincidan las sumas SHA-256 antes de instalar. La firma de los plugins Ed25519 se comprueba por separado en **Ajustes → Plugins**.

### En Linux

```bash
sha256sum -c SHA256SUMS.txt --ignore-missing
```

### En Windows (PowerShell)

```powershell
Get-ChildItem -File *windows-amd64* | Get-FileHash -Algorithm SHA256
# Compara el hash resultante con el publicado en SHA256SUMS.txt
```

---

## 5. Ubicación de datos, puertos y variables de entorno

### 5.1 Directorios de estado

VideoCloub separa siempre el **programa** de tus **datos y archivos multimedia**:

| Recurso | Linux (modo usuario) | Linux (modo sistema) | Windows |
|---|---|---|---|
| **Programa** | `~/.local/opt/videocloub` | `/opt/videocloub` | `%LOCALAPPDATA%\VideoCloub` |
| **Datos y BD SQLite** | `~/.local/share/videocloub` | `/var/lib/videocloub` | `%USERPROFILE%\.local\share\videocloub` (configurable vía `VIDEOCLOUB_DATA_DIR`) |
| **Secretos y credenciales** | `${data_dir}/secrets/` (`0700`) | `/var/lib/videocloub/secrets/` (`0700`) | `${data_dir}\secrets\` |
| **Plugins instalados (`.vcp`)** | `${data_dir}/plugins/` | `/var/lib/videocloub/plugins/` | `${data_dir}\plugins\` |
| **Estado y claves de plugins** | `${data_dir}/plugin-private/` | `/var/lib/videocloub/plugin-private/` | `${data_dir}\plugin-private\` |
| **Caché HLS temporal** | `~/.cache/videocloub/hls` | `/var/cache/videocloub/hls` | `%USERPROFILE%\.cache\videocloub\hls` |

> [!TIP]
> Puedes cambiar la ubicación de datos en cualquier plataforma definiendo la variable de entorno `VIDEOCLOUB_DATA_DIR` (por ejemplo, `VIDEOCLOUB_DATA_DIR=D:\VideoCloubData` en Windows o `VIDEOCLOUB_DATA_DIR=/srv/videocloub` en Linux).

### Requisitos opcionales para plugins

Para importar vídeos o analizar audio con plugins, comprueba que `ffprobe -version` funciona con la cuenta del servidor. En Windows Server Core utiliza una compilación compatible con los componentes instalados. En la VM de pruebas funcionó FFprobe 7.1.3 compilado sin dispositivos de captura (`--disable-avdevice`). Las importaciones requieren que la raíz local admita enlaces físicos, por ejemplo NTFS en Windows.

El [SDK v1](desarrollo-plugins.md) ejecuta los módulos Python en Linux mediante `/usr/bin/python3` y `libseccomp.so.2`. En Debian o Ubuntu puedes instalarlos con `sudo apt install python3 libseccomp2`. El binario para Windows x64 incluye su propio intérprete. Requiere un perfil de usuario cargado, una carpeta temporal local con permisos NTFS y compatibilidad con AppContainer de privilegios reducidos (LPAC) y Job Objects. Si el sistema impide crear o verificar el aislamiento, el núcleo bloquea la ejecución del módulo. Los paquetes que solo aportan interfaz web no necesitan estas dependencias.

Desde la versión 1.9.0, los binarios oficiales incluyen CPython 3.12 para los [servicios que vienen dentro de un plugin firmado](desarrollo-plugins.md#servicio-incluido-en-el-vcp). En Linux el servicio se ejecuta con una cuenta sin privilegios y libseccomp. El núcleo usa Landlock ABI 3 o posterior cuando está disponible. Si falta, los paquetes Linux AMD64 y ARM64 incluyen Bubblewrap y lo seleccionan automáticamente. Esta alternativa necesita espacios de nombres de usuario sin privilegios habilitados. El instalador conserva la política de seguridad del sistema. En Windows x64 se ejecuta en un proceso LPAC. Al autorizarlo, VideoCloub prepara la carpeta privada e inicia el servicio. Si el sistema no permite aislarlo, el plugin queda desactivado.

El instalador de Linux prepara FFmpeg y FFprobe desde la distribución en equipos con APT. El servicio puede ejecutar `/usr/bin/ffmpeg`, `/usr/bin/ffprobe` y el cargador de glibc de su arquitectura. Deben ser archivos de `root` sin permiso de escritura para el grupo ni para otros usuarios. Si los instalas con VideoCloub en marcha, reinicia el servidor para que el aislamiento reconozca las herramientas y vuelve a probar la escucha desde el plugin.

Si el administrador ya configuró un socket Unix o una canalización local de Windows, ese servicio externo tiene prioridad. Para cambiar al incluido, desactiva el plugin, retira la configuración del canal externo, reinicia VideoCloub y vuelve a autorizarlo. Los datos del servicio externo no se migran automáticamente.

En la LAN usa una sesión administrativa o un perfil adulto desbloqueado para gestionar plugins. Protege las copias del directorio `plugin-private` porque incluye la clave maestra de las credenciales de plugins.

### 5.2 Puertos de red

| Puerto / Canal | Protocolo | Uso |
|---|---|---|
| **`8765`** (por defecto) | HTTPS en LAN, HTTP en loopback | Interfaz web SPA, API `/api/v1/*` y streaming directo/HLS |
| **SSDP `1900`** (opcional) | UDP (LAN) | Descubrimiento DLNA para Smart TVs en la red local |

---

## 6. Actualización y desinstalación

### 6.1 Cómo actualizar

Desde VideoCloub 1.9.1, **Ajustes → Opciones avanzadas → Estado y mantenimiento → Comprobar actualizaciones** distingue el código fuente del binario que está ejecutando el servidor. Haz una copia de seguridad antes de actualizar y termina las reproducciones y los trabajos pendientes.

**Linux con systemd.** El panel comprueba la unidad, su proceso principal, el ejecutable y el puerto indicado por `--port`. El ejecutable debe ocupar una carpeta exclusiva para esa instancia, con `videocloub`, `_internal` y, opcionalmente, `deploy`. Guarda los datos, los archivos de configuración y las copias fuera de esa carpeta. La verificación necesita acceso local a `http://127.0.0.1:PUERTO/api/v1/health`. En la LAN se mantiene HTTPS.

- En una unidad de usuario, el panel ejecuta el actualizador mediante `systemd-run --user`. También puedes ejecutar `~/.local/bin/videocloub update --from-release --user --unit videocloub.service`.
- En una unidad de sistema, el administrador puede habilitar una vez el botón del panel. Para la instalación estándar, confirma primero la cuenta del servicio con `systemctl show videocloub-server.service -p User`. Sustituye `videocloub` por esa cuenta si difiere.

```bash
sudo /opt/videocloub/deploy/enable-instance-updates.sh /opt/videocloub/videocloub videocloub videocloub-server.service
```

El asistente requiere un paquete oficial verificado bajo `/opt`, propiedad de root y sin escritura de grupo u otros. Crea un socket local por unidad, accesible a la cuenta del servidor. Cualquier proceso de esa cuenta puede solicitar la última versión oficial. La unidad de actualización fija el comando y los servicios que puede reiniciar. El servidor sigue sin privilegios de administrador. Para retirar el acceso del panel, usa `sudo systemctl disable --now videocloub-update-videocloub-server.socket`.

También puedes actualizar directamente con `sudo /opt/videocloub/videocloub update --from-release --system --unit videocloub-server.service`. Usa `--check` para consultar la versión disponible sin instalarla. En Windows, cierra VideoCloub y ejecuta el instalador oficial de la versión elegida.

**Qué se comprueba.** La descarga se verifica mediante SHA-256 y una prueba de versión. El actualizador intercambia las carpetas de programa, reinicia las unidades seleccionadas y comprueba la versión servida y el cambio de proceso. Si falla el arranque, intenta restaurar el programa anterior y volver a iniciar las mismas unidades. La reversión del programa no deshace migraciones de la base de datos. El último resultado se guarda junto a la carpeta de programa, en `.<carpeta>.update.json`. Si el panel pierde la conexión, comprueba los registros de la unidad y la versión en el puerto de esa instancia.

#### Migración de una instalación personalizada desde Python

Una instancia iniciada con `python3 -m videocloub` requiere actualizar el árbol original con su gestor de despliegue o migrar una vez al binario. Antes de migrar, revisa las modificaciones locales y conserva una copia del código, las unidades y los datos. El binario oficial puede carecer de funciones añadidas localmente. Evita usar el instalador estándar sobre un servidor que aloja varias instancias.

1. Descarga el TAR.GZ de tu arquitectura y comprueba la suma SHA-256. Extrae el paquete con `--strip-components=1` en una carpeta nueva y exclusiva, por ejemplo `/opt/mi-instancia/app`. Comprueba la salida de `/opt/mi-instancia/app/videocloub --version`.
2. Identifica las unidades con `systemctl cat`. Conserva su usuario, entorno, directorio de trabajo, dependencias, puerto y argumentos. Si hay un servicio de almacenamiento propio, migra ambos al mismo paquete. Mantén los programas auxiliares de otras aplicaciones en sus rutas originales.
3. En archivos de reemplazo de systemd exclusivos de cada unidad, vacía `ExecStart` y sustituye solo el intérprete y el módulo Python por el ejecutable. En este ejemplo las unidades son de sistema y el puerto es 8766.

```ini
# mi-instancia-web.service.d/90-binario.conf
[Service]
ExecStart=
ExecStart=/opt/mi-instancia/app/videocloub serve --component server --host 0.0.0.0 --port 8766
Environment=VIDEOCLOUB_UPDATE_BROKER_UNIT=mi-instancia-broker.service
```

```ini
# mi-instancia-broker.service.d/90-binario.conf
[Service]
ExecStart=
ExecStart=/opt/mi-instancia/app/videocloub serve --component storage-broker
```

4. Ejecuta `sudo systemctl daemon-reload`, reinicia primero el servicio de almacenamiento y luego el servidor de esa instancia. Verifica la versión con `curl -fsS http://127.0.0.1:8766/api/v1/health` y comprueba el acceso, la biblioteca y los plugins. Si falla esta primera migración, retira solo los archivos de reemplazo que acabas de crear, recarga systemd y vuelve a iniciar las unidades originales.
5. Tras comprobar el arranque, habilita las siguientes actualizaciones desde el panel con la cuenta real y los nombres exactos de las unidades.

```bash
sudo /opt/mi-instancia/app/deploy/enable-instance-updates.sh /opt/mi-instancia/app/videocloub videocloub mi-instancia-web.service mi-instancia-broker.service
```

Si no utilizas un servicio de almacenamiento separado, omite su unidad y la variable `VIDEOCLOUB_UPDATE_BROKER_UNIT`. Para unidades de usuario emplea `systemctl --user` y una carpeta de programa propia con permisos de escritura. El asistente de socket se utiliza solo en instalaciones de sistema.

### 6.2 Cómo desinstalar

- **Linux (usuario):**
  ```bash
  systemctl --user disable --now videocloub.service 2>/dev/null || true
  rm -rf ~/.local/opt/videocloub ~/.local/bin/videocloub ~/.config/systemd/user/videocloub.service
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
| El puerto `8765` ya está ocupado | Otro servicio utiliza ese puerto | Arranca con otro puerto, por ejemplo: `videocloub serve --port 8766` |

---

## Siguientes pasos

- Consulta el **[Manual de Usuario](manual-usuario.md)** para configurar tu biblioteca, control parental, nube cifrada y plugins.
- Si eres desarrollador y quieres crear extensiones para VideoCloub, consulta la **[Guía Técnica de Desarrollo de Plugins (`.vcp`)](desarrollo-plugins.md)**.
