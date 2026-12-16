# Manual de Usuario de VideoCloub

> **Versión cubierta:** VideoCloub `v1.4.x`
> **Interfaz:** Aplicación web adaptable (*móvil, tablet, ordenador y Smart TV*).

---

## 1. ¿Qué es VideoCloub y para qué sirve?

**VideoCloub** es una plataforma autónoma de **mediateca personal y doméstica** que instalas en tu propio equipo (un PC con Ubuntu o Windows, un mini servidor o una Raspberry Pi 4/5) para organizar, descubrir y reproducir tus películas y series desde cualquier dispositivo de tu red local.

A diferencia de los servicios comerciales cerrados, VideoCloub:
- **Es 100 % tuyo y privado:** tus archivos, tu historial de visionado y tus credenciales permanecen en tu equipo sin cuentas obligatorias en servidores externos.
- **Funciona incluso sin Internet:** tu biblioteca local, tus fichas ya catalogadas y la reproducción en tu red doméstica siguen operando 24/7 aunque caiga tu conexión a Internet.
- **No recodifica el vídeo:** reproduce tus archivos en navegadores y televisores de forma ligera y eficiente manteniendo la calidad original de imagen.
- **Protege a toda la familia:** incorpora perfiles individuales y control parental basado en la clasificación oficial por edades en España (`TP`, `7`, `12`, `16`, `18`, `X`, `NR`) protegido por PIN.
- **Escala con almacenamiento híbrido cifrado:** si te quedas sin espacio en disco, puedes conectar tu propia nube personal (Google Drive, OneDrive, MEGA, S3 o WebDAV) con cifrado de extremo a extremo y recuperación mediante frase de 24 palabras (BIP-39).
- **Crece contigo mediante plugins de terceros (`.vcp`):** el núcleo de VideoCloub es limpio, rápido y estrictamente doméstico, pero **sus posibilidades se amplían enormemente instalando plugins externos** (oficiales o de la comunidad) directamente desde la interfaz web, sin tocar la consola ni reiniciar el servidor.

---

## 2. Primer arranque y configuración inicial

Si aún no has instalado VideoCloub, sigue primero la **[Guía de Instalación](guia-instalacion.md)**.

### 2.1 Acceder a la aplicación

Una vez arrancado el servicio, abre tu navegador web en:
- **En el mismo equipo:** `http://127.0.0.1:8765`
- **Desde otro dispositivo de tu red local:** `https://<IP-DEL-EQUIPO>:8765`

### 2.2 Asistente de bienvenida

En una instalación nueva puedes configurar la biblioteca o elegir **Omitir y usar valores por defecto** para explorar el catálogo. Si el servidor ya tiene carpetas configuradas mediante el asistente, otros navegadores pueden entrar directamente.

1. En **Carpetas**, pulsa **Explorar** para elegir una carpeta del servidor o escribe las rutas, una por línea. **Comprobar** verifica que el servidor puede leerlas sin guardar cambios.
2. En **Reproducción e IA**, deja el perfil automático o abre las opciones avanzadas. Puedes permitir la IA y proteger los cambios con una clave administrativa.
3. Revisa el resumen y pulsa **Guardar y buscar vídeos**. Se abrirá la Biblioteca y se revisarán las carpetas. Si algún disco falla, pulsa **Revisar carpetas**.

### 2.3 Acceso de administración (Token)

El token administrativo es **opcional** en las redes de confianza y viene desactivado por defecto. Sin él, los equipos de esas redes pueden administrar VideoCloub, salvo las restricciones de los perfiles familiares que tengas activas. Limita las redes de confianza en **Ajustes → Opciones avanzadas**. Si compartes la red con otras personas, puedes exigir la clave de administración con `security.require_admin_token`.

