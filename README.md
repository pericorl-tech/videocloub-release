# VideoCloub · Distribución Oficial

> **Web oficial:** [https://videocloub.com](https://videocloub.com)

**VideoCloub** es una plataforma autónoma de **mediateca personal y doméstica** para organizar, descubrir y reproducir tus películas y series desde cualquier dispositivo de tu red local (ordenador, móvil, tablet o Smart TV), sin suscripciones ni dependencia obligatoria de servidores externos.

Este repositorio público contiene la **documentación oficial**, los **instaladores verificados** para Linux y Windows, las claves de firma (`release-public.key`) y los **artefactos binarios compilados** en [Releases](https://github.com/pericorl-tech/videocloub-release/releases). El código fuente permanece en el repositorio privado.

---

## ¿Qué es VideoCloub y para qué sirve?

- **Tu mediateca privada 24/7:** centraliza tus carpetas locales de películas y series, identifica temporadas/episodios y reproduce en navegadores y Smart TVs sin recodificar el vídeo (`-c:v copy`).
- **Descubrimiento editorial en España (`es_ES`):** escaparate por plataformas de streaming con fichas enriquecidas y clasificación oficial por edades (`TP`, `7`, `12`, `16`, `18`, `X`, `NR`).
- **Perfiles y control parental por PIN:** historial de visionado independiente por persona y perfiles infantiles seguros.
- **Almacenamiento híbrido cifrado (opcional):** amplía tu capacidad conectando Google Drive, OneDrive, MEGA, S3 o WebDAV con cifrado local `AES-256-CTR + HKDF-SHA256`, cuota controlada y frase de recuperación **BIP-39 (24 palabras)**.
- **Detección local del idioma.** Desde VideoCloub 1.17.4, la [biblioteca](docs/manual-usuario.md#verificar-el-idioma-de-archivos-de-la-biblioteca) prepara por defecto el detector con variantes de español en servidores compatibles sin una preferencia anterior. Los modelos ocupan unos 490 MB. Puedes comprobar las pistas en tu equipo sin instalar plugins. Si autorizas Gemini, puede revisar las pistas dudosas.
- **Plugins de terceros.** Sube el archivo `.vcp` en **Ajustes → Plugins**. Verifica la huella del editor y decide qué permisos conceder. Desde VideoCloub 1.9.0, los [servicios incluidos](docs/desarrollo-plugins.md#servicio-incluido-en-el-vcp) en paquetes firmados se configuran e inician al autorizarlos. Los servicios externos ya configurados conservan la prioridad.

**Desde la versión 1.8.0**, accede por la red local mediante `https://<IP-del-servidor>:8765`. Consulta cómo [verificar el certificado](docs/guia-instalacion.md#certificado-para-la-red-local). En el propio equipo sigue disponible `http://127.0.0.1:8765`.

---

## Documentación oficial

Consulta también la [recuperación de bibliotecas en Google Drive](docs/recuperar-google-drive.md) y el [ejemplo del SDK v1](sdk/example).

| Documento | Qué encontrarás |
|---|---|
| **[Guía de Instalación](docs/guia-instalacion.md)** | Requisitos mínimos de hardware, instalación paso a paso en **Ubuntu**, **Debian**, **Raspberry Pi OS** y **Windows 10/11**, configuración de `ffmpeg`, servicio automático `systemd`, red local/Tailscale y actualización. |
| **[Manual de Usuario](docs/manual-usuario.md)** | Primer arranque, uso del Catálogo, Biblioteca, reproductor, Control Parental, almacenamiento cifrado en la nube, copias de seguridad e instalación y gestión de **plugins de terceros (`.vcp`)**. |
| **[Guía Técnica de Desarrollo de Plugins (`.vcp`)](docs/desarrollo-plugins.md)** | Documentación técnica completa para desarrolladores: formato `.vcp`, manifiesto `plugin.json`, contrato Backend Python, Frontend ESM, slots de interfaz, tokens de diseño «Lima Nocturna», API HTTP y empaquetado con `SHA256SUMS`. |

---

## Plataformas soportadas y requisitos mínimos

- **Hardware mínimo:** CPU de 2 núcleos **64 bits** (`x86_64` o `ARM64` / Raspberry Pi 4+), **2 GB de RAM** (recomendado 4–8 GB) y **2 GB libres** en disco para la aplicación y caché (más tu almacenamiento multimedia).
- **Dependencia recomendada:** `ffmpeg` / `ffprobe` para reproducción HLS y análisis multimedia.

| Plataforma | Arquitectura | Artefacto |
|---|---|---|
| Linux (Ubuntu 22.04/24.04 LTS, Debian 12+, derivados) | `x86_64` (`amd64`) | `videocloub-<versión>-linux-amd64.tar.gz` |
| Linux (Raspberry Pi 4/5, servidores ARM64) | `aarch64` (`arm64`) | `videocloub-<versión>-linux-arm64.tar.gz` |
| Windows 10 / 11 | `x64` (`amd64`) | `videocloub-<versión>-windows-amd64.zip` |

---

## Instalación rápida

### Ubuntu / Debian / Raspberry Pi OS (Linux)

```bash
# El instalador comprueba y prepara FFmpeg y FFprobe con APT.

# Instalar VideoCloub (modo usuario)
bash installer-linux/install.sh

# O en modo sistema (/opt/videocloub):
# sudo bash installer-linux/install.sh --system
```

### Windows 10 / 11 (`x64`)

```powershell
# 1. Instalar ffmpeg (recomendado)
winget install --id Gyan.FFmpeg -e

# 2. Instalar VideoCloub en %LOCALAPPDATA%\VideoCloub
powershell -ExecutionPolicy Bypass -File .\installer-windows\install.ps1
```

Para detalles de arranque, `systemd`, firewall y acceso desde otros dispositivos, consulta la **[Guía de Instalación completa](docs/guia-instalacion.md)**.

---

## Comprobación de las descargas

Descarga el paquete y el archivo `SHA256SUMS.txt` de la [misma versión](https://github.com/pericorl-tech/videocloub-release/releases/latest). En Linux abre la carpeta de descarga y ejecuta el siguiente comando.

```bash
sha256sum -c SHA256SUMS.txt --ignore-missing
```

---

## Plugins de terceros

VideoCloub admite extensiones externas en formato `.vcp` que pueden instalarse directamente desde **Ajustes → Plugins**.
Si quieres crear tu propio plugin para VideoCloub, consulta la **[Guía Técnica de Desarrollo de Plugins (`.vcp`)](docs/desarrollo-plugins.md)**.

---

## Contacto y soporte

- **Web oficial:** [https://videocloub.com](https://videocloub.com)
- **Soporte general:** `contact@videocloub.com`
- **Privacidad y asuntos legales:** `legal@videocloub.com`