HTTPS cifra la conexión. La clave administrativa controla quién puede realizar cambios. Para verificar el certificado de la red local, consulta la [guía de instalación](guia-instalacion.md#certificado-para-la-red-local).

---

## 3. Recorrido por la interfaz y funciones principales

La barra de navegación principal (superior en escritorio y barra inferior en móvil) da acceso a las cuatro grandes áreas del núcleo:

```text
[ Biblioteca ]   [ Descubrir ]   [ IA ]   [ Ajustes ]   (+ vistas de tus Plugins activos)
```

### 3.1 Descubrir (`#/`) — Descubrimiento editorial

**Descubrir** es tu escaparate visual de estrenos, novedades y títulos destacados en España (`es_ES`):
- Filtra por **películas** o **series**, por **plataforma de streaming**, género o clasificación por edades.
- Haz clic en cualquier carátula para abrir su **Ficha unificada**, donde verás sinopsis, año, puntuación, temporadas/episodios, disponibilidad en tus plataformas y si ya forma parte de tu biblioteca local.
- Si tienes plugins activos que aportan acciones contextuales, sus botones aparecerán integrados de forma natural dentro de cada ficha.

### 3.2 Biblioteca (`#/biblioteca`) — Tu mediateca local e híbrida

La **Biblioteca** reúne todo el contenido multimedia disponible en tus carpetas locales y en tu almacenamiento híbrido:
- **Escaneo incremental:** VideoCloub detecta automáticamente nuevos archivos de películas y series, identifica temporadas y episodios y analiza sus pistas técnicas (códec de vídeo, pistas de audio y subtítulos) mediante `ffprobe`.
- **Lanzar escaneo manual:** pulsa el icono **Actualizar biblioteca** junto a **Espacio** después de copiar vídeos. Si la biblioteca está vacía, usa **Buscar vídeos nuevos**.
- **Búsqueda y filtros rápidos:** busca por título y filtra por resolución, tipo de audio o ubicación. Al borrar la búsqueda y quitar los filtros volverás a ver **Continuar viendo**.
- **Borrado seguro:** si decides eliminar un archivo desde una ficha (requiere permisos de administrador y confirmación explícita), la operación queda auditada y confinada estrictamente a tus raíces configuradas.

### 3.3 Reproducción en cualquier pantalla

VideoCloub adapta la entrega del vídeo automáticamente al dispositivo que uses:
- **Reproducción directa (`Range 206`):** cuando el navegador o reproductor soporta el formato nativamente, el vídeo arranca de forma instantánea.
- **Streaming HLS bajo demanda:** para contenedores como `.mkv` o pistas de audio `AC3`/`DTS`, VideoCloub remultiplexa al vuelo copiando la pista de vídeo intacta (`-c:v copy`, sin pérdida de calidad ni saturación de CPU) y adaptando únicamente el audio a `AAC` estéreo.
- **Subtítulos `WebVTT`:** selección de pistas de audio y subtítulos directamente desde el reproductor.
- **Progreso sincronizado:** VideoCloub recuerda automáticamente el punto exacto donde dejaste cada película o episodio para retomarlo después desde otro dispositivo.
- **Smart TVs (DLNA):** en la misma red local, muchos televisores pueden detectar tu biblioteca de VideoCloub mediante descubrimiento DLNA/SSDP.

### 3.4 Perfiles y Control Parental

En **Ajustes → Perfiles** y **Ajustes → Control parental** puedes adaptar VideoCloub para toda la casa:
- **Perfiles independientes:** cada miembro de la familia mantiene su propio historial y progreso de visionado.
- **Perfiles infantiles / restringidos:** ocultan automáticamente contenido por encima del límite de edad configurado y bloquean el acceso a ajustes administrativos y vistas de plugins no autorizadas para menores.
- **Clasificación oficial española:** `TP` (Todos los públicos), `7`, `12`, `16`, `18`, `X` y `NR` (No recomendada/sin calificar).
- **Protección por PIN:** cambia o verifica el PIN de desbloqueo adulto desde **Ajustes → Control parental**. Si alguna vez olvidas el PIN, puedes restablecerlo localmente desde la terminal con `videocloub profiles reset-pin`.

### 3.5 Almacenamiento Híbrido Cifrado (`#/almacenamiento`)

Por defecto, VideoCloub funciona en modo **100 % local** sin necesidad de ninguna nube. Cuando quieras ampliar capacidad o respaldar tu biblioteca fuera de casa:

1. Ve a **Biblioteca → Espacio → Conectar nube** y conecta uno de los **5 proveedores compatibles**:
   - **Google Drive**
   - **Microsoft OneDrive**
   - **MEGA**
   - **Almacenamiento compatible con S3** (AWS S3, Backblaze B2, Cloudflare R2, MinIO, Wasabi...)
   - **WebDAV** (Nextcloud, ownCloud, Koofr...)
2. **Cuota controlada:** fija un límite estricto de espacio para no superar nunca la capacidad contratada.
3. **Cifrado autenticado local:** antes de subir cualquier archivo, VideoCloub lo cifra en tu equipo (`AES-256-CTR` + `HKDF-SHA256`) y genera recibos criptográficos `SHA-256` verificables. Tu proveedor cloud nunca puede ver el contenido de tus archivos.
4. **Recuperación ante desastres (BIP-39):** VideoCloub genera una **frase semilla de 24 palabras** (estándar BIP-39) para tu clave maestra. Guárdala en un lugar seguro offline: con ella podrás recuperar el acceso a toda tu biblioteca cifrada incluso si pierdes el equipo original.

> [!CAUTION]
> **Guarda tu frase de recuperación BIP-39 (24 palabras) en un lugar seguro.** Como el cifrado es de conocimiento cero (*zero-knowledge*), nadie puede recuperar tus archivos cifrados en la nube si pierdes tanto el equipo como tu clave maestra/semilla.

### 3.6 Inteligencia Artificial opcional (Bóveda privada)

Abre **IA** en la barra principal y activa **Usar inteligencia artificial**. Elige la función que necesitas para ir al siguiente paso. Podrás conectar un proveedor de IA (en nube o un servidor local como **Ollama** en tu propia red) aislado en la bóveda privada (`ai-vault`):
- **Verificación acústica de idioma (`audio_idioma`):** extrae únicamente fragmentos breves de audio (`25 s`) para confirmar automáticamente si una pista está en castellano (`es-ES`), español latino (`es-419`) u otro idioma. **Requiere un modelo con entrada de audio nativa** (`input_audio`, por ejemplo familia Gemini Flash o modelos multimodales con audio).
- **Desempate de fichas (`metadata_disambiguate`):** ayuda a elegir la ficha correcta cuando existen varias películas o series con títulos muy parecidos. **Funciona con cualquier modelo de texto** compatible con la API de OpenAI (`POST /v1/chat/completions`).

Si no configuras ningún proveedor de IA, esta función permanece desactivada con **0 % de consumo de CPU y RAM**.

#### Dónde obtener APIs de IA gratuitas (limitadas) o económicas

VideoCloub se conecta mediante el estándar compatible con OpenAI (`/v1/chat/completions`) y permite configurar un **modelo principal** y un **modelo de respaldo** (*fallback*) con conmutación automática si se agota la cuota gratuita del primero:

| Proveedor | Tipo de acceso | Tareas compatibles en VideoCloub | Notas y límites habituales |
|---|---|---|---|
| **[Google AI Studio (Gemini API)](https://aistudio.google.com/)** | **Gratuito con límite** (RPM/RPD) | `audio_idioma` + `metadata_disambiguate` | Muy recomendable para empezar: soporta audio nativo (Gemini Flash) sin tarjeta en su capa gratuita. |
| **[OpenRouter](https://openrouter.ai/)** | **Gratuito con límite** (modelos `:free`) + prepago | `metadata_disambiguate` (`:free`) y `audio_idioma` (modelos con audio) | Agrupa cientos de modelos bajo una sola API compatible con OpenAI. Los modelos `:free` tienen cuota diaria limitada. |
| **[Groq](https://console.groq.com/)** | **Gratuito con límite** (sin tarjeta) | `metadata_disambiguate` | Inferencia de texto ultrarrápida (Llama y modelos abiertos) con límites por minuto y día. |
| **[Mistral AI (La Plateforme)](https://console.mistral.ai/)** | **Gratuito con límite** (*Experiment*) | `metadata_disambiguate` | Plan gratuito experimental compatible con OpenAI con límites periódicos. |
| **[Cerebras](https://cloud.cerebras.ai/)** / **[SambaNova](https://cloud.sambanova.ai/)** | **Gratuito con límite** | `metadata_disambiguate` | Modelos abiertos de alta velocidad con cuota diaria/por minuto reducida, útiles como respaldo. |
| **[GitHub Models](https://github.com/marketplace/models)** | **Gratuito con límite** (cuenta GitHub) | `metadata_disambiguate` | Cuota diaria para pruebas personales con modelos pequeños y abiertos. |
| **[OpenCode Go / Zen](https://opencode.ai/)** | **Económico** (suscripción mensual *Go* o prepago *Zen*) | `metadata_disambiguate` (*Go*/*Zen*) y `audio_idioma` (modelos multimodales en *Zen*) | Acceso sencillo con tarifa plana mensual baja (*Go*) o pago por uso a coste de proveedor (*Zen*). |
| **[NanoGPT](https://nano-gpt.com/)** / **[Novita AI](https://novita.ai/)** / **[AIMLAPI](https://aimlapi.com/)** | **Prepago / créditos de prueba** | `metadata_disambiguate` y modelos con audio compatibles | Pasarelas multi-modelo compatibles con OpenAI ideales para pagar solo por lo que consumes. |
| **[Ollama](https://ollama.com/)** / **LM Studio** (Local o LAN) | **100 % gratuito y privado** (tu hardware) | `metadata_disambiguate` (y audio si el modelo local lo soporta) | Sin cuotas externas ni envío de datos fuera de casa (`http://<IP>:11434/v1`). |

> [!TIP]
> **Ahorro de cuota:** Como las dos tareas de VideoCloub solo se ejecutan bajo demanda (al verificar un archivo nuevo o desempatar una ficha ambigua), una capa gratuita como **Google AI Studio** combinada con un respaldo gratuito (por ejemplo **OpenRouter `:free`** o **Groq** para metadatos) suele ser más que suficiente para uso doméstico.

### 3.7 Copias de seguridad y mantenimiento

En **Ajustes → Copias de seguridad**:
- **Crear copia en caliente:** genera un paquete `.tar.gz` consistente de tu base de datos SQLite y tu configuración sin interrumpir la reproducción, acompañado de su huella `SHA-256`.
- **Restaurar copia verificada:** antes de sustituir nada, VideoCloub valida el checksum `SHA-256` y la integridad de la base de datos (`PRAGMA integrity_check`).
- **Exportar e importar ajustes:** útil para migrar tu configuración a otro equipo.

---

## 4. Amplía las posibilidades con Plugins de terceros (`.vcp`)

Una de las mayores fortalezas de VideoCloub es su **arquitectura extensible mediante plugins externos**.

Mientras el núcleo garantiza estabilidad, privacidad y bajo consumo para gestionar y reproducir tu mediateca personal, **los plugins de terceros multiplican lo que VideoCloub puede hacer**, permitiéndote añadir exactamente las capacidades que necesites sin sobrecargar el programa base:

- Nuevas vistas completas accesibles desde el menú principal (`Catálogo`, `Biblioteca`, ..., y las secciones de cada plugin).
- Botones y acciones integradas directamente dentro de las fichas de películas, series, temporadas y episodios.
- Widgets de estado rápido en la barra superior.
- Integraciones con servicios externos, metadatos personalizados o herramientas avanzadas de organización.
- Paneles de configuración propios dentro de **Ajustes → Plugins**.

### 4.1 Cómo instalar un plugin (`.vcp` o `.zip`)

Puedes instalar y autorizar plugins desde **Ajustes → Plugins** sin reiniciar VideoCloub.

1. Obtén el paquete del plugin (archivo **`.vcp`** o **`.zip`**) desde una fuente de confianza o tu propio entorno de desarrollo.
2. Abre VideoCloub y ve a **Ajustes → Plugins**.
3. **Arrastra y suelta** el archivo `.vcp` sobre el área de instalación (o haz clic para seleccionarlo desde tu equipo).
4. VideoCloub comprueba las rutas, el límite de 50 MiB, el manifiesto, el inventario de archivos y la firma Ed25519 cuando existe. Si la firma es inválida, rechaza el paquete. Los plugins SDK v1 se instalan desactivados.
5. Si aparece **Editor sin aprobar**, compara la huella SHA-256 con la que publica el desarrollador por otro canal. Para habilitar los permisos sensibles, pulsa **Confiar en este editor para este plugin**. La decisión se limita a ese identificador.
6. Revisa los permisos obligatorios, marca los opcionales que quieras conceder y pulsa **Autorizar y activar**. El código Python requiere Linux con Python 3 y libseccomp o Windows x64 con AppContainer de privilegios reducidos. Los perfiles infantiles no tienen acceso.
7. Para actualizar, sube una versión superior con el mismo identificador. Un plugin firmado debe conservar la clave de su editor. Cada actualización requiere volver a autorizar los permisos. **Retirar confianza** desactiva el plugin y elimina sus permisos.

**Servicio incluido en el plugin.** Desde VideoCloub 1.9.0 basta con subir un único paquete firmado. Si el editor es oficial o lo has aprobado para ese plugin, **Autorizar y activar** permite ejecutar su servicio con acceso a la red y a su carpeta privada. VideoCloub lo configura e inicia automáticamente. Al desactivar el plugin o retirarle la confianza, el servicio se detiene. La carpeta de datos se conserva incluso tras desinstalar el plugin.

Si ya habías configurado un servicio externo, VideoCloub sigue usándolo. Consulta [cómo cambiar al servicio incluido](guia-instalacion.md#requisitos-opcionales-para-plugins). Los datos de ambos servicios se guardan por separado.

**Paquetes sin firma o de editor sin aprobar.** El modo restringido permite autorizar la interfaz aislada de ese archivo concreto. Este modo bloquea el servicio incluido. Solo puedes usar un servicio externo instalado y configurado por separado. La excepción para servicios requiere que el plugin admita la revocación, que indiques las acciones permitidas y que aceptes el acceso a la actividad anterior del perfil. El servicio puede usar la red y el disco. Consulta la [guía del SDK](desarrollo-plugins.md#confianza-y-permisos).

**Al actualizar el núcleo**, los plugins antiguos incompatibles o con contenido alterado quedan desactivados. Obtén una versión compatible del desarrollador antes de volver a activarlos.

### 4.2 Gestionar, configurar y desinstalar plugins

Desde **Ajustes → Plugins** tienes control total sobre cada extensión:
- **Estado de salud independiente:** cada plugin reporta su propia salud sin afectar al estado global del núcleo de VideoCloub.
- **Activar / Desactivar en caliente:** desactiva un plugin temporalmente con un clic; sus rutas, menús y widgets desaparecen al instante y sus recursos se liberan limpiamente.
- **Configurar:** los plugins con opciones propias muestran su pestaña dedicada en la zona inferior de **Ajustes → Plugins**.
- **Desinstalar:** elimina completamente el paquete del plugin del directorio `${data_dir}/plugins/<id>/` junto con los datos privados y las credenciales de ese plugin en todos los perfiles. La biblioteca permanece intacta.

> [!WARNING]
> **Seguridad con plugins de terceros:** Un plugin `.vcp` puede ejecutar código backend en tu nodo de VideoCloub. Instala únicamente plugins procedentes de fuentes oficiales o desarrolladores en los que confíes, y verifica siempre su procedencia antes de subirlos.

---

## 5. Preguntas frecuentes (FAQ)

### ¿Puedo usar VideoCloub desde el móvil o la tablet?
Sí. La interfaz web es completamente adaptable (*responsive*, desde pantallas móviles de `360px` hasta monitores `4K`). Solo tienes que abrir `https://<IP-DE-TU-EQUIPO>:8765` en el navegador de tu móvil conectado al mismo Wi-Fi.

### ¿Puedo acceder a mi VideoCloub desde fuera de casa?
La forma más segura y sencilla recomendada es utilizar una VPN personal como **Tailscale** o **WireGuard** en tu servidor y tu móvil, y añadir el rango de tu red VPN (por ejemplo `100.64.0.0/10` para Tailscale) en **Ajustes → Opciones avanzadas → Redes de confianza**. Evita exponer el puerto `8765` directamente a Internet sin HTTPS ni VPN.

### ¿Qué pasa si desinstalo o actualizo VideoCloub? ¿Pierdo mis películas?
Nunca. VideoCloub trata tus carpetas de películas y series como patrimonio independiente. Actualizar o desinstalar el binario no toca jamás tus archivos multimedia.

### ¿Cómo puedo crear mi propio plugin para VideoCloub?
Consulta la **[Guía Técnica de Desarrollo de Plugins (`.vcp`)](desarrollo-plugins.md)**, donde encontrarás el contrato completo de backend Python, frontend JavaScript ESM, tokens de diseño y empaquetado.
